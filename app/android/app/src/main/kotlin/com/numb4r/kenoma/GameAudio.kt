package com.numb4r.kenoma

import android.content.Context
import android.content.res.AssetFileDescriptor
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.SoundPool
import android.os.Build
import io.flutter.FlutterInjector

/**
 * 1.0 (M8): música, ambiente e efeitos do jogo, pelo canal `kenoma/sound` (métodos `music`, `ambience` e `fx`).
 *
 * - Música e ambiente são laços: o OGG vira PCM na memória e um fio só escreve as amostras dando a volta, então a emenda é
 *   exata. A troca abaixa um, sobe o outro.
 * - Respeita o aparelho: calado no modo silencioso ou de vibração, com o app fora da tela, em ligação e quando outro app já
 *   toca música (aí ficam só os efeitos, até a próxima vez que o jogo abrir).
 */
class GameAudio(private val context: Context) {
    private val manager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val attributes = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()

    @Volatile private var visible = false

    /** Outro app está com o som: a música do jogador tem a vez. */
    @Volatile private var yielded = false

    private val music = LoopChannel("kenoma-music")
    private val ambience = LoopChannel("kenoma-ambience")

    private fun normalRinger() = manager.ringerMode == AudioManager.RINGER_MODE_NORMAL

    // --- Foco ---------------------------------------------------------------------------------------------------------

    private val focusListener = AudioManager.OnAudioFocusChangeListener { change ->
        yielded = change < 0
        if (change == AudioManager.AUDIOFOCUS_LOSS) hasFocus = false
        wake()
    }
    private var hasFocus = false
    private var request: AudioFocusRequest? = null

    @Synchronized
    private fun takeFocus() {
        if (hasFocus || yielded) return
        val got = if (Build.VERSION.SDK_INT >= 26) {
            val r = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN).setAudioAttributes(attributes).setOnAudioFocusChangeListener(focusListener).build()
            request = r
            manager.requestAudioFocus(r)
        } else {
            @Suppress("DEPRECATION")
            manager.requestAudioFocus(focusListener, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
        }
        hasFocus = got == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
        if (!hasFocus) yielded = true
    }

    @Synchronized
    private fun dropFocus() {
        if (!hasFocus) return
        hasFocus = false
        if (Build.VERSION.SDK_INT >= 26) {
            request?.let { manager.abandonAudioFocusRequest(it) }
        } else {
            @Suppress("DEPRECATION")
            manager.abandonAudioFocus(focusListener)
        }
    }

    // --- Vida do app --------------------------------------------------------------------------------------------------

    fun onStart() {
        yielded = manager.isMusicActive // nada nosso toca com o app fora da tela: se há música, é de outro app
        visible = true
        wake()
    }

    fun onStop() {
        visible = false
        dropFocus()
        wake()
    }

    fun release() {
        onStop()
        music.close()
        ambience.close()
        pool.release()
    }

    private fun wake() {
        music.wake()
        ambience.wake()
    }

    // --- Laços --------------------------------------------------------------------------------------------------------

    fun music(asset: String?, volume: Float) = music.want(asset, volume)
    fun ambience(asset: String?, volume: Float) = ambience.want(asset, volume)

    private class Pcm(val asset: String, val data: ShortArray, val rate: Int, val channels: Int)

    private inner class LoopChannel(name: String) {
        private val lock = Object()
        private var asset: String? = null
        private var volume = 0f
        private var closed = false
        private var track: AudioTrack? = null
        private val thread = Thread({ run() }, name).apply { isDaemon = true; start() }

        fun want(asset: String?, volume: Float) = synchronized(lock) {
            this.asset = asset
            this.volume = volume.coerceIn(0f, 1f)
            lock.notifyAll()
        }

        fun wake() = synchronized(lock) { lock.notifyAll() }
        fun close() = synchronized(lock) { closed = true; lock.notifyAll() }

        private fun run() {
            var cur: Pcm? = null
            var at = 0
            var gain = 0f
            while (true) {
                val (want, level) = synchronized(lock) {
                    if (closed) null to 0f else asset to volume
                }
                if (synchronized(lock) { closed }) break
                val quiet = !visible || yielded || level <= 0f || want == null || !normalRinger()
                if (gain == 0f) {
                    if (!quiet && cur?.asset != want) {
                        track?.release()
                        track = null
                        cur = decode(want!!)
                        at = 0
                    }
                    if (quiet || cur == null || cur.data.isEmpty()) {
                        track?.let { if (it.playState == AudioTrack.PLAYSTATE_PLAYING) it.pause() }
                        // Fora da tela só um aviso acorda; à vista, olha uma vez por segundo se o toque do aparelho voltou.
                        synchronized(lock) { if (!closed && asset == want && volume == level) lock.wait(if (visible) 1000 else 0) }
                        continue
                    }
                    takeFocus()
                    if (yielded) continue
                }
                val pcm = cur ?: continue
                val out = track ?: open(pcm)?.also { track = it }
                if (out == null) {
                    cur = Pcm(pcm.asset, ShortArray(0), pcm.rate, pcm.channels) // o aparelho não abriu a saída: fica calado
                    gain = 0f
                    continue
                }
                if (out.playState != AudioTrack.PLAYSTATE_PLAYING) out.play()
                val target = if (quiet || pcm.asset != want) 0f else level
                val step = FADE_PER_CHUNK
                val next = if (target > gain) minOf(target, gain + step) else maxOf(target, gain - step)
                val chunk = ShortArray(CHUNK * pcm.channels)
                for (i in chunk.indices) {
                    val g = gain + (next - gain) * i / chunk.size
                    chunk[i] = (pcm.data[at] * g).toInt().toShort()
                    if (++at == pcm.data.size) at = 0
                }
                gain = next
                if (out.write(chunk, 0, chunk.size) < 0) {
                    out.release()
                    track = null
                }
            }
            track?.release()
        }

        private fun open(p: Pcm): AudioTrack? = try {
            val mask = if (p.channels == 1) AudioFormat.CHANNEL_OUT_MONO else AudioFormat.CHANNEL_OUT_STEREO
            val format = AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_16BIT).setSampleRate(p.rate).setChannelMask(mask).build()
            val size = maxOf(AudioTrack.getMinBufferSize(p.rate, mask, AudioFormat.ENCODING_PCM_16BIT), CHUNK * p.channels * 2 * 2)
            AudioTrack(attributes, format, size, AudioTrack.MODE_STREAM, AudioManager.AUDIO_SESSION_ID_GENERATE)
        } catch (_: RuntimeException) {
            null
        }
    }

    private fun fd(asset: String): AssetFileDescriptor = context.assets.openFd(FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset))

    /** O OGG inteiro em PCM de 16 bits. Falhou: vazio, e aquele laço fica mudo. */
    private fun decode(asset: String): Pcm {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            fd(asset).use { extractor.setDataSource(it.fileDescriptor, it.startOffset, it.length) }
            val format = extractor.getTrackFormat(0)
            extractor.selectTrack(0)
            var rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            val c = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
            codec = c
            c.configure(format, null, null, 0)
            c.start()
            var data = ShortArray(((format.getLong(MediaFormat.KEY_DURATION) / 1e6 + 1) * rate * channels).toInt())
            var n = 0
            val info = MediaCodec.BufferInfo()
            var fed = false
            while (true) {
                if (!fed) {
                    val i = c.dequeueInputBuffer(10_000)
                    if (i >= 0) {
                        val read = extractor.readSampleData(c.getInputBuffer(i)!!, 0)
                        if (read < 0) {
                            c.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            fed = true
                        } else {
                            c.queueInputBuffer(i, 0, read, extractor.sampleTime, 0)
                            extractor.advance()
                        }
                    }
                }
                val o = c.dequeueOutputBuffer(info, 10_000)
                if (o == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    rate = c.outputFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    channels = c.outputFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                } else if (o >= 0) {
                    val shorts = c.getOutputBuffer(o)!!.order(java.nio.ByteOrder.nativeOrder()).asShortBuffer()
                    val m = info.size / 2
                    if (n + m > data.size) data = data.copyOf((n + m) * 3 / 2)
                    shorts.get(data, n, m)
                    n += m
                    c.releaseOutputBuffer(o, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                }
            }
            return Pcm(asset, data.copyOf(n - n % channels), rate, channels)
        } catch (_: Exception) {
            return Pcm(asset, ShortArray(0), 44100, 2)
        } finally {
            try { codec?.stop() } catch (_: IllegalStateException) {}
            codec?.release()
            extractor.release()
        }
    }

    // --- Efeitos ------------------------------------------------------------------------------------------------------

    private val pool = SoundPool.Builder().setMaxStreams(6)
        .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()).build()
    private val loaded = mutableMapOf<String, Int>()

    /** O que foi pedido antes de terminar de carregar: toca assim que chegar. */
    private val waiting = mutableMapOf<Int, Float>()

    init {
        pool.setOnLoadCompleteListener { p, id, status ->
            waiting.remove(id)?.let { if (status == 0) p.play(id, it, it, 1, 0, 1f) }
        }
    }

    fun fx(asset: String, volume: Float) {
        if (volume <= 0f || !visible || !normalRinger()) return
        val id = loaded[asset]
        if (id != null) {
            pool.play(id, volume, volume, 1, 0, 1f)
            return
        }
        try {
            val new = fd(asset).use { pool.load(it, 1) }
            loaded[asset] = new
            waiting[new] = volume
        } catch (_: java.io.IOException) {
            // sem o arquivo: sem som
        }
    }

    private companion object {
        const val CHUNK = 6400 // 0,2 s a 32 kHz
        const val FADE_PER_CHUNK = 0.2f // de cheio a mudo em 1 s
    }
}

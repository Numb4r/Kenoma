package com.numb4r.kenoma

import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val device = DeviceChannels(this)

    private val debug = DebugCommands()

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        debug.take(intent)
    }

    // 0.31.0: os OGG do APK (laboratório de som; depois o instrumento). Um MediaPlayer por som, para as notas se
    // sobreporem; cada um se solta quando acaba. O `asset` responde ao Dart só quando o som termina.
    private val players = mutableMapOf<MediaPlayer, () -> Unit>()

    // [path] começa com "/": um arquivo do aparelho (a sequência livre do laboratório, as gravações de referência);
    // senão, um asset do APK.
    private fun playAsset(path: String, volume: Float, done: () -> Unit) {
        val mp = MediaPlayer()
        try {
            if (path.startsWith("/")) {
                mp.setDataSource(path)
            } else {
                val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(path)
                assets.openFd(key).use { fd -> mp.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length) }
            }
            mp.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            mp.setVolume(volume, volume)
            mp.prepare()
        } catch (e: Exception) {
            mp.release()
            done()
            return
        }
        players[mp] = done
        val finish = { p: MediaPlayer ->
            players.remove(p)?.let { cb ->
                p.release()
                cb()
            }
        }
        mp.setOnCompletionListener { finish(it) }
        mp.setOnErrorListener { p, _, _ -> finish(p); true }
        mp.start()
    }

    private fun stopAll() {
        for ((p, cb) in players.toList()) {
            players.remove(p)
            try { p.stop() } catch (_: IllegalStateException) {}
            p.release()
            cb()
        }
    }

    private val audio by lazy { GameAudio(this) }

    override fun onStart() {
        super.onStart()
        audio.onStart()
    }

    override fun onStop() {
        audio.onStop()
        super.onStop()
    }

    override fun onDestroy() {
        stopAll()
        audio.release()
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        device.onRequestPermissionsResult(requestCode, grantResults)
    }


    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        device.register(flutterEngine.dartExecutor.binaryMessenger)
        PatrolChannels.register(this)
        debug.register(flutterEngine.dartExecutor.binaryMessenger) { intent }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kenoma/sound").setMethodCallHandler { call, result ->
            if (call.method == "music" || call.method == "ambience") {
                val asset = call.argument<String>("asset")
                val volume = (call.argument<Double>("volume") ?: 0.0).toFloat()
                if (call.method == "music") audio.music(asset, volume) else audio.ambience(asset, volume)
                result.success(null)
            } else if (call.method == "fx") {
                audio.fx(call.argument<String>("asset") ?: "", (call.argument<Double>("volume") ?: 0.0).toFloat())
                result.success(null)
            } else if (call.method == "asset") {
                // Responde quando o som acaba (ou se parou, ou falhou): quem toca a canção inteira espera por ele.
                var answered = false
                val volume = (call.argument<Double>("volume") ?: 1.0).toFloat().coerceIn(0f, 1f)
                playAsset(call.argument<String>("asset") ?: "", volume) {
                    if (!answered) {
                        answered = true
                        result.success(null)
                    }
                }
            } else if (call.method == "stop") {
                stopAll()
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }
}

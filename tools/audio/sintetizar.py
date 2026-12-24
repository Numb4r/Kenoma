# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy"]
# ///
"""0.31.0 · Apito de barro e ocarina por síntese (nada de sample).

Gera, para cada instrumento (apito, ocarina) e cada timbre (oca, aerada, limpa): as cinco notas, a escala de ponta a
ponta, a sequência curta de cada opção de cada canção (<timbre>_<canção>_<a|b>.ogg), a completa (..._completa.ogg, 5 a 8 s: a
sequência uma vez com o bordão e um final curto) e a peça longa da tempestade (<timbre>_tempestade_estendida.ogg), em OGG, em docs/audio/<instrumento>/ com os mesmos nomes nas duas pastas. As notas e as sequências
curtas vêm de app/assets/data/cancoes.json (o jogo reconhece as canções pelo mesmo arquivo).

    uv run tools/audio/sintetizar.py            # gera tudo (precisa do ffmpeg com libvorbis)
    uv run tools/audio/sintetizar.py --faltando # só o que falta (uma canção nova)
    uv run tools/audio/sintetizar.py --medir A.ogg [B.wav ...]   # envelope, vibrato e espectro de uma gravação

As cinco notas: Dó Ré Mi Sol Lá (pentatônica maior, C5 a A5), numeradas de 1 a 5.
"""

import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
FALTANDO = "--faltando" in sys.argv  # só o que ainda não existe (uma canção nova não reescreve as outras)
ROOT = Path(__file__).resolve().parents[2]
_DATA = json.loads((ROOT / "app" / "assets" / "data" / "cancoes.json").read_text())
NOTES = [(n["id"], n["hz"]) for n in _DATA["notes"]]

# As sequências curtas: (nota 1..5, duração em segundos). Originais; nenhuma repete um motivo de três notas (o jeito das
# canções de Zelda), e nenhuma é o fim de outra (o jogo reconhece pela sequência das últimas notas).
SONGS = {f'{s["id"]}_{k}': list(zip(o["notes"], o["durations"])) for s in _DATA["songs"] for k, o in s["options"].items()}

# A regra da versão completa (0.31.0, etapa 1c): a sequência uma vez, com o bordão, e um final curto. O laboratório de som
# usa a mesma regra para a sequência livre (lib/dev/lab_synth.dart).
FULLR = _DATA["full"]

# Timbre: harmônicos (amplitude relativa do 2º ao 5º), ar contínuo, ar no ataque, vibrato (Hz, cents, atraso s),
# ataque e soltura (s), corpo no grave (reforço das notas baixas, 0..1), passa-baixa (Hz).
INSTR = _DATA["instruments"]

_SEMI = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(name):
    """'C5' → 523,25 Hz, 'Bb4', 'F#5' (lá 440)."""
    k = _SEMI[name[0]] + (1 if "#" in name else -1 if "b" in name[1:] else 0)
    return 440.0 * 2 ** ((k - 9 + 12 * (int(name.lstrip("ABCDEFG#b")) - 4)) / 12)


# A música da tempestade (pedido do dono, etapa 1c): a harmonia dele (parte A: Ré m, Mi m, Fá, Mi m; parte B: Si♭, Fá, Si♭,
# Lá m; volta a Ré m), em 4 por 4. A melodia é nossa, em rajadas: cada compasso sobe ou cai por notas do acorde. Embaixo, o
# baixo na fundamental (tempos 1 e 3) e um arpejo de colcheias, como chuva.
STORM_BEAT = 0.42
STORM_BARS = [
    ("Dm", [("A5", 2), ("G5", 1), ("F5", 1)]),
    ("Em", [("E5", 1), ("G5", 1), ("B5", 2)]),
    ("F", [("C6", 2), ("A5", 1), ("F5", 1)]),
    ("Em", [("G5", 2), ("E5", 1), ("B4", 1)]),
    ("Bb", [("D5", 1), ("F5", 1), ("Bb5", 2)]),
    ("F", [("A5", 3), ("C6", 1)]),
    ("Bb", [("D6", 2), ("C6", 1), ("Bb5", 1)]),
    ("Am", [("A5", 1), ("E5", 1), ("C6", 2)]),
    ("Dm", [("A5", 0.5), ("F5", 0.5), ("D5", 3)]),
]
CHORDS = {"Dm": ("D", "F", "A"), "Em": ("E", "G", "B"), "F": ("F", "A", "C"), "Bb": ("Bb", "D", "F"), "Am": ("A", "C", "E")}


def bandnoise(n, lo, hi, rng):
    sos = butter(2, [lo, min(hi, SR / 2 - 100)], btype="bandpass", fs=SR, output="sos")
    x = sosfilt(sos, rng.standard_normal(n))
    return x / (np.abs(x).max() + 1e-9)


def tone(freq, dur, p, seed):
    """Uma nota de [dur] s (sem contar a soltura)."""
    rng = np.random.default_rng(seed)
    n = int((dur + p["rel"]) * SR)
    t = np.arange(n) / SR
    rate, cents, delay = p["vib"]
    depth = np.clip((t - delay) / 0.25, 0, 1) * cents  # o vibrato entra devagar depois do ataque
    f = freq * 2 ** (depth * np.sin(2 * np.pi * rate * t) / 1200)
    phase = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(phase)
    for k, a in enumerate(p["harm"], start=2):
        if a and freq * k < SR / 2:
            x += a * np.sin(k * phase)
    # Ar: um sopro em banda em volta da fundamental (o "sss" do barro) e um chiado curto no ataque.
    x += p["air"] * 8 * bandnoise(n, freq * 0.7, freq * 1.6, rng) * 0.12
    x += p["air"] * bandnoise(n, 1500, 9000, rng)
    chiff = np.exp(-t / 0.025) * p["chiff"]
    x += chiff * bandnoise(n, freq * 1.5, 7000, rng)
    # Envelope: ataque, sustentação com leve queda, soltura.
    env = np.minimum(t / p["atk"], 1.0) * (1 - 0.08 * np.minimum(t / max(dur, 1e-3), 1))
    rel = np.clip((dur + p["rel"] - t) / p["rel"], 0, 1)
    x *= env * rel
    # Corpo no grave: as notas baixas ganham volume (a ocarina enche mais embaixo).
    x *= 1 + p["body"] * min(1.0, max(0.0, (NOTES[-1][1] - freq) / (NOTES[-1][1] - NOTES[0][1])))
    sos = butter(2, p["lp"], btype="lowpass", fs=SR, output="sos")
    return sosfilt(sos, x)


def place(out, x, at):
    s = int(at * SR)
    if s < len(out):
        out[s:s + len(x)] += x[: len(out) - s]


def sequence(steps, p, seed, gap=0.04):
    """Notas em sequência (nota 1..5, duração); cada nota começa quando a anterior solta."""
    out = np.zeros(int((sum(d + gap for _, d in steps) + 0.5) * SR))
    at = 0.0
    for i, (k, d) in enumerate(steps):
        place(out, tone(NOTES[k - 1][1], d, p, seed + i), at)
        at += d + gap
    return out


def full_version(melody, p, seed, gap=0.04):
    """A versão completa de uma sequência [(Hz, s)]: ela uma vez; o final curto (as duas últimas notas de novo, em
    echo_level, a última segurada hold_s a mais); por baixo, o bordão uma oitava abaixo da última nota, tocado a cada
    drone_every_s e segurado até o fim. A mesma regra do laboratório (lib/dev/lab_synth.dart)."""
    r = FULLR
    ending = [(f, d) for f, d in melody[-2:]]
    ending[-1] = (ending[-1][0], ending[-1][1] + r["hold_s"])
    total = sum(d + gap for _, d in melody) + r["gap_s"] + sum(d + gap for _, d in ending)
    out = np.zeros(int((total + 0.35) * SR))
    at = 0.0
    for i, (f, d) in enumerate(melody):
        place(out, tone(f, d, p, seed + i), at)
        at += d + gap
    at += r["gap_s"]
    for i, (f, d) in enumerate(ending):
        place(out, tone(f, d, p, seed + 50 + i) * r["echo_level"], at)
        at += d + gap
    drone, t, i = melody[-1][0] / 2, 0.0, 0
    while t < total - 0.1:
        d = min(r["drone_every_s"], total - t)
        place(out, tone(drone, d, p, seed + 100 + i) * r["drone_level"], t)
        t, i = t + d, i + 1
    return out


def storm(p, seed):
    """A música da tempestade (STORM_BARS): melodia, baixo nos tempos 1 e 3, arpejo de colcheias."""
    bar = 4 * STORM_BEAT
    out = np.zeros(int((len(STORM_BARS) * bar + 1.5) * SR))
    for b, (chord, melody) in enumerate(STORM_BARS):
        t0, last = b * bar, b == len(STORM_BARS) - 1
        at = t0
        for i, (name, beats) in enumerate(melody):
            d = beats * STORM_BEAT
            place(out, tone(hz(name), d - 0.03 + (0.8 if last and i == len(melody) - 1 else 0), p, seed + 10 * b + i), at)
            at += d
        root, third, fifth = CHORDS[chord]
        low = 2 if root in ("Bb", "A") else 3
        if last:
            place(out, tone(hz(f"{root}{low}"), bar + 0.6, p, seed + 500 + b) * 0.36, t0)
        else:
            for k in range(2):
                place(out, tone(hz(f"{root}{low}"), 2 * STORM_BEAT - 0.04, p, seed + 500 + 2 * b + k) * 0.36, t0 + 2 * k * STORM_BEAT)
        arp = [f"{root}4", f"{fifth}4", f"{third}5" if third in ("C", "D") else f"{third}4", f"{fifth}4"] * (1 if last else 2)
        for k, name in enumerate(arp):
            place(out, tone(hz(name), STORM_BEAT / 2 - 0.02, p, seed + 700 + 8 * b + k) * 0.17, t0 + k * STORM_BEAT / 2)
    return out


def write_ogg(path, x, gain):
    if FALTANDO and path.exists():
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    gain = min(gain, 0.95 / (np.abs(x).max() + 1e-9))  # com o bordão ou o arpejo, nunca passa de 0,95: sem distorção
    y = x * gain
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        wavfile.write(tmp.name, SR, (y * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", str(path)], check=True)


def adopted():
    """1.0: copia o instrumento escolhido (`adopted` do cancoes.json) para o app, com nomes que não mudam com a escolha."""
    a = _DATA["adopted"]
    src, dst = ROOT / "docs" / "audio" / a["instrument"], ROOT / "app" / "assets" / "audio" / "instrumento"
    dst.mkdir(parents=True, exist_ok=True)
    for old in dst.glob("*.ogg"):
        old.unlink()
    for k, (name, _) in enumerate(NOTES, start=1):
        shutil.copyfile(src / f"{a['timbre']}_{k}_{name}.ogg", dst / f"nota_{k}.ogg")
    for s in _DATA["songs"]:
        shutil.copyfile(src / f"{a['timbre']}_{s['id']}_{a['option']}_completa.ogg", dst / f"{s['id']}.ogg")
    print(f"adotado: {a['instrument']}, {a['timbre']}, opção {a['option']}: {len(list(dst.glob('*.ogg')))} arquivos no app")


def generate():
    for inst in () if FALTANDO else INSTR:  # os nomes mudam entre etapas (opções A e B): nada velho fica para trás
        for old in (ROOT / "docs" / "audio" / inst).glob("*.ogg"):
            old.unlink()
    for inst, variants in INSTR.items():
        for vi, (var, p) in enumerate(variants.items()):
            seed = 1000 * vi + (0 if inst == "apito" else 500)
            scale = [(k, 0.45) for k in (1, 2, 3, 4, 5, 4, 3, 2, 1)]
            renders = {f"{var}_escala": sequence(scale, p, seed)}
            for k, (name, f) in enumerate(NOTES, start=1):
                renders[f"{var}_{k}_{name}"] = tone(f, 0.55, p, seed + 50 + k)
            for song, steps in SONGS.items():
                renders[f"{var}_{song}"] = sequence(steps, p, seed + 100)
                renders[f"{var}_{song}_completa"] = full_version([(NOTES[k - 1][1], d) for k, d in steps], p, seed + 200)
            renders[f"{var}_tempestade_estendida"] = storm(p, seed + 900)
            gain = 0.7 / np.abs(renders[f"{var}_escala"]).max()  # um ganho por timbre: as notas ficam comparáveis
            for name, x in renders.items():
                write_ogg(ROOT / "docs" / "audio" / inst / f"{name}.ogg", x, gain)
            print(f"{inst}/{var}: {len(renders)} arquivos")


def measure(path):
    """Ataque (10% a 90% do pico), vibrato (taxa e profundidade, pela fundamental quadro a quadro) e os harmônicos 2 a 5
    em dB abaixo da fundamental, no trecho sustentado."""
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(path), "-ac", "1", "-ar", str(SR), tmp.name], check=True)
        _, x = wavfile.read(tmp.name)
    x = x.astype(float) / 32768
    hop = 256
    env = np.array([np.sqrt(np.mean(x[i:i + 1024] ** 2)) for i in range(0, len(x) - 1024, hop)])
    pk = env.argmax()
    a10, a90 = np.argmax(env > 0.1 * env[pk]), np.argmax(env > 0.9 * env[pk])
    on = np.where(env > 0.5 * env[pk])[0]
    seg = x[on[0] * hop + int(0.1 * SR): on[-1] * hop]
    spec = np.abs(np.fft.rfft(seg * np.hanning(len(seg))))
    fr = np.fft.rfftfreq(len(seg), 1 / SR)
    band = (fr > 200) & (fr < 2500)
    f0 = fr[band][spec[band].argmax()]
    def amp(f):
        m = (fr > f * 0.97) & (fr < f * 1.03)
        return spec[m].max() if m.any() else 1e-9
    harm = [20 * np.log10(amp(f0 * k) / amp(f0)) for k in range(2, 6)]
    # Vibrato: pico do espectro quadro a quadro perto de f0.
    w = 4096
    track = []
    for i in range(0, len(seg) - w, 512):
        s = np.abs(np.fft.rfft(seg[i:i + w] * np.hanning(w), 8 * w))
        ff = np.fft.rfftfreq(8 * w, 1 / SR)
        m = (ff > f0 * 0.94) & (ff < f0 * 1.06)
        track.append(ff[m][s[m].argmax()])
    track = 1200 * np.log2(np.array(track) / f0)
    track -= track.mean()
    vs = np.abs(np.fft.rfft(track * np.hanning(len(track))))
    vf = np.fft.rfftfreq(len(track), 512 / SR)
    rate = vf[1:][vs[1:].argmax()] if len(track) > 8 else 0
    print(f"{path}: f0 {f0:.0f} Hz · ataque {(a90 - a10) * hop / SR * 1000:.0f} ms · vibrato {rate:.1f} Hz, ±{track.std() * 1.41:.0f} cents · "
          f"harmônicos 2-5: {', '.join(f'{h:.0f}' for h in harm)} dB")


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--medir":
        for a in sys.argv[2:]:
            measure(a)
    else:
        generate()
        adopted()

# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy"]
# ///
"""0.31.0 · Apito de barro e ocarina por síntese (nada de sample).

Gera, para cada instrumento (apito, ocarina) e cada timbre (oca, aerada, limpa): as cinco notas, a escala de ponta a
ponta, a sequência curta de cada canção e a canção completa (<timbre>_<canção>_completa.ogg, 12 a 20 s, com a segunda voz
no mesmo instrumento), em OGG, em docs/audio/<instrumento>/ com os mesmos nomes nas duas pastas. As notas e as sequências
curtas vêm de app/assets/data/cancoes.json (o jogo reconhece as canções pelo mesmo arquivo).

    uv run tools/audio/sintetizar.py            # gera tudo (precisa do ffmpeg com libvorbis)
    uv run tools/audio/sintetizar.py --medir A.ogg [B.wav ...]   # envelope, vibrato e espectro de uma gravação

As cinco notas: Dó Ré Mi Sol Lá (pentatônica maior, C5 a A5), numeradas de 1 a 5.
"""

import json
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
ROOT = Path(__file__).resolve().parents[2]
_DATA = json.loads((ROOT / "app" / "assets" / "data" / "cancoes.json").read_text())
NOTES = [(n["id"], n["hz"]) for n in _DATA["notes"]]

# As sequências curtas: (nota 1..5, duração em segundos). Originais; nenhuma repete um motivo de três notas (o jeito das
# canções de Zelda), e nenhuma é o fim de outra (o jogo reconhece pela sequência das últimas notas).
SONGS = {s["id"]: list(zip(s["notes"], s["durations"])) for s in _DATA["songs"]}

# A pentatônica em três oitavas, para o arranjo (a melodia fica nas cinco notas, com uma ou outra nota acima no Despertar;
# a segunda voz vai embaixo).
_PENTA = {"C": -9, "D": -7, "E": -5, "G": -2, "A": 0}
def hz(name):
    """'C5' → 523,25 Hz (lá 440)."""
    return 440.0 * 2 ** ((_PENTA[name[0]] + 12 * (int(name[1:]) - 4)) / 12)


# As canções completas: (tempo de um tempo em s, melodia [(nota, tempos)], segunda voz [(nota, tempos)], volume da
# melodia do começo ao fim). A sequência curta abre, vem uma resposta e uma variação, e o motivo fecha. Nota "-" é pausa.
FULL = {
    # Chuva, 70 bpm: o motivo (Lá Sol Lá Mi Ré Mi Dó); a resposta em pingos (notas repetidas); a variação um degrau abaixo;
    # o motivo de novo, com o Dó longo. Embaixo, um Dó grave tocado a cada tempo, como gota no telhado.
    "chuva": (0.70,
              [("A5", .5), ("G5", .5), ("A5", 1), ("E5", .5), ("D5", .5), ("E5", 1), ("C5", 2),
               ("E5", .25), ("E5", .25), ("E5", .5), ("G5", .5), ("A5", .5), ("G5", 1), ("-", .5),
               ("D5", .25), ("D5", .25), ("D5", .5), ("C5", .5), ("D5", .5), ("E5", 1), ("-", .5),
               ("G5", .5), ("E5", .5), ("G5", 1), ("D5", .5), ("C5", .5), ("D5", 1), ("A4", 2),
               ("A5", .5), ("G5", .5), ("A5", 1), ("E5", .5), ("D5", .5), ("E5", 1), ("C5", 3)],
              [("C4", 1)] * 6 + [("A3", 1)] * 6 + [("C4", 1)] * 2 + [("G3", 1)] * 4 + [("A3", 1)] * 2 + [("C4", 1)] * 3 + [("C4", 4)],
              (0.85, 0.75)),
    # Calma, ninar em 3: o motivo (Sol Mi Sol Mi Ré Dó) balançando longo-curto; a resposta um degrau acima (Lá Sol) que
    # para no Ré, sem resolver; a variação ornada; o motivo de novo, mais lento no fim, assentando no Dó. Embaixo, o berço:
    # Dó e Sol graves alternados, Lá e Mi na resposta.
    "calma": (0.42,
              [("G5", 2), ("E5", 1), ("G5", 2), ("E5", 1), ("D5", 1.5), ("C5", 1.5),
               ("A5", 2), ("G5", 1), ("A5", 2), ("G5", 1), ("E5", 1.5), ("D5", 1.5),
               ("G5", 1), ("A5", 1), ("E5", 1), ("G5", 2), ("E5", 1), ("D5", 1), ("E5", 1), ("D5", 1),
               ("G5", 2), ("E5", 1), ("G5", 2), ("E5", 1.5), ("D5", 2), ("C5", 5)],
              [("C4", 1.5), ("G4", 1.5)] * 3 + [("A3", 1.5), ("E4", 1.5)] * 3 + [("C4", 1.5), ("G4", 1.5)] * 2 + [("G3", 1.5), ("D4", 1.5)]
              + [("C4", 1.5), ("G4", 1.5)] * 2 + [("C4", 1.5), ("G4", 2)] + [("C4", 5)],
              (0.9, 0.6)),
    # Despertar, crescente: o motivo (Dó Mi Ré Sol Mi Lá); o mesmo um degrau acima, até o Dó agudo; uma resposta que
    # respira e a variação dela mais alta; o motivo de novo e a subida final que para no Ré agudo, aberta (sem voltar ao
    # Dó). Embaixo, um pulso a cada tempo que sobe de baixo a cada frase (Dó, Ré, Mi, Sol).
    "despertar": (0.52,
                  [("C5", .5), ("E5", .5), ("D5", .5), ("G5", .5), ("E5", .5), ("A5", 1.5),
                   ("D5", .5), ("G5", .5), ("E5", .5), ("A5", .5), ("G5", .5), ("C6", 1.5),
                   ("G5", .5), ("E5", .5), ("G5", .5), ("A5", .5), ("G5", 1), ("E5", 1),
                   ("A5", .5), ("G5", .5), ("A5", .5), ("C6", .5), ("A5", 1), ("G5", 1),
                   ("C5", .5), ("E5", .5), ("D5", .5), ("G5", .5), ("E5", .5), ("A5", 1.5),
                   ("G5", .5), ("A5", .5), ("C6", .5), ("D6", 3)],
                  [("C4", 1)] * 4 + [("D4", 1)] * 4 + [("E4", 1)] * 4 + [("G4", 1)] * 4 + [("C4", 1)] * 4 + [("G4", 1)] * 2 + [("G4", 3)],
                  (0.55, 1.0)),
}

# Timbre: harmônicos (amplitude relativa do 2º ao 5º), ar contínuo, ar no ataque, vibrato (Hz, cents, atraso s),
# ataque e soltura (s), corpo no grave (reforço das notas baixas, 0..1).
INSTR = {
    "apito": {
        "oca": dict(harm=[0.02, 0.10, 0.0, 0.03], air=0.010, chiff=0.18, vib=(5.6, 6, 0.08), atk=0.020, rel=0.06, body=0.0, lp=3500),
        "aerada": dict(harm=[0.04, 0.03, 0.0, 0.0], air=0.060, chiff=0.35, vib=(5.6, 6, 0.08), atk=0.030, rel=0.06, body=0.0, lp=9000),
        "limpa": dict(harm=[0.03, 0.01, 0.0, 0.0], air=0.002, chiff=0.08, vib=(5.6, 5, 0.08), atk=0.015, rel=0.05, body=0.0, lp=6000),
    },
    "ocarina": {
        "oca": dict(harm=[0.05, 0.16, 0.02, 0.05], air=0.012, chiff=0.15, vib=(4.3, 9, 0.22), atk=0.045, rel=0.14, body=0.35, lp=3000),
        "aerada": dict(harm=[0.09, 0.07, 0.02, 0.01], air=0.050, chiff=0.30, vib=(4.3, 9, 0.22), atk=0.050, rel=0.14, body=0.35, lp=8000),
        "limpa": dict(harm=[0.07, 0.05, 0.01, 0.0], air=0.004, chiff=0.08, vib=(4.3, 8, 0.22), atk=0.040, rel=0.12, body=0.35, lp=5000),
    },
}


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


def sequence(steps, p, seed, gap=0.04):
    """Notas em sequência (nota 1..5, duração); cada nota começa quando a anterior solta."""
    total = sum(d + gap for _, d in steps) + 0.5
    out = np.zeros(int(total * SR))
    at = 0.0
    for i, (k, d) in enumerate(steps):
        x = tone(NOTES[k - 1][1], d, p, seed + i)
        s = int(at * SR)
        out[s:s + len(x)] += x[: len(out) - s]
        at += d + gap
    return out


def voice(steps, beat, p, seed, level=(1.0, 1.0), gap=0.03):
    """Uma voz do arranjo: [(nota, tempos)], cada uma soltando antes da próxima; o volume vai de level[0] a level[1]."""
    total = sum(b for _, b in steps) * beat
    out = np.zeros(int((total + 1.0) * SR))
    at = 0.0
    for i, (name, b) in enumerate(steps):
        d = b * beat
        if name != "-":
            x = tone(hz(name), max(d - gap, 0.05), p, seed + i) * (level[0] + (level[1] - level[0]) * at / total)
            s = int(at * SR)
            out[s:s + len(x)] += x[: len(out) - s]
        at += d
    return out


def full_song(song, p, seed):
    beat, melody, second, level = FULL[song]
    a, b = voice(melody, beat, p, seed, level), voice(second, beat, p, seed + 300, (0.32, 0.32))
    n = max(len(a), len(b))
    return np.pad(a, (0, n - len(a))) + np.pad(b, (0, n - len(b)))


def write_ogg(path, x, gain):
    path.parent.mkdir(parents=True, exist_ok=True)
    y = np.clip(x * gain, -1, 1)
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        wavfile.write(tmp.name, SR, (y * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", str(path)], check=True)


def generate():
    for inst, variants in INSTR.items():
        for vi, (var, p) in enumerate(variants.items()):
            seed = 1000 * vi + (0 if inst == "apito" else 500)
            scale = [(k, 0.45) for k in (1, 2, 3, 4, 5, 4, 3, 2, 1)]
            renders = {f"{var}_escala": sequence(scale, p, seed)}
            for k, (name, f) in enumerate(NOTES, start=1):
                renders[f"{var}_{k}_{name}"] = tone(f, 0.55, p, seed + 50 + k)
            for song, steps in SONGS.items():
                renders[f"{var}_{song}"] = sequence(steps, p, seed + 100)
                renders[f"{var}_{song}_completa"] = full_song(song, p, seed + 200)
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

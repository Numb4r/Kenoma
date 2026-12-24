# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "scipy"]
# ///
"""1.0 (M8) · Efeitos, ambientes e músicas do jogo, tudo por síntese (nada de sample).

    uv run tools/audio/trilha.py              # gera app/assets/audio/{fx,amb,mus}/ (precisa do ffmpeg com libvorbis)
    uv run tools/audio/trilha.py mus/mapa_dia # só estes

Os laços não têm emenda: ruído periódico (feito no domínio da frequência) e notas que dão a volta no fim do arquivo, com a
cauda e o eco caindo no começo. As melodias são originais, escritas aqui em graus da escala. Só o ouvido do dono aprova.
"""

import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 32000
OUT = Path(__file__).resolve().parents[2] / "app" / "assets" / "audio"
TAU = 2 * np.pi


# --- Peças de som -----------------------------------------------------------------------------------------------------------

def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def filt(x, kind, f):
    return sosfilt(butter(2, f, btype=kind, fs=SR, output="sos"), x)


def loop_noise(n, lo, hi, rng, slope=0.0):
    """Ruído de período exato [n]: fases sorteadas em cada frequência entre [lo] e [hi]; [slope] < 0 escurece."""
    f = np.fft.rfftfreq(n, 1 / SR)
    mag = np.where((f >= lo) & (f <= hi), np.maximum(f, 1.0) ** slope, 0.0)
    x = np.fft.irfft(mag * np.exp(1j * rng.uniform(0, TAU, len(f))), n)
    return x / (np.abs(x).max() + 1e-9)


def loop_lfo(n, cycles, rng, low=0.0):
    """Onda lenta de período exato: soma de poucos ciclos inteiros, de [low] a 1."""
    t = np.arange(n) / n
    x = sum(np.sin(TAU * (c * t + rng.uniform())) / (i + 1) for i, c in enumerate(cycles))
    x = (x - x.min()) / (x.max() - x.min())
    return low + (1 - low) * x


def env(n, atk, rel, dur=None):
    t = np.arange(n) / SR
    e = np.minimum(t / max(atk, 1e-4), 1.0)
    if dur is None:
        return e * np.exp(-np.maximum(t - atk, 0) / rel)
    return e * np.clip((dur + rel - t) / rel, 0, 1)


def pluck(f, dur=1.4, bright=2.0):
    """Tecla de vidro: dois osciladores em razão 1:3,01, o agudo some primeiro."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    m = np.sin(TAU * f * 3.01 * t) * np.exp(-t / 0.12) * bright
    return np.sin(TAU * f * t + m * 0.5) * env(n, 0.004, dur / 4)


def pad(f, dur, dark=900):
    """Colchão: três dentes de serra levemente desafinados, abafados, que entram e saem devagar."""
    n = int((dur + 1.2) * SR)
    t = np.arange(n) / SR
    x = sum(((f * d * t) % 1.0) * 2 - 1 for d in (0.997, 1.0, 1.0035)) / 3
    return filt(filt(x, "lowpass", dark), "lowpass", dark * 1.4) * env(n, 0.9, 1.2, dur)


def flute(f, dur):
    """O sopro do barro, o mesmo espírito da ocarina: quase só a fundamental, um pouco de ar, vibrato que entra tarde."""
    n = int((dur + 0.18) * SR)
    t = np.arange(n) / SR
    vib = np.clip((t - 0.25) / 0.4, 0, 1) * 9
    ph = TAU * np.cumsum(f * 2 ** (vib * np.sin(TAU * 4.8 * t) / 1200)) / SR
    air = filt(np.random.default_rng(int(f * 10)).standard_normal(n), "bandpass", [f * 0.8, min(f * 1.8, SR / 2 - 200)])
    return (np.sin(ph) + 0.16 * np.sin(2 * ph) + 0.05 * np.sin(3 * ph) + 0.05 * air) * env(n, 0.05, 0.18, dur)


def bass(f, dur):
    n = int((dur + 0.25) * SR)
    t = np.arange(n) / SR
    return (np.sin(TAU * f * t) + 0.25 * np.sin(TAU * 2 * f * t)) * env(n, 0.02, 0.25, dur) * np.exp(-t / (dur * 1.6))


def drum(f=70, dur=0.6, snap=0.15, seed=0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = np.sin(TAU * (f * t + f * 0.9 * 0.05 * (1 - np.exp(-t / 0.05)))) * np.exp(-t / (dur / 4))
    return x + snap * np.random.default_rng(seed).standard_normal(n) * np.exp(-t / 0.012)


# --- Músicas ----------------------------------------------------------------------------------------------------------------

class Loop:
    """Um compasso de [bars] × 4 tempos que dá a volta: o que passa do fim cai no começo."""

    def __init__(self, bpm, bars):
        self.beat, self.bars = 60 / bpm, bars
        self.n = round(bars * 4 * self.beat * SR)
        self.l, self.r = np.zeros(self.n), np.zeros(self.n)

    def put(self, x, beat, gain=1.0, pan=0.0):
        at = round(beat * self.beat * SR)
        idx = (at + np.arange(len(x))) % self.n
        np.add.at(self.l, idx, x * gain * np.sqrt((1 - pan) / 2) * 1.414)
        np.add.at(self.r, idx, x * gain * np.sqrt((1 + pan) / 2) * 1.414)

    def echo(self, beats, gain, times=3):
        """Eco que também dá a volta, cruzando os lados."""
        l, r = self.l.copy(), self.r.copy()
        d = round(beats * self.beat * SR)
        for k in range(1, times + 1):
            a, b = (r, l) if k % 2 else (l, r)
            self.l += np.roll(a, d * k) * gain ** k
            self.r += np.roll(b, d * k) * gain ** k

    def out(self):
        return np.stack([self.l, self.r], axis=1)


def line(lp, notes, voice, gain, start=0.0, pan=0.0):
    """[notes]: (midi ou None, tempos)."""
    at = start
    for m, d in notes:
        if m is not None:
            lp.put(voice(hz(m), d * lp.beat * 0.94), at, gain, pan)
        at += d


def chords(lp, prog, gain, dark, octave=0):
    """[prog]: um acorde (lista de midis) por compasso."""
    for b, ch in enumerate(prog):
        for i, m in enumerate(ch):
            lp.put(pad(hz(m + octave), 4 * lp.beat, dark), b * 4, gain, (-0.5, 0.0, 0.5, 0.2)[i % 4])


def mapa_dia():
    lp = Loop(84, 16)
    prog = [[62, 66, 69], [62, 66, 71], [55, 62, 67], [57, 61, 64]] * 2 + [[59, 62, 66], [55, 59, 62], [62, 66, 69], [57, 62, 64]] * 2
    chords(lp, prog, 0.10, 800)
    for b, ch in enumerate(prog):
        line(lp, [(ch[0] - 24, 2.5), (ch[0] - 24, 1.5)], bass, 0.26, b * 4)
        for k, i in enumerate((0, 1, 2, 1, 0, 2, 1, 2)):
            if (b * 3 + k) % 7 != 3:  # buracos: o dedilhado respira
                lp.put(pluck(hz(ch[i] + 12)), b * 4 + k / 2, 0.075, 0.55 if k % 2 else -0.55)
    melody = [(74, 1.5), (76, .5), (78, 2), (81, 1.5), (78, .5), (76, 2), (74, 1), (71, 1), (74, 2), (73, 3), (None, 1),
              (78, 1.5), (81, .5), (83, 2), (81, 1), (78, 1), (76, 2), (74, 2), (71, 2), (69, 3), (None, 1)]
    line(lp, melody, flute, 0.13, 16)
    lp.echo(1.5, 0.3)
    return lp.out()


def mapa_noite():
    lp = Loop(60, 12)
    prog = [[57, 60, 64], [53, 57, 64], [50, 57, 60], [52, 59, 62], [57, 60, 64], [53, 60, 64]] * 2
    chords(lp, prog, 0.13, 520)
    for b, ch in enumerate(prog):
        lp.put(bass(hz(ch[0] - 12), 3.5 * lp.beat), b * 4, 0.2)
        for beat, i in ((0.5, 2), (2.0, 1)) if b % 2 else ((1.0, 0), (3.0, 2)):
            lp.put(pluck(hz(ch[i] + 24), 2.6, 1.0), b * 4 + beat, 0.05, 0.6 if i else -0.6)
    line(lp, [(76, 3), (74, 1), (72, 2), (71, 2), (69, 4), (None, 4), (72, 2), (76, 2), (79, 3), (76, 1), (74, 4)], flute, 0.09, 8)
    lp.echo(1.0, 0.42, 4)
    return lp.out()


def casa():
    lp = Loop(76, 12)
    prog = [[65, 69, 72], [62, 65, 69], [58, 65, 70], [60, 64, 67]] * 2 + [[58, 62, 65], [57, 60, 65], [55, 58, 62], [60, 64, 70]]
    chords(lp, prog, 0.07, 650, -12)
    tune = [(77, 1), (81, 1), (84, 1), (81, 1), (82, 1), (81, 1), (77, 2), (74, 1), (77, 1), (82, 1), (81, 1), (79, 3), (None, 1)]
    line(lp, tune, lambda f, d: pluck(f, 1.8, 1.2), 0.13, 0, -0.15)
    line(lp, tune[:8] + [(74, 1), (72, 1), (70, 1), (72, 1), (77, 3), (None, 1)], lambda f, d: pluck(f, 1.8, 1.2), 0.13, 16, 0.15)
    line(lp, [(74, 2), (77, 2), (72, 2), (77, 2), (70, 2), (74, 2), (76, 3), (None, 1)], lambda f, d: pluck(f, 2.2, 1.0), 0.12, 32)
    for b, ch in enumerate(prog):
        line(lp, [(ch[0] - 12, 2), (ch[2] - 12, 2)], bass, 0.17, b * 4)
    lp.echo(0.75, 0.22)
    return lp.out()


def ritual():
    lp = Loop(56, 8)
    for b in range(8):
        for m, p in ((33, 0), (45, -0.4), (52, 0.4)):
            lp.put(pad(hz(m), 4 * lp.beat, 420), b * 4, 0.16, p)
        for beat, g in ((0, 0.3), (0.5, 0.18), (2, 0.24)):  # o coração
            lp.put(drum(52, 0.7, 0.04, b), b * 4 + beat, g)
        if b % 2:
            lp.put(pad(hz((58, 57, 55, 53)[b // 2]), 4 * lp.beat, 700), b * 4, 0.07)
    line(lp, [(69, 2), (70, 1), (69, 1), (67, 2), (65, 2), (64, 5), (None, 3)], flute, 0.10, 8, -0.3)
    line(lp, [(69, 1), (70, 1), (74, 2), (72, 1), (70, 1), (69, 6)], flute, 0.08, 20, 0.3)
    lp.echo(1.0, 0.45, 4)
    return lp.out()


def fenda():
    lp = Loop(50, 8)
    rng = np.random.default_rng(9)
    for b, ch in enumerate([[38, 44, 51], [38, 45, 51], [37, 44, 50], [38, 44, 53]] * 2):
        for i, m in enumerate(ch):
            lp.put(pad(hz(m) * (1 + 0.004 * (i - 1)), 4 * lp.beat, 480), b * 4, 0.15, (i - 1) * 0.6)
        x = pluck(hz((86, 80, 85, 79)[b % 4]), 3.0, 3.0)[::-1]  # vidro ao contrário
        lp.put(x, b * 4 + 1 + (b % 3) * 0.5, 0.05, (-1) ** b * 0.7)
    n = lp.n
    breath = loop_noise(n, 200, 1400, rng, -0.8) * loop_lfo(n, (4, 7), rng) ** 2 * 0.09
    lp.l += breath
    lp.r += np.roll(breath, SR // 3)
    lp.echo(1.5, 0.4, 4)
    return lp.out()


def soberano():
    lp = Loop(104, 16)
    roots = [38, 38, 34, 36] * 2 + [43, 43, 41, 45] + [38, 34, 36, 37]
    for b, r in enumerate(roots):
        for k in range(8):
            up = (0, 0, 7, 0, 12, 0, 7, 10)[k]
            lp.put(bass(hz(r + up), 0.4 * lp.beat), b * 4 + k / 2, 0.2 if k % 2 else 0.27)
        third = 4 if r in (34, 36, 41) else 3
        for i, m in enumerate((r + 24, r + 24 + third, r + 31)):
            lp.put(pad(hz(m), 4 * lp.beat, 1100), b * 4, 0.075, (i - 1) * 0.6)
        for beat, f, g in ((0, 58, 0.42), (1.5, 74, 0.2), (2, 58, 0.34), (3, 74, 0.2), (3.5, 74, 0.16)):
            lp.put(drum(f, 0.5, 0.2, b * 8 + int(beat * 2)), b * 4 + beat, g, 0.0 if f == 58 else 0.35)
    line(lp, [(74, 1), (77, .5), (76, .5), (74, 2), (70, 1.5), (72, .5), (74, 2), (81, 1), (79, .5), (77, .5), (76, 2), (72, 3), (None, 1)], flute, 0.12, 16)
    line(lp, [(82, 2), (79, 1), (82, 1), (81, 3), (77, 1), (77, 2), (76, 1), (74, 1), (73, 3), (None, 1)], flute, 0.12, 32)
    lp.echo(0.75, 0.25)
    return lp.out()


def titulo():
    lp = Loop(66, 12)
    prog = [[50, 57, 62], [48, 55, 64], [46, 53, 62], [45, 52, 61], [50, 57, 65], [55, 58, 62], [46, 53, 62], [45, 57, 61], [43, 50, 58], [45, 52, 60], [46, 53, 57], [50, 57, 62]]
    chords(lp, prog, 0.13, 700)
    theme = [(74, 2), (69, 1), (72, 1), (71, 3), (67, 1), (70, 2), (74, 2), (73, 4), (77, 2), (74, 1), (76, 1), (74, 2), (70, 2), (69, 2), (74, 2), (73, 4)]
    line(lp, theme, flute, 0.14)
    line(lp, [(70, 2), (74, 2), (76, 3), (72, 1), (74, 2), (69, 2), (74, 3), (None, 1)], flute, 0.12, 32)
    for b, ch in enumerate(prog):
        lp.put(bass(hz(ch[0] - 12), 3.6 * lp.beat), b * 4, 0.24)
        for k, i in enumerate((0, 1, 2, 1)):
            lp.put(pluck(hz(ch[i] + 24), 2.2, 1.4), b * 4 + k + 0.5, 0.045, 0.6 if k % 2 else -0.6)
    lp.echo(1.0, 0.38, 4)
    return lp.out()


# --- Ambientes (20 s) -------------------------------------------------------------------------------------------------------

def ambient(name):
    n, rng = 20 * SR, np.random.default_rng(len(name) * 101)

    def side(shift):
        if name == "cidade":
            x = loop_noise(n, 40, 420, rng, -1.0) * loop_lfo(n, (2, 5, 9), rng, 0.45)
            x += 0.22 * loop_noise(n, 500, 2200, rng, -0.7) * loop_lfo(n, (3, 4), rng) ** 3  # um carro longe, às vezes
            return x
        if name == "chuva":
            x = 0.5 * loop_noise(n, 700, 9000, rng, -0.35) * loop_lfo(n, (2, 3), rng, 0.75)
            for _ in range(420):  # gotas perto
                f, at = rng.uniform(1400, 4200), rng.integers(n)
                m = int(0.02 * SR)
                t = np.arange(m) / SR
                x[(at + np.arange(m)) % n] += np.sin(TAU * (f * t + 9000 * t * t)) * np.exp(-t / 0.004) * rng.uniform(0.05, 0.3)
            return x
        if name == "vento":
            lfo = loop_lfo(n, (2, 3, 7), rng, 0.15)
            return loop_noise(n, 120, 600, rng, -0.6) * lfo + 0.5 * loop_noise(n, 600, 1500, rng, -0.5) * lfo ** 3
        x = 0.25 * loop_noise(n, 60, 400, rng, -1.0)  # noite: a rua longe e os grilos
        for f, rate, g in ((4300, 2, 0.10), (4720, 3, 0.07), (3900, 1.5, 0.05)):
            t = np.arange(n) / SR
            chirp = np.clip(np.sin(TAU * round(rate * 20) / 20 * t + shift), 0, 1) ** 2 * (0.5 + 0.5 * np.sin(TAU * 32 * t))
            x += g * np.sin(TAU * f * t) * chirp
        return x

    return np.stack([side(0.0), side(1.3)], axis=1)


# --- Efeitos: três variações cada --------------------------------------------------------------------------------------------

def effect(name, v):
    k = (1.0, 1.06, 0.95)[v]
    root = (74, 76, 72)[v]

    def seq(notes, gap, voice=lambda f: pluck(f, 0.7, 1.4)):
        out = np.zeros(int((gap * len(notes) + 1.2) * SR))
        for i, m in enumerate(notes):
            x = voice(hz(m))
            s = int(i * gap * SR)
            out[s:s + len(x)] += x[: len(out) - s]
        return out

    if name == "toque":
        n = int(0.06 * SR)
        t = np.arange(n) / SR
        return np.sin(TAU * 620 * k * t) * np.exp(-t / 0.010) + 0.3 * np.sin(TAU * 1500 * k * t) * np.exp(-t / 0.004)
    if name == "coleta":
        return seq([root + 12, root + 19], 0.06, lambda f: pluck(f, 0.35, 1.0))
    if name == "captura":
        return seq([root, root + 4, root + 7, root + 12], 0.09)
    if name == "falha":
        n = int(0.7 * SR)
        t = np.arange(n) / SR
        f = 330 * k * 2 ** (-t * 1.1)
        return np.sin(TAU * np.cumsum(f) / SR) * env(n, 0.02, 0.2) + 0.12 * filt(np.random.default_rng(v).standard_normal(n), "bandpass", [600, 2500]) * np.exp(-t / 0.15)
    if name == "fusao":
        n = int(1.1 * SR)
        t = np.arange(n) / SR
        x = sum(np.sin(TAU * hz(root - 12 + m) * t * (1 + d * (1 - np.minimum(t / 0.8, 1)))) for m, d in ((0, .03), (7, -.03), (12, .02))) / 3
        x *= np.minimum(t / 0.5, 1) * np.clip((1.1 - t) / 0.3, 0, 1)
        out = np.concatenate([x, np.zeros(int(0.9 * SR))])
        bell = pluck(hz(root + 12), 1.1, 1.6)
        s = int(0.8 * SR)
        out[s:s + len(bell)] += bell
        return out
    if name == "ritual":
        return seq([root - 24, root - 17, root - 12], 0.16, lambda f: pluck(f, 1.0, 0.8)) + 0.0
    if name == "fenda":
        n = int(1.3 * SR)
        t = np.arange(n) / SR
        rng = np.random.default_rng(40 + v)
        x = filt(rng.standard_normal(n), "bandpass", [180, 1200]) * (t / 1.0) ** 2 * (t < 1.0)
        return x * 1.4 + np.sin(TAU * 55 * k * t) * env(n, 0.4, 0.35) * 0.8 + np.sin(TAU * 78 * k * t) * env(n, 0.6, 0.3) * 0.5
    if name == "trovao":
        n = int(2.6 * SR)
        t = np.arange(n) / SR
        rng = np.random.default_rng(70 + v)
        x = filt(rng.standard_normal(n), "lowpass", 160) * 6 * sum(np.exp(-np.maximum(t - a, 0) / 0.45) * (t >= a) * g for a, g in ((0, 1), (0.35 + 0.1 * v, 0.7), (0.9 + 0.15 * v, 0.45)))
        return (x + 0.4 * filt(rng.standard_normal(n), "bandpass", [200, 900]) * np.exp(-t / 0.12)) * np.minimum(t / 0.03, 1) * np.clip((2.6 - t) / 0.6, 0, 1)
    return seq([root + 7, root + 12], 0.13, lambda f: pluck(f, 0.9, 0.8))  # aviso


# --- Saída ------------------------------------------------------------------------------------------------------------------

FX = ("toque", "coleta", "captura", "falha", "fusao", "ritual", "fenda", "aviso", "trovao")
AMB = ("cidade", "chuva", "vento", "noite")
MUS = {f.__name__: f for f in (mapa_dia, mapa_noite, casa, ritual, fenda, soberano, titulo)}
PEAK = {"fx": 0.5, "amb": 0.35, "mus": 0.6}


def write(kind, name, x):
    path = OUT / kind / f"{name}.ogg"
    path.parent.mkdir(parents=True, exist_ok=True)
    x = x - x.mean(axis=0)
    x = x / (np.abs(x).max() + 1e-9) * PEAK[kind] * (0.45 if name.startswith("toque") else 1)
    if kind == "fx":
        tail = min(len(x), int(0.02 * SR))
        x[-tail:] *= np.linspace(1, 0, tail)
    with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
        wavfile.write(tmp.name, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", "2" if kind != "fx" else "3", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)], check=True)
    extra = ""
    if kind != "fx":  # a emenda: o salto entre a última e a primeira amostra contra o salto comum
        jump, usual = np.abs(x[0] - x[-1]).max(), np.quantile(np.abs(np.diff(x, axis=0)), 0.999)
        extra = f" · emenda {jump:.4f} (comum até {usual:.4f})"
        assert jump <= usual * 3 + 1e-3, f"{name}: emenda audível"
    print(f"{kind}/{name}: {len(x) / SR:.1f} s · {path.stat().st_size // 1024} KB{extra}")


if __name__ == "__main__":
    only = set(sys.argv[1:])
    for f in FX:
        for v in range(3):
            if not only or f"fx/{f}" in only:
                write("fx", f"{f}_{v + 1}", effect(f, v))
    for a in AMB:
        if not only or f"amb/{a}" in only:
            write("amb", a, ambient(a))
    for m, make in MUS.items():
        if not only or f"mus/{m}" in only:
            write("mus", m, make())

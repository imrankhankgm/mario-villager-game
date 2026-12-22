"""Generate procedural SFX WAVs (16-bit PCM mono, 22050 Hz) into ../sfx/.

Stdlib only (wave/math/random/struct + os for paths). Reproducible:
all randomness uses a fixed seed. Run: python3 tools/make_sfx.py
"""
import math
import os
import random
import struct
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "sfx")


def write_wav(name, samples, peak=0.8):
    """Normalize to `peak`, clamp, and write 16-bit PCM mono WAV."""
    m = max((abs(s) for s in samples), default=0.0)
    if m > 0:
        gain = peak / m
        samples = [max(-1.0, min(1.0, s * gain)) for s in samples]
    frames = struct.pack("<%dh" % len(samples),
                         *[int(s * 32767) for s in samples])
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(frames)
    print("%s: %.2fs, %d bytes" % (path, len(samples) / SR,
                                   os.path.getsize(path)))


def tone(freq, t):
    """Sine plus a faint octave harmonic."""
    return math.sin(2 * math.pi * freq * t) + 0.15 * math.sin(4 * math.pi * freq * t)


def make_gem():
    # Pickup "ding": B5 (987 Hz) then E6 (1318 Hz), exponential decay.
    dur = 0.35
    samples = []
    for i in range(int(dur * SR)):
        t = i / SR
        s = math.exp(-t / 0.12) * tone(987.0, t)
        t2 = t - 0.10
        if t2 >= 0:
            s += math.exp(-t2 / 0.15) * tone(1318.0, t2)
        samples.append(s)
    write_wav("gem.wav", samples, peak=0.8)


def make_jump():
    # Rising chirp sweeping 350 -> 850 Hz, quick attack, smooth decay.
    dur = 0.18
    samples, phase = [], 0.0
    for i in range(int(dur * SR)):
        t = i / SR
        frac = t / dur
        phase += 2 * math.pi * (350.0 + 500.0 * frac) / SR
        attack = min(1.0, t / 0.01)
        decay = 0.25 + 0.75 * (1.0 - frac)
        fade = min(1.0, max(0.0, (dur - t) / 0.02))  # avoid end click
        samples.append(math.sin(phase) * attack * decay * fade)
    write_wav("jump.wav", samples, peak=0.8)


def make_footstep():
    # Soft tap: seeded noise through a one-pole lowpass, fast decay, quiet.
    dur = 0.07
    rng = random.Random(1234)
    samples, lp = [], 0.0
    for i in range(int(dur * SR)):
        t = i / SR
        lp += 0.18 * (rng.uniform(-1.0, 1.0) - lp)  # one-pole lowpass
        samples.append(lp * math.exp(-t / 0.02))
    write_wav("footstep.wav", samples, peak=0.3)


def make_win():
    # Victory arpeggio C5-E5-G5-C6, notes every 0.15 s, each decaying.
    dur = 0.9
    notes = [(0.0, 523.25), (0.15, 659.25), (0.30, 783.99), (0.45, 1046.5)]
    samples = []
    for i in range(int(dur * SR)):
        t = i / SR
        s = 0.0
        for onset, freq in notes:
            if t >= onset:
                s += math.exp(-(t - onset) / 0.14) * tone(freq, t - onset)
        samples.append(s)
    write_wav("win.wav", samples, peak=0.8)


if __name__ == "__main__":
    make_gem()
    make_jump()
    make_footstep()
    make_win()

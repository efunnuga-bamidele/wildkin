"""Generate the small original UI, field and battle sound set with stdlib only."""
from __future__ import annotations
import math
import random
import wave
from pathlib import Path

RATE = 24000
OUT = Path(__file__).resolve().parents[1] / 'assets' / 'audio'
OUT.mkdir(parents=True, exist_ok=True)
rng = random.Random(68)


def tone(t: float, hz: float, kind: str = 'sine') -> float:
    x = (t * hz) % 1.0
    if kind == 'triangle':
        return 1.0 - 4.0 * abs(x - 0.5)
    return math.sin(2.0 * math.pi * x)


def write(name: str, seconds: float, fn) -> None:
    samples = []
    for i in range(round(seconds * RATE)):
        t = i / RATE
        v = max(-0.92, min(0.92, fn(t, seconds)))
        samples.append(int(v * 32767).to_bytes(2, 'little', signed=True))
    with wave.open(str(OUT / (name + '.wav')), 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b''.join(samples))


def env(t: float, duration: float, attack: float = 0.005) -> float:
    return min(1.0, t / attack) * max(0.0, 1.0 - t / duration) ** 2


write('menu', .11, lambda t, d: env(t, d, .003) * (.20 * tone(t, 700) + .09 * tone(t, 1050)))
write('interact', .28, lambda t, d: env(t, d, .008) * (.20 * tone(t, 610 + 400 * t) + .13 * tone(t, 915 + 600 * t)))
write('cast', .42, lambda t, d: env(t, d, .02) * (.22 * tone(t, 350 + 900 * t) + .09 * (rng.random() * 2 - 1)))
write('hit', .25, lambda t, d: env(t, d, .001) * (.40 * tone(t, 110 - 120 * t, 'triangle') + .18 * (rng.random() * 2 - 1)))
write('heal', .58, lambda t, d: env(t, d, .02) * sum(.10 * tone(t, hz) * (1 if t >= start else 0) for start, hz in [(0, 523), (.14, 659), (.28, 784)]))
write('success', .72, lambda t, d: env(t, d, .012) * sum(.11 * tone(t, hz) * (1 if t >= start else 0) for start, hz in [(0, 523), (.16, 659), (.32, 784), (.46, 1046)]))


def music(name: str, progression: list[tuple[int, int, int]], beat: float,
          brightness: float = 1.0) -> None:
    """Write a short original theme of soft mallet notes and low strings."""
    duration = 16.0
    notes = []
    for bar in range(4):
        chord = progression[bar]
        for step in range(round(4 / beat)):
            at = bar * 4 + step * beat
            if at >= duration:
                continue
            root = chord[(step + bar) % 3]
            hz = 440 * 2 ** ((root - 69) / 12)
            notes.append((at, hz))
    def sample(t: float, _: float) -> float:
        bar = min(3, int(t / 4))
        root_hz = 440 * 2 ** ((progression[bar][0] - 81) / 12)
        pad = .055 * (tone(t, root_hz) + .35 * tone(t, root_hz * 2))
        pluck = 0.0
        latest = min(len(notes) - 1, int(t / beat))
        for index in range(max(0, latest - 5), latest + 1):
            at, hz = notes[index]
            dt = t - at
            if 0 <= dt < 1.2:
                pluck += .075 * brightness * (1 - math.exp(-dt * 90)) * math.exp(-dt * 3.2) * (tone(dt, hz) + .2 * tone(dt, hz * 2))
        # Crossfade the bar at the loop seam instead of hard-cutting it.
        seam = min(1.0, t / .16, (duration - t) / .16)
        return (pad + pluck) * seam
    write(name, duration, sample)


music('music_title', [(60, 64, 67), (62, 65, 69), (57, 60, 64), (55, 59, 62)], .5, 1.2)
music('music_town', [(60, 64, 67), (57, 60, 64), (53, 57, 60), (55, 59, 62)], .5)
music('music_route', [(62, 66, 69), (59, 62, 66), (55, 59, 62), (57, 61, 64)], .4, 1.15)
music('music_mystery', [(57, 60, 64), (53, 57, 60), (50, 53, 57), (52, 56, 59)], 1.0, .7)
music('music_battle', [(48, 51, 55), (46, 50, 53), (44, 48, 51), (43, 47, 50)], .25, 1.4)
music('music_keeper', [(50, 53, 57), (48, 52, 55), (46, 50, 53), (45, 49, 52)], .25, 1.65)
music('music_victory', [(60, 64, 67), (65, 69, 72), (67, 71, 74), (72, 76, 79)], .5, 1.5)
print('Generated', len(list(OUT.glob('*.wav'))), 'audio files in', OUT)

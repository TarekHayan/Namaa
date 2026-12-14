"""Synthesizes the three Projects completion sounds (011 T032).

Usage: python tool/gen_completion_sounds.py [output_dir]
Default output: assets/sounds/. Python standard library only; the output is
deterministic.

Marimba recipe (specs/011-projects/contracts/projects-ui.md, Sounds): a
triangle wave at the note (0.7) and a sine two octaves up (0.22), a 4 ms
attack, an exponential fall that reaches silence about 0.3 s after the note
starts, and a short fade-out at the end of the file so nothing clicks.
Times are milliseconds from the tick.
"""
import math
import os
import struct
import sys
import wave

RATE = 44100
ATTACK = 0.004
RING = 0.3          # seconds until a note has fallen to silence
FLOOR = 0.001       # gain at the end of the ring
END_FADE = 0.03     # seconds of fade at the end of the file
NOTE_GAIN = 0.30    # per note, before summing
TARGET_PEAK = 0.60  # the loudest sample after the final level

SEMITONE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def freq(name):
    octave = int(name[-1])
    midi = 12 * (octave + 1) + SEMITONE[name[0]]
    return 440.0 * 2 ** ((midi - 69) / 12)


def triangle(phase):
    x = (phase / (2 * math.pi)) % 1.0
    return 4 * abs(x - 0.5) - 1


def render(notes, length_ms):
    n = int(RATE * length_ms / 1000)
    buf = [0.0] * n
    for name, start_ms, gain in notes:
        f = freq(name)
        first = int(RATE * start_ms / 1000)
        for i in range(first, n):
            t = (i - first) / RATE
            if t >= RING:
                break
            env = NOTE_GAIN * gain * (FLOOR ** (t / RING))
            if t < ATTACK:
                env *= t / ATTACK
            # Soften the last 40 ms of the ring so the tail never steps.
            tail = RING - t
            if tail < 0.04:
                env *= tail / 0.04
            w = 2 * math.pi * f * t
            buf[i] += env * (0.7 * triangle(w) + 0.22 * math.sin(4 * w))
    fade = int(RATE * END_FADE)
    for k in range(fade):
        buf[n - 1 - k] *= k / fade
    buf[n - 1] = 0.0
    peak = max(abs(v) for v in buf)
    scale = TARGET_PEAK / peak
    return [v * scale for v in buf]


def write(path, samples):
    out = bytearray()
    for v in samples:
        out += struct.pack('<h', int(round(32767 * v)))
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(bytes(out))


def seq(*pairs):
    return [(name, ms, 1.0) for name, ms in pairs]


SOUNDS = {
    'completion_task.wav': (
        seq(('C5', 0), ('E5', 70), ('G5', 140)), 330),
    'completion_branch.wav': (
        seq(('E5', 0), ('G5', 80), ('B5', 160), ('D6', 240), ('G6', 340)),
        640),
    'completion_project.wav': (
        seq(('C5', 0), ('E5', 80), ('G5', 160), ('C6', 240), ('E6', 320),
            ('G6', 400))
        + [(n, 560, 0.6) for n in ('C5', 'G5', 'C6', 'E6')]
        + seq(('G6', 700), ('E6', 800), ('G6', 880), ('C7', 980),
              ('G6', 1080), ('E6', 1160), ('C7', 1240)),
        1480),
}

HABIT_ATTACK = 0.007
HABIT_FLOOR = 0.0008
HABIT_END_FADE = 0.03
HABIT_MASTER = 0.9


def render_habit(notes, length_ms, target_peak):
    n = int(RATE * length_ms / 1000)
    buf = [0.0] * n
    for name, start_ms, ring_s, gain in notes:
        f = freq(name)
        first = int(RATE * start_ms / 1000)
        for i in range(first, n):
            t = (i - first) / RATE
            if t >= ring_s:
                break
            env = gain * (HABIT_FLOOR ** (t / ring_s))
            if t < HABIT_ATTACK:
                env *= t / HABIT_ATTACK
            tail = ring_s - t
            if tail < 0.035:
                env *= tail / 0.035
            w = 2 * math.pi * f * t
            buf[i] += env * (0.80 * math.sin(w) + 0.16 * math.sin(2 * w))
    fade = int(RATE * HABIT_END_FADE)
    for k in range(fade):
        buf[n - 1 - k] *= k / fade
    buf[n - 1] = 0.0
    peak = max(abs(v) for v in buf)
    scale = (target_peak * HABIT_MASTER) / peak if peak > 0 else 1.0
    return [max(-0.98, min(0.98, v * scale)) for v in buf]


HABIT_TICK_NOTES = ['C5', 'D5', 'E5', 'G5', 'A5', 'C6']

HABIT_SOUNDS = {
    **{
        f'habit_tick_{name.lower()}.wav': (
            [(name, 0, 0.11, 0.9)],
            130,
            0.22,
        )
        for name in HABIT_TICK_NOTES
    },
    'habit_done.wav': (
        [('G4', 0, 0.26, 0.9), ('D5', 85, 0.26, 0.9), ('G5', 170, 0.34, 0.9)],
        420,
        0.30,
    ),
    'habit_milestone.wav': (
        [
            ('G4', 0, 0.28, 0.9),
            ('D5', 85, 0.28, 0.9),
            ('G5', 170, 0.30, 0.9),
            ('B5', 280, 0.34, 0.9),
            ('D6', 400, 0.50, 0.9),
            ('G3', 400, 0.70, 0.9),
        ],
        900,
        0.34,
    ),
    'habit_all_done.wav': (
        [
            ('G4', 0, 0.28, 0.9),
            ('D5', 90, 0.28, 0.9),
            ('G5', 180, 0.30, 0.9),
            ('B5', 300, 0.32, 0.9),
            ('D6', 420, 0.40, 0.9),
            ('G6', 540, 0.60, 0.9),
            ('G3', 540, 0.90, 0.9),
            ('D5', 700, 0.80, 0.9),
            ('G5', 700, 0.80, 0.9),
            ('B5', 700, 0.80, 0.9),
        ],
        1190,
        0.38,
    ),
}

if __name__ == '__main__':
    target = sys.argv[1] if len(sys.argv) > 1 else os.path.join('assets', 'sounds')
    os.makedirs(target, exist_ok=True)
    for name, (notes, length) in SOUNDS.items():
        samples = render(notes, length)
        write(os.path.join(target, name), samples)
        print(name, length, 'ms, peak', round(max(abs(s) for s in samples) * 32767))
    for name, (notes, length, peak) in HABIT_SOUNDS.items():
        samples = render_habit(notes, length, peak)
        write(os.path.join(target, name), samples)
        print(name, length, 'ms, peak', round(max(abs(s) for s in samples) * 32767))

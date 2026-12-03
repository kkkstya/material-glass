"""Synthesize the short UI sounds the widgets play, so no third-party audio ships.

Output: plasma/shared/m3/sounds/<name>.wav (48 kHz, mono, 16-bit). The widgets
play them with pw-play (or paplay), which keeps QtMultimedia out of plasmashell.

task-done: two soft bell plucks a fifth apart (E6, then B6), rising like a
checkmark. Each pluck is a sine with two quiet overtones, a 4 ms attack and an
exponential decay; the peak stays low so it never startles.
"""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

RATE = 48000


def _pluck(freq: float, start: float, decay: float, gain: float, length: float) -> list[float]:
    out = [0.0] * int(length * RATE)
    first = int(start * RATE)
    for i in range(first, len(out)):
        t = (i - first) / RATE
        envelope = min(1.0, t / 0.004) * math.exp(-t / decay)
        tone = (math.sin(2 * math.pi * freq * t)
                + 0.25 * math.sin(2 * math.pi * 2 * freq * t)
                + 0.08 * math.sin(2 * math.pi * 3 * freq * t))
        out[i] = gain * envelope * tone / 1.33
    return out


def _task_done() -> list[float]:
    length = 0.55
    a = _pluck(1318.51, 0.0, 0.07, 0.30, length)   # E6
    b = _pluck(1975.53, 0.075, 0.11, 0.32, length)  # B6
    mixed = [x + y for x, y in zip(a, b)]
    fade = int(0.03 * RATE)  # end on silence
    for i in range(fade):
        mixed[-1 - i] *= i / fade
    return mixed


SOUNDS = {"task-done": _task_done}


def write_sounds(out_dir: Path) -> list[Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    written = []
    for name, make in SOUNDS.items():
        samples = make()
        path = out_dir / f"{name}.wav"
        with wave.open(str(path), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples))
        written.append(path)
    return written

"""Generates ALON's original placeholder sound effects and ambience.

Run from the repository root:
    python3 tools/art/generate_audio.py

All sounds are synthesized here (no samples), 16-bit mono WAV.
"""
from __future__ import annotations

import os
import wave

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
RATE = 22050
rng = np.random.default_rng(20261120)


def t(seconds: float) -> np.ndarray:
    return np.arange(int(RATE * seconds)) / RATE


def env(n: int, attack: float, release: float) -> np.ndarray:
    e = np.ones(n)
    a = max(1, int(RATE * attack))
    e[:a] = np.linspace(0, 1, a)
    e *= np.exp(-np.linspace(0, 1, n) * release)
    return e


def square(freq: np.ndarray | float, tt: np.ndarray) -> np.ndarray:
    phase = np.cumsum(np.broadcast_to(freq, tt.shape) / RATE)
    return np.sign(np.sin(2 * np.pi * phase)) * 0.5


def tri(freq: float, tt: np.ndarray) -> np.ndarray:
    return 2 * np.abs(2 * ((tt * freq) % 1) - 1) - 1


def lowpass(x: np.ndarray, alpha: float) -> np.ndarray:
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def save(rel: str, x: np.ndarray, gain: float = 0.8) -> None:
    x = np.clip(x / (np.max(np.abs(x)) + 1e-9) * gain, -1, 1)
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print("wrote", rel)


def main() -> None:
    tt = t(0.05)
    save("assets/audio/sfx/ui_move.wav", square(880, tt) * env(len(tt), 0.002, 4), 0.35)
    tt = t(0.16)
    f = np.where(tt < 0.06, 660, 990)
    save("assets/audio/sfx/ui_confirm.wav", square(f, tt) * env(len(tt), 0.002, 3), 0.4)
    f = np.where(tt < 0.06, 660, 440)
    save("assets/audio/sfx/ui_back.wav", square(f, tt) * env(len(tt), 0.002, 3), 0.35)
    tt = t(0.03)
    save("assets/audio/sfx/dialogue_blip.wav", tri(620, tt) * env(len(tt), 0.002, 3), 0.25)
    tt = t(0.26)
    noise = rng.normal(0, 1, len(tt))
    splash = lowpass(noise, 0.18) * env(len(tt), 0.012, 6)
    bubble = np.sin(2 * np.pi * np.cumsum(np.linspace(700, 300, len(tt)) / RATE)) * env(len(tt), 0.01, 9) * 0.3
    save("assets/audio/sfx/paddle.wav", splash + bubble, 0.45)
    tt = t(0.2)
    thump = np.sin(2 * np.pi * np.cumsum(np.linspace(140, 60, len(tt)) / RATE)) * env(len(tt), 0.002, 7)
    click = lowpass(rng.normal(0, 1, len(tt)), 0.4) * env(len(tt), 0.001, 30) * 0.5
    save("assets/audio/sfx/board.wav", thump + click, 0.6)
    notes = [523.25, 659.25, 783.99]
    out = np.zeros(int(RATE * 0.5))
    for i, fr in enumerate(notes):
        start = int(RATE * 0.08 * i)
        seg = t(0.3)
        tone = tri(fr, seg) * env(len(seg), 0.004, 5)
        out[start:start + len(seg)] += tone[: len(out) - start]
    save("assets/audio/sfx/save.wav", out, 0.35)

    # --- fishing ---
    tt = t(0.32)
    whoosh = lowpass(rng.normal(0, 1, len(tt)), 0.25) * np.sin(np.pi * np.linspace(0, 1, len(tt))) ** 2
    save("assets/audio/sfx/cast.wav", whoosh, 0.4)
    tt = t(0.22)
    plop = np.sin(2 * np.pi * np.cumsum(np.linspace(900, 250, len(tt)) / RATE)) * env(len(tt), 0.003, 8)
    save("assets/audio/sfx/bobber_land.wav", plop + lowpass(rng.normal(0, 1, len(tt)), 0.2) * env(len(tt), 0.005, 12) * 0.6, 0.45)
    tt = t(0.18)
    f = np.where(tt < 0.07, 1046.5, 1568.0)
    save("assets/audio/sfx/bite.wav", square(f, tt) * env(len(tt), 0.002, 2.5), 0.45)
    tt = t(0.06)
    save("assets/audio/sfx/reel_tick.wav", lowpass(rng.normal(0, 1, len(tt)), 0.6) * env(len(tt), 0.001, 25), 0.3)
    out = np.zeros(int(RATE * 0.7))
    for i, fr in enumerate([523.25, 659.25, 783.99, 1046.5]):
        start = int(RATE * 0.09 * i)
        seg = t(0.35)
        tone = (tri(fr, seg) + 0.4 * square(fr * 2, seg)) * env(len(seg), 0.004, 4)
        out[start:start + len(seg)] += tone[: len(out) - start]
    save("assets/audio/sfx/catch.wav", out, 0.45)
    tt = t(0.4)
    snap = lowpass(rng.normal(0, 1, len(tt)), 0.7) * env(len(tt), 0.001, 30)
    sad = square(np.linspace(392, 196, len(tt)), tt) * env(len(tt), 0.01, 3) * 0.5
    save("assets/audio/sfx/escape.wav", snap + sad, 0.4)

    seconds, fade = 8.0, 0.75
    tt = t(seconds + fade)
    brown = np.cumsum(rng.normal(0, 1, len(tt)))
    brown -= lowpass(brown, 0.002)
    surf = lowpass(rng.normal(0, 1, len(tt)), 0.08)
    swell = 0.55 + 0.45 * np.sin(2 * np.pi * tt / 4.0) ** 2
    x = (brown / (np.max(np.abs(brown)) + 1e-9) * 0.6 + surf * 0.8) * swell
    n_main, n_fade = int(RATE * seconds), int(RATE * fade)
    head = x[:n_fade].copy()
    tail = x[n_main:n_main + n_fade]
    ramp = np.linspace(0, 1, n_fade)
    x = x[:n_main]
    x[:n_fade] = head * ramp + tail * (1 - ramp)  # seamless loop point
    save("assets/audio/ambience/waves.wav", x, 0.5)


if __name__ == "__main__":
    main()

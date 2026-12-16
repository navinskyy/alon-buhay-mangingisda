"""Composes ALON's original soundtrack (Phase 5): one looping track per island,
calm night versions, a title theme and an ending theme.

Run from the repository root:
    python3 tools/art/generate_music.py

Every track is generated here from a seeded chord progression and melody and
synthesized instruments (plucked guitar, bandurria, marimba, bamboo flute,
accordion, pads, shaker, wood blocks, gongs), then given room reverb and
looped seamlessly. Written as OGG Vorbis (needs ffmpeg with libvorbis).
"""
from __future__ import annotations

import os
import subprocess
import tempfile
import wave

import numpy as np
from scipy.signal import fftconvolve

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
RATE = 32000
NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def freq(midi: float) -> float:
    return 440.0 * 2 ** ((midi - 69) / 12)


def env(n: int, attack: float, decay: float) -> np.ndarray:
    t = np.arange(n) / RATE
    a = np.minimum(1.0, t / max(attack, 1e-4))
    return a * np.exp(-t / max(decay, 1e-4))


# --- Instruments (each returns a mono note buffer) ---------------------------------

def pluck(midi: float, dur: float, bright: float = 1.0, decay: float = 0.9) -> np.ndarray:
    """Guitar-like pluck: harmonics whose upper partials die away faster."""
    n = int(RATE * (dur + decay * 1.5))
    t = np.arange(n) / RATE
    f = freq(midi)
    out = np.zeros(n)
    for k in range(1, 9):
        if f * k > RATE / 2.2:
            break
        out += (bright ** (k - 1)) / k * np.sin(2 * np.pi * f * k * t + k) * np.exp(-t * (1.2 + k * 0.9) / decay)
    return out * np.minimum(1, t / 0.003)


def bandurria(midi: float, dur: float) -> np.ndarray:
    """Bright mandolin-like tremolo of quick plucks."""
    n = int(RATE * (dur + 0.4))
    out = np.zeros(n)
    step = int(RATE * 0.075)
    count = max(1, int(dur / 0.075)) if dur > 0.3 else 1
    for i in range(count):
        p = pluck(midi, 0.1, 0.8, 0.35) * (0.8 if i % 2 else 1.0) * (1 - 0.3 * i / max(count, 1))
        s = i * step
        out[s:s + len(p)] += p[:max(0, n - s)]
    return out


def marimba(midi: float, dur: float) -> np.ndarray:
    n = int(RATE * (dur + 0.8))
    t = np.arange(n) / RATE
    f = freq(midi)
    tone = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t * 18)
    return tone * env(n, 0.002, 0.45)


def flute(midi: float, dur: float) -> np.ndarray:
    """Bamboo flute: a soft sine with vibrato that grows in, and breath noise."""
    n = int(RATE * (dur + 0.15))
    t = np.arange(n) / RATE
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t / 0.4)
    phase = 2 * np.pi * np.cumsum(freq(midi) * vib) / RATE
    tone = np.sin(phase) + 0.18 * np.sin(2 * phase) + 0.06 * np.sin(3 * phase)
    breath = np.random.default_rng(int(midi * 7)).normal(0, 1, n)
    breath = np.convolve(breath, np.ones(6) / 6, mode="same") * 0.05
    shape = np.minimum(1, t / 0.06) * np.minimum(1, np.maximum(0, (dur + 0.15 - t)) / 0.12)
    return (tone + breath) * shape


def accordion(midi: float, dur: float) -> np.ndarray:
    n = int(RATE * (dur + 0.1))
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for detune in (0.0, 0.07):
        ph = 2 * np.pi * freq(midi + detune) * t
        out += np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph) + 0.15 * np.sin(4 * ph)
    trem = 1 + 0.12 * np.sin(2 * np.pi * 6 * t)
    shape = np.minimum(1, t / 0.04) * np.minimum(1, np.maximum(0, (dur + 0.1 - t)) / 0.08)
    return out * trem * shape * 0.5


def pad(midis: list[float], dur: float) -> np.ndarray:
    n = int(RATE * (dur + 1.0))
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for m in midis:
        for detune in (-0.06, 0.06):
            out += np.sin(2 * np.pi * freq(m + detune) * t) + 0.2 * np.sin(4 * np.pi * freq(m + detune) * t)
    shape = np.minimum(1, t / 0.9) * np.minimum(1, np.maximum(0, (dur + 1.0 - t)) / 1.0)
    return out * shape / max(1, len(midis))


def shaker(dur: float = 0.09, seed: int = 0) -> np.ndarray:
    n = int(RATE * dur)
    noise = np.random.default_rng(seed).normal(0, 1, n)
    noise = noise - np.convolve(noise, np.ones(3) / 3, mode="same")
    return noise * env(n, 0.006, 0.03)


def woodblock(midi: float = 84) -> np.ndarray:
    n = int(RATE * 0.12)
    t = np.arange(n) / RATE
    return np.sin(2 * np.pi * freq(midi) * t) * env(n, 0.001, 0.025)


def gong(midi: float = 57) -> np.ndarray:
    n = int(RATE * 3.0)
    t = np.arange(n) / RATE
    f = freq(midi)
    tone = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.02 * t) + 0.25 * np.sin(2 * np.pi * f * 2.93 * t)
    return tone * env(n, 0.004, 1.1) * (1 + 0.15 * np.sin(2 * np.pi * 3 * t))


def kick() -> np.ndarray:
    n = int(RATE * 0.25)
    t = np.arange(n) / RATE
    return np.sin(2 * np.pi * np.cumsum(np.linspace(110, 45, n)) / RATE) * env(n, 0.001, 0.09)


# --- Composition --------------------------------------------------------------------

SCALES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "mixolydian": [0, 2, 4, 5, 7, 9, 10],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "pentatonic": [0, 2, 4, 7, 9],
}


def chord_tones(key: int, scale: list[int], degree: int) -> list[int]:
    """Triad on a scale degree (0-based), as MIDI notes around octave 4."""
    s = SCALES["major"] if len(scale) < 7 else scale
    return [48 + key + s[(degree + i) % 7] + 12 * ((degree + i) // 7) for i in (0, 2, 4)]


class Track:
    def __init__(self, bpm: float, bars: int, beats_per_bar: int = 4) -> None:
        self.spb = 60.0 / bpm
        self.beats = bars * beats_per_bar
        self.bpb = beats_per_bar
        self.length = int(self.beats * self.spb * RATE)
        self.buf = np.zeros(self.length + RATE * 6)
        self.layers: dict[str, np.ndarray] = {}

    def at(self, beat: float) -> int:
        return int(beat * self.spb * RATE)

    def add(self, sound: np.ndarray, beat: float, gain: float, layer: str = "main") -> None:
        if layer not in self.layers:
            self.layers[layer] = np.zeros_like(self.buf)
        s = self.at(beat)
        end = min(len(self.buf), s + len(sound))
        self.layers[layer][s:end] += sound[:end - s] * gain

    def render(self, reverb: float = 0.35, room: float = 1.6) -> np.ndarray:
        dry = sum(self.layers.values())
        n_ir = int(RATE * room)
        rng = np.random.default_rng(3)
        ir = rng.normal(0, 1, n_ir) * np.exp(-np.arange(n_ir) / RATE * 4.0 / room)
        ir[:int(RATE * 0.01)] = 0
        ir /= np.sqrt(np.sum(ir ** 2))
        wet = fftconvolve(dry, ir)[:len(dry)]
        mix = dry + wet * reverb
        out = mix[:self.length].copy()
        tail = mix[self.length:]
        out[:len(tail)] += tail[:len(out)]  # wrap the tail onto the start: a seamless loop
        out = np.tanh(out / (np.max(np.abs(out)) + 1e-9) * 1.2) * 0.85
        return out


def melody_line(rng: np.random.Generator, key: int, scale: list[int], progression: list[int], beats_per_chord: int,
                base: int = 72, density: float = 0.7, long_notes: bool = False) -> list[tuple[float, float, int]]:
    """(beat, duration, midi) notes: chord tones on strong beats, stepwise motion between."""
    notes = []
    pitches = [base + key + d + 12 * o for o in (-1, 0, 1) for d in scale]
    pitches.sort()
    current = pitches.index(min(pitches, key=lambda p: abs(p - (base + key))))
    beat = 0.0
    for ci, degree in enumerate(progression):
        tones = {p % 12 for p in chord_tones(key, scale, degree)}
        chord_end = (ci + 1) * beats_per_chord
        while beat < chord_end - 0.01:
            strong = abs(beat - round(beat)) < 0.01 and int(round(beat)) % 2 == 0
            choices = [1.0, 2.0] if long_notes else ([0.5, 1.0, 1.0, 1.5, 2.0] if density > 0.6 else [1.0, 2.0, 2.0])
            dur = float(rng.choice(choices))
            dur = min(dur, chord_end - beat)
            if rng.random() < density or strong:
                if strong:
                    near = [i for i, p in enumerate(pitches) if p % 12 in tones and abs(i - current) <= 3]
                    if near:
                        current = int(rng.choice(near))
                else:
                    current = int(np.clip(current + rng.choice([-2, -1, -1, 1, 1, 2]), 2, len(pitches) - 3))
                notes.append((beat, dur, pitches[current]))
            beat += dur
    return notes


def compose(name: str, seed: int, key: str, scale_name: str, bpm: float, progression: list[int],
            lead: str, style: str, night: bool = False, beats_per_chord: int = 4) -> None:
    rng = np.random.default_rng(seed)
    k = NOTE[key]
    scale = SCALES[scale_name]
    bars = len(progression) * beats_per_chord // 4 * 2  # the progression twice
    tr = Track(bpm, bars)
    prog = progression * 2
    # Harmony: pads at night, arpeggiated guitar by day.
    for ci, degree in enumerate(prog):
        chord = chord_tones(k, scale, degree)
        b0 = ci * beats_per_chord
        tr.add(pad([chord[0] - 12] + chord, beats_per_chord * tr.spb), b0, 0.16 if night else 0.08, "pad")
        if night:
            for i in range(beats_per_chord):
                if rng.random() < 0.6:
                    tr.add(pluck(chord[i % 3] + 12, 1.0, 0.5, 1.4), b0 + i, 0.16, "harp")
        else:
            pattern = [0, 1, 2, 1, 0, 2, 1, 2] if style != "shanty" else [0, 2, 1, 0, 2, 1]
            steps = beats_per_chord * 2
            for i in range(steps):
                note = chord[pattern[i % len(pattern)]]
                tr.add(pluck(note, 0.5, 0.65, 0.8), b0 + i * 0.5, 0.22, "guitar")
            tr.add(pluck(chord[0] - 12, 1.0, 0.5, 1.2), b0, 0.3, "bass")
            tr.add(pluck(chord[2] - 12, 1.0, 0.5, 1.2), b0 + beats_per_chord / 2, 0.22, "bass")
    # Melody, played twice with a variation the second time.
    first = melody_line(rng, k, scale, progression, beats_per_chord, 72, 0.45 if night else 0.72, night)
    second = melody_line(rng, k, scale, progression, beats_per_chord, 72, 0.45 if night else 0.75, night)
    half = len(progression) * beats_per_chord
    instrument = {"pluck": lambda m, d: pluck(m, d, 0.75, 1.0), "bandurria": bandurria, "marimba": marimba,
                  "flute": flute, "accordion": accordion}[lead]
    lead_gain = {"pluck": 0.4, "bandurria": 0.3, "marimba": 0.45, "flute": 0.3, "accordion": 0.22}[lead]
    for offset, line in ((0, first), (half, second)):
        for (beat, dur, midi) in line:
            tr.add(instrument(midi, dur * tr.spb), beat + offset, lead_gain, "lead")
    # Percussion by style.
    total = len(prog) * beats_per_chord
    if not night:
        for b in range(total * 2):
            beat = b / 2
            if style in ("village", "reef"):
                tr.add(shaker(seed=b), beat, 0.12 if b % 2 else 0.06, "perc")
                if b % 8 == 0:
                    tr.add(kick(), beat, 0.25, "perc")
            elif style == "bamboo":
                if b % 3 != 1:
                    tr.add(woodblock(84 if b % 2 else 79), beat, 0.12, "perc")
            elif style == "shanty":
                if b % 6 in (0, 3):
                    tr.add(kick(), beat, 0.22 if b % 6 == 0 else 0.14, "perc")
                tr.add(shaker(seed=b), beat, 0.05, "perc")
    if style == "gongs" or night:
        for b in range(0, total, beats_per_chord * 2):
            tr.add(gong(45 + k if style == "gongs" else 57 + k), b, 0.12 if night else 0.2, "gong")
    out = tr.render(reverb=0.55 if night else 0.32, room=2.4 if night else 1.4)
    write_ogg(name, out)


def write_ogg(name: str, samples: np.ndarray) -> None:
    folder = os.path.join(ROOT, "assets/audio/music")
    os.makedirs(folder, exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        path = tmp.name
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((np.clip(samples, -1, 1) * 32000).astype(np.int16).tobytes())
    out = os.path.join(folder, f"{name}.ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-c:a", "libvorbis", "-q:a", "3", out], check=True)
    os.unlink(path)
    print(f"wrote assets/audio/music/{name}.ogg ({len(samples) / RATE:.1f} s)")


TRACKS = [
    # name, seed, key, scale, bpm, progression (scale degrees), lead, style, night
    ("title", 11, "D", "major", 84, [0, 5, 3, 4, 0, 3, 4, 0], "bandurria", "village", False),
    ("baybay_day", 21, "G", "major", 96, [0, 3, 4, 0, 5, 3, 1, 4], "pluck", "village", False),
    ("baybay_night", 22, "G", "major", 66, [0, 5, 3, 4], "flute", "village", True),
    ("verde_day", 31, "A", "mixolydian", 104, [0, 6, 3, 0, 4, 3, 6, 0], "marimba", "reef", False),
    ("kawayan_day", 41, "E", "dorian", 86, [0, 3, 0, 6, 0, 3, 4, 0], "flute", "bamboo", False),
    ("parola_day", 51, "F", "major", 100, [0, 4, 0, 3, 0, 5, 4, 0], "accordion", "shanty", False),
    ("islands_night", 61, "C", "major", 62, [5, 3, 0, 4], "pluck", "reef", True),
    ("bahura", 71, "B", "dorian", 72, [0, 6, 5, 6, 0, 3, 4, 0], "marimba", "gongs", True),
    ("ulap", 101, "G", "minor", 64, [0, 5, 3, 6, 0, 3, 4, 0], "flute", "gongs", True),
    ("fiesta", 81, "C", "major", 120, [0, 3, 4, 0, 0, 3, 4, 0], "bandurria", "village", False),
    ("ending", 91, "D", "major", 70, [0, 4, 5, 3, 0, 3, 4, 0], "flute", "village", True),
]


if __name__ == "__main__":
    for spec in TRACKS:
        compose(*spec)

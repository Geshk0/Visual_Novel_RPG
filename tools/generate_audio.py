#!/usr/bin/env python3
"""Generate placeholder background music and SFX (WAV, 22050 Hz mono) for the prototype."""

import os
import wave
import numpy as np

SR = 16000
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUSIC_DIR = os.path.join(ROOT, "assets", "audio", "music")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")


def midi(n):
    return 440.0 * 2.0 ** ((n - 69) / 12.0)


def add_wrap(buf, note, start):
    n = len(buf)
    start = int(start) % n
    m = len(note)
    first = min(m, n - start)
    buf[start:start + first] += note[:first]
    if first < m:
        buf[:m - first] += note[first:]


def pad(freq, dur, amp=0.2, attack=0.9, release=1.4, detune=0.004):
    n = int(dur * SR)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for d, g in [(-detune, 0.5), (0.0, 1.0), (detune, 0.5)]:
        f = freq * (1.0 + d)
        sig += g * (np.sin(2 * np.pi * f * t) + 0.33 * np.sin(4 * np.pi * f * t) + 0.1 * np.sin(6 * np.pi * f * t))
    sig /= 2.2
    env = np.ones(n)
    a = min(int(attack * SR), n // 2)
    r = min(int(release * SR), n // 2)
    if a > 0:
        env[:a] = np.linspace(0.0, 1.0, a)
    if r > 0:
        env[-r:] = np.linspace(1.0, 0.0, r)
    lfo = 0.88 + 0.12 * np.sin(2 * np.pi * 0.13 * t + freq * 0.01)
    return amp * env * lfo * sig


def pluck(freq, dur=1.3, amp=0.2, decay=3.6):
    n = int(dur * SR)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for h, g, d in [(1, 1.0, 1.0), (2, 0.42, 1.4), (3, 0.2, 2.0), (4, 0.09, 2.6)]:
        f = freq * h
        if f < SR / 2.2:
            sig += g * np.sin(2 * np.pi * f * t) * np.exp(-t * decay * d)
    att = max(1, int(0.004 * SR))
    sig[:att] *= np.linspace(0.0, 1.0, att)
    return amp * sig / 1.8


def bell(freq, dur=2.6, amp=0.2):
    n = int(dur * SR)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for mult, a, dec in [(1.0, 1.0, 1.5), (2.01, 0.5, 2.2), (3.02, 0.24, 3.1), (4.2, 0.12, 4.1), (5.4, 0.07, 5.0)]:
        f = freq * mult
        if f < SR / 2.2:
            sig += a * np.sin(2 * np.pi * f * t) * np.exp(-t * dec)
    att = max(1, int(0.006 * SR))
    sig[:att] *= np.linspace(0.0, 1.0, att)
    return amp * sig / 1.9


def lead(freq, dur, amp=0.14):
    n = int(dur * SR)
    t = np.arange(n) / SR
    vib = 0.004 * np.sin(2 * np.pi * 4.8 * t) * np.minimum(t * 1.5, 1.0)
    phase = 2 * np.pi * freq * t + 2 * np.pi * freq * np.cumsum(vib) / SR
    sig = np.sin(phase) + 0.22 * np.sin(2 * phase) + 0.06 * np.sin(3 * phase)
    a = max(1, int(min(0.10, dur / 3.0) * SR))
    r = max(1, int(min(0.22, dur / 3.0) * SR))
    env = np.ones(n)
    env[:a] = np.linspace(0.0, 1.0, a)
    env[-r:] = np.linspace(1.0, 0.0, r)
    return amp * env * sig / 1.3


def bass(freq, dur, amp=0.24):
    n = int(dur * SR)
    t = np.arange(n) / SR
    sig = np.sin(2 * np.pi * freq * t) + 0.25 * np.sin(4 * np.pi * freq * t) + 0.08 * np.sin(6 * np.pi * freq * t)
    a = max(1, int(min(0.03, dur / 4.0) * SR))
    r = max(1, int(min(0.25, dur / 3.0) * SR))
    env = np.ones(n)
    env[:a] = np.linspace(0.0, 1.0, a)
    env[-r:] = np.linspace(1.0, 0.0, r)
    return amp * env * sig / 1.3


def drum_kick(amp=0.5, f0=110.0, f1=45.0, dur=0.38, decay=11.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 32.0)
    phase = 2 * np.pi * np.cumsum(f) / SR
    sig = np.sin(phase) * np.exp(-t * decay)
    att = max(1, int(0.004 * SR))
    sig[:att] *= np.linspace(0.0, 1.0, att)
    return amp * sig


def snare(amp=0.18):
    n = int(0.2 * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(42)
    noise = rng.standard_normal(n)
    noise = np.concatenate([noise[:1], noise[1:] - noise[:-1]])
    sig = 0.75 * noise * np.exp(-t * 26.0) + 0.35 * np.sin(2 * np.pi * 175.0 * t) * np.exp(-t * 30.0)
    att = max(1, int(0.003 * SR))
    sig[:att] *= np.linspace(0.0, 1.0, att)
    return amp * sig


def shaker(amp=0.06):
    n = int(0.07 * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(7)
    noise = rng.standard_normal(n)
    noise = np.concatenate([noise[:1], noise[1:] - noise[:-1]])
    env = np.exp(-t * 65.0)
    att = max(1, int(0.004 * SR))
    env[:att] *= np.linspace(0.0, 1.0, att)
    return amp * noise * env


def reverb(buf, taps=((0.11, 0.22), (0.23, 0.14), (0.37, 0.09)), gain=1.0):
    out = buf.copy()
    for delay_s, g in taps:
        out += gain * g * np.roll(buf, int(delay_s * SR))
    return out


def normalize(buf, peak=0.82):
    m = np.max(np.abs(buf))
    if m > 0:
        buf = buf * (peak / m)
    return buf


def save_wav(path, data):
    data = np.clip(data, -1.0, 1.0)
    pcm = (data * 32767.0).astype(np.int16)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(os.path.relpath(path, ROOT), "%.1fs" % (len(data) / SR), "%d KB" % (os.path.getsize(path) // 1024))


CHORDS = {
    "Dm": [50, 57, 62, 65],
    "Bb": [46, 53, 58, 62],
    "F": [41, 48, 53, 57],
    "C": [48, 55, 60, 64],
    "Gm": [43, 50, 55, 58],
    "A": [45, 52, 57, 61],
    "Am": [45, 52, 57, 60],
    "G": [43, 50, 55, 59],
}


def make_manor():
    beat = 1.0
    bar = beat * 4.0
    harp_patterns = [
        [0, 1, 2, 3, 2, 1, 2, 1],
        [0, 2, 1, 3, 2, 1, 3, 2],
        [0, 1, 2, 3, 3, 2, 1, 0],
    ]
    sections = [
        {"prog": ["Dm", "Bb", "F", "C", "Dm", "Gm", "Bb", "A"], "harp": 0, "pad": 0.075,
         "bells": [(1, 2.0, 69), (3, 1.0, 77), (5, 2.0, 74), (7, 2.5, 76)]},
        {"prog": ["Bb", "F", "Gm", "Dm", "Bb", "F", "C", "A"], "harp": 1, "pad": 0.08, "lead": "m1"},
        {"prog": ["Dm", "Bb", "F", "C", "Dm", "Gm", "Bb", "A"], "harp": 2, "pad": 0.085,
         "bells": [(0, 2.0, 74), (2, 1.0, 81), (4, 2.0, 77), (6, 1.5, 76)]},
        {"prog": ["Gm", "Dm", "Bb", "F", "Gm", "A", "Dm", "Dm"], "harp": 0, "pad": 0.068, "sparse": True},
        {"prog": ["Bb", "F", "Gm", "Dm", "Bb", "F", "C", "A"], "harp": 1, "pad": 0.08, "lead": "m2"},
        {"prog": ["Dm", "Bb", "F", "C", "Dm", "Gm", "Bb", "A"], "harp": 0, "pad": 0.075,
         "bells": [(1, 2.0, 69), (3, 1.0, 77), (5, 2.0, 74), (7, 2.5, 76)]},
    ]
    melodies = {
        "m1": [
            [(0, 1.5, 77), (1.5, 1.0, 74), (2.5, 1.5, 77)],
            [(0, 1.5, 81), (1.5, 1.0, 79), (2.5, 1.5, 77)],
            [(0, 1.5, 79), (1.5, 1.0, 74), (2.5, 1.5, 70)],
            [(0, 2.0, 69), (2.0, 1.5, 74)],
            [(0, 1.5, 77), (1.5, 1.0, 74), (2.5, 1.5, 77)],
            [(0, 1.5, 81), (1.5, 1.0, 79), (2.5, 1.5, 81)],
            [(0, 1.5, 79), (1.5, 1.0, 76), (2.5, 1.5, 79)],
            [(0, 2.0, 76), (2.0, 1.5, 73)],
        ],
        "m2": [
            [(0, 2.0, 74), (2.0, 1.5, 77)],
            [(0, 1.5, 79), (1.5, 1.0, 81), (2.5, 1.5, 79)],
            [(0, 2.0, 74), (2.0, 1.5, 70)],
            [(0, 1.5, 74), (1.5, 1.0, 77), (2.5, 1.5, 74)],
            [(0, 2.0, 77), (2.0, 1.5, 81)],
            [(0, 1.5, 79), (1.5, 1.0, 77), (2.5, 1.5, 76)],
            [(0, 1.5, 76), (1.5, 1.0, 72), (2.5, 1.5, 76)],
            [(0, 2.5, 73)],
        ],
    }
    total_bars = sum(len(sec["prog"]) for sec in sections)
    buf = np.zeros(int(total_bars * bar * SR))
    global_bar = 0
    for sec in sections:
        for bi, chord_name in enumerate(sec["prog"]):
            start = (global_bar + bi) * bar
            notes = CHORDS[chord_name]
            for i, m in enumerate(notes):
                add_wrap(buf, pad(midi(m), bar + 0.9, amp=sec["pad"] * (0.95 if i < 3 else 0.65), attack=0.8, release=1.5), start)
            add_wrap(buf, bass(midi(notes[0] - 12), bar - 0.05, amp=0.2), start)
            pattern = harp_patterns[sec["harp"]]
            for s, idx in enumerate(pattern):
                if sec.get("sparse") and s % 2 == 1:
                    continue
                if (global_bar + bi) % 8 == 7 and s == 7:
                    continue
                m = notes[idx % len(notes)] + 12
                add_wrap(buf, pluck(midi(m), dur=1.5, amp=0.08 if sec.get("sparse") else 0.115), start + s * beat * 0.5)
            if sec.get("bells") is not None and "bells" in sec:
                for b_bar, b_beat, m in sec["bells"]:
                    if b_bar == bi:
                        add_wrap(buf, bell(midi(m), dur=2.8, amp=0.13), start + b_beat * beat)
        if "lead" in sec:
            for bi, events in enumerate(melodies[sec["lead"]]):
                for b_beat, dur, m in events:
                    add_wrap(buf, lead(midi(m), dur * beat * 0.96, amp=0.075), (global_bar + bi) * bar + b_beat * beat)
        global_bar += len(sec["prog"])
    buf = reverb(buf)
    buf = normalize(buf, 0.82)
    buf = np.tanh(buf * 2.2)
    save_wav(os.path.join(MUSIC_DIR, "manor.wav"), normalize(buf, 0.86))


def make_title():
    beat = 1.0
    bar = beat * 4.0
    melody_a = [
        [(0, 1.5, 74), (1.5, 1.0, 69), (2.5, 1.5, 77)],
        [(0, 1.5, 76), (1.5, 2.0, 74)],
        [(0, 1.5, 77), (1.5, 1.0, 72), (2.5, 1.5, 69)],
        [(0, 2.0, 79), (2.0, 1.6, 76)],
        [(0, 1.5, 74), (1.5, 1.0, 69), (2.5, 1.5, 81)],
        [(0, 1.5, 79), (1.5, 2.0, 77)],
        [(0, 1.5, 76), (1.5, 1.0, 77), (2.5, 1.5, 74)],
        [(0, 2.2, 72), (2.2, 1.6, 76)],
        [(0, 1.5, 77), (1.5, 1.0, 74), (2.5, 1.5, 70)],
        [(0, 1.5, 72), (1.5, 1.0, 77), (2.5, 1.5, 72)],
        [(0, 1.8, 74), (1.8, 1.0, 79), (2.8, 1.0, 70)],
        [(0, 2.0, 73), (2.0, 1.8, 76)],
    ]
    melody_b = [
        [(0, 2.0, 77), (2.0, 1.5, 74)],
        [(0, 1.5, 72), (1.5, 1.0, 77), (2.5, 1.5, 81)],
        [(0, 2.0, 79), (2.0, 1.5, 76)],
        [(0, 1.5, 77), (1.5, 1.0, 74), (2.5, 1.5, 69)],
        [(0, 2.0, 74), (2.0, 1.5, 77)],
        [(0, 1.5, 81), (1.5, 1.0, 79), (2.5, 1.5, 77)],
        [(0, 2.0, 79), (2.0, 1.5, 74)],
        [(0, 2.0, 73), (2.0, 1.5, 76)],
        [(0, 2.0, 82), (2.0, 1.5, 79)],
        [(0, 1.5, 77), (1.5, 1.0, 81), (2.5, 1.5, 84)],
        [(0, 2.0, 79), (2.0, 1.5, 76)],
        [(0, 2.5, 73)],
    ]
    prog_a = ["Dm", "Bb", "F", "C", "Dm", "Bb", "F", "C", "Bb", "F", "Gm", "A"]
    prog_b = ["Bb", "F", "C", "Dm", "Bb", "F", "Gm", "A", "Bb", "F", "C", "A"]
    sections = [
        {"prog": ["Dm", "Dm", "Bb", "Bb", "F", "F", "C", "A"], "pad": 0.068, "pluck": False, "bass": 0.11,
         "bell_bars": [(1, 2.0, 69), (3, 1.0, 74), (5, 2.0, 77), (7, 1.5, 76)]},
        {"prog": prog_a, "pad": 0.085, "pluck": True, "bass": 0.16, "bell_melody": melody_a},
        {"prog": prog_b, "pad": 0.085, "pluck": True, "bass": 0.16, "bell_melody": melody_b},
        {"prog": prog_a, "pad": 0.09, "pluck": True, "bass": 0.16, "bell_melody": melody_a, "lead_melody": melody_a},
        {"prog": ["Gm", "Gm", "A", "A"], "pad": 0.075, "pluck": False, "bass": 0.13,
         "bell_bars": [(0, 2.0, 74), (1, 2.0, 70), (2, 1.0, 73), (3, 2.0, 69)]},
    ]
    total_bars = sum(len(sec["prog"]) for sec in sections)
    buf = np.zeros(int(total_bars * bar * SR))
    add_wrap(buf, pad(midi(38), total_bars * bar, amp=0.05, attack=2.0, release=2.5), 0)
    global_bar = 0
    for sec in sections:
        for bi, chord_name in enumerate(sec["prog"]):
            start = (global_bar + bi) * bar
            notes = CHORDS[chord_name]
            for i, m in enumerate(notes):
                add_wrap(buf, pad(midi(m), bar + 1.0, amp=sec["pad"] if i < 2 else sec["pad"] * 0.76, attack=0.85, release=1.7, detune=0.006), start)
            add_wrap(buf, bass(midi(notes[0] - 12), bar - 0.05, amp=sec["bass"]), start)
            if sec["pluck"]:
                for s in range(4):
                    m = notes[(s + bi) % len(notes)] + 12
                    add_wrap(buf, pluck(midi(m), dur=2.0, amp=0.07, decay=2.4), start + s * beat)
            if "bell_bars" in sec:
                for b_bar, b_beat, m in sec["bell_bars"]:
                    if b_bar == bi:
                        add_wrap(buf, bell(midi(m), dur=3.0, amp=0.15), start + b_beat * beat)
        if "bell_melody" in sec:
            for bi, events in enumerate(sec["bell_melody"]):
                for b_beat, dur, m in events:
                    add_wrap(buf, bell(midi(m), dur=max(1.8, dur + 1.1), amp=0.17), (global_bar + bi) * bar + b_beat * beat)
        if "lead_melody" in sec:
            for bi, events in enumerate(sec["lead_melody"]):
                for b_beat, dur, m in events:
                    add_wrap(buf, lead(midi(m - 12), dur * beat * 0.9, amp=0.055), (global_bar + bi) * bar + b_beat * beat)
        global_bar += len(sec["prog"])
    buf = reverb(buf, gain=1.3)
    buf = normalize(buf, 0.82)
    buf = np.tanh(buf * 2.2)
    save_wav(os.path.join(MUSIC_DIR, "title.wav"), normalize(buf, 0.86))


def make_road():
    bpm = 80.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    prog = ["Am", "F", "C", "G"]
    ost_a = [0, 2, 1, 2, 3, 2, 1, 2]
    ost_b = [0, 1, 2, 3, 2, 1, 2, 1]
    ost_c = [0, 2, 3, 2, 1, 2, 3, 2]
    phrases = {
        "a": [
            [(0, 1.5, 76), (1.5, 1.0, 74), (2.5, 1.5, 72)],
            [(0, 2.0, 69), (2.0, 1.5, 72)],
            [(0, 1.5, 76), (1.5, 1.0, 74), (2.5, 1.5, 72)],
            [(0, 2.0, 71), (2.0, 1.5, 74)],
        ],
        "b": [
            [(0, 1.5, 69), (1.5, 1.0, 72), (2.5, 1.5, 76)],
            [(0, 1.5, 77), (1.5, 1.0, 76), (2.5, 1.5, 72)],
            [(0, 1.5, 76), (1.5, 1.0, 79), (2.5, 1.5, 76)],
            [(0, 2.0, 74), (2.0, 1.5, 71)],
        ],
        "c": [
            [(0, 1.5, 72), (1.5, 1.0, 76), (2.5, 1.5, 81)],
            [(0, 1.5, 79), (1.5, 1.0, 77), (2.5, 1.5, 76)],
            [(0, 2.0, 76), (2.0, 1.5, 72)],
            [(0, 1.5, 74), (1.5, 1.0, 71), (2.5, 1.5, 74)],
        ],
    }
    sections = [
        {"ost": ost_a, "ost_amp": 0.065, "pad": 0.055, "bass": 0.12, "kick": False, "shaker": 0.03, "melody": None},
        {"ost": ost_a, "ost_amp": 0.105, "pad": 0.06, "bass": 0.17, "kick": True, "shaker": 0.045, "melody": "a"},
        {"ost": ost_b, "ost_amp": 0.105, "pad": 0.06, "bass": 0.17, "kick": True, "shaker": 0.045, "melody": "b"},
        {"ost": ost_c, "ost_amp": 0.11, "pad": 0.06, "bass": 0.17, "kick": True, "shaker": 0.05, "melody": "c"},
        {"ost": ost_a, "ost_amp": 0.055, "pad": 0.065, "bass": 0.13, "kick": False, "shaker": 0.028, "melody": "a", "soft_melody": True},
        {"ost": ost_b, "ost_amp": 0.108, "pad": 0.06, "bass": 0.17, "kick": True, "shaker": 0.05, "melody": "b"},
        {"ost": ost_c, "ost_amp": 0.112, "pad": 0.062, "bass": 0.17, "kick": True, "shaker": 0.05, "melody": "c"},
        {"ost": ost_a, "ost_amp": 0.06, "pad": 0.055, "bass": 0.11, "kick": False, "shaker": 0.028, "melody": None,
         "bells": [(1, 1.0, 76), (4, 2.0, 74), (7, 1.5, 69)]},
    ]
    bars_per_section = 8
    total_bars = len(sections) * bars_per_section
    buf = np.zeros(int(total_bars * bar * SR))
    for si, sec in enumerate(sections):
        section_start_bar = si * bars_per_section
        for bi in range(bars_per_section):
            chord_name = prog[bi % 4]
            notes = CHORDS[chord_name]
            start = (section_start_bar + bi) * bar
            for i, m in enumerate(notes):
                add_wrap(buf, pad(midi(m), bar + 0.8, amp=sec["pad"] if i < 3 else sec["pad"] * 0.75, attack=0.7, release=1.2), start)
            add_wrap(buf, bass(midi(notes[0] - 12), bar - 0.05, amp=sec["bass"]), start)
            if sec["kick"]:
                for s in (0, 2):
                    add_wrap(buf, drum_kick(amp=0.16, f0=80, f1=42, dur=0.3, decay=15), start + s * beat)
            for s in range(4):
                add_wrap(buf, shaker(amp=sec["shaker"] if s % 2 == 0 else sec["shaker"] * 0.7), start + (s + 0.5) * beat)
            for s, idx in enumerate(sec["ost"]):
                m = notes[idx % len(notes)] + 12
                add_wrap(buf, pluck(midi(m), dur=0.9, amp=sec["ost_amp"], decay=5.0), start + s * beat * 0.5)
            if sec.get("bells"):
                for b_bar, b_beat, m in sec["bells"]:
                    if b_bar == bi:
                        add_wrap(buf, bell(midi(m), dur=2.4, amp=0.1), start + b_beat * beat)
        if sec.get("melody"):
            phrase = phrases[sec["melody"]]
            for rep in range(2):
                for bi, events in enumerate(phrase):
                    for b_beat, dur, m in events:
                        pos = (section_start_bar + rep * 4 + bi) * bar + b_beat * beat
                        if sec.get("soft_melody"):
                            add_wrap(buf, lead(midi(m), dur * beat * 0.95, amp=0.065), pos)
                        else:
                            add_wrap(buf, lead(midi(m), dur * beat * 0.95, amp=0.085), pos)
    buf = reverb(buf, gain=1.1)
    buf = normalize(buf, 0.82)
    buf = np.tanh(buf * 2.4)
    save_wav(os.path.join(MUSIC_DIR, "road.wav"), normalize(buf, 0.86))


def make_battle():
    bpm = 120.0
    beat = 60.0 / bpm
    bar = beat * 4.0
    prog_a8 = ["Dm", "Dm", "Bb", "C", "Dm", "Dm", "Bb", "A"]
    prog_b8 = ["Dm", "F", "Bb", "C", "Dm", "F", "Bb", "A"]
    prog_bridge8 = ["Dm", "Dm", "Gm", "Gm", "Bb", "Bb", "A", "A"]
    motif1 = [
        [(0, 1.0, 74), (1.0, 0.5, 77), (1.5, 1.0, 76), (2.5, 0.5, 74), (3.0, 1.0, 69)],
        [(0, 0.5, 72), (0.5, 0.5, 74), (1.0, 1.5, 76), (2.5, 1.0, 77)],
        [(0, 1.0, 77), (1.0, 0.5, 74), (1.5, 1.0, 70), (2.5, 0.5, 74), (3.0, 1.0, 77)],
        [(0, 1.0, 76), (1.0, 0.5, 79), (1.5, 1.0, 76), (2.5, 1.0, 72)],
        [(0, 1.0, 74), (1.0, 0.5, 77), (1.5, 1.0, 79), (2.5, 0.5, 77), (3.0, 1.0, 74)],
        [(0, 0.5, 72), (0.5, 0.5, 74), (1.0, 1.5, 76), (2.5, 1.0, 79)],
        [(0, 1.0, 74), (1.0, 0.5, 77), (1.5, 1.0, 81), (2.5, 0.5, 79), (3.0, 1.0, 77)],
        [(0, 1.5, 76), (1.5, 0.5, 73), (2.0, 2.0, 69)],
    ]
    motif2 = [
        [(0, 0.5, 74), (0.5, 0.5, 77), (1.0, 1.0, 81), (2.0, 1.0, 79), (3.0, 1.0, 77)],
        [(0, 1.5, 72), (1.5, 0.5, 74), (2.0, 1.0, 77), (3.0, 1.0, 81)],
        [(0, 1.0, 79), (1.0, 0.5, 77), (1.5, 1.0, 74), (2.5, 0.5, 77), (3.0, 1.0, 79)],
        [(0, 1.5, 76), (1.5, 1.5, 79), (3.0, 1.0, 79)],
        [(0, 0.5, 74), (0.5, 0.5, 77), (1.0, 1.0, 79), (2.0, 1.0, 77), (3.0, 1.0, 74)],
        [(0, 1.5, 81), (1.5, 0.5, 79), (2.0, 1.0, 77), (3.0, 1.0, 74)],
        [(0, 1.0, 77), (1.0, 0.5, 79), (1.5, 1.0, 82), (2.5, 0.5, 79), (3.0, 1.0, 77)],
        [(0, 1.5, 76), (1.5, 1.5, 73), (3.0, 1.0, 69)],
    ]
    motif_bridge = [
        [(0, 2.0, 74), (2.0, 2.0, 77)],
        [(0, 2.0, 76), (2.0, 1.5, 74)],
        [(0, 2.0, 79), (2.0, 2.0, 74)],
        [(0, 2.0, 70), (2.0, 1.5, 74)],
        [(0, 2.0, 77), (2.0, 2.0, 82)],
        [(0, 2.0, 81), (2.0, 1.5, 79)],
        [(0, 2.0, 76), (2.0, 2.0, 73)],
        [(0, 3.0, 73)],
    ]
    sections = [
        {"prog": prog_a8 + prog_a8, "level": 1, "leads": [(8, motif1, 0)]},
        {"prog": prog_a8 + prog_b8, "level": 2, "leads": [(0, motif1, 0), (8, motif2, 0)]},
        {"prog": prog_b8 + prog_a8, "level": 2, "leads": [(0, motif2, 0), (8, motif1, 0)], "sixteenth": True},
        {"prog": prog_bridge8 + prog_bridge8, "level": 0, "leads": [(0, motif_bridge, 0), (8, motif_bridge, 0)]},
        {"prog": prog_a8 + prog_b8, "level": 3, "leads": [(0, motif1, 12), (8, motif2, 12)]},
    ]
    bass_seq = [0, 0, 0, 12, 0, 7, 0, 12]
    bars_per_section = 16
    total_bars = len(sections) * bars_per_section
    buf = np.zeros(int(total_bars * bar * SR))
    for si, sec in enumerate(sections):
        section_bar = si * bars_per_section
        for bi, chord_name in enumerate(sec["prog"]):
            start = (section_bar + bi) * bar
            notes = CHORDS[chord_name]
            root = notes[0]
            level = sec["level"]
            if level == 0:
                add_wrap(buf, pad(midi(notes[1]), bar + 0.3, amp=0.06, attack=0.2, release=0.5, detune=0.008), start)
                add_wrap(buf, pad(midi(notes[2]), bar + 0.3, amp=0.055, attack=0.2, release=0.5, detune=0.008), start)
            else:
                add_wrap(buf, pad(midi(notes[1]), bar + 0.3, amp=0.052, attack=0.15, release=0.4, detune=0.008), start)
                add_wrap(buf, pad(midi(notes[2]), bar + 0.3, amp=0.048, attack=0.15, release=0.4, detune=0.008), start)
            for s, off in enumerate(bass_seq):
                amp = 0.16 if level == 0 else (0.22 if level < 3 else 0.24)
                add_wrap(buf, pluck(midi(root - 12 + off), dur=0.42, amp=amp, decay=9.0), start + s * beat * 0.5)
            ost_amp = 0.07 if level == 0 else 0.09
            for s in range(8):
                m = notes[(s + bi) % len(notes)] + 12
                add_wrap(buf, pluck(midi(m), dur=0.35, amp=ost_amp, decay=12.0), start + s * beat * 0.5)
            if sec.get("sixteenth"):
                for s in range(16):
                    if s % 4 == 0:
                        continue
                    m = notes[(s + bi) % len(notes)] + 24
                    add_wrap(buf, pluck(midi(m), dur=0.2, amp=0.035, decay=18.0), start + s * beat * 0.25)
            if level == 0:
                add_wrap(buf, drum_kick(amp=0.42, f0=95, f1=42, dur=0.42, decay=11), start)
                add_wrap(buf, drum_kick(amp=0.34, f0=90, f1=42, dur=0.38, decay=13), start + 2.0 * beat)
                add_wrap(buf, snare(amp=0.1), start + 2.0 * beat)
                for s in range(8):
                    add_wrap(buf, shaker(amp=0.032), start + (s + 0.5) * beat * 0.5)
            else:
                kicks = [(0.0, 0.62, 105, 42, 0.42, 10), (0.75, 0.3, 95, 45, 0.3, 16),
                         (1.0, 0.52, 100, 42, 0.4, 11), (2.0, 0.58, 105, 42, 0.42, 10),
                         (2.75, 0.32, 95, 45, 0.3, 16), (3.0, 0.5, 100, 42, 0.4, 11)]
                if level == 3:
                    kicks.append((1.5, 0.28, 90, 45, 0.28, 18))
                    kicks.append((3.5, 0.3, 90, 45, 0.28, 18))
                for pos, amp, f0, f1, dur, dec in kicks:
                    add_wrap(buf, drum_kick(amp=amp, f0=f0, f1=f1, dur=dur, decay=dec), start + pos * beat)
                for pos in (1.0, 3.0):
                    add_wrap(buf, snare(amp=0.16), start + pos * beat)
                for s in range(8):
                    add_wrap(buf, shaker(amp=0.04 if s % 2 == 1 else 0.025), start + (s + 0.5) * beat * 0.5)
        for offset, motif, transpose in sec["leads"]:
            for bi, events in enumerate(motif):
                for b_beat, dur, m in events:
                    amp = 0.115 if sec["level"] != 0 else 0.085
                    add_wrap(buf, lead(midi(m + transpose), dur * beat * 0.95, amp=amp), (section_bar + offset + bi) * bar + b_beat * beat)
    buf = reverb(buf, taps=((0.09, 0.16), (0.19, 0.1)), gain=1.0)
    buf = normalize(buf, 0.84)
    buf = np.tanh(buf * 3.2)
    save_wav(os.path.join(MUSIC_DIR, "battle.wav"), normalize(buf, 0.86))


def make_sfx():
    n = int(0.1 * SR)
    t = np.arange(n) / SR
    click = np.sin(2 * np.pi * 1050 * t) * np.exp(-t * 55) + 0.25 * np.sin(2 * np.pi * 2100 * t) * np.exp(-t * 70)
    click[:int(0.002 * SR)] *= np.linspace(0, 1, int(0.002 * SR))
    save_wav(os.path.join(SFX_DIR, "click.wav"), click / np.max(np.abs(click)) * 0.55)

    n = int(0.26 * SR)
    t = np.arange(n) / SR
    f = 55 + 110 * np.exp(-t * 30)
    hit = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 13)
    rng = np.random.default_rng(11)
    noise = rng.standard_normal(n)
    noise = np.concatenate([noise[:1], noise[1:] - noise[:-1]])
    hit = hit + 0.22 * noise * np.exp(-t * 40)
    hit[:int(0.003 * SR)] *= np.linspace(0, 1, int(0.003 * SR))
    save_wav(os.path.join(SFX_DIR, "hit.wav"), hit / np.max(np.abs(hit)) * 0.8)

    n = int(0.9 * SR)
    t = np.arange(n) / SR
    chime = np.zeros(n)
    for mult, a, dec in [(1.0, 1.0, 4.0), (2.01, 0.5, 5.5), (3.02, 0.25, 7.0), (4.2, 0.12, 9.0)]:
        chime += a * np.sin(2 * np.pi * 659.25 * mult * t) * np.exp(-t * dec)
    chime[:int(0.005 * SR)] *= np.linspace(0, 1, int(0.005 * SR))
    save_wav(os.path.join(SFX_DIR, "chime.wav"), chime / np.max(np.abs(chime)) * 0.6)


if __name__ == "__main__":
    make_manor()
    make_title()
    make_road()
    make_battle()
    make_sfx()

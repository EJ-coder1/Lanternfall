#!/usr/bin/env python3
"""Generates every sound effect and the music loop for Lanternfall from scratch.

All audio is synthesized by this script (sine/square/triangle/noise), so it is original
and carries the project's own license. Run from the project root:

    python3 tools/generate_audio.py
"""
import math
import os
import random
import struct
import wave

SR = 22050
OUT_SFX = "assets/audio/sfx"
OUT_MUSIC = "assets/audio/music"
random.seed(7)


def write_wav(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples))


def osc(kind, phase):
    f = phase - math.floor(phase)
    if kind == "sine":
        return math.sin(2 * math.pi * f)
    if kind == "square":
        return 1.0 if f < 0.5 else -1.0
    if kind == "tri":
        return 4.0 * abs(f - 0.5) - 1.0
    if kind == "saw":
        return 2.0 * f - 1.0
    return random.uniform(-1, 1)


def sweep(f0, f1, dur, kind="sine", vol=0.5, decay=3.0, attack=0.004):
    n = int(dur * SR)
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        freq = f0 + (f1 - f0) * t
        phase += freq / SR
        e = min(1.0, (i / SR) / attack) * math.exp(-decay * t)
        out.append(osc(kind, phase) * vol * e)
    return out


def noise(dur, vol=0.5, decay=6.0, smooth=0.0):
    n = int(dur * SR)
    out, prev = [], 0.0
    for i in range(n):
        t = i / n
        raw = random.uniform(-1, 1)
        prev = prev * smooth + raw * (1.0 - smooth)
        out.append(prev * vol * math.exp(-decay * t))
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, s in enumerate(t):
            out[i] += s
    return out


def seq(*parts):
    out = []
    for p in parts:
        out.extend(p)
    return out


def silence(dur):
    return [0.0] * int(dur * SR)


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12.0)


def note(midi, dur, kind="square", vol=0.3, decay=4.0):
    return sweep(hz(midi), hz(midi), dur, kind, vol, decay)


def frostfang_howl():
    return mix(sweep(260, 480, 0.55, "sine", 0.32, 2.8, 0.12),
               sweep(530, 950, 0.55, "tri", 0.12, 3.6, 0.15))


def make_sfx():
    sfx = {
        "frostfang_howl": frostfang_howl(),
        "jump": sweep(300, 640, 0.14, "tri", 0.45, 3.5),
        "land": mix(noise(0.09, 0.35, 8.0, 0.8), sweep(95, 60, 0.09, "sine", 0.5, 6.0)),
        "slash": mix(noise(0.16, 0.28, 5.0, 0.35), sweep(1100, 280, 0.16, "sine", 0.3, 4.0)),
        "hit": mix(sweep(170, 70, 0.13, "square", 0.35, 5.0), noise(0.1, 0.3, 8.0, 0.4)),
        "hurt": sweep(420, 110, 0.3, "saw", 0.35, 3.0),
        "die": sweep(330, 55, 0.7, "saw", 0.4, 2.2),
        "flare": mix(sweep(380, 1250, 0.32, "sine", 0.4, 2.5),
                     sweep(1900, 2300, 0.32, "sine", 0.15, 3.0)),
        "pickup": seq(note(81, 0.06, "square", 0.25), note(88, 0.12, "square", 0.25, 5.0)),
        "checkpoint": seq(note(72, 0.1, "tri", 0.4), note(76, 0.1, "tri", 0.4),
                          note(79, 0.1, "tri", 0.4), note(84, 0.35, "tri", 0.4, 3.0)),
        "enemy_windup": sweep(110, 280, 0.55, "saw", 0.22, 0.8, attack=0.05),
        "lunge": mix(noise(0.22, 0.3, 4.0, 0.5), sweep(200, 90, 0.22, "square", 0.2, 4.0)),
        "enemy_die": mix(noise(0.3, 0.3, 5.0, 0.6), sweep(260, 50, 0.38, "square", 0.3, 3.0)),
        "reveal": mix(sweep(900, 1600, 0.45, "sine", 0.28, 2.0, attack=0.05),
                      sweep(1350, 1900, 0.45, "tri", 0.12, 2.5, attack=0.05)),
        "ui_click": sweep(700, 760, 0.06, "square", 0.2, 6.0),
        "deny": sweep(160, 130, 0.14, "square", 0.25, 5.0),
        "dash": mix(noise(0.2, 0.22, 4.0, 0.7), sweep(700, 250, 0.2, "sine", 0.18, 4.0)),
        "boss_roar": mix(sweep(120, 60, 1.0, "saw", 0.35, 1.2, attack=0.08),
                         noise(1.0, 0.25, 1.6, 0.85), sweep(90, 55, 1.0, "square", 0.2, 1.4)),
        "projectile": mix(sweep(520, 300, 0.22, "sine", 0.22, 3.0), noise(0.22, 0.1, 5.0, 0.6)),
        "shield_block": mix(sweep(1500, 900, 0.1, "square", 0.22, 7.0), noise(0.08, 0.3, 9.0, 0.2)),
        "shop_buy": seq(note(76, 0.06, "square", 0.25), note(83, 0.06, "square", 0.25), note(88, 0.18, "square", 0.25, 5.0)),
        "quest_complete": seq(note(67, 0.12, "tri", 0.4), note(72, 0.12, "tri", 0.4), note(76, 0.12, "tri", 0.4),
                              note(79, 0.12, "tri", 0.4), note(84, 0.5, "tri", 0.45, 2.2)),
        "chest_open": seq(sweep(180, 260, 0.14, "square", 0.22, 3.0), note(84, 0.1, "tri", 0.35),
                          note(88, 0.1, "tri", 0.35), note(91, 0.3, "tri", 0.35, 3.0)),
        "gate": mix(sweep(70, 45, 0.7, "square", 0.3, 1.8), noise(0.7, 0.28, 2.5, 0.9)),
        "ui_open": sweep(480, 820, 0.12, "tri", 0.25, 4.0),
        "level_clear": seq(note(67, 0.16, "tri", 0.4), note(71, 0.16, "tri", 0.4), note(74, 0.16, "tri", 0.4),
                           note(79, 0.16, "tri", 0.4), note(83, 0.16, "tri", 0.4), note(86, 0.9, "tri", 0.45, 1.6)),
        "fire_whoosh": mix(noise(0.35, 0.3, 3.0, 0.75), sweep(300, 120, 0.35, "saw", 0.12, 3.0)),
        "talk": sweep(300, 340, 0.04, "square", 0.1, 8.0),
    }
    for name, samples in sfx.items():
        write_wav(f"{OUT_SFX}/{name}.wav", samples)


def render_track(name, bpm, chords, pad_kind="tri", arp_kind="sine", arp_pattern=(0, 1, 2, 1, 2, 1, 0, 1),
                 arp_vol=0.09, pad_vol=0.075, bass_vol=0.2, bass_kind="sine", drums=False, arp_div=2, total_beats=32):
    """Loopable track. Notes wrap around the end so the loop has no click."""
    beat = 60.0 / bpm
    n = int(total_beats * beat * SR)
    buf = [0.0] * n

    def add(start_s, dur_s, midi, vol, kind, attack, release, decay=0.0):
        f = hz(midi)
        start = int(start_s * SR)
        phase = 0.0
        for i in range(int(dur_s * SR)):
            t = i / SR
            phase += f / SR
            e = min(1.0, t / attack) if attack > 0 else 1.0
            tail = dur_s - t
            if tail < release:
                e *= tail / release
            if decay:
                e *= math.exp(-decay * t)
            buf[(start + i) % n] += osc(kind, phase) * vol * e

    def hit(start_s, kind):
        start = int(start_s * SR)
        if kind == "kick":
            ph = 0.0
            for i in range(int(0.16 * SR)):
                t = i / SR
                ph += (110 - 70 * (t / 0.16)) / SR
                buf[(start + i) % n] += math.sin(2 * math.pi * ph) * 0.45 * math.exp(-18 * t)
        else:
            for i in range(int((0.09 if kind == "hat" else 0.14) * SR)):
                t = i / SR
                amp = 0.08 if kind == "hat" else 0.2
                buf[(start + i) % n] += random.uniform(-1, 1) * amp * math.exp(-(40 if kind == "hat" else 22) * t)

    per = total_beats // len(chords)
    for ci, (bass, pad, arp) in enumerate(chords):
        start = ci * per * beat
        length = per * beat
        add(start, length + 0.6, bass, bass_vol, bass_kind, 0.5, 0.6)
        for m in pad:
            add(start, length + 0.8, m, pad_vol, pad_kind, 0.9, 0.9)
        steps = int(per * arp_div)
        for k in range(steps):
            m = arp[arp_pattern[k % len(arp_pattern)] % len(arp)]
            add(start + k * beat / arp_div, beat * 1.4, m, arp_vol, arp_kind, 0.005, 0.2, decay=2.4)
    if drums:
        for b in range(total_beats):
            if b % 2 == 0:
                hit(b * beat, "kick")
            else:
                hit(b * beat, "snare")
            hit(b * beat + beat / 2, "hat")
    peak = max(abs(s) for s in buf) or 1.0
    write_wav(f"{OUT_MUSIC}/{name}.wav", [s * 0.7 / peak for s in buf])


def frost_music():
    render_track("frost", 66, [
        (38, [50, 57, 64], [81, 76, 74]), (41, [53, 60, 67], [79, 77, 72]),
        (34, [53, 57, 62], [77, 74, 69]), (36, [55, 62, 64], [76, 74, 67])],
        pad_kind="sine", arp_kind="tri", arp_pattern=(0, 2, 1, 2, 2, 1, 0, 2),
        arp_vol=0.065, bass_vol=0.13, arp_div=1)


def sky_music():
    render_track("sky", 78, [
        (48, [55, 62, 64], [79, 76, 74]), (45, [52, 59, 64], [76, 71, 79]),
        (41, [53, 57, 64], [77, 72, 81]), (43, [55, 60, 62], [74, 79, 72])],
        pad_kind="sine", arp_kind="tri", arp_pattern=(2, 1, 0, 1, 2, 0, 1, 0),
        arp_vol=0.06, pad_vol=0.07, bass_vol=0.12, arp_div=1)


def make_music():
    frost_music()
    sky_music()
    render_track("wilds", 80, [
        (45, [57, 60, 64], [69, 72, 76]), (41, [53, 57, 60], [65, 69, 72]),
        (48, [52, 55, 60], [67, 72, 76]), (43, [50, 55, 59], [67, 71, 74])])
    render_track("caverns", 64, [
        (38, [50, 53, 57], [74, 77, 81]), (34, [46, 50, 53], [70, 74, 77]),
        (41, [53, 57, 60], [72, 77, 81]), (36, [48, 52, 55], [72, 76, 79])],
        pad_kind="sine", arp_kind="tri", arp_pattern=(0, 2, 1, 2, 0, 1, 2, 1), arp_vol=0.1, pad_vol=0.09, arp_div=2)
    render_track("keep", 88, [
        (40, [52, 55, 59], [64, 67, 71]), (38, [50, 53, 57], [62, 65, 69]),
        (36, [48, 51, 55], [60, 63, 67]), (35, [47, 50, 54], [59, 62, 66])],
        pad_kind="saw", arp_kind="square", bass_kind="tri", arp_pattern=(0, 0, 1, 0, 2, 0, 1, 0), arp_vol=0.05, pad_vol=0.04, bass_vol=0.25)
    render_track("boss", 132, [
        (40, [52, 55, 59], [64, 67, 71]), (36, [48, 52, 55], [60, 64, 67]),
        (38, [50, 53, 57], [62, 65, 69]), (35, [47, 51, 54], [59, 63, 66])],
        pad_kind="saw", arp_kind="square", bass_kind="tri", arp_pattern=(0, 2, 1, 2, 0, 2, 1, 2), arp_vol=0.06,
        pad_vol=0.05, bass_vol=0.26, drums=True, arp_div=2, total_beats=32)
    render_track("sanctum", 72, [
        (43, [55, 59, 62], [67, 71, 74]), (40, [52, 55, 59], [64, 67, 71]),
        (38, [50, 54, 57], [62, 66, 69]), (45, [57, 61, 64], [69, 73, 76])],
        pad_kind="tri", arp_kind="sine", arp_pattern=(0, 1, 2, 1, 0, 2, 1, 2), arp_vol=0.1, pad_vol=0.085, bass_vol=0.22)


if __name__ == "__main__":
    make_sfx()
    make_music()
    print("audio generated")

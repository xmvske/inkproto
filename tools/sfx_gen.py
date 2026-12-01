#!/usr/bin/env python3
"""Procedural combat sound effects for the ink cultivation prototype.

Every sound is synthesised from scratch (oscillators, filtered noise, Karplus-Strong plucks,
inharmonic gong partials, a small Schroeder reverb). No samples, no licences to track.

    python tools/sfx_gen.py            # writes assets/sfx/*.wav (44.1 kHz, 16-bit mono)
    python tools/sfx_gen.py --list     # list the sounds

Requires only numpy. Tweak a recipe, re-run, and Godot re-imports the changed .wav.
The palette leans "wuxia": blade whooshes and jade-bright rings, wet ink splats,
war drums (堂鼓), a bronze gong (锣) for the boss, guqin-like plucks for the UI.
"""
import os
import sys
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sfx")
rng = np.random.default_rng(20261130)


# --- building blocks ------------------------------------------------------------------

def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def noise(dur):
    return rng.uniform(-1.0, 1.0, int(dur * SR))


def env(dur, attack=0.005, decay=None, curve=4.0, hold=0.0):
    """Attack ramp, optional hold, then exponential-ish decay to silence at `dur`."""
    t = t_axis(dur)
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    d_start = attack + hold
    d_len = (decay if decay is not None else dur - d_start)
    d = np.clip((t - d_start) / max(d_len, 1e-4), 0, 1)
    return a * (1 - d) ** curve


def sweep_sine(f0, f1, dur, shape=1.0):
    t = t_axis(dur)
    k = (t / dur) ** shape
    f = f0 + (f1 - f0) * k
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def biquad(x, kind, f, q=0.707):
    """RBJ biquad. `f` may be a scalar or a per-sample array (swept filter, updated every 64 samples)."""
    f = np.broadcast_to(np.asarray(f, dtype=float), x.shape)
    y = np.zeros_like(x)
    x1 = x2 = y1 = y2 = 0.0
    b0 = b1 = b2 = a1 = a2 = 0.0
    for i in range(len(x)):
        if i % 64 == 0:
            w = 2 * np.pi * min(f[i], SR * 0.45) / SR
            cw, sw = np.cos(w), np.sin(w)
            al = sw / (2 * q)
            if kind == "lp":
                b0, b1, b2 = (1 - cw) / 2, 1 - cw, (1 - cw) / 2
            elif kind == "hp":
                b0, b1, b2 = (1 + cw) / 2, -(1 + cw), (1 + cw) / 2
            else:  # band-pass, constant peak gain
                b0, b1, b2 = al, 0.0, -al
            a0 = 1 + al
            a1, a2 = -2 * cw / a0, (1 - al) / a0
            b0, b1, b2 = b0 / a0, b1 / a0, b2 / a0
        xi = x[i]
        yi = b0 * xi + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, xi, y1, yi
        y[i] = yi
    return y


def lin(a, b, dur):
    return np.linspace(a, b, int(dur * SR))


def pad(x, dur):
    n = int(dur * SR)
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def mix(*parts, dur=None):
    n = max(len(p) for p in parts) if dur is None else int(dur * SR)
    out = np.zeros(n)
    for p in parts:
        out[: min(n, len(p))] += p[:n]
    return out


def at(x, start, total):
    """Place x at `start` seconds inside a buffer of `total` seconds."""
    out = np.zeros(int(total * SR))
    s = int(start * SR)
    e = min(len(out), s + len(x))
    out[s:e] += x[: e - s]
    return out


def tail(x, frac=0.2):
    """Fade the last `frac` of a sound to zero so nothing is cut off with a click."""
    n = max(1, int(len(x) * frac))
    x = x.copy()
    x[-n:] *= np.linspace(1, 0, n) ** 2
    return x


def ring(freqs, dur, decays, amps=None, detune=0.0):
    """Sum of decaying sine partials (metal, jade, gong)."""
    t = t_axis(dur)
    out = np.zeros_like(t)
    amps = amps or [1.0] * len(freqs)
    for f, d, a in zip(freqs, decays, amps):
        ff = f * (1 + detune * rng.uniform(-1, 1))
        out += a * np.sin(2 * np.pi * ff * t + rng.uniform(0, 6.28)) * np.exp(-t / d)
    return tail(out)


def pluck(freq, dur, bright=0.5, damp=0.996):
    """Karplus-Strong string: a guqin-ish pluck."""
    n = int(dur * SR)
    p = int(SR / freq)
    buf = rng.uniform(-1, 1, p)
    buf = biquad(buf, "lp", 800 + 6000 * bright)
    out = np.zeros(n)
    for i in range(n):
        v = buf[i % p]
        out[i] = v
        buf[i % p] = damp * 0.5 * (v + buf[(i + 1) % p])
    return out * env(dur, 0.002, curve=1.5)


def drum(f0=110, f1=55, dur=0.6, skin=0.35):
    """War drum (堂鼓): pitch-dropping body + skin slap."""
    body = sweep_sine(f0, f1, dur, 0.35) * env(dur, 0.002, curve=3)
    slap = biquad(noise(0.08), "bp", 900, 1.2) * env(0.08, 0.001, curve=3) * skin * 3
    return mix(body, slap, dur=dur)


def gong(f=180, dur=3.0, glide=0.06):
    """Bronze gong (锣): inharmonic partials with a slight downward pitch glide + soft mallet thump."""
    t = t_axis(dur)
    ratios = [1.0, 1.52, 2.09, 2.71, 3.36, 4.17, 5.43]
    out = np.zeros_like(t)
    for k, r in enumerate(ratios):
        ff = f * r * (1 - glide * (1 - np.exp(-t / 0.4)))
        ph = 2 * np.pi * np.cumsum(ff) / SR
        swell = 1 - np.exp(-t / (0.02 + 0.05 * k))     # higher partials bloom slightly later
        out += np.sin(ph) * np.exp(-t / (dur * (0.5 / (1 + 0.35 * k)))) * swell / (1 + 0.5 * k)
    thump = biquad(noise(0.1), "lp", 400) * env(0.1, 0.001, curve=3) * 0.8
    return tail(mix(out, thump, dur=dur), 0.35)


def whoosh(dur, f0, f1, q=1.4, shape=1.0):
    fc = f0 + (f1 - f0) * (t_axis(dur) / dur) ** shape
    return biquad(noise(dur), "bp", fc, q) * np.sin(np.pi * np.clip(t_axis(dur) / dur, 0, 1)) ** 1.5


def splat(dur=0.25, f=1400, drops=10):
    """Wet ink splat: a filtered burst plus little droplet blips."""
    base = biquad(noise(dur), "lp", lin(f * 2, f * 0.4, dur)) * env(dur, 0.001, curve=3)
    out = base.copy()
    for _ in range(drops):
        d = 0.03
        blip = sweep_sine(rng.uniform(600, 1800), rng.uniform(200, 500), d) * env(d, 0.001, curve=2)
        out += at(blip * rng.uniform(0.1, 0.3), rng.uniform(0.01, dur * 0.8), dur)
    return out


def reverb(x, wet=0.25, room=0.8, tail=1.0):
    """Tiny Schroeder reverb (4 combs + 2 all-passes) for the big, oppressive sounds."""
    x = np.concatenate([x, np.zeros(int(tail * SR))])
    combs = [1557, 1617, 1491, 1422]
    y = np.zeros_like(x)
    for c in combs:
        buf = np.zeros_like(x)
        g = room * 0.84
        for i in range(len(x)):
            buf[i] = x[i] + (g * buf[i - c] if i >= c else 0.0)
        y += buf
    y /= len(combs)
    for a in [225, 556]:
        out = np.zeros_like(y)
        g = 0.5
        for i in range(len(y)):
            d = out[i - a] if i >= a else 0.0
            xd = y[i - a] if i >= a else 0.0
            out[i] = -g * y[i] + xd + g * d
        y = out
    return x * (1 - wet) + y * wet


def sat(x, drive=2.0):
    return np.tanh(x * drive) / np.tanh(drive)


# --- recipes ------------------------------------------------------------------------------

def sword_swing():                      # quick blade flick
    w = whoosh(0.2, 900, 4200, 1.8, 0.7)
    shing = ring([2650, 3980, 5230], 0.2, [0.05, 0.04, 0.03], [0.25, 0.15, 0.1])
    return mix(w, shing)


def sword_fly():                        # 流云剑法: a flying sword leaves with a bright "shing"
    w = whoosh(0.32, 1800, 5200, 2.0, 0.5) * 0.9
    shing = ring([3150, 4720, 6180, 7890], 0.4, [0.12, 0.09, 0.06, 0.04], [0.35, 0.25, 0.15, 0.08], 0.003)
    return mix(w, shing * env(0.4, 0.004, curve=1))


def hit_slash():                        # blade bites a beast
    crack = biquad(noise(0.06), "bp", 2600, 1.0) * env(0.06, 0.001, curve=3) * 1.2
    body = sweep_sine(220, 90, 0.12) * env(0.12, 0.001, curve=2) * 0.7
    return mix(crack, body, splat(0.18, 1600, 5) * 0.6)


def fist_swing():                       # 崩山拳 wind-up
    return whoosh(0.18, 300, 1100, 1.2, 0.6) * 1.2


def fist_hit():                         # heavy fist shadow impact
    body = sweep_sine(170, 45, 0.3, 0.4) * env(0.3, 0.001, curve=2.5) * 1.3
    click = biquad(noise(0.02), "hp", 2500) * env(0.02, 0.0005, curve=2) * 0.7
    crunch = biquad(noise(0.12), "bp", 700, 0.9) * env(0.12, 0.001, curve=3) * 0.8
    return sat(mix(body, click, crunch), 2.5)


def dash():                             # 闪避: airy step + cloth flap
    w = whoosh(0.3, 600, 2600, 1.0, 0.4)
    flap = biquad(noise(0.3), "bp", 450, 2.0) * (0.5 + 0.5 * np.sin(2 * np.pi * 26 * t_axis(0.3))) * env(0.3, 0.02, curve=2)
    return mix(w, flap * 0.6)


def burst():                            # 泼墨乾坤: ink explodes outward
    d = 1.6
    sub = sweep_sine(95, 28, d, 0.4) * env(d, 0.003, curve=2.5) * 1.1
    crash = biquad(noise(d), "lp", lin(5000, 300, d)) * env(d, 0.002, curve=3) * 0.9
    s = splat(0.9, 1200, 26) * 0.8
    shimmer = ring([523, 784, 1046, 1568], d, [0.6, 0.5, 0.4, 0.3], [0.12, 0.1, 0.08, 0.05])
    return reverb(sat(mix(sub, crash, s, shimmer), 1.8), 0.25, 0.75, 0.6)


def enemy_die():                        # ink beast dissolves: wet poof + falling blip
    poof = biquad(noise(0.4), "lp", lin(2200, 200, 0.4)) * env(0.4, 0.004, curve=2.5)
    blip = sweep_sine(700, 160, 0.25, 0.6) * env(0.25, 0.002, curve=2) * 0.4
    return mix(poof, blip, splat(0.3, 1000, 8) * 0.5)


def player_hurt():                      # dull body blow + dissonant sting
    thud = sweep_sine(140, 60, 0.2) * env(0.2, 0.001, curve=2) * 1.2
    sting = (np.sin(2 * np.pi * 466 * t_axis(0.25)) + np.sin(2 * np.pi * 494 * t_axis(0.25))) * env(0.25, 0.002, curve=3) * 0.25
    grit = biquad(noise(0.1), "bp", 1200, 1.0) * env(0.1, 0.001, curve=3) * 0.6
    return sat(mix(thud, sting, grit), 1.6)


def coin():                             # spirit stone pick-up: two jade chimes
    a = ring([1568, 3920, 6270], 0.35, [0.2, 0.08, 0.05], [0.5, 0.15, 0.08])
    b = ring([2093, 5230, 8370], 0.45, [0.25, 0.09, 0.05], [0.5, 0.15, 0.08])
    return mix(a, at(b, 0.07, 0.52)) * 0.8


def breakthrough():                     # 突破: pentatonic rise + gong bloom
    notes = [392, 440, 523, 587, 659, 784]
    out = np.zeros(int(2.6 * SR))
    for i, f in enumerate(notes):
        out += at(pluck(f, 1.2, 0.7) * 0.5, i * 0.09, 2.6)
    out += at(gong(260, 2.0, 0.02) * 0.5, 0.5, 2.6)
    return reverb(out, 0.3, 0.8, 0.8)


def wave_start():                       # two war-drum hits announce a wave
    return mix(drum(120, 60, 0.6), at(drum(110, 55, 0.7) * 1.1, 0.22, 0.95))


def boss_drums():                       # boss intro: drum roll building into a gong
    total = 2.4
    out = np.zeros(int(total * SR))
    times = [0.0, 0.32, 0.56, 0.74, 0.86, 0.95, 1.03, 1.1]
    for i, tt in enumerate(times):
        out += at(drum(100 + i * 3, 50, 0.5) * (0.6 + i * 0.07), tt, total)
    out += at(gong(150, 1.8, 0.08) * 0.9, 1.2, total)
    return reverb(sat(out, 1.4), 0.3, 0.85, 1.0)


def boss_roar():                        # 狰 roar: growling sawtooth through moving formants
    d = 1.6
    t = t_axis(d)
    f = 62 + 14 * np.sin(2 * np.pi * 5.5 * t) * (t / d) + 20 * np.sin(np.pi * t / d)
    saw = 2 * ((np.cumsum(f) / SR) % 1.0) - 1
    src = saw + 0.6 * noise(d)
    f1 = biquad(src, "bp", 380 + 220 * np.sin(np.pi * t / d), 3.0)
    f2 = biquad(src, "bp", 1050 + 300 * np.sin(np.pi * t / d), 4.0) * 0.6
    growl = (f1 + f2) * env(d, 0.25, curve=1.4) * (0.7 + 0.3 * np.sin(2 * np.pi * 23 * t))
    sub = sweep_sine(55, 40, d) * env(d, 0.3, curve=1.5) * 0.5
    return reverb(sat(mix(growl * 2.2, sub), 2.2), 0.3, 0.8, 0.8)


def boss_charge_warn():                 # 冲撞 telegraph: rising tense tone
    d = 0.9
    t = t_axis(d)
    tone = sweep_sine(180, 520, d, 1.6) * (0.6 + 0.4 * np.sin(2 * np.pi * 14 * t))
    hoof = mix(*(at(drum(90, 50, 0.25) * 0.7, x, d) for x in (0.0, 0.3, 0.55, 0.75)))
    return mix(tone * env(d, 0.1, curve=0.6) * 0.5, hoof)


def boss_rush():                        # the charge itself: heavy rushing rumble
    d = 0.7
    rumble = biquad(noise(d), "lp", 260) * env(d, 0.02, curve=1.6) * 2.5
    w = whoosh(d, 400, 1600, 1.0, 0.5) * 0.7
    return sat(mix(rumble, w), 1.8)


def rain_warn():                        # 墨雨 telegraph: a high bright tick + drip
    tick = ring([2960, 4440], 0.18, [0.04, 0.03], [0.5, 0.3])
    drip = sweep_sine(1800, 600, 0.12, 0.5) * env(0.12, 0.002, curve=2) * 0.3
    return mix(tick, at(drip, 0.05, 0.2))


def rain_land():                        # an ink blob slaps the ground
    thump = sweep_sine(130, 55, 0.25) * env(0.25, 0.001, curve=2.5)
    return sat(mix(thump, splat(0.3, 1300, 10) * 1.1), 1.5)


def quake():                            # 震地 shockwave
    d = 1.0
    boom = sweep_sine(70, 28, d, 0.5) * env(d, 0.004, curve=2) * 1.3
    crack = biquad(noise(0.25), "bp", 500, 0.8) * env(0.25, 0.001, curve=3)
    rumble = biquad(noise(d), "lp", 150) * env(d, 0.05, curve=1.5) * 1.5
    return reverb(sat(mix(boom, crack, rumble), 2.0), 0.2, 0.7, 0.4)


def enrage():                           # 狂暴: gong crash with a growl underneath
    g = gong(140, 2.6, 0.12)
    r = pad(boss_roar(), 2.6) * 0.6
    return reverb(sat(mix(g * 1.1, r), 1.3), 0.25, 0.8, 0.6)


def boss_death():                       # 斩杀: boom, splash, then a long gong
    total = 3.4
    hit = burst()
    out = at(hit * 0.9, 0.0, total) + at(gong(110, 2.8, 0.05), 0.35, total)
    return reverb(out, 0.25, 0.85, 0.6)


def ui_click():                         # guqin-like pluck for buttons
    return pluck(330, 0.35, 0.4, 0.993) * 0.8


def ui_open():                          # menu / shop opens: two soft plucks
    return mix(pluck(262, 0.6, 0.35), at(pluck(392, 0.6, 0.35) * 0.8, 0.06, 0.66)) * 0.7


SOUNDS = {
    "sword_swing": sword_swing, "sword_fly": sword_fly, "hit_slash": hit_slash,
    "fist_swing": fist_swing, "fist_hit": fist_hit, "dash": dash, "burst": burst,
    "enemy_die": enemy_die, "player_hurt": player_hurt, "coin": coin, "breakthrough": breakthrough,
    "wave_start": wave_start, "boss_drums": boss_drums, "boss_roar": boss_roar,
    "boss_charge_warn": boss_charge_warn, "boss_rush": boss_rush, "rain_warn": rain_warn,
    "rain_land": rain_land, "quake": quake, "enrage": enrage, "boss_death": boss_death,
    "ui_click": ui_click, "ui_open": ui_open,
}


def write_wav(name, x, peak=0.89):
    x = np.asarray(x, dtype=float)
    fade = min(len(x), int(0.01 * SR))
    x[-fade:] *= np.linspace(1, 0, fade)        # no click at the tail
    m = np.max(np.abs(x)) or 1.0
    pcm = np.int16(np.clip(x / m * peak, -1, 1) * 32767)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    return path, len(pcm) / SR


if __name__ == "__main__":
    if "--list" in sys.argv:
        print("\n".join(SOUNDS))
        sys.exit()
    only = [a for a in sys.argv[1:] if not a.startswith("-")]
    os.makedirs(OUT, exist_ok=True)
    for name, fn in SOUNDS.items():
        if only and name not in only:
            continue
        path, dur = write_wav(name, fn())
        print(f"{name:18s} {dur:5.2f}s  {os.path.relpath(path)}")

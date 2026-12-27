# -*- coding: utf-8 -*-
"""
V4.0 Wave 4A Japanese Traditional Dynamic BGM Synthesizer.
Pure Python + NumPy + ffmpeg (libvorbis 96kbps stereo .ogg).
Uses Karplus-Strong physical plucking (Koto / Shamisen), breathy Shakuhachi flute,
resonant Taiko drums, delicate Furin wind chimes, warm ambient pad & FFT stereo reverb.
Wrap-around tail mixing guarantees 100% seamless loop transitions with zero clicks.

Outputs (<= 4.5 MB total):
  assets/audio/bgm/bgm_title_map.ogg      (84 BPM, ~45.7s, Yo scale)
  assets/audio/bgm/bgm_battle_normal.ogg  (128 BPM, ~37.5s, Yo scale)
  assets/audio/bgm/bgm_battle_boss.ogg    (144 BPM, ~40.0s, Miyako-bushi scale)
  assets/audio/bgm/bgm_campfire_shop.ogg  (76 BPM, ~37.9s, Warm Yo scale)
"""

import math
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "audio" / "bgm"
OUT_DIR.mkdir(parents=True, exist_ok=True)

SR = 44100
TAIL_SEC = 4.0


def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def karplus_strong(freq: float, dur: float, rng: np.random.Generator, decay: float = 0.996,
                   brightness: float = 0.50, pick_pos: float = 0.18, bachi_noise: float = 0.0) -> np.ndarray:
    """Physically modeled plucked string (Koto / Shamisen) via fractional delay KS loop."""
    n_out = max(1, int(dur * SR))
    period = max(2, int(round(SR / max(35.0, freq))))
    # Initial shaped excitation (soft low-passed noise burst with comb pluck-position filter)
    exc = rng.uniform(-1.0, 1.0, period).astype(np.float32)
    # Soften excitation so strings sound warm & wooden rather than harsh digital buzz
    kernel_w = 5 if bachi_noise < 0.15 else 3
    exc = np.convolve(exc, np.ones(kernel_w, dtype=np.float32) / kernel_w, mode="same")
    shift = max(1, int(period * pick_pos))
    exc = exc - 0.65 * np.roll(exc, shift)
    exc /= max(1e-5, float(np.max(np.abs(exc))))

    # Vectorized block synthesis using delay-line recurrence
    out = np.zeros(n_out, dtype=np.float32)
    buf = exc.copy()
    idx = 0
    b0 = brightness
    b1 = 1.0 - brightness
    # Fast enough via Python chunk? No, period ~50-300 -> synthesize in numpy via feedback buffer
    # Since KS is autoregressive by `period`, generate in slices of `period` samples using pure NumPy!
    pos = 0
    prev_end = float(buf[-1])
    while pos < n_out:
        seg_len = min(period, n_out - pos)
        cur = buf[:seg_len]
        out[pos:pos + seg_len] = cur
        # Filter entire period in one vectorized pass: y[n] = decay * (b0 * buf[n] + b1 * buf[n-1])
        rolled = np.empty_like(buf)
        rolled[0] = prev_end
        rolled[1:] = buf[:-1]
        prev_end = float(buf[-1])
        buf = decay * (b0 * buf + b1 * rolled)
        pos += seg_len

    # Add Shamisen ivory-plectrum (bachi) percussive snap at attack
    if bachi_noise > 0.0:
        snap_n = min(n_out, int(0.018 * SR))
        snap_t = np.arange(snap_n, dtype=np.float32) / SR
        snap = rng.normal(0.0, 1.0, snap_n).astype(np.float32) * np.exp(-snap_t * 220.0)
        # Mild resonant body ping
        snap += 0.55 * np.sin(2.0 * np.pi * (freq * 2.4 + 340.0) * snap_t) * np.exp(-snap_t * 140.0)
        out[:snap_n] += bachi_noise * snap

    # Gentle attack & release envelope to eliminate clicks
    att_n = min(n_out, int(0.004 * SR))
    if att_n > 1:
        out[:att_n] *= np.linspace(0.0, 1.0, att_n, dtype=np.float32)
    rel_n = min(n_out, int(0.06 * SR))
    if rel_n > 1:
        out[-rel_n:] *= np.linspace(1.0, 0.0, rel_n, dtype=np.float32)
    return out


def synth_shakuhachi(freq: float, dur: float, rng: np.random.Generator,
                     breath: float = 0.16, vibrato_hz: float = 5.1, vib_depth: float = 0.009) -> np.ndarray:
    """Expressive Japanese bamboo flute with breathy chiff, delayed vibrato & warm harmonics."""
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR

    # Delayed natural vibrato & subtle upward meri/kari scoop at onset
    vib_env = np.clip((t - 0.14) / 0.25, 0.0, 1.0)
    scoop = -0.022 * np.exp(-t * 14.0)
    inst_freq = freq * (1.0 + scoop + vib_depth * vib_env * np.sin(2.0 * np.pi * vibrato_hz * t))
    phase = 2.0 * np.pi * np.cumsum(inst_freq) / SR

    tone = (
        0.72 * np.sin(phase)
        + 0.20 * np.sin(2.0 * phase + 0.3)
        + 0.08 * np.sin(3.0 * phase + 0.8)
    ).astype(np.float32)

    # Soft breath noise filtered around fundamental & airy upper edge via FFT bandpass
    noise = rng.normal(0.0, 1.0, n).astype(np.float32)
    freqs_fft = np.fft.rfftfreq(n, 1.0 / SR)
    spec = np.fft.rfft(noise)
    bp = np.exp(-0.5 * ((freqs_fft - freq * 1.15) / max(180.0, freq * 0.45)) ** 2)
    bp += 0.45 * np.exp(-0.5 * ((freqs_fft - 2200.0) / 750.0) ** 2)
    airy = np.fft.irfft(spec * bp, n=n).astype(np.float32)
    airy /= max(1e-5, float(np.max(np.abs(airy))))

    # Chiff accent right at start + smooth breath envelope
    chiff = np.exp(-t * 18.0) * 1.4 + 0.65
    att = np.clip(t / min(0.11, dur * 0.28), 0.0, 1.0) ** 0.85
    rel = np.clip((dur - t) / min(0.24, dur * 0.35), 0.0, 1.0) ** 1.15
    env = att * rel
    return (tone * env + breath * airy * chiff * env).astype(np.float32)


def synth_taiko(big: bool, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Resonant Japanese Taiko drum: O-daiko (deep thunder) or Shime-daiko (crisp rim)."""
    dur = 0.72 if big else 0.24
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    if big:
        f_start, f_end, drop_rate, amp_decay = 138.0, 56.0, 16.0, 5.2
        hit_snap = 0.34
    else:
        f_start, f_end, drop_rate, amp_decay = 310.0, 148.0, 28.0, 15.0
        hit_snap = 0.42

    inst_f = f_end + (f_start - f_end) * np.exp(-t * drop_rate)
    phase = 2.0 * np.pi * np.cumsum(inst_f) / SR
    body = np.sin(phase) + (0.28 if big else 0.35) * np.sin(1.58 * phase)

    noise = rng.normal(0.0, 1.0, n).astype(np.float32) * np.exp(-t * (65.0 if big else 135.0))
    # Gentle low-pass on noise so skin thump feels woody
    k = 11 if big else 5
    noise = np.convolve(noise, np.ones(k, dtype=np.float32) / k, mode="same")

    sig = (body * np.exp(-t * amp_decay) + hit_snap * noise) * vel
    return np.tanh(sig * 1.25).astype(np.float32)


def synth_wind_chime(freq: float, dur: float = 2.4) -> np.ndarray:
    """Delicate Kyoto glass Furin wind chime with shimmering inharmonic overtones."""
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float32) / SR
    partials = [(1.0, 0.55, 1.7), (2.76, 0.26, 3.0), (5.04, 0.14, 4.6)]
    sig = np.zeros(n, dtype=np.float32)
    for ratio, amp, dec in partials:
        sig += amp * np.sin(2.0 * np.pi * freq * ratio * t) * np.exp(-t * dec)
    att_n = min(n, int(0.003 * SR))
    sig[:att_n] *= np.linspace(0.0, 1.0, att_n, dtype=np.float32)
    return sig


def synth_pad(freqs: list[float], dur: float, warm_cutoff: float = 1100.0) -> np.ndarray:
    """Warm airy drone/chord bed for Kyoto atmosphere (zero-FFT low-memory synthesis)."""
    n = max(1, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    sig = np.zeros(n, dtype=np.float32)
    for f in freqs:
        h2_gain = 0.22 / (1.0 + (2.0 * f / warm_cutoff) ** 2)
        h3_gain = 0.10 / (1.0 + (3.0 * f / warm_cutoff) ** 2)
        sig += 0.50 * np.sin(2.0 * np.pi * f * t)
        sig += h2_gain * np.sin(2.0 * np.pi * (f * 1.0025) * t + 0.7)
        sig += h3_gain * np.sin(2.0 * np.pi * (f * 2.0) * t + 1.2)
    sig /= max(1.0, len(freqs) * 0.7)
    att = np.clip(t / min(0.85, dur * 0.25), 0.0, 1.0)
    rel = np.clip((dur - t) / min(1.05, dur * 0.28), 0.0, 1.0)
    env = 0.5 - 0.5 * np.cos(np.pi * att * rel)
    return (sig * env).astype(np.float32)


def add_stereo(mix_l: np.ndarray, mix_r: np.ndarray, sig: np.ndarray,
               start_sec: float, gain: float = 1.0, pan: float = 0.0) -> None:
    """Mix mono signal into stereo buffers with constant-power panning (-1 left .. +1 right)."""
    idx = int(round(start_sec * SR))
    if idx < 0 or idx >= len(mix_l):
        return
    end = min(len(mix_l), idx + len(sig))
    seg = sig[:end - idx]
    ang = (np.clip(pan, -1.0, 1.0) + 1.0) * (math.pi * 0.25)
    gl = gain * math.cos(ang)
    gr = gain * math.sin(ang)
    mix_l[idx:end] += seg * gl
    mix_r[idx:end] += seg * gr


def apply_fft_reverb(dry_l: np.ndarray, dry_r: np.ndarray, rng: np.random.Generator,
                     rt60: float = 1.6, wet: float = 0.22) -> tuple[np.ndarray, np.ndarray]:
    """Lush stereo FFT convolution reverb mimicking a wooden Kyoto temple hall."""
    ir_n = int(min(2.6, rt60 * 1.15) * SR)
    t = np.arange(ir_n, dtype=np.float32) / SR
    decay = np.exp(-6.9 * t / max(0.3, rt60))
    # Gentle pre-delay + early reflection warmth
    pre_n = int(0.018 * SR)
    decay[:pre_n] = 0.0

    ir_l = rng.normal(0.0, 1.0, ir_n).astype(np.float32) * decay
    ir_r = rng.normal(0.0, 1.0, ir_n).astype(np.float32) * decay
    # Low-pass IR so reverb tail feels silky & wooden (never metallic hiss)
    ir_l = np.convolve(ir_l, np.ones(7, dtype=np.float32) / 7.0, mode="same")
    ir_r = np.convolve(ir_r, np.ones(7, dtype=np.float32) / 7.0, mode="same")
    ir_l /= max(1e-5, float(np.sqrt(np.sum(ir_l ** 2))))
    ir_r /= max(1e-5, float(np.sqrt(np.sum(ir_r ** 2))))

    total = len(dry_l)
    fft_n = 1 << int(math.ceil(math.log2(total + ir_n)))
    wet_l = np.fft.irfft(np.fft.rfft(dry_l, fft_n) * np.fft.rfft(ir_l, fft_n), fft_n)[:total].astype(np.float32)
    wet_r = np.fft.irfft(np.fft.rfft(dry_r, fft_n) * np.fft.rfft(ir_r, fft_n), fft_n)[:total].astype(np.float32)
    return (dry_l * (1.0 - wet * 0.35) + wet_l * wet,
            dry_r * (1.0 - wet * 0.35) + wet_r * wet)


def finalize_seamless_loop(buf_l: np.ndarray, buf_r: np.ndarray, loop_sec: float,
                           rng: np.random.Generator, rt60: float = 1.6, wet: float = 0.22) -> tuple[np.ndarray, np.ndarray]:
    """Apply reverb, fold tail cleanly onto start for seamless loop, normalize to -1.5 dBFS."""
    rev_l, rev_r = apply_fft_reverb(buf_l, buf_r, rng, rt60=rt60, wet=wet)
    loop_n = int(round(loop_sec * SR))
    out_l = rev_l[:loop_n].copy()
    out_r = rev_r[:loop_n].copy()
    tail_n = min(len(rev_l) - loop_n, loop_n)
    if tail_n > 0:
        out_l[:tail_n] += rev_l[loop_n:loop_n + tail_n]
        out_r[:tail_n] += rev_r[loop_n:loop_n + tail_n]

    # Tiny 12ms boundary micro-crossfade ensures zero discontinuity clicks
    xf = min(int(0.012 * SR), loop_n // 16)
    alpha = np.linspace(0.0, 1.0, xf, dtype=np.float32)
    out_l[:xf] = out_l[:xf] * alpha + out_l[-xf:] * (1.0 - alpha)
    out_r[:xf] = out_r[:xf] * alpha + out_r[-xf:] * (1.0 - alpha)

    # Gentle DC removal + soft limiting + peak normalize to -1.5 dBFS (~0.84)
    out_l -= float(np.mean(out_l))
    out_r -= float(np.mean(out_r))
    out_l = np.tanh(out_l * 0.92)
    out_r = np.tanh(out_r * 0.92)
    peak = max(1e-5, float(max(np.max(np.abs(out_l)), np.max(np.abs(out_r)))))
    gain = 0.84 / peak
    return (out_l * gain, out_r * gain)


def write_ogg_vorbis(left: np.ndarray, right: np.ndarray, out_path: Path, bitrate: str = "96k") -> int:
    inter = np.empty(len(left) * 2, dtype=np.int16)
    inter[0::2] = np.clip(left * 32767.0, -32768, 32767).astype(np.int16)
    inter[1::2] = np.clip(right * 32767.0, -32768, 32767).astype(np.int16)

    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        wav_path = Path(tf.name)
    try:
        with wave.open(str(wav_path), "wb") as wf:
            wf.setnchannels(2)
            wf.setsampwidth(2)
            wf.setframerate(SR)
            wf.writeframes(inter.tobytes())
        cmd = [
            "ffmpeg", "-y", "-loglevel", "error",
            "-i", str(wav_path),
            "-c:a", "libvorbis", "-b:a", bitrate,
            "-ar", str(SR), "-ac", "2",
            str(out_path),
        ]
        res = subprocess.run(cmd, capture_output=True, text=True, check=False)
        if res.returncode != 0 or not out_path.exists():
            raise RuntimeError(f"ffmpeg failed for {out_path.name}: {res.stderr}")
    finally:
        if wav_path.exists():
            wav_path.unlink()
    return out_path.stat().st_size


# ============================================================
# 1. bgm_title_map.ogg — 晴空京都 (84 BPM, 16 bars = 45.71s, Yo D)
# ============================================================
def compose_title_map() -> tuple[np.ndarray, np.ndarray]:
    rng = np.random.default_rng(1001)
    beat = 60.0 / 84.0
    bars = 16
    loop_sec = bars * 4.0 * beat
    n = int(round((loop_sec + TAIL_SEC) * SR))
    L, R = np.zeros(n, np.float32), np.zeros(n, np.float32)

    # Yo scale in D: D(62) E(64) G(67) A(69) B(71) D(74) E(76) G(79) A(81)
    chords = [
        [50, 57, 62], [50, 57, 64], [55, 62, 67], [57, 64, 69],
        [50, 57, 62], [47, 54, 62], [55, 62, 67], [57, 64, 69],
    ]
    for bar in range(bars):
        bt = bar * 4.0 * beat
        ch = chords[bar % len(chords)]
        pad = synth_pad([midi_to_hz(m) for m in ch], 4.6 * beat, warm_cutoff=900.0)
        add_stereo(L, R, pad, bt, gain=0.22, pan=0.0)

        # Flowing Koto arpeggio pattern (8th notes)
        arp = [ch[0] + 12, ch[1] + 12, ch[2] + 12, ch[1] + 12,
               ch[0] + 12, ch[2] + 12, ch[1] + 24 if bar % 4 == 3 else ch[2] + 12, ch[1] + 12]
        for step, note in enumerate(arp):
            pan = -0.35 + 0.10 * step
            dur = 2.4 * beat if step % 4 == 0 else 1.5 * beat
            k_sig = karplus_strong(midi_to_hz(note), dur, rng, decay=0.9968, brightness=0.52, pick_pos=0.22)
            add_stereo(L, R, k_sig, bt + step * 0.5 * beat, gain=0.30 if step % 2 == 0 else 0.21, pan=pan)

    # Graceful Shakuhachi main melody over open sky
    melody = [
        (2.0, 74, 2.0), (4.0, 76, 1.5), (5.5, 79, 2.0), (8.0, 81, 3.0), (11.5, 79, 1.0),
        (12.5, 76, 1.5), (14.0, 74, 2.0), (18.0, 69, 2.0), (20.0, 71, 1.5), (21.5, 74, 2.5),
        (24.0, 76, 2.0), (26.0, 79, 2.0), (28.0, 81, 3.5), (34.0, 79, 2.0), (36.0, 76, 2.0),
        (38.0, 74, 1.5), (39.5, 71, 2.0), (42.0, 69, 2.0), (44.0, 71, 1.5), (45.5, 74, 2.5),
        (48.0, 76, 2.0), (50.0, 79, 1.5), (51.5, 76, 2.0), (54.0, 74, 2.5), (58.0, 69, 2.5), (61.0, 74, 2.6),
    ]
    for b_pos, midi_n, b_len in melody:
        fl = synth_shakuhachi(midi_to_hz(midi_n), b_len * beat, rng, breath=0.14, vibrato_hz=4.9, vib_depth=0.008)
        add_stereo(L, R, fl, b_pos * beat, gain=0.25, pan=0.12)

    # Shimmering Kyoto Furin wind chimes on airy downbeats
    for bar, note, pan in [(0, 86, -0.55), (3, 91, 0.55), (6, 88, -0.45), (9, 93, 0.45), (12, 86, -0.60), (15, 91, 0.50)]:
        add_stereo(L, R, synth_wind_chime(midi_to_hz(note), 2.8), (bar * 4.0 + 0.5) * beat, gain=0.14, pan=pan)

    # Subtle soft Taiko heartbeat at phrase starts
    for bar in [0, 4, 8, 12]:
        add_stereo(L, R, synth_taiko(True, 0.55, rng), bar * 4.0 * beat, gain=0.16, pan=0.0)

    return finalize_seamless_loop(L, R, loop_sec, rng, rt60=2.0, wet=0.28)


# ============================================================
# 2. bgm_battle_normal.ogg — 疾风拔刀 (128 BPM, 20 bars = 37.50s, Yo E)
# ============================================================
def compose_battle_normal() -> tuple[np.ndarray, np.ndarray]:
    rng = np.random.default_rng(2002)
    beat = 60.0 / 128.0
    bars = 20
    loop_sec = bars * 4.0 * beat
    n = int(round((loop_sec + TAIL_SEC) * SR))
    L, R = np.zeros(n, np.float32), np.zeros(n, np.float32)

    # Yo scale in E: E3(52) G3(55) A3(57) B3(59) D4(62) E4(64) G4(67) A4(69) B4(71) D5(74) E5(76)
    bass_roots = [40, 40, 43, 45, 40, 40, 47, 45]
    riff_a = [64, 64, 67, 64, 69, 67, 64, 62]
    riff_b = [64, 67, 71, 69, 67, 64, 62, 64]

    for bar in range(bars):
        bt = bar * 4.0 * beat
        root_m = bass_roots[bar % len(bass_roots)]
        # Driving Shamisen ostinato (8th notes with crisp accent)
        riff = riff_a if (bar % 4 < 2) else riff_b
        for step, note in enumerate(riff):
            if bar % 2 == 1 and step == 3:
                note += 5
            vel = 0.34 if step in [0, 3, 6] else 0.24
            sh = karplus_strong(midi_to_hz(note), 0.72 * beat, rng, decay=0.991, brightness=0.62, pick_pos=0.14, bachi_noise=0.22)
            add_stereo(L, R, sh, bt + step * 0.5 * beat, gain=vel, pan=-0.22 if step % 2 == 0 else 0.20)

        # Low plucked shamisen/bass pulse
        for st in [0.0, 1.5, 2.0, 3.5]:
            bs = karplus_strong(midi_to_hz(root_m), 0.9 * beat, rng, decay=0.994, brightness=0.45, pick_pos=0.20, bachi_noise=0.12)
            add_stereo(L, R, bs, bt + st * beat, gain=0.28, pan=0.0)

        # Energetic Taiko groove
        for st in [0.0, 2.0]:
            add_stereo(L, R, synth_taiko(True, 0.85, rng), bt + st * beat, gain=0.38, pan=0.0)
        for st in [1.0, 2.5, 3.0, 3.5]:
            if bar % 4 == 3 or st in [1.0, 3.0]:
                add_stereo(L, R, synth_taiko(False, 0.72 if st in [1.0, 3.0] else 0.50, rng), bt + st * beat, gain=0.26, pan=0.24 if st > 2 else -0.24)
        # Exciting turn-around double hit
        if bar % 4 == 3:
            add_stereo(L, R, synth_taiko(False, 0.65, rng), bt + 3.75 * beat, gain=0.24, pan=0.30)

        # Soft air pad on chord changes
        if bar % 2 == 0:
            p = synth_pad([midi_to_hz(root_m + 12), midi_to_hz(root_m + 19)], 8.2 * beat, warm_cutoff=1150.0)
            add_stereo(L, R, p, bt, gain=0.11, pan=0.0)

    # Heroic Shakuhachi lead melody (enters bar 4)
    lead = [
        (16, 76, 1.5), (17.5, 79, 1.0), (18.5, 81, 1.5), (20, 83, 2.0), (22, 81, 1.0), (23, 79, 1.0),
        (24, 76, 2.0), (26, 74, 1.0), (27, 76, 1.0), (28, 79, 3.0), (32, 81, 1.5), (33.5, 83, 1.0),
        (34.5, 86, 1.5), (36, 83, 1.5), (37.5, 81, 1.0), (38.5, 79, 1.5), (40, 76, 2.5), (44, 74, 1.5),
        (45.5, 76, 1.5), (48, 79, 1.5), (49.5, 81, 1.5), (52, 83, 2.0), (54, 79, 1.5), (56, 76, 3.5),
        (64, 71, 1.0), (65, 74, 1.0), (66, 76, 2.0), (68, 79, 2.0), (70, 76, 1.5), (72, 74, 1.5), (74, 76, 2.0),
    ]
    for b_pos, midi_n, b_len in lead:
        fl = synth_shakuhachi(midi_to_hz(midi_n), b_len * beat, rng, breath=0.17, vibrato_hz=5.4, vib_depth=0.010)
        add_stereo(L, R, fl, b_pos * beat, gain=0.27, pan=0.08)

    return finalize_seamless_loop(L, R, loop_sec, rng, rt60=1.25, wet=0.18)


# ============================================================
# 3. bgm_battle_boss.ogg — 银樱决战 (144 BPM, 24 bars = 40.00s, Miyako-bushi D)
# ============================================================
def compose_battle_boss() -> tuple[np.ndarray, np.ndarray]:
    rng = np.random.default_rng(3003)
    beat = 60.0 / 144.0
    bars = 24
    loop_sec = bars * 4.0 * beat
    n = int(round((loop_sec + TAIL_SEC) * SR))
    L, R = np.zeros(n, np.float32), np.zeros(n, np.float32)

    # Miyako-bushi (dramatic Hirajoshi / In-sen flavor) in D: D Eb G A Bb D Eb G A Bb
    roots = [38, 38, 39, 43, 38, 38, 46, 45]
    # Fast fiery Shamisen motif
    motif_1 = [62, 62, 63, 62, 67, 62, 69, 63]
    motif_2 = [70, 69, 67, 63, 62, 63, 67, 69]

    for bar in range(bars):
        bt = bar * 4.0 * beat
        rm = roots[bar % len(roots)]
        # Heavy menacing Miyako-bushi low pad
        if bar % 2 == 0:
            pd = synth_pad([midi_to_hz(rm + 12), midi_to_hz(rm + 19), midi_to_hz(rm + (13 if bar % 8 == 2 else 24))],
                           8.3 * beat, warm_cutoff=1350.0)
            add_stereo(L, R, pd, bt, gain=0.18, pan=0.0)

        # Rapid shamisen assault
        mot = motif_1 if (bar % 4 < 2) else motif_2
        for step, note in enumerate(mot):
            vel = 0.36 if step in [0, 4, 6] else 0.25
            sh = karplus_strong(midi_to_hz(note), 0.60 * beat, rng, decay=0.989, brightness=0.68, pick_pos=0.12, bachi_noise=0.30)
            add_stereo(L, R, sh, bt + step * 0.5 * beat, gain=vel, pan=-0.28 if step % 2 == 0 else 0.28)
            # Double-time 16th flam during climax bars (bars 12..23)
            if bar >= 12 and step in [3, 7]:
                sh2 = karplus_strong(midi_to_hz(note + 12), 0.34 * beat, rng, decay=0.985, brightness=0.72, pick_pos=0.10, bachi_noise=0.32)
                add_stereo(L, R, sh2, bt + (step * 0.5 + 0.25) * beat, gain=0.22, pan=0.38)

        # Thunderous Taiko barrage
        for st in [0.0, 1.5, 2.0]:
            add_stereo(L, R, synth_taiko(True, 0.96 if st == 0.0 else 0.80, rng), bt + st * beat, gain=0.44, pan=0.0)
        for st in [0.5, 1.0, 2.5, 3.0, 3.5]:
            if st in [1.0, 3.0] or bar % 2 == 1:
                add_stereo(L, R, synth_taiko(False, 0.82 if st in [1.0, 3.0] else 0.58, rng), bt + st * beat, gain=0.30, pan=-0.32 if st < 2 else 0.32)
        if bar % 4 == 3:
            for s16 in [3.25, 3.50, 3.75]:
                add_stereo(L, R, synth_taiko(False, 0.78, rng), bt + s16 * beat, gain=0.28, pan=0.0)

        # Aggressive low Koto bass octave strike
        bs = karplus_strong(midi_to_hz(rm), 1.4 * beat, rng, decay=0.995, brightness=0.50, pick_pos=0.18, bachi_noise=0.20)
        add_stereo(L, R, bs, bt, gain=0.34, pan=0.0)
        add_stereo(L, R, bs, bt + 2.0 * beat, gain=0.28, pan=0.0)

    # Fierce soaring Shakuhachi boss duel theme
    boss_mel = [
        (8, 74, 2.0), (10, 75, 1.0), (11, 79, 2.0), (13, 81, 3.0),
        (16, 82, 2.0), (18, 81, 1.0), (19, 79, 1.5), (20.5, 75, 1.5), (22, 74, 2.0),
        (24, 79, 2.0), (26, 81, 1.5), (27.5, 82, 1.5), (29, 86, 3.0),
        (32, 87, 1.5), (33.5, 86, 1.5), (35, 82, 1.5), (36.5, 81, 1.5), (38, 79, 2.0),
        (48, 74, 1.5), (49.5, 79, 1.5), (51, 82, 2.0), (53, 81, 1.5), (54.5, 79, 1.5),
        (56, 75, 2.0), (58, 74, 1.5), (59.5, 69, 2.5),
        (64, 74, 1.5), (65.5, 75, 1.5), (67, 79, 1.5), (68.5, 81, 1.5), (70, 82, 2.0),
        (72, 86, 3.0), (76, 81, 2.0), (78, 79, 2.0), (80, 74, 4.0), (88, 75, 2.0), (90, 74, 4.0),
    ]
    for b_pos, midi_n, b_len in boss_mel:
        fl = synth_shakuhachi(midi_to_hz(midi_n), b_len * beat, rng, breath=0.20, vibrato_hz=5.8, vib_depth=0.012)
        add_stereo(L, R, fl, b_pos * beat, gain=0.31, pan=0.05)

    return finalize_seamless_loop(L, R, loop_sec, rng, rt60=1.45, wet=0.22)


# ============================================================
# 4. bgm_campfire_shop.ogg — 夜樱茶室 (76 BPM, 12 bars = 37.89s, Warm Yo G)
# ============================================================
def compose_campfire_shop() -> tuple[np.ndarray, np.ndarray]:
    rng = np.random.default_rng(4004)
    beat = 60.0 / 76.0
    bars = 12
    loop_sec = bars * 4.0 * beat
    n = int(round((loop_sec + TAIL_SEC) * SR))
    L, R = np.zeros(n, np.float32), np.zeros(n, np.float32)

    # Warm gentle Yo scale in G: G(55) A(57) C(60) D(62) E(64) G(67) A(69) B(71) D(74)
    chords = [
        [55, 62, 67], [52, 59, 64], [48, 55, 62], [50, 57, 62],
        [55, 62, 69], [52, 59, 67],
    ]
    for bar in range(bars):
        bt = bar * 4.0 * beat
        ch = chords[bar % len(chords)]
        pad = synth_pad([midi_to_hz(m) for m in ch], 4.8 * beat, warm_cutoff=680.0)
        add_stereo(L, R, pad, bt, gain=0.24, pan=0.0)

        # Gentle sparse Koto chords & plucked lullaby notes
        pattern = [(0.0, ch[0] + 12, 0.28), (1.0, ch[1] + 12, 0.20), (2.0, ch[2] + 12, 0.24), (3.0, ch[1] + 12, 0.16)]
        if bar % 2 == 1:
            pattern.append((3.5, ch[2] + 12, 0.18))
        for off, note, g in pattern:
            ks = karplus_strong(midi_to_hz(note), 2.8 * beat, rng, decay=0.9974, brightness=0.44, pick_pos=0.26)
            add_stereo(L, R, ks, bt + off * beat, gain=g, pan=-0.30 if off < 2 else 0.26)

    # Sparse soothing melody like warm steam from a cast-iron teapot
    tea_mel = [
        (2.0, 74, 2.5), (5.0, 76, 1.5), (6.5, 79, 2.5), (10.0, 76, 2.0), (12.0, 74, 3.0),
        (17.5, 71, 2.0), (20.0, 74, 2.5), (23.0, 69, 3.0), (28.0, 74, 2.0), (30.0, 76, 2.0),
        (32.0, 79, 3.0), (36.0, 74, 2.5), (40.0, 71, 2.5), (43.5, 67, 3.5),
    ]
    for b_pos, midi_n, b_len in tea_mel:
        fl = synth_shakuhachi(midi_to_hz(midi_n), b_len * beat, rng, breath=0.11, vibrato_hz=4.5, vib_depth=0.006)
        add_stereo(L, R, fl, b_pos * beat, gain=0.19, pan=-0.10)

    for bar, note, pan in [(1, 86, 0.55), (4, 91, -0.50), (7, 88, 0.45), (10, 86, -0.45)]:
        add_stereo(L, R, synth_wind_chime(midi_to_hz(note), 3.0), (bar * 4.0 + 1.5) * beat, gain=0.13, pan=pan)

    return finalize_seamless_loop(L, R, loop_sec, rng, rt60=2.3, wet=0.32)


def main() -> None:
    import gc
    tracks = [
        ("bgm_title_map.ogg", compose_title_map, "96k"),
        ("bgm_battle_normal.ogg", compose_battle_normal, "96k"),
        ("bgm_battle_boss.ogg", compose_battle_boss, "96k"),
        ("bgm_campfire_shop.ogg", compose_campfire_shop, "96k"),
    ]
    total_bytes = 0
    for fname, fn, br in tracks:
        out_p = OUT_DIR / fname
        if out_p.exists() and out_p.stat().st_size > 100_000:
            sz = out_p.stat().st_size
            total_bytes += sz
            print(f"[SKIP] {fname}: {sz / 1024.0:.1f} KB (exists)", flush=True)
            continue
        print(f"[SYNTH] {fname} ...", flush=True)
        l_ch, r_ch = fn()
        dur = len(l_ch) / SR
        sz = write_ogg_vorbis(l_ch, r_ch, out_p, bitrate=br)
        del l_ch, r_ch
        gc.collect()
        total_bytes += sz
        print(f"[OK] {fname}: {dur:.2f}s, {sz / 1024.0:.1f} KB", flush=True)

    total_mb = total_bytes / (1024.0 * 1024.0)
    print(f"[DONE] 4 BGM tracks built -> total {total_mb:.2f} MB (limit <= 4.50 MB)", flush=True)
    if total_mb > 4.5:
        raise RuntimeError(f"BGM pack exceeded 4.5 MB limit: {total_mb:.2f} MB")


if __name__ == "__main__":
    main()

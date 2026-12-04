"""Cut the muscle-car engine set for IRONROAD from three recordings (decoded to 44.1 kHz mono wav first):
roar.wav (an engine roaring, 4 s), driveby.wav (a muscle car driving by, 16 s), door.wav (a car door shut).
Loops are levelled (a slow gain riding the RMS, so a drive-by's swell doesn't pump) and made seamless by crossfading
their tail into their head. Usage: python engine_sounds_cut.py <wav dir> <out dir (wav)>"""
import sys, os
import numpy as np
from scipy.io import wavfile
from scipy.ndimage import uniform_filter1d
from scipy.signal import butter, sosfiltfilt, resample_poly
SR = 44100
src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
def rd(n):
    sr, x = wavfile.read(os.path.join(src, n + ".wav")); assert sr == SR
    return x.astype(np.float32) / 32768.0
def level(x, win=0.35):
    rms = np.sqrt(uniform_filter1d(x * x, int(SR * win)) + 1e-9)
    g = np.median(rms) / rms
    return x * np.clip(g, 0.4, 3.0)
def loop(x, a, b, xf=0.3):
    """the segment a..b (s), seamless: its last xf seconds crossfaded over its first"""
    s = x[int(a * SR):int(b * SR)].copy()
    n = int(xf * SR)
    t = np.linspace(0, 1, n)
    head = s[:n] * np.sqrt(t) + s[-n:] * np.sqrt(1 - t)
    return np.concatenate([head, s[n:-n]])
def norm(x, mean_db):
    rms = np.sqrt(np.mean(x * x))
    x = x * (10 ** (mean_db / 20) / rms)
    pk = np.max(np.abs(x))
    return x * (0.94 / pk) if pk > 0.94 else x
def fade(x, fin=0.005, fout=0.1):
    x = x.copy(); a = int(fin * SR); b = int(fout * SR)
    x[:a] *= np.linspace(0, 1, a); x[-b:] *= np.linspace(1, 0, b)
    return x
def wr(n, x):
    wavfile.write(os.path.join(out, n + ".wav"), SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
roar, drive, door = rd("roar"), rd("driveby"), rd("door")
def steady(x, a, b, secs=8.0, grain=0.14, seed=1):
    """a long loop with no cycle in it, from the short steady stretch a..b (s): grains from random places in it laid
    end to end (Hann windows, half overlapped), each slid to the offset that best lines its waveform up with what is
    already there (WSOLA), so they join without phasing. The end is crossfaded into the start"""
    rng = np.random.default_rng(seed)
    src = x[int(a * SR):int(b * SR)].astype(np.float64)
    g = int(grain * SR); hop = g // 2; srch = int(0.02 * SR)
    win = np.hanning(g)
    n = int(secs * SR) + g
    out = np.zeros(n); wsum = np.zeros(n)
    pos = 0; prev = None
    while pos + g < n:
        lo = rng.integers(srch, len(src) - g - srch)
        if prev is None:
            st = lo
        else:
            # match the next grain's first half to the previous grain's second half as it continues naturally
            want = prev
            best, st = -1e18, lo
            for o in range(-srch, srch, 4):
                c = src[lo + o:lo + o + hop]
                v = np.dot(c, want)
                if v > best: best, st = v, lo + o
        seg = src[st:st + g]
        out[pos:pos + g] += seg * win; wsum[pos:pos + g] += win
        prev = src[st + hop:st + g] if st + g <= len(src) else seg[hop:]
        pos += hop
    out = out[:pos] / np.maximum(wsum[:pos], 1e-3)
    m = int(0.25 * SR)
    t = np.linspace(0, 1, m)
    head = out[:m] * np.sqrt(t) + out[-m:] * np.sqrt(1 - t)
    return np.concatenate([head, out[m:-m]]).astype(np.float32)
lowp = lambda x, f: sosfiltfilt(butter(4, f, "low", fs=SR, output="sos"), x).astype(np.float32)
# the engine loops are built from stretches where the engine holds one note (the pitch tracked steady): a loop cut
# from a rev or a pass sweeps every time round, a pulse you hear (the game sweeps the pitch with the revs itself)
# idle: the car at a steady burble in the middle distance (low-passed: the recording carries road hiss)
wr("engine_idle", norm(level(steady(lowp(level(drive, 0.6), 1600), 5.4, 6.35, 8.0, 0.16, 1), 0.3), -15.0))
# an octave down (played at half speed): the recordings rev high, a big rig's engine should sit down near the idle
octave = lambda x: resample_poly(x, 2, 1).astype(np.float32)
# under power: the car close and hard on it, holding its note as it goes by
wr("engine_load", norm(level(steady(lowp(octave(level(drive)), 1800), 2 * 9.85, 2 * 10.95, 8.0, 0.2, 2), 0.3), -15.0))
# high revs: the roar where it holds at the top
wr("engine_high", norm(steady(lowp(octave(level(roar, 0.25)), 2200), 2 * 0.82, 2 * 1.08, 6.0, 0.12, 3), -15.0))
# the launch: the whole roar, rev and fall
wr("launch", norm(fade(roar[:int(3.9 * SR)], 0.003, 0.6), -14.0))
# a car door shut
wr("door_slam_0", norm(fade(door, 0.002, 0.05), -19.0))
# a buggy charging in: the approach up to its loudest (3.2 s in), cut there before the drive-by's pitch drops away
# (buggies hit the rig, they don't go past it)
wr("driveby", norm(fade(drive[int(6.0 * SR):int(9.75 * SR)], 0.4, 0.45), -14.0))
print("cut ok")

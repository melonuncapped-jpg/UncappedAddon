# Uncapped's own sounds, made from scratch with numpy. No game or app sounds in here. Writes UncappedAddon/snd_*.ogg
import numpy as np, subprocess, wave, os
R = 44100; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'UncappedAddon'); N = {n: i for i, n in enumerate(['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'])}
f = lambda n: 440 * 2 ** ((N[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)
def tone(note, dur, kind, vol=1.0):
    t = np.arange(int(R * dur)) / R; w = f(note) if isinstance(note, str) else note; p = 2 * np.pi * w * t
    if kind == 'bell': y = sum(a * np.sin(p * m) * np.exp(-t * d) for m, a, d in ((1, 1, 5), (2.0, .45, 8), (3.01, .22, 12), (5.4, .08, 22)))
    elif kind == 'mallet': y = np.sin(p) * np.exp(-t * 9) + .35 * np.sin(p * 4) * np.exp(-t * 30)
    elif kind == 'brass': v = 1 + .004 * np.sin(2 * np.pi * 5.5 * t); b = np.minimum(1, t / .03); y = sum(np.sin(p * m * v) / m ** 1.35 * (b if m > 2 else 1) for m in range(1, 9)) * np.exp(-t * 1.2)
    else: y = sum(np.sin(p * m) / m for m in (1, 3, 5, 7)) * np.exp(-t * 3)      # chip
    a = int(R * .004); r = int(R * min(.06, dur / 3)); y[:a] *= np.linspace(0, 1, a); y[-r:] *= np.linspace(1, 0, r); return y * vol
def song(notes, kind, tail=.25, peak=.5):
    y = np.zeros(int(R * (max(s + d for s, _, d, *_ in notes) + tail)))
    for s, n, d, *v in notes: x = tone(n, d, kind, v[0] if v else 1); i = int(s * R); y[i:i + len(x)] += x
    e = int(R * .11); w = y.copy(); w[e:] += .22 * y[:-e]; w[2 * e:] += .09 * y[:-2 * e]; return w / np.abs(w).max() * peak
def pop(a, b, dur, peak): t = np.arange(int(R * dur)) / R; w = b + (a - b) * np.exp(-t * 60); y = np.sin(2 * np.pi * np.cumsum(w) / R) * np.exp(-t * 45); y[:60] *= np.linspace(0, 1, 60); return y / np.abs(y).max() * peak
S = {
 'pop1': pop(1100, 420, .11, .35), 'pop2': pop(500, 900, .09, .33), 'pop3': np.concatenate([pop(900, 600, .05, .28), pop(1300, 900, .08, .33)]),
 'turn1': song([(0, 'E5', .35), (.13, 'A5', .7)], 'bell'), 'turn2': song([(0, 'G5', .2), (.1, 'G5', .2), (.24, 'D6', .5)], 'mallet'), 'turn3': song([(0, 'A4', .16), (.14, 'E5', .16), (.28, 'B5', .5)], 'brass', peak=.4),
 'win1': song([(0, 'G4', .16), (.15, 'C5', .16), (.3, 'E5', .16), (.45, 'G5', .34), (.8, 'E5', .16), (.95, 'G5', 1.3), (.95, 'C5', 1.3, .7), (.95, 'E5', 1.3, .7), (.95, 'C4', 1.3, .6), (1.1, 'C6', 1.15, .6)], 'brass'),
 'win2': song([(i * .075, n, .9) for i, n in enumerate(['C5', 'D5', 'E5', 'G5', 'A5', 'C6', 'D6', 'E6'])] + [(.68, n, 1.3, .8) for n in ('C5', 'G5', 'E6')], 'bell'),
 'win3': song([(0, 'C5', .1), (.11, 'E5', .1), (.22, 'D5', .1), (.33, 'G5', .1), (.44, 'E5', .1), (.55, 'A5', .1), (.68, 'B5', .1), (.8, 'C6', .8), (.8, 'E5', .8, .6), (.8, 'G5', .8, .6)], 'chip', peak=.38),
 'join1': song([(0, 'C6', .5)], 'bell', peak=.38), 'join2': song([(0, 'D5', .15), (.09, 'F#5', .4)], 'mallet', peak=.42), 'join3': song([(0, 'E6', .4, .6), (.07, 'B5', .5)], 'bell', peak=.38)}
if __name__ == '__main__':
    for k, y in S.items():
        with wave.open('/tmp/snd/x.wav', 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((np.clip(y, -1, 1) * 32767).astype('<i2').tobytes())
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', '/tmp/snd/x.wav', '-c:a', 'libvorbis', '-q:a', '4', f'{OUT}/snd_{k}.ogg'], check=True)
        print(k, round(len(y) / R, 2), 's', os.path.getsize(f'{OUT}/snd_{k}.ogg'), 'bytes')

"""Музыка и звуки «Загробного заезда» -> ../audio. python race_sound.py [имена]"""
import sys, numpy as np; from sound import *
from concurrent.futures import ProcessPoolExecutor
saw = lambda f, t: 2 * ((f * t) % 1) - 1
def bass(n, d, gr=.5): f = hz(n); t = tt(d); return np.tanh((np.sin(T * f * t) + .5 * np.sin(T * f * 2 * t) * np.exp(-t * 7) + gr * .35 * np.sin(T * f * 3 * t) * np.exp(-t * 11)) * 1.4) * np.minimum(1, t / .004) * np.exp(-t * 1.8)
def twang(n, d):   # гитара в пружинном эхе
    f = hz(n); t = tt(d + .25); v = 1 + .004 * np.sin(T * 6.5 * t) * np.minimum(1, t * 2); p = np.cumsum(f * v) / SR; x = sum(np.sin(T * k * p) * np.exp(-t * (1.6 + k * .9)) / k ** .8 * abs(np.sin(np.pi * k * .13)) for k in range(1, 14)); return np.tanh(x * 1.3) * np.minimum(1, t / .002) * np.minimum(1, (d + .25 - t) / .1)
def banjo(n, d=.7): f = hz(n); t = tt(d); return sum(np.sin(T * f * k * t * (1 + 3e-4 * k * k)) * np.exp(-t * (7 + k * 1.1)) / k ** .55 * abs(np.sin(np.pi * k * .09)) for k in range(1, 14)) * np.minimum(1, t / .001)
def clar(n, d):   # кларнет: нечётные гармоники и подъезд
    f = hz(n); t = tt(d); v = (1 - .06 * np.exp(-t * 28)) * (1 + .008 * np.sin(T * 5.6 * t) * np.minimum(1, t * 2.5)); p = np.cumsum(f * v) / SR; return sum(a * np.sin(T * k * p) for k, a in ((1, 1), (2, .10), (3, .55), (5, .32), (7, .16), (9, .08))) * np.minimum(1, t / .018) * np.minimum(1, (d - t) / .03) * .8
def calli(n, d): f = hz(n); t = tt(d); return (np.sin(T * f * t + .6 * np.sin(T * 6.2 * t)) + .35 * np.sin(T * 2 * f * t) + .12 * np.sin(T * 3 * f * t) + .10 * fil(nz(d), f * 1.8, f * 3)[:len(t)]) * np.minimum(1, t / .012) * np.minimum(1, (d - t) / .03)
def synth(n, d, cut=2400.):
    f = hz(n); t = tt(d); x = saw(f, t) + saw(f * 1.006, t) + .6 * saw(f * .5, t); a = fil(x, 0, cut); b = fil(x, 0, cut * .35); e = np.exp(-t * 7); return (a * e + b * (1 - e)) * np.minimum(1, t / .005) * np.minimum(1, (d - t) / .03) * .5
def pad(n, d): f = hz(n); t = tt(d); return sum(np.sin(T * f * c * t + i) + .4 * np.sin(T * f * 2 * c * t + i) for i, c in enumerate((1, 1.004, .996))) * np.minimum(1, t / .35) * np.minimum(1, (d - t) / .35) * .35
def there(n, d, p=None): f0 = hz(p or n); f = hz(n); t = tt(d); q = f + (f0 - f) * np.exp(-t * 18); v = 1 + .016 * np.sin(T * 6 * t) * np.minimum(1, t * 3); x = np.cumsum(q * v) / SR; return (np.sin(T * x) + .22 * np.sin(T * 2 * x) + .06 * np.sin(T * 3 * x)) * np.minimum(1, t / .04) * np.minimum(1, (d - t) / .04)
def jaw(n, d): f = hz(n); t = tt(d); x = saw(f, t); w = .5 + .5 * np.sin(T * 5 * t); return (fil(x, 700, 1100) * w + fil(x, 1300, 1900) * (1 - w) + .4 * fil(x, 0, 300)) * np.exp(-t * 4) * 1.6
snare = lambda: (fil(nz(.2), 900, 8000) * np.exp(-tt(.2) * 20) + .7 * np.sin(T * 190 * tt(.2)) * np.exp(-tt(.2) * 30)); clap = lambda: fil(nz(.16), 900, 4500) * np.exp(-tt(.16) * 22) * (1 + .6 * np.sin(T * 60 * tt(.16)))
kik = lambda: np.tanh(2 * np.sin(T * (50 * tt(.32) + 9 * (1 - np.exp(-tt(.32) * 32)))) * np.exp(-tt(.32) * 10)); pot = lambda f: (np.sin(T * f * tt(.25)) + .7 * np.sin(T * f * 2.32 * tt(.25)) + .4 * np.sin(T * f * 4.1 * tt(.25))) * np.exp(-tt(.25) * 20)
crash = lambda: fil(nz(1.4), 3500) * np.exp(-tt(1.4) * 3.2); wood = lambda f=900: np.sin(T * f * tt(.09)) * np.exp(-tt(.09) * 55); tom = lambda f=110: np.sin(T * (f * tt(.3) + 3 * (1 - np.exp(-tt(.3) * 20)))) * np.exp(-tt(.3) * 9)
def mel(s):   # «A4:1 C5:.5 -:1» -> [(нота, доли)]
    N = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11); r = []
    for q in s.split():
        a, d = q.split(':'); d = float(d)
        if a == '-': r.append((0, d)); continue
        k = N[a[0]]; k += 1 if '#' in a else -1 if 'b' in a else 0; r.append((k + 12 * (int(a[-1]) + 1), d))
    return r
class Song:
    def __init__(s, bpm, bars, beats=4): s.B = 60 / bpm; s.n = beats; s.bars = bars; s.b = np.zeros((int(bars * beats * s.B * SR), 2)); s.d = np.zeros_like(s.b)
    def at(s, bar, beat): return (bar * s.n + beat) * s.B
    def put(s, bar, beat, x, v, p=0., dry=False): add(s.d if dry else s.b, s.at(bar, beat), x, v, p, True)
    def play(s, bar, M, f, v, p=0., up=0, leg=.95):
        t = 0; prev = None
        for n, d in M:
            if n: s.put(bar, t, f(n + up, d * s.B * leg) if f is not there else there(n + up, d * s.B * leg, prev and prev + up), v, p); prev = n
            t += d
        assert abs(t % s.n) < 1e-6 or t >= 0, t; return t
    def drums(s, bars, pat):   # {звук: [(доля, сила)]}
        for b in bars: [s.put(b, q, f(), v, p, True) for f, p, L in pat for q, v in L]
    def out(s, n, w=.18, sec=1.4): x = rev(s.b, w, sec, True) + s.d; x = np.tanh(x / (np.sqrt((x ** 2).mean()) * 5.2)) ; save(n, x, .72, True, True)
def comp(s, bar, ch, f, beats, v, d=.35, p=-.25):
    for q in beats: [s.put(bar, q, f(n, d * s.B) if f not in (banjo,) else banjo(n, .5), v, p) for n in ch]
def grave():   # сёрф на кладбище
    s = Song(168, 32); Am, Dm, E, F, G = (57, 60, 64), (57, 62, 65), (56, 59, 64), (57, 60, 65), (55, 59, 62); C = [Am, Am, Dm, Am, F, G, E, E] * 2 + [Dm, Dm, Am, Am, F, F, E, E] + [Am, G, F, E, Am, G, F, E]
    R = {Am: 45, Dm: 38, E: 40, F: 41, G: 43}
    A = mel('A4:.5 A4:.5 C5:.5 E5:.5 D5:1 C5:1 A4:.5 A4:.5 G#4:.5 A4:.5 E4:2 D5:.5 D5:.5 F5:.5 A5:.5 G5:1 F5:1 E5:1.5 C5:.5 A4:2 C5:.5 C5:.5 F5:.5 A5:.5 G5:.5 F5:.5 E5:.5 D5:.5 D5:.5 D5:.5 G5:.5 B5:.5 A5:.5 G5:.5 F5:.5 D5:.5 E5:1 G#5:1 B5:1 G#5:1 E5:.5 F5:.5 E5:.5 D5:.5 C5:.5 B4:.5 G#4:1')
    Bm = mel('F5:2 E5:1 D5:1 A5:3 -:1 E5:2 D5:1 C5:1 A4:3 -:1 F5:1.5 E5:.5 F5:1 A5:1 C6:2 A5:2 B5:1 G#5:1 E5:1 D5:1 E5:3 -:1'); D = mel('A5:1 E5:.5 A5:.5 C6:1 A5:1 G5:1 D5:.5 G5:.5 B5:1 G5:1 F5:1 C5:.5 F5:.5 A5:1 F5:1 E5:1 F5:.5 E5:.5 D#5:.5 E5:.5 G#5:1')
    for b, c in enumerate(C):
        r = R[c]; [s.put(b, q, bass(r + k, s.B * .9), .55) for q, k in ((0, 0), (1, 7 if c is not E else 7), (2, 12), (3, 7))]; comp(s, b, c, organ, (.5, 1.5, 2.5, 3.5), .055, .3)
    s.play(0, A, twang, .5, .12); s.play(8, A, twang, .5, .12); s.play(8, A, organ, .06, -.3, 12); s.play(16, Bm, there, .22, .25); s.play(16, Bm, box, .08, -.35, 12); s.play(24, D, twang, .5, .12); s.play(28, D, twang, .5, .12); s.play(28, D, there, .14, -.3)
    s.drums(range(32), [(kik, 0, [(0, .6), (2, .5), (2.5, .35)]), (snare, .05, [(1, .30), (3, .30), (3.5, .12)]), (hat, .3, [(q / 2, .10) for q in range(8)])]); [s.drums([b], [(tom, .2, [(2, .5), (2.5, .5), (3, .6), (3.33, .5), (3.66, .6)])]) for b in (7, 15, 23, 31)]; [s.put(b, 0, crash(), .10, .3, True) for b in (0, 8, 16, 24)]; s.out('m_grave', .22)
def swamp():   # болотный блюграсс
    s = Song(152, 32); Dm, C, Bb, A = (50, 57, 62, 65), (48, 55, 60, 64), (46, 53, 58, 62), (45, 52, 57, 61); P = [Dm, Dm, C, Dm, Dm, Bb, A, Dm] * 2 + [Bb, Bb, C, C, Dm, Dm, A, A] + [Dm, C, Bb, A] * 2
    M = mel('D5:.5 F5:.5 A5:1 G5:.5 F5:.5 D5:1 F5:.5 G5:.5 A5:.5 C6:.5 A5:2 G5:.5 E5:.5 C5:1 E5:.5 G5:.5 E5:1 D5:.5 E5:.5 F5:.5 E5:.5 D5:2 D5:.5 F5:.5 A5:1 D6:1 A5:1 Bb5:.5 A5:.5 G5:.5 F5:.5 D5:2 E5:.5 F5:.5 E5:.5 C#5:.5 A4:1 C#5:1 D5:3 -:1'); Q = mel('F5:1.5 D5:.5 Bb4:1 D5:1 F5:2 G5:1 F5:1 E5:1.5 C5:.5 G4:1 C5:1 E5:2 F5:1 E5:1 D5:1.5 A4:.5 D5:1 F5:1 A5:3 -:1 G5:1 E5:1 C#5:1 E5:1 A5:2 -:2')
    for b, c in enumerate(P):
        [s.put(b, q, bass(c[0] - 12 + k, s.B * .8), .6) for q, k in ((0, 0), (2, 7))]; [s.put(b, i * .5 + (.09 if i % 2 else 0), banjo(c[(0, 2, 3, 1, 3, 2, 0, 3)[i]] + 12), .26, -.3) for i in range(8)]
        if b % 4 in (1, 3): [s.put(b, q, jaw(38, s.B * .45), .22, .4) for q in (0, .5, 1, 2, 2.5, 3)]
    s.play(0, M, banjo, .55, .2); s.play(8, M, clar, .20, .25); s.play(8, M, banjo, .35, -.1); s.play(16, Q, clar, .22, .2); s.play(16, Q, clar, .10, -.3, -5); s.play(24, M[:0] + mel('D5:.5 E5:.5 F5:.5 G5:.5 A5:.5 G5:.5 F5:.5 E5:.5 C5:.5 D5:.5 E5:.5 F5:.5 G5:.5 F5:.5 E5:.5 C5:.5 Bb4:.5 C5:.5 D5:.5 E5:.5 F5:.5 G5:.5 A5:.5 Bb5:.5 A5:1 C#6:1 A5:.5 G5:.5 E5:1') * 2, banjo, .6, .15)
    s.drums(range(32), [(kik, 0, [(0, .55), (2, .55)]), (snare, .1, [(1, .16), (3, .18)]), (wood, .4, [(1.5, .22), (3.5, .22)]), (brush, -.2, [(q / 2 + (.09 if q % 2 else 0), .12) for q in range(8)])])
    r = np.random.default_rng(3)
    for i in range(26): t = tt(.16); f = r.uniform(260, 420); s.put(r.integers(0, 32), r.integers(0, 8) / 2, np.sin(T * np.cumsum(f + 500 * t) / SR) * np.sin(np.pi * t / .16) * (np.sin(T * 38 * t) > 0), .10, r.uniform(-.8, .8))   # лягушки
    s.out('m_swamp', .2)
def kitchen():   # клезмер на кастрюлях
    s = Song(158, 32); E7, Am, F, Dm = (56, 59, 62, 64), (57, 60, 64), (57, 60, 65), (57, 62, 65); P = [E7, E7, Am, Am, Dm, E7, F, E7] * 2 + [Am, Dm, E7, Am, F, Dm, E7, E7] + [E7, F, E7, Dm, E7, F, E7, E7]; R = {E7: 40, Am: 45, F: 41, Dm: 38}
    A = mel('E5:.5 F5:.5 G#5:.5 A5:.5 B5:1 B5:1 A5:.5 G#5:.5 F5:.5 G#5:.5 E5:2 A5:.5 B5:.5 C6:.5 B5:.5 A5:1 E5:1 C6:.5 B5:.5 A5:.5 G#5:.5 A5:2 D6:1 C6:.5 B5:.5 A5:1 F5:1 G#5:.5 A5:.5 B5:.5 G#5:.5 E5:2 F5:.5 A5:.5 C6:.5 A5:.5 F5:.5 E5:.5 D5:.5 C5:.5 B4:.5 D5:.5 F5:.5 G#5:.5 E5:2')
    Bm = mel('A5:1.5 E5:.5 A5:.5 B5:.5 C6:1 D6:1 C6:.5 B5:.5 A5:2 B5:1.5 G#5:.5 E5:1 G#5:1 A5:3 -:1 A5:1 F5:.5 A5:.5 C6:1 A5:1 F5:1 D5:.5 F5:.5 A5:2 G#5:.5 B5:.5 D6:.5 B5:.5 G#5:.5 F5:.5 E5:.5 D5:.5 E5:1 E5:1 E5:2'); D = mel('E5:.25 F5:.25 E5:.5 G#5:.5 B5:.5 E6:1 B5:1 F5:.25 G5:.25 F5:.5 A5:.5 C6:.5 F6:1 C6:1 E6:.5 D6:.5 B5:.5 G#5:.5 E5:.5 G#5:.5 B5:1 D6:.5 C6:.5 A5:.5 F5:.5 D5:1 D5:1')
    for b, c in enumerate(P): [s.put(b, q, bass(R[c] + k, s.B * .6), .62) for q, k in ((0, 0), (2, 7))]; comp(s, b, c, synth, (1, 3), .05, .25); comp(s, b, c, organ, (1, 3), .06, .25)
    s.play(0, A, clar, .26, .1); s.play(8, A, clar, .24, .1); s.play(8, A, twang, .2, -.3, -12); s.play(16, Bm, clar, .26, .1); s.play(16, Bm, box, .12, .4, 12); s.play(24, D, clar, .26, .15); s.play(28, D, clar, .26, .15); s.play(28, D, clar, .12, -.3, -12)
    for b in range(32): [s.put(b, q, pot(f), v, p, True) for q, f, v, p in ((0, 520, .16, -.4), (.75, 780, .13, .5), (1.5, 640, .12, -.2), (2.25, 940, .12, .4), (3, 780, .14, .5), (3.5, 1250, .09, -.5))]
    s.drums(range(32), [(kik, 0, [(0, .6), (2, .55), (3.5, .25)]), (clap, .1, [(1, .22), (3, .22)]), (hat, -.3, [(q / 2 + .5, .10) for q in range(0, 8, 2)])]); [s.drums([b], [(lambda: pot(420), 0, [(2, .25), (2.25, .2), (2.5, .25), (3, .3), (3.5, .3)])]) for b in (15, 23, 31)]; s.out('m_kitchen', .16, 1.)
def carnival():   # галоп шарманки
    s = Song(176, 32); C, G, F, A7, Dm, Em = (60, 64, 67), (59, 62, 67), (60, 65, 69), (61, 64, 67), (62, 65, 69), (59, 64, 67); P = [C, C, G, G, Dm, G, C, G] * 2 + [F, F, C, C, A7, Dm, G, G] + [C, Em, F, G, C, A7, Dm, G]; R = {C: 48, G: 43, F: 41, A7: 45, Dm: 50, Em: 40}
    A = mel('E5:.5 F5:.5 F#5:.5 G5:.5 E6:1 C6:1 G5:.5 A5:.5 G5:.5 F#5:.5 G5:1 E5:1 D5:.5 E5:.5 F5:.5 F#5:.5 D6:1 B5:1 G5:.5 A5:.5 G5:.5 F5:.5 D5:2 F5:.5 G5:.5 A5:.5 B5:.5 D6:1 C6:.5 A5:.5 B5:.5 A5:.5 G5:.5 F5:.5 D5:1 B4:1 C5:.5 E5:.5 G5:.5 C6:.5 E6:1 C6:1 D6:.5 C#6:.5 C6:.5 B5:.5 A5:.5 G5:.5 F5:.5 D5:.5')
    Bm = mel('A5:1.5 G#5:.5 A5:1 C6:1 F5:3 -:1 G5:1.5 F#5:.5 G5:1 C6:1 E5:3 -:1 E5:1 G5:1 C#6:1 E6:1 D6:1.5 A5:.5 F5:2 G5:.5 A5:.5 B5:.5 C6:.5 D6:.5 E6:.5 F6:.5 D6:.5 B5:1 G5:1 G5:2'); D = mel('C6:1 G5:.5 C6:.5 E6:2 B5:1 G5:.5 B5:.5 E6:2 A5:1 F5:.5 A5:.5 C6:2 B5:.5 C6:.5 D6:.5 E6:.5 D6:1 B5:1 C6:1 G5:.5 C6:.5 E6:2 C#6:1 A5:.5 C#6:.5 E6:2 D6:.5 C#6:.5 D6:.5 E6:.5 F6:1 D6:1 B5:.5 A5:.5 G5:.5 F5:.5 D5:1 B4:1')
    for b, c in enumerate(P): [s.put(b, q, bass(R[c] + k, s.B * .5, .2), .6) for q, k in ((0, 0), (2, -5))]; comp(s, b, c, calli, (1, 3), .08, .3); comp(s, b, c, organ, (1, 3), .03, .3, .3)
    s.play(0, A, calli, .26, .12); s.play(8, A, calli, .24, .12); s.play(8, A, box, .16, -.4, 12); s.play(16, Bm, calli, .26, .1); s.play(16, Bm, calli, .11, -.3, -9); s.play(24, D, calli, .26, .12); s.play(24, D, box, .12, -.4, 12)
    s.drums(range(32), [(kik, 0, [(0, .55), (2, .55)]), (snare, .1, [(1, .24), (3, .24), (3.75, .10)]), (hat, .3, [(1, .1), (3, .1)])]); [s.drums([b], [(snare, .1, [(q / 4, .06 + q * .012) for q in range(16)])]) for b in (15, 23, 31)]; [s.put(b, 0, crash(), .13, .3, True) for b in (0, 4, 8, 12, 16, 20, 24, 28)]; s.out('m_carnival', .16, 1.)
def moon():   # лунный синт
    s = Song(140, 32); P = [(52, 59, 64, 67, 71), (48, 55, 60, 64, 71), (55, 59, 62, 67, 74), (50, 57, 62, 66, 69)] * 6 + [(45, 57, 60, 64, 71), (45, 57, 60, 64, 69), (47, 59, 63, 66, 69), (47, 59, 63, 66, 71)] * 2
    A = mel('B5:1.5 A5:.5 G5:1 E5:1 G5:2 E5:1 D5:1 B5:1.5 A5:.5 G5:1 D6:1 A5:3 F#5:1 B5:1.5 D6:.5 E6:1 B5:1 C6:1 B5:1 G5:2 D6:1.5 B5:.5 G5:1 B5:1 A5:2 F#5:1 D5:1'); C = mel('C6:2 B5:1 A5:1 E5:3 A5:1 B5:2 A5:1 F#5:1 D#5:3 F#5:1 C6:1 D6:1 E6:2 C6:1 B5:1 A5:2 B5:1.5 C6:.5 B5:1 A5:1 F#5:1 D#5:1 B4:2')
    for b, c in enumerate(P):
        [s.put(b, q / 2, synth(c[0] - 12 + (12 if q % 4 == 3 else 0), s.B * .42, 900), .42) for q in range(8)]; [s.put(b, i / 4, synth(c[1 + (0, 2, 1, 3, 2, 1, 3, 2)[i % 8]] + 12 * (i % 16 > 7), s.B * .3, 2600 + 1200 * np.sin(b * .4)), .07, .6 * np.sin(i * 1.3)) for i in range(16)]; [s.put(b, 0, pad(n, s.B * 4.1), .07, (-.5, .5)[j % 2]) for j, n in enumerate(c[1:])]
    s.play(8, A, there, .24, .1); s.play(16, A, there, .22, .1); s.play(16, A, box, .15, -.3, 12); s.play(24, C, there, .25, .1); s.play(24, C, box, .10, .4, 12); s.play(0, A[:0] + [(83, 4), (79, 4), (86, 4), (81, 4)] * 2, box, .20, -.2)
    s.drums(range(32), [(kik, 0, [(q, .6) for q in range(4)]), (hat, .3, [(q + .5, .16) for q in range(4)])]); s.drums(range(4, 32), [(clap, .1, [(1, .26), (3, .26)]), (hat, -.3, [(q / 4, .05) for q in range(16)])]); [s.put(b, 0, crash(), .14, .2, True) for b in (0, 8, 16, 24)]; s.out('m_moon', .34, 2.4)
def mad():   # безумие: вальс холла, который сломали. Размер 7/8, всё плывёт
    s = Song(300, 40, 7); P = [(45, 57, 60, 64), (44, 56, 60, 63), (43, 55, 59, 62), (42, 57, 60, 64), (41, 56, 60, 65), (40, 56, 59, 62), (46, 58, 61, 64), (40, 56, 59, 62)] * 5; W = [76, 0, 75, 76, 72, 69, 0, 77, 0, 76, 74, 71, 0, 68, 76, 74, 72, 71, 69, 68, 0, 69, 0, 72, 76, 0, 75, 74, 81, 0, 80, 81, 76, 72, 0, 77, 81, 0, 79, 77, 76, 0, 74, 0, 77, 76, 72, 69, 0, 71, 68, 64, 69, 0, 63, 64]
    for b, c in enumerate(P):
        [s.put(b, q, bass(c[0] - 12 + k, s.B * 1.6, 1.4), .6) for q, k in ((0, 0), (2, 6), (4, 7), (6, 1))]; [comp(s, b, c[1:], organ, (q,), .06, .8, p) for q, p in ((1, -.6), (3, .6), (5, -.6))]; [s.put(b, q, synth(c[0], s.B * .8, 700 + 500 * np.sin(b)), .16, .3) for q in (0, 1, 4, 5)]
        if b >= 32: [s.put(b, 0, pad(n + .3 * np.sin(b), s.B * 7), .10, p) for n, p in zip(c[1:], (-.6, 0, .6))]
    for i in range(280):
        n = W[i % 56]
        if n and i // 7 not in range(32, 36): b, q = divmod(i, 7); s.put(b, q, box(n + (12 if (i // 56) % 2 else 0)), .30, .7 * np.sin(i * .7)); (s.put(b, q + .33, box(n + 1.5 * np.sin(i * .21) - 12), .16, -.7 * np.sin(i * .7)) if i > 56 else None); (s.put(b, q, clar(n, s.B * .9), .16, .2) if 112 <= i < 224 else None)
    s.play(32, [(69, 3), (68, 4), (72, 3), (71, 4), (75, 3), (74, 4), (81, 7), (80, 3), (69, 4), (68, 7), (57, 14)], there, .24, 0)
    s.drums(range(40), [(kik, 0, [(0, .65), (4, .55)]), (snare, .1, [(2, .28), (6, .24)]), (lambda: pot(666), .5, [(3, .10), (5, .08)]), (hat, -.3, [(q, .09) for q in range(7)])]); [s.put(b, 5, tom(90 - 8 * k), .6, .2 * k, True) for b in (7, 15, 23, 31, 39) for k in (0, 1)]
    r = np.random.default_rng(9); x = s.b; n = len(x); t = np.arange(n) / n; w = .0035 * SR * np.sin(T * 9 * t) + .0012 * SR * np.sin(T * 41 * t); idx = (np.arange(n) + w) % n; i0 = idx.astype(int); fr = (idx - i0)[:, None]; s.b = x[i0] * (1 - fr) + x[(i0 + 1) % n] * fr   # плывёт, как старая пластинка
    s.out('m_mad', .3, 2.2)
def garage():   # гараж: ленивый ска
    s = Song(116, 16); Am, Dm, G, C, E, F = (57, 60, 64), (57, 62, 65), (55, 59, 62), (55, 60, 64), (56, 59, 64), (57, 60, 65); P = [Am, Dm, G, C, F, Dm, E, Am] * 2; R = {Am: 45, Dm: 38, G: 43, C: 36, E: 40, F: 41}
    M = mel('-:1 E5:.5 A5:.5 G5:.5 E5:.5 C5:1 D5:1.5 F5:.5 A5:2 -:1 D5:.5 G5:.5 F5:.5 D5:.5 B4:1 C5:1.5 E5:.5 G5:2 -:1 C5:.5 F5:.5 A5:.5 G5:.5 F5:1 E5:.5 F5:.5 D5:1 A4:2 B4:1 D5:1 G#4:1 B4:1 A4:3 -:1')
    for b, c in enumerate(P): [s.put(b, q + (.12 if q % 1 else 0), bass(R[c] + k, s.B * .7), .6) for q, k in ((0, 0), (1, 7), (2, 12), (2.5, 7), (3, 4 if c in (G, C, E, F) else 3))]; comp(s, b, c, organ, (.62, 1.62, 2.62, 3.62), .085, .28); comp(s, b, c, banjo, (.62, 1.62, 2.62, 3.62), .10, .2, .3)
    s.play(0, M, twang, .3, .15); s.play(8, M, whist, .20, .2); s.play(8, M, box, .10, -.35, 12); s.drums(range(16), [(kik, 0, [(0, .5), (2, .5)]), (snare, .1, [(1, .14), (3, .16)]), (hat, .3, [(q + .62, .12) for q in range(4)] + [(q, .07) for q in range(4)])]); s.out('m_garage', .2)
def result():   # итоги: торжественно и глупо
    s = Song(132, 16); C, F, G, Am = (60, 64, 67), (60, 65, 69), (59, 62, 67), (60, 64, 69); P = [C, F, C, G, Am, F, G, C] * 2; R = {C: 48, F: 41, G: 43, Am: 45}; M = mel('G5:.75 G5:.25 C6:1 C6:.5 D6:.5 E6:1 F6:1 E6:.5 D6:.5 C6:1 A5:1 G5:.75 C6:.25 E6:1 D6:.5 C6:.5 G5:1 D6:3 -:1 E6:.75 D6:.25 C6:1 A5:1 C6:1 F5:.5 A5:.5 C6:1 A5:2 G5:.5 A5:.5 B5:.5 C6:.5 D6:1 B5:1 C6:3 -:1')
    for b, c in enumerate(P): [s.put(b, q, bass(R[c] + k, s.B * .8), .6) for q, k in ((0, 0), (1, 7), (2, 0), (3, 7))]; comp(s, b, c, calli, (.5, 1.5, 2.5, 3.5), .07, .3)
    s.play(0, M, calli, .24, .1); s.play(8, M, calli, .22, .1); s.play(8, M, clar, .12, -.3, -12); s.play(8, M, box, .12, .4); s.drums(range(16), [(kik, 0, [(0, .55), (2, .55)]), (snare, .1, [(1, .22), (3, .22), (3.5, .1), (3.75, .1)]), (hat, .3, [(q / 2, .08) for q in range(8)])]); s.out('m_result', .18)
def fx():
    def sw(f0, f1, d, k=1.): t = tt(d); return np.sin(T * np.cumsum(f0 * (f1 / f0) ** ((t / d) ** k)) / SR)
    st = lambda x, w=.2, s=.8: rev(np.stack([x, x], 1), w, s)
    n = SR; t = tt(1.); ph = 42 * t; x = sum(np.sin(T * ph * k + (k * k) % 5) * a for k, a in ((1, .9), (2, 1), (3, .5), (4, .7), (6, .35), (8, .25))); x = np.tanh(x * 1.1) * (1 + .5 * np.sin(T * 21 * t)); nn = fil(nz(1.), 300, 2600); x += .22 * nn * (.5 + .5 * np.sin(T * 42 * t)); save('r_engine', fil(x, 0, 2600), .5, False, True)
    x = fil(nz(1.), 900, 3600); y = np.zeros(n); y = sum(np.sin(T * round(f) * t + 3 * np.sin(T * 7 * t + i)) for i, f in enumerate((1180, 1420, 1771))) * .25; f = np.linspace(0, 1, 2000); x[:2000] = x[:2000] * f + x[-2000:] * 0; x[-2000:] *= f[::-1]; save('r_skid', x * .8 + y, .4, False, True)
    d = .8; t = tt(d); save('r_boost', st(fil(nz(d), 250, 5200) * np.exp(-t * 4.2) + .8 * sw(120, 420, d, .6) * np.exp(-t * 4) + .35 * saw(90, t) * np.exp(-t * 6)), .75)
    b = np.zeros((int(1.1 * SR), 2)); [add(b, i * .055, box(n_, .8), .5, .3 * (-1) ** i) for i, n_ in enumerate((79, 83, 86, 91, 95))]; add(b, 0, sw(400, 1900, .35) * np.sin(np.pi * tt(.35) / .35), .35); add(b, 0, fil(nz(.4), 1500, 6000) * np.sin(np.pi * tt(.4) / .4), .3); save('r_trick', rev(b, .25, 1.), .8)
    save('r_hop', sw(260, 620, .14) * np.exp(-tt(.14) * 12), .5); d = .7; t = tt(d); save('r_wing', st(fil(nz(d), 120, 1400) * np.sin(np.pi * (t / d) ** .5) + .7 * fil(nz(d), 60, 500) * np.exp(-t * 14)), .7)
    t = tt(.28); save('r_bump', np.sin(T * (95 * t + 2 * (1 - np.exp(-t * 40)))) * np.exp(-t * 18) + .6 * fil(nz(.28), 250, 2400) * np.exp(-t * 34) + .3 * pot(430)[:len(t)].sum() * 0, .75)
    b = np.zeros((int(1.2 * SR), 2)); add(b, 0, sw(900, 180, .9, .7) * (1 + .5 * np.sin(T * 13 * tt(.9))) * np.exp(-tt(.9) * 1.8), .5); add(b, 0, np.tanh(3 * fil(nz(.3), 100, 2500) * np.exp(-tt(.3) * 14)), .8); [add(b, .1 + i * .13, box(88 + (i * 5) % 7, .4), .18, .5 * (-1) ** i) for i in range(6)]; save('r_hit', rev(b, .2, .8), .8)
    d = 1.3; t = tt(d); save('r_fall', st(sw(1300, 160, d, .8) * np.sin(np.pi * t / d) ** .5 * (1 + .012 * np.sin(T * 30 * t)), .35, 1.2), .5); t = tt(.5); beep = lambda f, d_: (np.sin(T * f * tt(d_)) + .4 * np.sin(T * 2 * f * tt(d_)) + .2 * np.sin(T * 3 * f * tt(d_))) * np.exp(-tt(d_) * 5); save('r_beep', st(beep(440, .5) + .6 * box(57, .5), .3, 1.), .6)
    b = np.zeros((int(1.3 * SR), 2)); [add(b, 0, beep(880 * k, 1.), v) for k, v in ((1, .8), (1.25, .4), (1.5, .4))]; add(b, 0, crash()[:int(1.2 * SR)], .5); save('r_go', rev(b, .3, 1.2), .75); d = .9; t = tt(d); save('r_stall', np.tanh(3 * fil(nz(d), 60, 900) * np.exp(-t * 5) * (1 + np.sin(T * 9 * t ** .7))) + .4 * saw(48, t) * np.exp(-t * 6), .6)
    def chime(n_, L, dt=.09, f=box, d_=1.2, w=.3): b = np.zeros((int((len(L) * dt + d_) * SR), 2)); [add(b, i * dt, f(q, d_ * .9), .5, .3 * (-1) ** i) for i, q in enumerate(L)]; save(n_, rev(b, w, 1.), .7)
    chime('r_lap', (76, 81, 85)); chime('r_final', (81, 81, 81, 85, 88, 93), .11, calli, .5); chime('r_finish', (72, 76, 79, 84, 79, 84, 88), .12, calli, .9); chime('r_get', (84, 91), .06, box, .5, .1); chime('r_wisp', (93,), .1, box, .4, .1)
    b = np.zeros((int(2.5 * SR), 2)); [add(b, u, wood(700 + 900 * (i % 5) / 5) + .5 * box(84 + (i * 7) % 12, .09), .5, .4 * np.sin(i)) for i, u in enumerate(np.cumsum(np.linspace(.05, .16, 23)) - .05)]; save('r_roll', b, .5)
    d = .7; b = np.zeros((int(.9 * SR), 2)); r = np.random.default_rng(4); [add(b, r.uniform(0, .25), box(r.integers(88, 104), .3), .25, r.uniform(-.8, .8)) for i in range(12)]; add(b, 0, fil(nz(.25), 1200, 8000) * np.exp(-tt(.25) * 20), .5); add(b, 0, sw(220, 700, .25) * np.exp(-tt(.25) * 9), .5); save('r_box', rev(b, .2, .7), .7)
    d = .4; t = tt(d); save('r_throw', fil(nz(d), 400, 3000) * np.sin(np.pi * t / d) ** 2 + .3 * sw(300, 900, d) * np.sin(np.pi * t / d), .5); b = np.zeros((int(.5 * SR), 2)); [add(b, u, wood(f), v) for u, f, v in ((0, 1300, .8), (.05, 900, .5), (.09, 1700, .4), (.15, 1100, .25))]; save('r_bone', rev(b, .2, .5), .6)
    b = np.zeros((int(1.4 * SR), 2)); [add(b, i * .16, sw(3800, 2500, .09) * np.sin(np.pi * tt(.09) / .09) * (1 + np.sin(T * 90 * tt(.09))), .3, .3) for i in range(7)]; [add(b, i * .09, fil(nz(.07), 200, 1500) * np.sin(np.pi * tt(.07) / .07), .4) for i in range(15)]; save('r_bat', b, .55)
    d = 1.6; t = tt(d); save('r_blast', st(np.tanh(4 * (fil(nz(d), 30, 700) * np.exp(-t * 4) + .5 * fil(nz(d), 700, 5000) * np.exp(-t * 12) + np.sin(T * (45 * t + 5 * (1 - np.exp(-t * 14)))) * np.exp(-t * 4))), .3, 1.4), .9)
    b = np.zeros((int(3. * SR), 2)); [add(b, .008 * i, pluck(n_, 2.6, .8), .5, .5 * np.sin(i)) for i, n_ in enumerate((28, 33, 34, 40, 45, 46, 52, 58, 61, 66, 71, 77, 80, 84))]; add(b, 0, np.tanh(4 * fil(nz(.8), 40, 1800) * np.exp(-tt(.8) * 7)), 1.2); save('r_piano', rev(b, .4, 2.), .95); d = 1.9; t = tt(d); save('r_piano_up', st(sw(1500, 350, d, 1.) * .4 * np.minimum(1, t / .1) + .2 * organ(52, d), .3), .5)
    b = np.zeros((int(1.6 * SR), 2)); [add(b, i * .07, calli(n_, .5), .4, .4 * (-1) ** i) for i, n_ in enumerate((76, 79, 83, 88, 91, 95, 100))]; save('r_star', rev(b, .4, 1.4), .7); d = 1.; t = tt(d); save('r_hand', st(np.tanh(3 * fil(nz(d), 60, 500) * np.exp(-t * 3)) + .6 * sw(70, 260, d, .5) * np.exp(-t * 2.5), .3), .8)
    d = .7; t = tt(d); save('r_web', st(fil(nz(d), 500, 4200) * np.exp(-t * 7) * (1 + np.sin(T * 45 * t)) + .5 * sw(240, 90, d) * np.exp(-t * 6)), .6); b = np.zeros((int(3.4 * SR), 2)); [add(b, u, box(n_, 2.6) + .6 * box(n_ - 12, 2.6), .7) for u, n_ in ((0, 57), (.55, 53), (1.1, 45))]; add(b, .05, np.tanh(5 * fil(nz(1.4), 60, 6000) * np.exp(-tt(1.4) * 5)), .55); save('r_clock', rev(b, .5, 2.4), .85)
    d = 2.4; t = tt(d); q = sum(np.sin(T * np.cumsum(f * (1 + .25 * np.sin(T * (.7 + i * .3) * t))) / SR) for i, f in enumerate((110, 166, 233, 349))); save('r_mad', st(q * np.sin(np.pi * t / d) + .5 * fil(nz(d), 200, 900) * np.sin(np.pi * t / d) ** 2, .6, 2.4), .8)
F = dict(grave=grave, swamp=swamp, kitchen=kitchen, carnival=carnival, moon=moon, mad=mad, garage=garage, result=result, fx=fx)
def go(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(5) as ex: print(*ex.map(go, sys.argv[1:] or list(F)))

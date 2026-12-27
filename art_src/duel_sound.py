"""Музыка и звуки «Дуэли чемпионов» -> ../audio. python duel_sound.py [имена]"""
from haunt_sound import *
def brass(n, d, v=1.):   # медь: пила, которая раскрывается вместе с громкостью
    f = hz(n); t = tt(d); e = np.minimum(1, t / .045) * np.minimum(1, (d - t) / min(.12, d * .4)) * (.72 + .28 * np.exp(-t * 5)); w = 1 + .004 * np.sin(T * 5.2 * t) * np.minimum(1, t * 2)
    p = np.cumsum(f * w) / SR; x = sum(saw(1., p * c) for c in (1, 1.004, .9965)); return (fil(x, 90, 900) * e + .8 * fil(x, 700, 3400 * v) * e ** 2.2) * .55
def taiko(f=58, d=1.1): t = tt(d); return np.sin(T * (f * t + 2.4 * (1 - np.exp(-t * 26)))) * np.exp(-t * 5.5) + .35 * fil(nz(d), 120, 1400) * np.exp(-t * 38)
def frame(d=.35): t = tt(d); return np.sin(T * (155 * t + .9 * (1 - np.exp(-t * 40)))) * np.exp(-t * 17) + .4 * fil(nz(d), 700, 4200) * np.exp(-t * 60)
def cym(d=1.8): t = tt(d); return fil(nz(d), 3200, 12000) * np.exp(-t * 2.6) * .7
def lute(n, d=.6): f = hz(n); t = tt(d); return sum(np.sin(T * f * k * t * (1 + 2e-4 * k * k)) * np.exp(-t * (5 + k * 1.5)) / k ** .8 for k in range(1, 12)) * np.minimum(1, t / .002)
def arena():   # перед боем: барабаны вдали, лютня, фригийский лад
    s = Song(92, 16); P = [40, 40, 41, 38] * 4
    for b, r in enumerate(P):
        s.put(b, 0, low(r + 12, s.B * 4.6), .14); s.put(b, 0, low(r + 19, s.B * 4.6), .06, .3)
        for i, q in enumerate((0, 7, 12, 7, 13 if b % 4 == 2 else 12, 7, 5, 7)): s.put(b, i / 2, lute(r + 12 + q), .15 if i % 4 == 0 else .10, -.35 + .1 * i)
    M = mel('E5:1.5 F5:.5 E5:1 D5:1 B4:3 -:1 C5:1 D5:.5 C5:.5 B4:1 A4:1 B4:4'); s.play(4, M, clar, .045, .25); s.play(12, M, bow, .055, .25)
    s.drums(range(16), [(taiko, 0, [(0, .55), (2.5, .30)]), (frame, .3, [(1, .16), (1.5, .10), (3, .18), (3.5, .10)])]); s.out('m_arena', .32, 2.4)
def duel():   # бой: 138 ударов, медь и барабаны
    s = Song(138, 32); Em, F, D, C, G, B = 40, 41, 38, 36, 43, 35; P = [Em, Em, F, Em, Em, D, C, B, Em, Em, F, G, C, D, Em, Em] * 2
    for b, r in enumerate(P):
        O = (0, 0, 12, 0, 1 if r == Em else 0, 0, 10, 7)
        for i in range(8): s.put(b, i / 2, stac(r + O[i], .17), .30 + .12 * (i in (0, 3, 6)), -.2); s.put(b, i / 2 + .25, stac(r + 12 + O[(i + 2) % 8], .10), .10, .35)
        s.put(b, 0, bass(r - 12, s.B * 3.7, .8), .30); m3 = 3 if r in (Em, B) else 4
        for q, p in ((12, -.4), (12 + m3, .1), (19, .45)): s.put(b, 0, brass(r + q, s.B * .8), .10, p); s.put(b, 1.5, brass(r + q, s.B * .45), .08, p)
        if b >= 16: [s.put(b, 0, choir(r + 24 + q, s.B * 4.1, (800, 1200)), .030, p) for q, p in ((0, -.5), (7, .5))]
    A = mel('E5:1.5 F5:.5 G5:1 F5:1 E5:3 B4:1 A5:1.5 G5:.5 F5:1 G5:1 E5:4 E5:1 G5:1 B5:2 A5:1.5 G5:.5 F#5:1 D5:1 G5:1.5 F5:.5 E5:1 C5:1 B4:2 D#5:2')
    B_ = mel('E5:1 B5:3 A5:.5 B5:.5 G5:3 F5:1 A5:1 C6:2 B5:1 G5:1 B5:2 C6:1.5 B5:.5 G5:1 E5:1 A5:1.5 G5:.5 F#5:1 A5:1 B5:4 E5:4')
    s.play(0, A, brass, .13, .15, -12); s.play(8, B_, brass, .13, .15, -12); s.play(16, A, brass, .13, -.1); s.play(16, A, bow, .05, .4); s.play(24, B_, brass, .13, -.1); s.play(24, B_, bow, .06, .4, 12)
    s.drums(range(32), [(taiko, 0, [(0, .95), (1.5, .6), (3, .7)]), (lambda: taiko(86, .7), -.3, [(2, .55), (2.5, .35), (3.5, .45)]), (frame, .35, [(q / 2, .16 + .10 * (q % 3 == 0)) for q in range(8)]), (hat, .2, [(q / 4, .035) for q in range(16)])])
    s.drums((7, 15, 23, 31), [(lambda: taiko(110, .5), .2, [(2 + q / 4, .28 + .05 * q) for q in range(8)])]); [s.put(b, 0, cym(), .12, .3, True) for b in (0, 8, 16, 24)]; s.out('m_duel', .20, 1.4)
def fx():
    st = lambda x, w=.12, q=.6: rev(np.stack([x, x], 1), w, q); r = np.random.default_rng(3)
    def swing(n, d, lo, hi, w, v): t = tt(d); u = t / d; e = np.sin(np.pi * u ** w) ** 3; x = nz(d); c = np.interp(u, (0, .5, 1), (0, 1, .2)); save(n, fil(x, lo, lo * 3.4) * e * (1 - c * .5) + .75 * fil(x, hi, hi * 2.6) * e ** 2 * c + .10 * np.sin(T * np.cumsum(lo * (1 + .5 * c)) / SR) * e, v)
    swing('d_swing', .30, 480, 2300, .75, .55); swing('d_big', .52, 210, 1100, .8, .75)
    def metal(d, fs, dec, seed=1): g = np.random.default_rng(seed); t = tt(d); return sum(np.sin(T * f * t + g.uniform(0, 6)) * np.exp(-t * dec * (1 + f / 5200)) * g.uniform(.5, 1) for f in fs)
    d = .55; t = tt(d); save('d_block', st(np.tanh(1.4 * (metal(d, (610, 1130, 1790, 2570, 3310, 4870), 17) * .30 + 1.1 * fil(nz(d), 900, 6500) * np.exp(-t * 70) + 1.1 * np.sin(T * (120 * t + 1.2 * (1 - np.exp(-t * 40)))) * np.exp(-t * 24)))), .8)
    d = 1.7; t = tt(d); save('d_parry', st(np.tanh(1.3 * (metal(d, (1480, 2217, 2960, 3729, 4530, 5920, 7100), 3.4, 5) * .22 + 1.2 * fil(nz(d), 1800, 10000) * np.exp(-t * 60) + .8 * np.sin(T * 92 * t) * np.exp(-t * 20))), .28, 1.6), .85)
    d = .9; t = tt(d); x = metal(d, (420, 760, 1290, 2010, 2900), 8, 9) * .30 + 1.4 * fil(nz(d), 300, 3600) * np.exp(-t * 16) + 1.2 * np.sin(T * (70 * t + 2 * (1 - np.exp(-t * 24)))) * np.exp(-t * 9); save('d_break', st(np.tanh(1.7 * x), .2, .9), .9)
    d = .34; t = tt(d); th = lambda f, k, n: np.sin(T * (f * t + 1.5 * (1 - np.exp(-t * 45)))) * np.exp(-t * k) + n * fil(nz(d), 300, 2600) * np.exp(-t * 42); save('d_hit', st(np.tanh(2. * (th(105, 19, .9) + .25 * fil(nz(d), 2600, 8000) * np.exp(-t * 80)))), .8)
    d = .55; t = tt(d); th = lambda f, k, n: np.sin(T * (f * t + 2.4 * (1 - np.exp(-t * 32)))) * np.exp(-t * k) + n * fil(nz(d), 200, 2200) * np.exp(-t * 24); save('d_hit2', st(np.tanh(2.4 * (th(68, 10, 1.) + .4 * fil(nz(d), 2000, 7000) * np.exp(-t * 55))), .16, .8), .92)
    d = .32; t = tt(d); save('d_kick', st(np.tanh(2.2 * (np.sin(T * (88 * t + 1.8 * (1 - np.exp(-t * 40)))) * np.exp(-t * 17) + .8 * fil(nz(d), 150, 1300) * np.exp(-t * 30)))), .85)
    d = .5; t = tt(d); u = t / d; save('d_roll', fil(nz(d), 180, 1700) * (np.sin(np.pi * u) ** 1.5) * (.6 + .4 * np.sin(T * 11 * t) ** 2) + .5 * np.sin(T * 62 * t) * np.exp(-((t - .13) / .05) ** 2) + .4 * np.sin(T * 55 * t) * np.exp(-((t - .34) / .05) ** 2), .6)
    d = 1.2; t = tt(d); save('d_slam', st(np.tanh(2. * (np.sin(T * (44 * t + 2.6 * (1 - np.exp(-t * 20)))) * np.exp(-t * 6) + fil(nz(d), 60, 900) * np.exp(-t * 11) + .4 * fil(nz(d), 1200, 5000) * np.exp(-t * 7) * (fil(nz(d), 0, 40) > 0))), .2, 1.), .95)
    d = 1.4; t = tt(d); x = 1.8 * fil(nz(d), 200, 9000) * np.exp(-t * 75) + 1.3 * fil(nz(d), 60, 1100) * np.exp(-t * 17) + 1.1 * np.sin(T * (58 * t + 2.2 * (1 - np.exp(-t * 34)))) * np.exp(-t * 13); save('d_shot', st(np.tanh(2.3 * x), .30, 1.5), .95)
    b = np.zeros((int(1.75 * SR), 2)); ck = lambda f, k=110: (sum(np.sin(T * f * q * tt(.09)) for q in (1, 1.71, 2.63)) * .4 + fil(nz(.09), 1500, 8000)) * np.exp(-tt(.09) * k); add(b, .04, ck(1500), .7); add(b, .12, ck(900), .5); [add(b, .38 + .155 * i, ck(2100 + 90 * i, 150), .40, .15 * (-1) ** i) for i in range(6)]; [add(b, 1.36 + .024 * i, ck(3000, 260), .22) for i in range(9)]; add(b, 1.62, ck(1150, 70), .9); save('d_reload', rev(b, .08, .4), .6)
    d = .85; t = tt(d); f = np.interp(t, (0, .12, .5, .85), (240, 380, 330, 180)) * (1 + .03 * np.sin(T * 34 * t)); p = np.cumsum(f) / SR; x = ((p % 1) < .3) * 1. - .3; e = np.minimum(1, t / .03) * np.minimum(1, (d - t) / .3); save('d_shout', st(np.tanh(2.2 * (fil(x, 600, 1050) * 1.4 + fil(x, 1200, 1800) + .4 * fil(x, 100, 500) + .3 * fil(nz(d), 800, 3600))) * e, .25, 1.2), .8)
    d = .35; t = tt(d); save('d_splat', st(np.tanh(2 * (fil(nz(d), 160, 1500) * np.exp(-t * 22) + .6 * np.sin(T * (90 * t + 2 * (1 - np.exp(-t * 30)))) * np.exp(-t * 20) + .5 * fil(nz(d), 1500, 5000) * np.exp(-((t - .05) / .03) ** 2)))), .75)
    d = 5.; t = tt(d); save('d_gong', st(sum(a * np.sin(T * f * t + .8 * np.sin(T * 1.3 * t)) * np.exp(-t * q) for f, a, q in ((98, 1, .8), (146, .6, 1.), (207, .5, 1.3), (271, .5, 1.7), (389, .35, 2.2), (512, .3, 2.8), (733, .2, 3.6))) * (1 - .5 * np.exp(-t * 9)) + .5 * fil(nz(d), 400, 3000) * np.exp(-t * 9), .3, 2.2), .9)
    def voices(d, n, seed, up):   # толпа призраков: много коротких голосов
        g = np.random.default_rng(seed); b = np.zeros((int(d * SR), 2))
        for i in range(n):
            L = g.uniform(.5, 1.5); q = tt(L); u = q / L; f = g.choice([1, 1.5, 2]) * g.uniform(150, 260) * (1 + up * np.sin(np.pi * np.minimum(1, u * 1.3)) * g.uniform(.2, .7)) * (1 + .02 * np.sin(T * g.uniform(4, 7) * q)); ph = np.cumsum(f) / SR; x = saw(1., ph); a, c = g.choice([(750, 1150), (420, 800), (320, 2100)]) if 0 else ((750, 1150), (420, 800), (560, 1700))[int(g.integers(0, 3))]
            add(b, g.uniform(0, d - L), (fil(x, a * .8, a * 1.25) + .7 * fil(x, c * .85, c * 1.2) + .25 * fil(nz(L), a, c * 2)) * np.sin(np.pi * u) ** .8, g.uniform(.3, 1.), g.uniform(-.9, .9))
        return b
    n = int(8. * SR); b = voices(9., 120, 4, .15); b[:SR] = b[:SR] * np.linspace(0, 1, SR)[:, None] ** .5 + b[n:n + SR] * np.linspace(1, 0, SR)[:, None] ** .5; save('d_crowd', rev(b[:n], .35, 1.8, True), .6, loop=True)
    b = voices(3.6, 150, 7, .9); q = np.arange(len(b)) / SR; b = b * np.interp(q, (0, .25, 1.6, 3.6), (.2, 1, .7, 0))[:, None]
    for i in range(320): u = abs(r.normal(.3, 1.)) % 3.3; add(b, u, fil(nz(.03), 900, 3600) * np.exp(-tt(.03) * 150), .5 * np.interp(u, (0, 1.6, 3.4), (1, .8, .1)), r.uniform(-.9, .9))
    save('d_cheer', rev(b, .35, 2.), .85)
F = dict(arena=arena, duel=duel, fx=fx)
def go(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(3) as ex: print(*ex.map(go, sys.argv[1:] or list(F)))

"""Музыка и звуки «Проклятого поместья» -> ../audio. python haunt_sound.py [имена]"""
from camp_sound import *
def choir(n, d, v=(700, 1100)):
    f = hz(n); t = tt(d); x = 0
    for c in (-.006, 0, .005): p = np.cumsum(f * (1 + c) * (1 + .007 * np.sin(T * (4.6 + 60 * c) * t + 90 * c))) / SR; x = x + sum(np.sin(T * k * p) / k ** 1.1 for k in range(1, 12))
    return (fil(x, v[0] * .75, v[0] * 1.3) + .6 * fil(x, v[1] * .8, v[1] * 1.25) + .35 * fil(x, 0, 380)) * np.minimum(1, t / (d * .35)) * np.minimum(1, (d - t) / (d * .35))
def felt(n, d=2.6): f = hz(n); t = tt(d); return (sum(np.sin(T * f * k * t * (1 + 1.5e-4 * k * k)) * np.exp(-t * (1.1 + k * .8)) / k ** 1.5 for k in range(1, 8)) + .10 * fil(nz(d), 80, 900) * np.exp(-t * 60)) * np.minimum(1, t / .004)   # пианино под сукном
def manor():
    s = Song(58, 16); P = [38, 38, 34, 33, 38, 36, 34, 33] * 2; R = np.random.default_rng(4)
    for b in range(16):
        s.put(b, 0, low(P[b] + 12, s.B * 4.8), .15); s.put(b, 0, low(P[b] + 19 + (1 if b % 8 == 6 else 0), s.B * 4.8), .06, .4)
        if b % 4 == 1: s.put(b, 0, choir(P[b] + 36, s.B * 7), .030, -.4)
        if b % 4 == 3: s.put(b, 2, bow(P[b] + 37, s.B * 5), .022, .5)
    L = mel('D5:1 F5:1 A5:2 G5:1 E5:1 C#5:2 -:4 D5:1 F5:1 Bb4:2 A4:4 -:4'); s.play(0, L, felt, .16, -.2); s.play(8, L, felt, .13, .3, -12); s.play(8, L, felt, .05, -.5, 12)
    for i in range(8): s.put(int(R.integers(0, 16)), R.uniform(0, 4), felt(int(R.choice([62, 65, 69, 70, 73])) + 24, 1.6), .035, R.uniform(-.8, .8))
    s.out('m_manor', .5, 3.8)
def hunt():
    s = Song(164, 16); P = [38, 38, 39, 38, 38, 38, 41, 40] * 2; O = (0, 12, 0, 13, 0, 12, 6, 7)
    for b, r in enumerate(P):
        for i in range(8): s.put(b, i / 2, stac(r + O[i], .14), .36 + .12 * (i % 4 == 0), -.15); s.put(b, i / 2, stac(r + 24 + O[(i * 3) % 8], .08), .10, .4)
        s.put(b, 0, bass(r - 12, s.B * 3.6, .9), .36)
        if b % 2: s.put(b, 0, choir(r + 36, s.B * 4, (900, 1500)), .06, .2); s.put(b, 0, choir(r + 37, s.B * 4, (900, 1500)), .05, -.3)
        if b % 4 == 3: [s.put(b, 2 + q / 4, bow(r + 36 + q, s.B * .5), .05 + .012 * q, -.4 + .1 * q) for q in range(8)]
    s.drums(range(16), [(kik, 0, [(0, .8), (.5, .45), (1.5, .4), (2, .7), (3, .35)]), (lambda: tom(78), .2, [(1, .5), (2.5, .35), (3, .5), (3.5, .4)]), (lambda: tom(120), -.4, [(q / 2 + .25, .12) for q in range(8)])]); s.out('m_hunt', .16, 1.1)
def ritual():
    s = Song(92, 16); P = [38, 34, 36, 33] * 4
    for b, r in enumerate(P):
        [s.put(b, 0, choir(r + q, s.B * 4.4), .055, p) for q, p in ((24, -.3), (31, .3), (36 if b % 4 != 3 else 37, 0))]; s.put(b, 0, low(r + 12, s.B * 4.4), .16)
        for i in range(16): s.put(b, i / 4, stac(r + 24 + (0, 7, 12, 7, 15, 12, 7, 12)[i % 8] - (1 if b % 4 == 3 and i % 8 == 4 else 0), .10), .06 + .10 * b / 16, .5 * np.sin(i))
        s.put(b, 0, sum(a * np.sin(T * 73 * k * tt(3.)) * np.exp(-tt(3.) * q) for k, a, q in ((1, 1, 1.), (2.4, .5, 1.8), (3.8, .3, 2.6))), .16)
    s.play(8, mel('D5:2 F5:2 Bb5:3 A5:1 G5:2 E5:2 C#5:4 D5:2 F5:2 A5:3 G5:1 F5:2 E5:2 C#5:4'), bow, .05, .2); s.drums(range(4, 16), [(lambda: tom(62), 0, [(0, .8), (1.5, .45), (2, .7), (3.5, .4)]), (lambda: tom(95), .3, [(.75, .3), (2.75, .3), (3, .35)])]); s.out('m_ritual', .32, 2.6)
def fx():
    st = lambda x, w=.2, s=.8: rev(np.stack([x, x], 1), w, s)
    d = 1.9; t = tt(d); x = sum(np.sin(T * np.cumsum(f * (1 + .25 * t / d) * (1 + .02 * np.sin(T * 31 * t))) / SR) for f in (311, 330, 466, 494, 698, 739)); save('h_scream', st(np.tanh(1.6 * (x * .3 + 1.2 * fil(nz(d), 900, 4200))) * np.minimum(1, t / .03) * np.exp(-t * 1.7), .35, 1.8), .92)
    d = 2.4; t = tt(d); x = fil(nz(d), 60, 900) * (t / d) ** 3 + .9 * sum(np.sin(T * f * t) for f in (116.5, 123.5, 174.6)) * (t / d) ** 2.5 * .4; b = np.zeros((int(3.6 * SR), 2)); add(b, 0, x, .8); add(b, 2.36, np.sin(T * (46 * tt(1.1) + 4 * (1 - np.exp(-tt(1.1) * 20)))) * np.exp(-tt(1.1) * 4), 1.); save('h_appear', rev(b, .4, 2.2), .8)
    d = 3.; t = tt(d); e = np.interp(t, (0, .9, 1.15, 1.5, 2.6, 3.), (0, .9, .1, 1., .15, 0)); save('h_breath', st((fil(nz(d), 300, 1500) * .8 + .35 * fil(nz(d), 2200, 5000)) * e * (1 + .35 * np.sin(T * 27 * t)), .25, 1.2), .6, loop=True)
    r = np.random.default_rng(5); b = np.zeros((int(2.6 * SR), 2)); u = 0.
    for i in range(9): q = .11 + r.uniform(-.01, .03); f = 520 * (1.18 - .06 * i + r.uniform(-.05, .08)); tq = tt(q); p = np.cumsum(f * (1 + .22 * np.sin(np.pi * tq / q))) / SR; x = sum(np.sin(T * k * p) / k ** 1.2 for k in range(1, 9)); add(b, u, (fil(x, 700, 1400) + fil(x, 2200, 3600) * .7 + .2 * fil(nz(q), 1500, 5000)[:len(x)]) * np.sin(np.pi * tq / q) ** .8, .7, .4 * np.sin(i)); u += q + .06
    save('h_giggle', rev(b, .7, 2.6), .7)
    save('h_note', st(felt(60, 3.) + .4 * felt(72, 3.), .3, 1.6), .8)
    d = 3.; t = tt(d); save('h_static', st(fil(nz(d), 500, 5200) * (.5 + .3 * np.sin(T * .7 * t)) * (1 + .5 * (fil(nz(d), 0, 9) * 6)) + .12 * np.sin(T * (900 + 500 * np.sin(T * .33 * t)) * t), .08, .4), .5, loop=True)
    d = .5; t = tt(d); save('h_tick', st((np.sin(T * 1900 * t) * np.exp(-t * 160) + .7 * np.sin(T * 720 * t) * np.exp(-t * 90) + .4 * fil(nz(d), 1500, 7000) * np.exp(-t * 200)), .15, .6), .5)
    b = np.zeros((int(4. * SR), 2)); [add(b, i * .7, sum(a * np.sin(T * 196 * k * tt(2.4)) * np.exp(-tt(2.4) * q) for k, a, q in ((.5, .5, 1.), (1, 1, 1.6), (2.02, .5, 2.4), (3.01, .3, 3.4), (4.2, .2, 5))), .6) for i in range(3)]; save('h_chime', rev(b, .4, 2.4), .75)
    b = np.zeros((int(3.2 * SR), 2)); [add(b, i * .066, sum(np.sin(T * f * tt(.08)) * np.exp(-tt(.08) * 45) for f in (2350, 3120, 4700)), .45, .2 * (-1) ** i) for i in range(44)]; save('h_alarm', rev(b, .12, .6), .75, loop=True)
    r = np.random.default_rng(8); b = np.zeros((int(1.4 * SR), 2)); add(b, 0, fil(nz(.12), 800, 9000) * np.exp(-tt(.12) * 40), .9); [add(b, u, sum(np.sin(T * f * k * tt(.3)) * np.exp(-tt(.3) * (18 + 9 * k)) for k in (1, 2.7)), r.uniform(.1, .35), r.uniform(-.6, .6)) for u, f in zip(r.uniform(.0, .55, 26), r.uniform(1800, 5200, 26))]; save('h_smash', rev(b, .22, .9), .75)
    d = 2.2; t = tt(d); save('h_stone', st(np.tanh(2 * fil(nz(d), 40, 420) * (1 + .6 * (fil(nz(d), 0, 14) * 5))) * np.minimum(1, t / .2) * np.minimum(1, (d - t) / .3) + .4 * fil(nz(d), 900, 2600) * (fil(nz(d), 0, 20) > .02) * .3, .3, 1.4), .8)
    d = 3.4; t = tt(d); x = sum(np.sin(T * f * (t + .15 * t * t / d)) * a for f, a in ((293.7, 1), (440, .8), (587.3, .7), (740, .5), (880, .4))) * np.minimum(1, t / 1.2) * np.minimum(1, (d - t) / 1.4); save('h_light', st(x * .4 + .2 * fil(nz(d), 3000, 9000) * (t / d) * np.minimum(1, (d - t) / 1.), .6, 2.8), .75)
F = dict(manor=manor, hunt=hunt, ritual=ritual, fx=fx)
def go(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex: print(*ex.map(go, sys.argv[1:] or list(F)))

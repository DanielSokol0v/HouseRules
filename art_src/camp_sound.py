"""Музыка и звуки «Маньяка» -> ../audio. python camp_sound.py [имена]"""
from race_sound import *
def low(n, d, w=.02): f = hz(n); t = tt(d); return fil(sum(saw(f * (1 + c), t) for c in (0, w * .2, -w * .17)), 0, 340) * np.minimum(1, t / (d * .3)) * np.minimum(1, (d - t) / (d * .3))
def stac(n, d=.16): f = hz(n); t = tt(d); return fil(saw(f, t) + saw(f * 1.007, t) + .5 * saw(f * .5, t), 60, 2600) * np.minimum(1, t / .008) * np.exp(-t * 16)
def bow(n, d): f = hz(n); t = tt(d); v = 1 + .006 * np.sin(T * 5.3 * t) * np.minimum(1, t); x = saw(1., np.cumsum(f * v) / SR) + saw(1., np.cumsum(f * 1.004 * v) / SR); return fil(x, 180, 2200) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** .7
def camp():   # ночь в лагере: гул, редкая шкатулка, далёкая губная гармошка
    s = Song(66, 16); R = np.random.default_rng(8); P = [33, 33, 29, 28] * 4
    for b in range(16):
        s.put(b, 0, low(P[b] + 12, s.B * 4.6), .16, 0); s.put(b, 0, low(P[b] + 19 - (1 if b % 4 == 3 else 0), s.B * 4.6), .07, .3)
        if b % 2 == 0: s.put(b, 0, np.sin(T * 41 * tt(1.6)) * np.exp(-tt(1.6) * 3.4) * np.minimum(1, tt(1.6) / .01), .55)
    M = mel('E5:1 C5:1 A4:2 -:4 F5:1 E5:1 B4:2 -:4 A5:.5 G#5:.5 E5:1 C5:2 -:4 D5:1 F5:1 G#4:2 -:4'); s.play(2, M, box, .15, .3); s.play(10, M, box, .13, -.35, 12)
    H = mel('A4:2 C5:2 B4:3 -:1 A4:2 G4:1 E4:1 G#4:4'); s.play(6, H, clar, .035, -.5); s.play(14, H[:4], clar, .03, .5)
    for i in range(9): f = R.uniform(700, 1500); d = R.uniform(.1, .2); s.put(R.integers(0, 16), R.uniform(0, 4), np.sin(T * f * tt(d)) * np.exp(-tt(d) * 40), .10, R.uniform(-.8, .8))   # сучья
    s.out('m_camp', .45, 3.4)
def chase():   # погоня: 152 удара, сердце, рваные струнные
    s = Song(152, 16); Am, F, E, Bb = 45, 41, 40, 46; P = [Am, Am, F, E, Am, Am, Bb, E] * 2; O = (0, 0, 12, 0, 3, 0, 7, 6)
    for b, r in enumerate(P):
        for i in range(8): s.put(b, i / 2, stac(r + O[i]), .34 + .10 * (i % 4 == 0), -.2); s.put(b, i / 2 + .25, stac(r + 12 + O[(i + 3) % 8], .10), .12, .35)
        s.put(b, 0, bass(r - 12, s.B * 3.6, .8), .34)
        if b % 4 == 3: [s.put(b, 2 + q / 2, bow(r + 24 + q, s.B * .7), .06 + .02 * q, -.3 + .2 * q) for q in range(4)]
    for b, n in ((4, 76), (6, 77), (12, 81), (14, 80)): s.put(b, 0, bow(n, s.B * 7), .07, .3); s.put(b, 0, bow(n + 1, s.B * 7), .045, -.4)
    s.drums(range(16), [(kik, 0, [(0, .75), (.5, .4), (2, .7), (2.5, .35)]), (lambda: tom(92), .25, [(1, .45), (3, .45), (3.5, .3)]), (hat, .3, [(q / 2, .09) for q in range(8)])]); s.drums((7, 15), [(lambda: tom(130), -.3, [(q / 4 + 2, .22 + .04 * q) for q in range(8)])]); s.out('m_chase', .14, 1.)
def fx():
    st = lambda x, w=.2, s=.8: rev(np.stack([x, x], 1), w, s); hb = lambda f, d: np.sin(T * (f * tt(d) + 1.6 * (1 - np.exp(-tt(d) * 30)))) * np.exp(-tt(d) * 13)
    b = np.zeros((int(.8 * SR), 2)); add(b, 0, hb(44, .4), 1.); add(b, .23, hb(38, .45), .75); save('s_heart', b, .9)
    d = .42; t = tt(d); x = nz(d); e = np.sin(np.pi * (t / d) ** .55) ** 3; save('s_swing', (fil(x, 300, 1500) * e + .5 * fil(x, 1500, 5000) * np.sin(np.pi * (t / d) ** .5) ** 9), .7)
    d = .5; t = tt(d); r = np.random.default_rng(3); cr = sum(np.exp(-np.abs(t - u) * 420) * r.uniform(.3, 1) for u in r.uniform(.01, .11, 9)); save('s_chop', st(np.tanh(2.6 * (np.sin(T * (72 * t + 3 * (1 - np.exp(-t * 36)))) * np.exp(-t * 15) + fil(nz(d), 200, 2300) * np.exp(-t * 30) * .9 + fil(nz(d), 900, 4500) * cr * .5)), .12, .5), .9)
    d = .75; t = tt(d); f = 78 * (1 + .35 * np.sin(np.pi * t / d)) * (1 + .03 * np.sin(T * 27 * t)); p = np.cumsum(f) / SR; x = ((p % 1) < .22) * 1. - .22; g_ = fil(x, 330, 620) * 1.3 + fil(x, 900, 1300) * .7 + .3 * fil(nz(d), 300, 1800); save('s_grunt', st(np.tanh(2 * g_ * np.sin(np.pi * (t / d) ** .6) ** 1.2), .2, .7), .8)
    d = 1.5; t = tt(d); ph = np.cumsum(np.interp(t, (0, .15, .5, 1.1, 1.5), (3, 9, 11, 8, 3))) / SR; u = ph % 1; x = np.exp(-u * 7) * (np.sin(T * 63 * t) + .6 * np.sin(T * 95 * t) + .5 * fil(nz(d), 200, 1800)); wh = np.sin(T * np.cumsum(np.interp(t, (0, .2, 1.2, 1.5), (300, 760, 690, 250))) / SR) * .12; save('s_crank', st((np.tanh(1.6 * x) + wh) * np.minimum(1, (d - t) / .2), .15, .6), .85)
    b = np.zeros((int(.75 * SR), 2)); [add(b, i * .085, sum(np.sin(T * f * tt(.12)) * np.exp(-tt(.12) * k) for f, k in ((2100, 60), (3350, 75), (980, 50))) + .7 * fil(nz(.12), 1500, 6000) * np.exp(-tt(.12) * 90), .45 + .05 * i, .1) for i in range(5)]; add(b, .47, sum(np.sin(T * f * tt(.25)) * np.exp(-tt(.25) * 18) for f in (620, 1310, 1790)), .5); save('s_wrench', rev(b, .15, .5), .7)
    b = np.zeros((int(1. * SR), 2)); r = np.random.default_rng(9)
    for u in np.sort(r.uniform(0, .75, 15)): f = r.uniform(1100, 3000); add(b, u, (np.sin(T * f * tt(.16)) + .6 * np.sin(T * f * 1.47 * tt(.16))) * np.exp(-tt(.16) * 34) + .4 * fil(nz(.16), 2000, 8000) * np.exp(-tt(.16) * 80), r.uniform(.2, .5), r.uniform(-.4, .4))
    add(b, 0, fil(nz(.8), 90, 420) * np.sin(np.pi * tt(.8) / .8), .5); save('s_chain', rev(b, .22, .8), .75)
    n = SR * 2; t = tt(2.); f = 24.; ex = (np.exp(-((t * f) % 1) * 5) * (1 + .3 * np.sin(T * f / 4 * t))); x = ex * (np.sin(T * 48 * t) + .7 * np.sin(T * 72 * t) + .4 * np.sin(T * 120 * t)) + .10 * np.sin(T * 310 * t) * (1 + np.sin(T * 12 * t)); nn = fil(nz(2.), 150, 1100) * .35 * ex; save('s_motor', np.tanh(1.5 * (x + nn)), .7, loop=True)
    d = 4.; t = tt(d); save('s_bell', st(sum(a * np.sin(T * 146 * k * t) * np.exp(-t * q) for k, a, q in ((.5, .6, .7), (1, 1, 1.), (1.19, .5, 1.3), (1.5, .3, 1.6), (2, .55, 1.8), (2.74, .3, 2.6), (3.76, .2, 3.6))) * np.minimum(1, t / .003), .35, 2.4), .8)
F = dict(camp=camp, chase=chase, fx=fx)
def go(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(3) as ex: print(*ex.map(go, sys.argv[1:] or list(F)))

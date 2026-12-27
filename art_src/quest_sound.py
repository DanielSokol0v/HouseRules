"""Музыка и звуки «Приключения» -> ../audio. python quest_sound.py [имена]"""
from duel_sound import *
def tale():   # кабинет и сказка: шкатулка, войлочное пианино, тёплый гул; 3/4, ре дорийский
    s = Song(84, 24, 3); P = [50, 50, 48, 45, 50, 43, 45, 45] * 3
    for b, r in enumerate(P):
        s.put(b, 0, felt(r, s.B * 3.6), .22, -.1); m3 = 3 if r in (50, 45) else 4
        for i, q in enumerate((12 + m3, 19)): s.put(b, 1 + i, felt(r + q, s.B * 1.8), .10, .2)
        s.put(b, 0, pad(r + 12, s.B * 3.2), .035); s.put(b, 0, pad(r + 19, s.B * 3.2), .028, .4)
    A = mel('A5:2 D6:1 C6:1.5 B5:.5 A5:1 G5:2 E5:1 A5:3 D5:2 F5:1 E5:1.5 D5:.5 E5:1 A5:2 C#6:1 A5:3'); s.play(0, A, box, .11, .2); s.play(8, A, box, .11, .2); s.play(8, A, clar, .035, -.3, -12); s.play(16, A, box, .10, .2, 0); s.play(16, A, bow, .035, -.3, -12); s.out('m_tale', .34, 2.6)
def quest():   # дорога: лютня, дудка, бубен; 104 удара, ре миксолидийский
    s = Song(104, 32); D, C, G, Am, Em = 38, 36, 43, 45, 40; P = [D, D, C, G, D, C, G, D, D, C, Em, Am, G, C, D, D] * 2
    for b, r in enumerate(P):
        m3 = 3 if r in (Am, Em) else 4; ch = (0, 7, 12, 12 + m3, 19, 12 + m3, 12, 7)
        for i, q in enumerate(ch): s.put(b, i / 2, lute(r + 12 + q, .8), .17 if i % 4 == 0 else .11, -.35 + .08 * i)
        s.put(b, 0, bass(r, s.B * 1.8, .3), .16); s.put(b, 2, bass(r + 7, s.B * 1.7, .3), .11)
        if b % 8 >= 4 or b >= 16: [s.put(b, 0, pad(r + q, s.B * 4.2), .022, p) for q, p in ((12, -.5), (12 + m3, 0), (19, .5))]
    A = mel('D5:1 F#5:.5 G5:.5 A5:2 C6:1 B5:.5 A5:.5 G5:2 E5:1.5 G5:.5 C5:1 E5:1 D5:1.5 B4:.5 G4:2 A4:1 D5:1 F#5:1 A5:1 G5:1.5 E5:.5 C5:2 B4:1 D5:1 G5:1 F#5:1 D5:4')
    B_ = mel('A5:2 F#5:1 D5:1 G5:1.5 A5:.5 E5:2 G5:1 B5:1 E5:1 G5:1 A5:2 C6:1 A5:1 B5:1.5 A5:.5 G5:1 D5:1 E5:1 G5:1 C6:1 E5:1 F#5:1 E5:.5 F#5:.5 D5:3 -:3')
    s.play(0, A, calli, .040, .25); s.play(8, B_, clar, .055, .2); s.play(16, A, calli, .036, .25); s.play(16, A, bow, .045, -.3, -12); s.play(24, B_, clar, .055, .2); s.play(24, B_, bow, .04, -.3, -12)
    s.drums(range(4, 32), [(frame, .3, [(0, .16), (1.5, .07), (2, .12), (3, .09), (3.5, .07)]), (hat, .45, [(1, .022), (3, .022)])]); s.drums(range(16, 32), [(taiko, 0, [(0, .16)])]); s.out('m_quest', .26, 1.9)
def qfight():   # бой: 126 ударов, лютня и струнные отрывисто, барабаны
    s = Song(126, 24); D, Bb, C, A = 38, 34, 36, 33; P = [D, D, Bb, C, D, D, Bb, A] * 3
    for b, r in enumerate(P):
        for i in range(8): s.put(b, i / 2, stac(r + (0, 12, 0, 7, 0, 12, 10, 7)[i], .16), .26 + .10 * (i in (0, 3, 6)), -.2); s.put(b, i / 2, lute(r + 24 + (0, 3 if r in (D, A) else 4, 7, 12, 7, 3 if r in (D, A) else 4, 7, 10)[i], .3), .09, .4)
        s.put(b, 0, bass(r, s.B * 3.6, .7), .24)
        if b >= 8: s.put(b, 0, brass(r + 24, s.B * .7), .06, -.3); s.put(b, 0, brass(r + 31, s.B * .7), .05, .3); s.put(b, 1.5, brass(r + 24, s.B * .4), .05)
    M = mel('D5:1.5 E5:.5 F5:1 A5:1 G5:1 F5:.5 E5:.5 D5:2 F5:1.5 D5:.5 Bb4:2 E5:1 G5:1 C5:2 A5:1.5 G5:.5 F5:1 E5:1 F5:1 A5:1 D6:2 C6:1 Bb5:1 F5:2 E5:1 C#5:1 A4:2') if 'Bb' in str(mel.__code__.co_consts) else mel('D5:1.5 E5:.5 F5:1 A5:1 G5:1 F5:.5 E5:.5 D5:2 F5:1.5 D5:.5 A#4:2 E5:1 G5:1 C5:2 A5:1.5 G5:.5 F5:1 E5:1 F5:1 A5:1 D6:2 C6:1 A#5:1 F5:2 E5:1 C#5:1 A4:2')
    s.play(0, M, bow, .07, .1); s.play(8, M, clar, .06, .3); s.play(8, M, bow, .05, -.2, -12); s.play(16, M, brass, .10, .1, -12); s.play(16, M, bow, .05, .3)
    s.drums(range(24), [(taiko, 0, [(0, .8), (2.5, .5)]), (lambda: taiko(90, .6), -.3, [(1, .3), (3, .42), (3.5, .3)]), (frame, .35, [(q / 2, .13 + .08 * (q % 4 == 2)) for q in range(8)])]); [s.put(b, 0, cym(), .10, .3, True) for b in (0, 8, 16)]; s.out('m_qfight', .20, 1.3)
def qboss():   # хозяин подземелья: орган, хор, медь; 112 ударов
    s = Song(112, 24); C, Ab, G, F, Db = 36, 32, 31, 29, 37; P = [C, C, Ab, G, C, Db, F, G] * 3
    for b, r in enumerate(P):
        m3 = 3 if r in (C, F) else 4
        for i in range(8): s.put(b, i / 2, stac(r + 12 * (i % 2), .18), .34 + .10 * (i in (0, 3, 6)), -.1)
        s.put(b, 0, low(r + 12, s.B * 4.3), .16); [s.put(b, 0, organ(r + q, s.B * 3.8), .040, p) for q, p in ((24, -.4), (24 + m3, 0), (31, .4))]; s.put(b, 0, brass(r + 12, s.B * 1.1), .15); s.put(b, 2.5, brass(r + 12, s.B * .5), .11)
        if b >= 8: [s.put(b, 0, choir(r + 36 + q, s.B * 4.1, (800, 1200)), .036, p) for q, p in ((0, -.5), (m3, 0), (7, .5))]
    M = mel('C5:2 D#5:1 G5:1 F5:1 D#5:.5 D5:.5 C5:2 G#5:2 G5:1 D#5:1 D5:1 B4:1 G4:2 C5:1 G5:1 C6:2 C#6:1.5 C6:.5 G#5:2 F5:1 G#5:1 C6:1 G#5:1 G5:2 B5:2'); s.play(8, M, brass, .13, 0, -12); s.play(16, M, brass, .13, 0, -12); s.play(16, M, bow, .07, .3); s.play(0, M, box, .07, .3)
    s.drums(range(24), [(taiko, 0, [(0, .95), (1.5, .55), (2, .7)]), (lambda: taiko(80, .8), .3, [(3, .6), (3.25, .3), (3.5, .5)]), (frame, -.3, [(q / 2, .14) for q in range(8)])]); [s.put(b, 0, cym(), .14, .3, True) for b in (0, 8, 16)]; s.out('m_qboss', .30, 2.2)
def qfx():
    st = lambda x, w=.15, q=.7: rev(np.stack([x, x], 1), w, q); r = np.random.default_rng(11)
    b = np.zeros((int(1.9 * SR), 2)); k = 0; u = 0.; g = .07   # кубик по столу: удары всё чаще и тише
    while u < 1.45: d = .10; t = tt(d); f = r.uniform(900, 1500); add(b, u, (np.sin(T * f * t) * np.exp(-t * 90) + .6 * np.sin(T * f * 2.3 * t) * np.exp(-t * 130) + .7 * np.sin(T * 170 * t) * np.exp(-t * 60) + .5 * fil(nz(d), 1500, 7000) * np.exp(-t * 160)), (1 - u / 1.7) * r.uniform(.6, 1.), r.uniform(-.3, .3)); u += g; g = .06 + .16 * abs(np.sin(u * 5.)) * (1 - u / 2.2)
    save('q_dice', rev(b, .14, .6), .75)
    d = .55; t = tt(d); u = t / d; save('q_page', st(fil(nz(d), 900, 6500) * np.sin(np.pi * u ** .6) ** 2 * (.5 + .5 * np.abs(fil(nz(d), 0, 60)) / .05).clip(0, 1.4), .1, .4), .5)
    b = np.zeros((int(1.6 * SR), 2)); [add(b, i * .055, box(n, 1.1), .30, .3 * (-1) ** i) for i, n in enumerate((74, 78, 81, 86, 90, 93))]; save('q_heal', rev(b, .4, 1.4), .6)
    b = np.zeros((int(1.4 * SR), 2)); [add(b, i * .09 + r.uniform(0, .02), sum(np.sin(T * f * tt(.5)) * np.exp(-tt(.5) * 14) for f in (3100 + 240 * i, 5230 + 130 * i, 7400)) * .3, .6, r.uniform(-.4, .4)) for i in range(5)]; save('q_coin', rev(b, .12, .5), .55)
    d = 1.; t = tt(d); u = t / d; f = np.interp(u, (0, .25, 1), (300, 1500, 700)); x = np.sin(T * np.cumsum(f * (1 + .02 * np.sin(T * 13 * t))) / SR) * .5 + .5 * np.sin(T * np.cumsum(f * 1.5) / SR) + .8 * fil(nz(d), 1200, 7000); save('q_magic', st(x * np.sin(np.pi * u ** .5) ** 2 * np.exp(-u * 1.4), .4, 1.5), .6)
    d = .45; t = tt(d); u = t / d; save('q_arrow', st(fil(nz(d), 1400, 6000) * np.exp(-((u - .25) / .2) ** 2) + .9 * np.sin(T * (190 * t - 60 * t * t)) * np.exp(-t * 22), .1, .4), .6)
    d = 1.1; t = tt(d); u = t / d; save('q_fire', st(np.tanh(1.8 * (fil(nz(d), 120, 2600) * np.minimum(1, t / .05) * np.exp(-t * 4) * (.8 + .3 * fil(nz(d), 0, 30) / .02).clip(.3, 1.6) + .5 * np.sin(T * 60 * t) * np.exp(-t * 6))), .2, .9), .8)
    d = 1.2; t = tt(d); x = sum(np.sin(T * f * t + r.uniform(0, 6)) * np.exp(-t * r.uniform(5, 12)) for f in (2100, 2790, 3560, 4410, 5200, 6900)) * .2 + .6 * fil(nz(d), 3000, 11000) * np.exp(-t * 18); save('q_ice', st(x, .3, 1.2), .65)
    b = np.zeros((int(2.4 * SR), 2)); [add(b, w, brass(n, L), .5, p) for w, n, L, p in ((0, 62, .16, 0), (.16, 62, .14, 0), (.32, 62, .14, 0), (.48, 67, .5, -.2), (.48, 71, .5, .2), (1.0, 69, .25, 0), (1.25, 74, 1.0, 0), (1.25, 71, 1.0, .3), (1.25, 67, 1.0, -.3))]; save('q_win', rev(b, .28, 1.4), .7)
    b = np.zeros((int(2.8 * SR), 2)); [add(b, i * .34, brass(n, .42 if i < 3 else 1.3), .5) for i, n in enumerate((60, 58, 56, 55))]; save('q_lose', rev(b, .3, 1.6), .65)
F = dict(tale=tale, quest=quest, qfight=qfight, qboss=qboss, qfx=qfx)
def go(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(3) as ex: print(*ex.map(go, sys.argv[1:] or list(F)))

"""Музыка и звуки «Безумного казино» -> ../audio. python casino_sound.py [имена]. Зал: биг-бенд, бар: шоу, ложа: ночной джаз, палуба: шторм, темнота: на цыпочках"""
from winter_sound import *
from mess_sound import _r
Z_ = lambda n, x, v=.7: save('z_' + n, np.tanh(1.4 * x / (np.abs(x).max() + 1e-9)) * np.minimum(1, np.arange(len(x))[::-1] / 200), v)
clay = lambda f, v=1.: (mt((f, f * 1.62, f * 2.4), (90, 120, 150), .08) + .5 * fil(nz(.08), 2500, 11000) * np.exp(-tt(.08) * 130)) * v   # глиняная фишка
coin_ = lambda f: mt((f, f * 1.51, f * 2.32), (16, 22, 30), .35)
sw = lambda q: q if q % 1 == 0 else q // 1 + .64
voices = lambda n, d, up: lay(d, *[(_r.uniform(0, .25), fil(saw(1., np.cumsum(f * (1 + up * np.sin(np.pi * tt(d - .3) / (d - .3)) ** .7)) / SR), 350, 2600) * np.sin(np.pi * tt(d - .3) / (d - .3)) ** .6, _r.uniform(.3, 1)) for f in [_r.uniform(150, 420) for _ in range(n)]])
def fx():
    Z_('chip', lay(.25, (0, clay(3100), 1), (.045, clay(3500), .7), (.08, clay(2900), .4)), .5); Z_('card', lay(.2, (0, sl(.12, 1800, 9000, .4), 1), (.10, ck(1500, 130), .5)), .45)
    d = 5.4; t = tt(d); Z_('spin', fil(nz(d), 500, 4200) * (.75 + .25 * np.sin(T * np.cumsum(9 - 6 * t / d) / SR)) * np.minimum(1, t / .2) * np.minimum(1, (d - t) / .8) + .25 * fil(nz(d), 100, 420), .42)
    Z_('drop', lay(1.5, *[(q, clay(2300 + 260 * (i % 3)), 1. * .86 ** i) for i, q in enumerate(np.cumsum([0, .16, .14, .19, .11, .09, .16, .07, .05, .04, .03]))]), .6)
    Z_('dice', lay(1.7, *[(q, wd(_r.uniform(700, 1150), .08, 60) + .4 * clay(2600), v) for q, v in ((.02, .5), (.10, .6), (.19, .5), (.30, .7), (.92, 1.), (.97, .9), (1.12, .7), (1.18, .6), (1.32, .4), (1.40, .3), (1.47, .2))]), .65)
    d = 2.5; Z_('reel', lay(d, *[(q, ck(900 + 200 * (i % 2), 140, .06), .6) for i, q in enumerate(np.arange(0, d - .1, .042))], *[(.10 * i, bell(72 + (0, 4, 7, 12, 7, 4)[i % 6], .3), .22) for i in range(24)]), .40); Z_('stop', lay(.4, (0, wd(260, .2, 40), 1), (0, ck(1100, 90), .8), (.02, bell(79, .35), .35)), .5)
    Z_('win1', lay(1.4, *[(.09 * i, bell(n, .9), .6) for i, n in enumerate((76, 79, 84, 88))], *[(.25 + .05 * i, coin_(_r.uniform(2400, 3800)), .35) for i in range(9)]), .55); Z_('lose1', lay(1.1, *[(.17 * i, mute(n, .22), .8) for i, n in enumerate((62, 61, 60))], (.51, mute(56, .5), .8)), .42)
    Z_('big', lay(3.4, *[(.08 * i, bell(n, 1.2), .5) for i, n in enumerate((72, 76, 79, 84, 88, 91, 96))], *[(.6, trum(n, .8), .4) for n in (72, 76, 79)], *[(.3 + .035 * i, coin_(_r.uniform(2200, 4200)), .30) for i in range(70)]), .65)
    Z_('jackpot', lay(7., *[(.11 * i, bell((84, 88, 91, 96)[i % 4], .35), .35) for i in range(52)], *[(b + o, trum(n, .30), .34) for b in (.3, 2.5, 4.7) for o, c in ((0, (67, 72, 76)), (.35, (72, 76, 79)), (.7, (76, 79, 84)), (1.2, (79, 84, 88))) for n in c], *[(.4 + .028 * i, coin_(_r.uniform(2000, 4400)), .24) for i in range(220)]), .75)
    Z_('cash', lay(1.1, (0, ck(1500, 80), .8), (.07, wd(300, .2, 30), .6), (.14, bell(88, .9), .8), (.14, bell(95, .8), .5), (.25, coin_(3000), .3), (.33, coin_(3500), .3)), .55); Z_('coin', lay(.5, (0, coin_(2900), 1), (.07, coin_(3700), .9)), .45)
    Z_('glass', lay(1.4, (0, mt((2450, 4100, 6200), (7, 10, 16), .9), .8), (.25, fil(nz(.7), 700, 3200) * (.5 + .5 * np.sin(T * 13 * tt(.7))) * np.sin(np.pi * tt(.7) / .7), .5), (.9, mt((2100, 3700), (12, 16), .4), .5)), .45)
    Z_('bell', lay(3.2, *[(q, mt((784, 1190, 1980, 2790, 4100), (1.6, 2.4, 3.6, 5, 8), 2.6), 1.) for q in (0., .42)]), .7); Z_('cheer', lay(2.6, (0, voices(26, 2.4, .35), 1.), *[(_r.uniform(.1, 2.2), fil(nz(.05), 900, 5000) * np.exp(-tt(.05) * 70), .5) for _ in range(120)]), .5)
    for i, (f, k) in enumerate(((44, 1.0), (52, 1.5), (38, .8))): d = 4.5; t = tt(d); Z_('thun%d' % i, lay(d, (0, fil(nz(d), 30, 420) * np.exp(-t * k) * (.6 + .4 * np.sin(T * (1.1 + .5 * i) * t) ** 2), 1.4), (0, fil(nz(1.), 300, 4500) * np.exp(-tt(1.) * (7 + 3 * i)), .5 - .15 * i), (.5 + .2 * i, fil(nz(3.), 25, 180) * np.sin(np.pi * tt(3.) / 3.) ** 2, 1.3), (0, kn(f, 3, 2.), .8)), .75)
    d = 2.6; t = tt(d); Z_('splash', fil(nz(d), 160, 2400) * np.minimum(1, t / .18) * np.exp(-np.maximum(0, t - .25) * 1.9) + .6 * fil(nz(d), 2500, 10000) * np.minimum(1, t / .3) * np.exp(-np.maximum(0, t - .35) * 2.6), .55)
    d = 2.8; t = tt(d); Z_('horn', sum(fil(saw(f, t), 60, 1100) for f in (92.5, 116.5, 139)) * np.minimum(1, t / .12) * np.minimum(1, (d - t) / .5), .6); Z_('off', lay(1.8, (0, ck(500, 40, .3), 1), (.03, gl(420, 38, 1.5) * np.exp(-tt(1.5) * 1.5), .9)), .6); Z_('on', lay(1.4, (0, ck(700, 50, .2), 1), (.05, gl(50, 330, .9) * np.minimum(1, (.9 - tt(.9)) / .2), .5), (.5, bell(84, .8), .3)), .5)
    Z_('happy', lay(1.8, *[(.10 * i, bell(n, 1.), .5) for i, n in enumerate((72, 76, 79, 84, 79, 84, 88, 91))], *[(.8, trum(n, .5), .3) for n in (72, 76, 79, 84)]), .55); Z_('mask', lay(2.2, *[(.28 * i, glass(n, 1.4), .6) for i, n in enumerate((69, 72, 75, 78))]), .5)
    d = .9; t = tt(d); Z_('whist', np.sin(T * np.cumsum(2300 + 130 * np.sign(np.sin(T * 26 * t))) / SR) * np.minimum(1, t / .02) * np.minimum(1, (d - t) / .08) + .25 * fil(nz(d), 2000, 7000), .5)
    d = 2.2; t = tt(d); Z_('creak', fil(saw(1., np.cumsum(38 + 30 * np.sin(np.pi * t / d) + 9 * np.sin(T * 1.7 * t)) / SR), 180, 1700) * np.sin(np.pi * t / d) ** 1.4 + .5 * fil(nz(d), 40, 160) * np.sin(np.pi * t / d), .6)
    Z_('step', lay(.3, (0, bell(84, .28), 1)), .45); Z_('miss', lay(.3, (0, mute(50, .2), 1)), .4)
def beds6():   # воздух казино и палубы
    r = np.random.default_rng(81); d = 12.; n = int(d * SR); t = tt(d)[:n]; new = lambda: np.zeros((n, 2)); u = lambda: r.uniform(0, d); p = lambda: r.uniform(-.85, .85)
    air = lambda a, b, dep=.5, per=2: np.stack([fil(r.normal(0, 1, n), a, b) for _ in range(2)], 1) * (1 - dep + dep * np.sin(np.pi * t * per / d) ** 2)[:, None]; lp = lambda nm, b, v=.5: save('b_z_' + nm, rev(b, .28, 1.6, True).mean(1), v, False, True)
    b = new() + .25 * air(120, 500, .3)
    for _ in range(150): f = r.uniform(130, 400); q = r.uniform(.25, .7); add(b, u(), fil(saw(1., np.cumsum(f * (1 + .12 * np.sin(T * r.uniform(2, 5) * tt(q)))) / SR), 300, 2000) * np.sin(np.pi * tt(q) / q), .022, p(), True)   # говор
    for _ in range(9):   # звоночки автоматов вдалеке
        k = r.choice([72, 74, 76, 79, 81]); a = u(); pp = p(); [add(b, a + .11 * i, bell(int(k) + m, .5), .020, pp, True) for i, m in enumerate((0, 4, 7, 12, 7, 12))]
    [add(b, u(), clay(r.uniform(2700, 3600)), .06, p(), True) for _ in range(34)]; [add(b, u(), mt((2450, 4100), (9, 13), .6), .02, p(), True) for _ in range(7)]; lp('in', b)
    b = new() + .8 * air(2600, 11000, .25, 3) + 1.1 * air(120, 700, .8, 3) + .5 * air(400, 1700, .85, 2); [add(b, u(), fil(nz(2.4), 120, 1500) * np.sin(np.pi * tt(2.4) / 2.4) ** 2, .30, p(), True) for _ in range(6)]; [add(b, u(), kn(r.uniform(50, 70), 5, 1.), .10, p(), True) for _ in range(4)]; lp('out', b)
def band(s, b, c, v=1.):   # ход баса, гитара на слабую долю, тарелочки свингом
    low_(s, b, c, ((0, 0), (1, 4 if c[1][1] == 4 else 3), (2, 7), (3, 9)), .30 * v, .85, .3); [s.put(b, sw(q), accord(voice(c, 24, k), .13), .026 * v, .4) for q in (1.5, 3.5) for k in (0, 1, 2)]
SWING = [(kick, 0, [(0, .20), (2, .17)]), (snare, .1, [(1, .10), (3, .11)]), (tick, .4, [(0, .05), (1, .06), (1.64, .035), (2, .05), (3, .06), (3.64, .035)])]
def shout(s, b, c, qs, v=.05): [s.put(b, sw(q), trum(voice(c, 24, k), d), v, (-.35, 0, .35)[k]) for q, d in qs for k in (0, 1, 2)]   # медь аккордами
def hall():   # зал: биг-бенд, город не спит
    s = Song(168, 24); P = chords('C Am F G7 C E7 Am D7 F Fm C A7 D7 G7 C G7 F F C C D7 D7 G7 G7')
    for b, c in enumerate(P): band(s, b, c); b % 4 == 3 and shout(s, b, c, ((0, .3), (1.5, .3), (3, .5)), .05); 16 <= b and shout(s, b, c, ((.5, .25), (2, .5)), .038)
    s.play(0, mel('G5:.64 C6:.36 E6:1 D6:.64 C6:1.36 A5:1 C6:.64 E6:1.36 C6:1 A5:.64 F5:.36 A5:1 C6:1 F6:1 D6:2 -:2 E6:1 G6:.64 E6:.36 C6:1 G5:1 G#5:.64 B5:.36 E6:1 D6:1 B5:1 C6:1.64 A5:.36 E5:2 F#5:1 A5:1 C6:2'), trum, .11, .05)
    s.play(8, mel('A5:.64 C6:.36 F6:1.64 E6:.36 C6:1 G#5:.64 C6:.36 F6:1 G#6:2 G6:1 E6:.64 C6:.36 G5:2 C#6:1 E6:1 G6:.64 E6:.36 C#6:1 D6:1 F#6:.64 A6:.36 F#6:1 D6:1 F6:1 D6:.64 B5:.36 G5:2 C6:1 -:.64 G5:.36 C6:2 -:4'), clar, .12, -.1)
    s.play(16, mel('F6:2 C6:1 A5:1 C6:.64 F6:.36 A6:1 G6:2 E6:2 C6:1 G5:1 E6:.64 G6:.36 C7:1 G6:2 F#6:2 D6:1 A5:1 D6:.64 F#6:.36 A6:1 F#6:2 G6:1 F6:1 D6:1 B5:1 G5:.64 A5:.36 B5:.64 D6:.36 F6:2'), trum, .11, .05)
    HD(s, range(24), SWING); [s.put(b, 0, cym(), .12, .3, True) for b in (0, 8, 16)]; HD(s, (15, 23), [(snare, .1, [(q / 3, .05 + .006 * q) for q in range(12)])]); s.out('m_z_hall', .20, 1.4)
def bar():   # бар и сцена: румба под софитами
    s = Song(132, 16); P = chords('Am Am Dm Dm E7 E7 Am Am Dm G7 C F Dm E7 Am E7')
    for b, c in enumerate(P): low2(s, b, c, ((0, .9), (1.5, .4), (2, .9), (3, .7)), .20); [s.put(b, q, accord(voice(c, 24, k), .16), .032, .35) for q in (.5, 1.5, 2.5, 3.5) for k in (0, 1, 2)]; arp(s, b, c, harp, (None, 3, None, 4, None, 5, None, 4), .04, -.4)
    s.play(0, mel('E6:1.5 C6:.5 A5:1 E5:1 A5:.5 B5:.5 C6:.5 E6:.5 A6:2 F6:1.5 D6:.5 A5:2 D6:.5 E6:.5 F6:.5 A6:.5 D6:2 E6:1.5 D6:.5 B5:1 G#5:1 B5:.5 D6:.5 E6:.5 G#6:.5 B6:2 A6:1 E6:1 C6:2 A5:3 -:1'), clar, .12, .1)
    s.play(8, mel('D6:1 F6:1 A6:1.5 F6:.5 B5:1 D6:1 G6:2 E6:1 G6:.5 E6:.5 C6:1 G5:1 A5:1 C6:1 F6:2 F6:.5 E6:.5 D6:1 A5:2 G#5:1 B5:1 E6:1 D6:1 C6:1 A5:1 E6:1 C6:1 B5:2 E6:2'), trum, .10, -.1)
    HD(s, range(16), [(kick, 0, [(0, .20), (1.5, .11), (2, .18)]), (snip, .4, [(q / 2, .040 if q % 2 else .025) for q in range(8)]), (tick, -.4, [(0, .06), (1.5, .06), (3, .06)]), (jing, .5, [(1, .02), (3, .02)])]); s.out('m_z_bar', .24, 1.5)
def vip():   # ложа: ночной джаз с сурдиной
    s = Song(96, 16); P = chords('Dm Gm C7 F Bb Gm A7 A7 Dm Gm C7 F Bb Em A7 Dm')
    for b, c in enumerate(P): low_(s, b, c, ((0, 0), (1, 4 if c[1][1] == 4 else 3), (2, 7), (3, 9)), .26, .95, .3); pads(s, b, c, .014, choir, 24); [s.put(b, sw(q), harp(voice(c, 24, k), 1.2), .045, .35) for q in (1.5, 3) for k in (0, 1, 2)]
    s.play(0, mel('A5:1.64 F5:.36 D5:2 -:1 D5:.64 G5:.36 Bb5:2 C6:1.64 Bb5:.36 G5:1 E5:1 A5:3 -:1 D6:1.64 C6:.36 Bb5:1 F5:1 G5:1 Bb5:1 D6:2 C#6:2 A5:1 E5:1 G5:3 -:1'), mute, .12, .1)
    s.play(8, mel('F5:.64 A5:.36 D6:2 C6:1 Bb5:1 G5:1 D5:2 E5:.64 G5:.36 C6:1 Bb5:1 G5:1 A5:2 C6:1 F5:1 D5:1 F5:1 Bb5:2 B5:1 G5:1 E5:2 C#5:1 E5:1 G5:1 A5:1 D5:4'), clar, .11, -.1)
    HD(s, range(16), [(tick, .4, [(0, .05), (1, .06), (1.64, .035), (2, .05), (3, .06), (3.64, .035)]), (kick, 0, [(0, .12), (2, .08)])]); s.out('m_z_vip', .34, 2.4)
def deck():   # палуба: волны, валторны, ветер
    s = Song(108, 16, 3); P = chords('Dm Dm Bb C Dm Gm A A Dm Dm F C Gm Bb A Dm')
    for b, c in enumerate(P): ost(s, b, c, (0, 1, 2, 1, 2, 1), .10, 12, acc=(0,)); low2(s, b, c, ((0, 1.6),), .20); pads(s, b, c, .026, choir, 12)
    s.play(0, mel('D5:2 F5:1 A5:3 Bb5:2 A5:1 G5:3 F5:1 A5:1 D6:1 Bb5:2 G5:1 E5:3 C#5:3'), horn, .14, 0); s.play(8, mel('D6:2 C6:1 A5:3 C6:1 A5:1 F5:1 E5:2 G5:1 Bb5:1 D6:1 G6:1 F6:2 D6:1 C#6:2 E6:1 D6:3'), bow, .12, -.15)
    HD(s, range(16), [(timp38, 0, [(0, .16), (2, .06)]), (frame, .3, [(1, .07), (2, .07)])]); [s.put(b, 0, cym(), .10, .3, True) for b in (0, 8)]; s.out('m_z_deck', .34, 2.6)
def dark():   # свет погас: на цыпочках
    s = Song(120, 16); P = chords('Em Em C7 B7 Em Em C7 B7 Am Em F#m B7 Em C B7 Em')
    for b, c in enumerate(P): [s.put(b, sw(q), pizz(voice(c, 12, k)), .22, -.2) for q, k in ((0, 0), (1.5, 1), (2, 2), (3.5, 1))]; low2(s, b, c, ((0, .3), (2, .3)), .16); [s.put(b, 3, glass(voice(c, 36, k), 1.2), .03, .5) for k in (0, 1)]
    s.play(0, mel('E5:.64 G5:.36 B5:1 -:2 Bb5:.64 B5:.36 E6:1 -:2 C6:.64 Bb5:.36 G5:1 E5:1 -:1 D#5:1 F#5:1 -:2 E5:.64 G5:.36 B5:1 D6:1 -:1 E6:1 B5:1 -:2 G5:1 Bb5:.64 C6:.36 E6:1 -:1 D#6:1 B5:1 -:2'), clar, .12, .1); s.play(8, mel('A5:1 C6:1 E6:2 B5:1 G5:1 E5:2 F#5:1 A5:1 C#6:2 B5:1 D#6:1 F#6:2 E6:1 -:1 B5:1 -:1 C6:1 G5:1 E5:2 D#5:1 F#5:1 A5:2 E5:1 -:3'), mute, .10, -.1)
    HD(s, range(16), [(tick, .4, [(1, .05), (1.64, .03), (3, .05), (3.64, .03)]), (snip, -.4, [(0, .03), (2, .03)])]); s.out('m_z_dark', .32, 2.)
F = dict(fx=fx, beds=beds6, hall=hall, bar=bar, vip=vip, deck=deck, dark=dark)
def go6(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex: print(*ex.map(go6, sys.argv[1:] or list(F)))

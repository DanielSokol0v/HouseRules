"""Музыка и звуки «Шоу Хохотуна» -> ../audio. python quiz_sound.py [имена]. Заставка: джингл телешоу, раздумье: часы и пиццикато, беготня: галоп, финал: литавры, победа: марш"""
from casino_sound import *
from mess_sound import _r
Q_ = lambda n, x, v=.7: save('qz_' + n, np.tanh(1.4 * x / (np.abs(x).max() + 1e-9)) * np.minimum(1, np.arange(len(x))[::-1] / 200), v)
def fx():
    Q_('right', lay(1.5, *[(.08 * i, bell(n, 1.1), .6) for i, n in enumerate((79, 83, 86, 91))], *[(.32, trum(n, .5), .28) for n in (67, 71, 74)]), .55)
    d = .9; Q_('wrong', lay(1.1, (0, fil(saw(98., tt(d)) + saw(103.5, tt(d)), 60, 1500) * np.minimum(1, (d - tt(d)) / .06), 1.), (.0, kn(60, 14, .3), .6)), .45)
    Q_('pick', lay(.22, (0, clay(1900), 1), (.02, bell(84, .2), .4)), .45); Q_('lock', lay(.5, (0, ck(900, 90), .8), (.05, bell(76, .4), .6), (.12, bell(83, .4), .5)), .42)
    Q_('buzz', lay(1.0, (0, mt((523, 1050, 1580, 2100), (4, 5, 7, 9), .9), 1.), (0, fil(saw(262., tt(.35)), 200, 3000), .5)), .65); Q_('green', lay(.8, (0, mt((988, 1976, 2960), (5, 7, 9), .7), 1.), (.0, ck(2000, 80), .6)), .7)
    Q_('open', lay(4.4, *[(b + .09 * k, trum(n, l), .34) for b, l, c in ((0, .16, (60, 64, 67)), (.36, .16, (60, 64, 67)), (.54, .16, (62, 65, 69)), (.72, .9, (64, 67, 72)), (1.7, 1.6, (67, 72, 76))) for k, n in enumerate(c)], *[(.05 * i, ck(1800, 60, .06), .3 + .02 * i) for i in range(34)], (1.7, cym(), .9), *[(1.8 + .07 * i, bell(n, 1.1), .3) for i, n in enumerate((84, 88, 91, 96, 100))]), .7)
    Q_('title', lay(1.7, (0, fil(nz(.5), 600, 6000) * tt(.5) * 2, .5), *[(.42, trum(n, .6), .4) for n in (62, 67, 71, 74)], (.42, cym(), .5), (.42, kn(55, 6, .8), .8)), .55)
    Q_('event', lay(3.0, *[(.16 * i, glass(n, 1.6), .5) for i, n in enumerate((68, 71, 74, 77, 80, 83))], (1.05, kn(41, 2, 1.8), 1.), *[(1.05, fil(saw(f, tt(1.6)), 60, 900) * np.exp(-tt(1.6) * 1.6), .35) for f in (82, 98, 116)], (1.05, cym(), .4)), .65)
    Q_('clap', lay(2.6, *[(max(0., _r.normal(.9, .55)), fil(nz(.05), 900 + _r.uniform(0, 900), 5200) * np.exp(-tt(.05) * _r.uniform(60, 110)), _r.uniform(.2, .7)) for _ in range(420)], (0, voices(14, 2.0, .3), .45)), .5)
    Q_('oh', lay(1.9, (0, voices(24, 1.7, -.28), 1.)), .45); Q_('run', lay(1.0, *[(.12 * i, trum(n, .10), .5) for i, n in enumerate((67, 67, 72, 76))], (.48, trum(79, .35), .6), (.48, cym(), .25)), .5)
    Q_('points', lay(1.6, *[(.045 * i, clay(2000 + 50 * i), .5) for i in range(24)], (1.12, bell(88, .5), .7), (1.12, bell(95, .5), .4)), .45); Q_('card', lay(1.0, (0, sl(.2, 1500, 8000, .4), .7), *[(.2 + .10 * i, glass(n, .7), .5) for i, n in enumerate((81, 76))]), .45)
    Q_('win', lay(6.4, *[(b + .02 * k, trum(n, l), .30) for b, l, c in ((0, .2, (60, 64, 67)), (.25, .2, (60, 64, 67)), (.5, .2, (60, 64, 67)), (.75, .7, (65, 69, 72)), (1.5, .7, (67, 71, 74)), (2.25, 2.4, (72, 76, 79))) for k, n in enumerate(c)], *[(2.3 + .10 * i, bell((84, 88, 91, 96)[i % 4], .6), .28) for i in range(30)], (2.25, cym(), 1.), (0, kn(50, 4, 1.), .7), (2.25, kn(44, 2, 2.), .9)), .75)
def theme():   # заставка: бодрый свинг телешоу, колокольчики и медь
    s = Song(152, 24); P = chords('G Em Am D7 G E7 Am D7 C Cm G E7 A7 A7 D7 D7 G Em Am D7 C D7 G D7')
    for b, c in enumerate(P): band(s, b, c); b % 4 == 3 and shout(s, b, c, ((0, .2), (1, .2), (1.5, .4)), .045); arp(s, b, c, harp, (3, None, 4, None, 5, None, 4, None), .035, -.4)
    s.play(0, mel('B5:.64 D6:.36 G6:1 D6:1 B5:1 E6:.64 D6:.36 B5:1 G5:2 C6:.64 E6:.36 A6:1 E6:1 C6:1 F#6:2 D6:2 B5:.64 D6:.36 G6:1 B6:2 G#6:1 E6:1 B5:2 C6:1 E6:1 A6:1.64 G6:.36 F#6:1 D6:1 A5:2'), clar, .12, .1)
    s.play(8, mel('G6:1.64 E6:.36 C6:2 G6:1.64 D#6:.36 C6:2 D6:1 B5:1 G5:2 G#5:1 B5:1 E6:2 C#6:.64 E6:.36 G6:1 E6:2 A6:1 G6:1 E6:1 C#6:1 D6:1 F#6:1 A6:2 C7:1 A6:1 F#6:1 D6:1'), trum, .10, -.1)
    s.play(16, mel('G6:1 D6:.64 B5:.36 G5:1 B5:1 E6:1 B5:.64 G5:.36 E5:1 G5:1 A5:1 C6:1 E6:1 A6:1 F#6:.64 E6:.36 D6:1 C6:2 E6:1 G6:1 C7:1 G6:1 A6:1 F#6:1 D6:1 F#6:1 G6:3 -:1 D6:.64 E6:.36 F#6:1 A6:2'), clar, .12, .1)
    HD(s, range(24), SWING); [s.put(b, 0, cym(), .10, .3, True) for b in (0, 8, 16)]; s.out('m_s_theme', .22, 1.5)
def think():   # раздумье: часы, пиццикато, вопросительный кларнет
    s = Song(116, 16); P = chords('Am Am F E7 Am Dm Bdim E7 F F Dm Am Bdim E7 Am E7') if False else chords('Am Am F E7 Am Dm Bb E7 F F Dm Am Bb E7 Am E7')
    for b, c in enumerate(P): [s.put(b, q, pizz(voice(c, 12, k)), .20, -.2) for q, k in ((0, 0), (1, 1), (2, 2), (3, 1))]; low2(s, b, c, ((0, .4), (2.5, .3)), .15); [s.put(b, 1.5, glass(voice(c, 36, k), .8), .022, .5) for k in (0, 2)]; pads(s, b, c, .010, choir, 12)
    s.play(0, mel('E5:.5 A5:.5 C6:1 -:2 B5:.5 A5:.5 E5:1 -:2 F5:.5 A5:.5 C6:1 -:1 E6:1 D6:1 B5:1 -:2 E5:.5 A5:.5 C6:1 -:2 D6:.5 F6:.5 A5:1 -:2 Bb5:1 D6:1 F6:1 D6:1 E6:1 G#5:1 -:2'), clar, .09, .1); s.play(8, mel('C6:1 A5:1 F5:2 C6:1 F6:1 A5:2 D6:1 F6:1 D6:1 A5:1 C6:1 A5:1 E5:2 F5:1 Bb5:1 D6:2 E6:1 D6:1 B5:1 G#5:1 A5:3 -:1 -:4'), mute, .08, -.1)
    HD(s, range(16), [(tick, .4, [(q, .07 if q % 2 == 0 else .045) for q in range(4)]), (snip, -.4, [(q + .5, .020) for q in range(4)])]); s.out('m_s_think', .28, 1.8)
def fast():   # беготня: галоп
    s = Song(176, 16); P = chords('C C G7 G7 G7 G7 C C F F C A7 D7 G7 C G7')
    for b, c in enumerate(P): low2(s, b, c, ((0, .4), (2, .4)), .20); [s.put(b, q, accord(voice(c, 24, k), .10), .034, .35) for q in (1, 1.5, 3, 3.5) for k in (0, 1, 2)]
    s.play(0, mel('G5:.5 G5:.5 E6:1 D6:.5 C6:.5 E6:1 G6:.5 E6:.5 C6:1 G5:2 F5:.5 F5:.5 D6:1 C6:.5 B5:.5 D6:1 F6:.5 D6:.5 B5:1 G5:2 G5:.5 A5:.5 B5:.5 C6:.5 D6:.5 E6:.5 F6:.5 D6:.5 G6:1 F6:1 D6:1 B5:1 C6:.5 E6:.5 G6:.5 E6:.5 C6:1 G5:1 C6:2 -:2'), trum, .11, .05)
    s.play(8, mel('A5:.5 C6:.5 F6:1 E6:.5 F6:.5 A6:1 C7:.5 A6:.5 F6:1 C6:2 E6:.5 G6:.5 C7:1 G6:.5 E6:.5 C6:1 C#6:.5 E6:.5 G6:1 E6:1 C#6:1 D6:.5 F#6:.5 A6:1 F#6:1 D6:1 F6:.5 D6:.5 B5:.5 G5:.5 A5:.5 B5:.5 D6:.5 F6:.5 E6:1 C6:1 C6:2 D6:1 F6:1 G6:2'), clar, .12, -.1)
    HD(s, range(16), [(kick, 0, [(0, .20), (2, .18)]), (snare, .1, [(1, .09), (1.5, .05), (3, .09), (3.5, .06)]), (tick, .4, [(q / 2, .035) for q in range(8)])]); s.out('m_s_fast', .20, 1.2)
def final():   # финал: литавры, хор, часы вдвое быстрее
    s = Song(126, 16); P = chords('Dm Dm Bb Bb Gm Gm A A Dm Bb F C Gm Bb A A')
    for b, c in enumerate(P): ost(s, b, c, (0, 2, 1, 2, 0, 2, 1, 2), .10, 12, acc=(0, 4)); low2(s, b, c, ((0, 1.6), (2, 1.6)), .20); pads(s, b, c, .026, choir, 12)
    s.play(0, mel('D5:3 A5:1 D6:3 C6:1 Bb5:3 F5:1 D5:4 G5:2 Bb5:2 D6:3 Bb5:1 A5:2 C#6:2 E6:4'), horn, .14, 0); s.play(8, mel('F6:2 D6:1 A5:1 D6:2 F6:2 C6:2 A5:2 E6:2 G6:1 E6:1 D6:2 Bb5:2 D6:1 F6:1 Bb6:2 A6:3 G6:1 E6:2 C#6:2'), bow, .12, -.15)
    HD(s, range(16), [(timp38, 0, [(0, .18), (1.5, .08), (2, .12)]), (tick, .4, [(q / 2, .05) for q in range(8)])]); [s.put(b, 0, cym(), .12, .3, True) for b in (0, 8)]; s.out('m_s_final', .32, 2.2)
def win():   # победа: парадный марш
    s = Song(126, 16); P = chords('F F C7 C7 C7 C7 F F Bb Bb F D7 Gm C7 F F')
    for b, c in enumerate(P): low2(s, b, c, ((0, .8), (2, .8)), .20); [s.put(b, q, trum(voice(c, 12, k), .16), .032, (-.3, 0, .3)[k]) for q in (1, 3) for k in (0, 1, 2)]; pads(s, b, c, .012, choir, 12)
    s.play(0, mel('C6:1.5 A5:.5 F5:1 A5:1 C6:1 F6:1 C6:2 Bb5:1.5 G5:.5 E5:1 G5:1 Bb5:1 E6:1 Bb5:2 C6:1.5 D6:.5 E6:1 F6:1 G6:1 E6:1 C6:2 F6:1 A6:1 G6:1 E6:1 F6:3 -:1'), trum, .13, .05); s.play(8, mel('D6:1.5 F6:.5 Bb6:2 A6:1 F6:1 D6:2 C6:1.5 F6:.5 A6:2 F#6:1 A6:1 D6:2 G6:1.5 F6:.5 D6:1 Bb5:1 C6:1 E6:1 G6:1 E6:1 F6:1 C6:1 A5:1 C6:1 F6:3 -:1'), trum, .13, -.05)
    HD(s, range(16), [(kick, 0, [(0, .20), (2, .18)]), (snare, .1, [(1, .10), (2.5, .05), (3, .10), (3.5, .06)]), (jing, .5, [(q, .02) for q in range(4)])]); [s.put(b, 0, cym(), .12, .3, True) for b in (0, 4, 8, 12)]; s.out('m_s_win', .26, 1.8)
def bed():   # воздух студии: гул ламп, шёпот зала
    r = np.random.default_rng(91); d = 12.; n = int(d * SR); t = tt(d)[:n]; b = np.zeros((n, 2)); u = lambda: r.uniform(0, d); p = lambda: r.uniform(-.85, .85)
    b += .20 * np.stack([fil(r.normal(0, 1, n), 100, 420) for _ in range(2)], 1); b += .006 * (np.sin(T * 100 * t) + .4 * np.sin(T * 300 * t))[:, None]
    for _ in range(90): f = r.uniform(150, 380); q = r.uniform(.25, .7); add(b, u(), fil(saw(1., np.cumsum(f * (1 + .12 * np.sin(T * r.uniform(2, 5) * tt(q)))) / SR), 300, 1600) * np.sin(np.pi * tt(q) / q), .016, p(), True)
    [add(b, u(), wd(r.uniform(180, 320), .12, 40), .02, p(), True) for _ in range(8)]; save('b_w_studio', rev(b, .28, 1.4, True).mean(1), .4, False, True)
F = dict(fx=fx, theme=theme, think=think, fast=fast, final=final, win=win, bed=bed)
def go7(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex: print(*ex.map(go7, sys.argv[1:] or list(F)))

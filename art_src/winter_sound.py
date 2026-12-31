"""Музыка и звуки «Новогоднего переполоха» -> ../audio. python winter_sound.py [имена]. У каждой зоны и забавы своя тема"""
from wild_sound import *
from mess_sound import _r
N_ = lambda n, x, v=.7: save('n_' + n, np.tanh(1.4 * x / (np.abs(x).max() + 1e-9)) * np.minimum(1, np.arange(len(x))[::-1] / 200), v)
puff = lambda d, k, a=400, b=6000: fil(nz(d), a, b) * np.exp(-tt(d) * k)
crk = lambda d, n, a, b, v=.5: lay(d, *[(_r.uniform(a, b), puff(.05, 90, 2500, 12000), _r.uniform(.2, 1) * v) for _ in range(n)])
def fx():
    N_('splat', lay(.5, (0, puff(.4, 24, 350, 5200), 1), (0, kn(95, 26, .3), .9), (.05, crk(.4, 12, 0, .25), .5)), .7)
    N_('pop', lay(.6, (0, kn(150, 22, .4, 3), 1), (0, puff(.3, 34, 500, 9000), 1), (.04, crk(.5, 22, 0, .4), .5)), .75)
    N_('boom', lay(2.2, (0, kn(48, 6, 1.6, 4), 1.7), (0, puff(1.4, 5, 60, 2600), 1.1), (0, puff(.2, 40, 900, 9000), .7), (.12, crk(2., 46, 0, 1.5), .7)), .9)
    N_('sky', lay(3., (0, kn(58, 5, 1.8, 3), 1.3), (0, puff(1.8, 3.4, 90, 1500), .8), (.25, crk(2.7, 130, 0, 2.2), .9), (.3, puff(2., 2.2, 4000, 12000), .25)), .85)
    d = 1.1; t = tt(d); N_('fly', fil(nz(d), 700, 7000) * np.minimum(1, t / .03) * np.exp(-t * 2.2) + .28 * gl(620, 1500, d, .02) * np.exp(-t * 1.5), .55)
    d = 1.5; t = tt(d); N_('rise', gl(480, 2300, d, .03) * .55 * np.minimum(1, t / .05) * np.minimum(1, (d - t) / .2) + .5 * fil(nz(d), 900, 6000) * np.minimum(1, (d - t) / .4), .5)
    d = 2.6; t = tt(d); N_('fount', fil(nz(d), 2200, 12000) * (.55 + .45 * np.abs(np.sin(T * 9 * t + 3 * np.sin(T * 2 * t)))) * np.minimum(1, t / .08) * np.minimum(1, (d - t) / .5) + .5 * crk(d, 60, 0, 2.3), .45)
    N_('tock', lay(.3, (0, wd(520, .25, 36), 1), (0, puff(.12, 60, 500, 5000), .5)), .5); N_('box', lay(1., (0, wd(230, .3, 28), .8), (.05, puff(.3, 18, 1500, 8000), .4), *[(.12 + .07 * i, bell(n, .7), .5) for i, n in enumerate((79, 84, 88))]), .6)
    N_('chime', lay(1.5, *[(.08 * i, bell(n, 1.2), .6) for i, n in enumerate((84, 88, 91, 96))]), .55); N_('photo', lay(.5, (0, ck(1800, 90), 1), (.07, ck(1200, 80), .8), (.09, puff(.25, 14, 3000, 9000), .25)), .5)
    N_('freeze', lay(1.2, (0, puff(.5, 9, 2500, 12000), .6), *[(.05 * i, mt((f, f * 1.53, f * 2.3), (14, 20, 28), .5), .6) for i, f in enumerate((1700, 2300, 2900, 3700, 4500))], (.2, crk(.9, 18, 0, .6), .7)), .6)
    d = 2.; t = tt(d); N_('sled', (fil(nz(d), 300, 3600) * (.8 + .2 * np.sin(T * 6 * t)) + .3 * fil(nz(d), 4000, 10000)) * np.minimum(1, t / .15) * np.minimum(1, (d - t) / .5), .45)
def ride():   # полозья по снегу, петля: шорох, скрип наста и ветер
    d = 3.; n = int(d * SR); t = tt(d)[:n]; r = np.random.default_rng(4); x = fil(r.normal(0, 1, n), 300, 2600) * (.8 + .2 * np.sin(T * 4 * t)) + .5 * fil(r.normal(0, 1, n), 3500, 9000) * (.6 + .4 * np.sin(T * 7 * t)) + .5 * fil(r.normal(0, 1, n), 60, 240); k = int(.4 * SR); w = np.linspace(0, 1, k); y = x[k:].copy(); y[-k:] = y[-k:] * np.sqrt(1 - w) + x[:k] * np.sqrt(w); save('r_sled', y, .55, False, True)
def beds5():   # воздух пяти зимних мест
    r = np.random.default_rng(31); d = 12.; n = int(d * SR); t = tt(d)[:n]; new = lambda: np.zeros((n, 2)); u = lambda: r.uniform(0, d); p = lambda: r.uniform(-.8, .8)
    def air(a, b, dep=.5, per=2): return np.stack([fil(r.normal(0, 1, n), a, b) for _ in range(2)], 1) * (1 - dep + dep * np.sin(np.pi * t * per / d) ** 2)[:, None]
    lp = lambda nm, b, v=.5: save('b_w_' + nm, rev(b, .25, 1.8, True).mean(1), v, False, True); far = lambda b, k: [add(b, u(), puff(1., 5, 60, 500), .10, p(), True) for _ in range(k)]
    crowd = lambda b, k: [add(b, u(), fil(saw(1., np.cumsum(r.uniform(170, 380) + 60 * np.sin(np.pi * tt(.6) / .6)) / SR), 300, 1500) * np.sin(np.pi * tt(.6) / .6), .020, p(), True) for _ in range(k)]
    b = new() + .8 * air(200, 900, .5, 2) + .15 * air(3000, 8000, .8, 3); crowd(b, 22); [add(b, i * .75 + .1, jing(), .030, .5, True) for i in range(16)]; [add(b, q, bell(n_, 2.4), .05, -.6, True) for q, n_ in ((2., 72), (2.75, 76), (8., 79), (8.75, 72))]; [add(b, u(), puff(.12, 40, 3000, 9000), .05, p(), True) for _ in range(20)]; lp('village', b)
    b = new() + 1.1 * air(250, 1100, .7, 2) + .25 * air(3000, 8000, .8, 3); [add(b, 2. * i + .3, np.convolve(puff(.5, 8, 300, 2500), np.ones(9) / 9, 'same'), .09, .6 * (-1) ** i, True) for i in range(6)]; [add(b, u(), wd(r.uniform(160, 240), .3), .06, p(), True) for _ in range(4)]; lp('fort', b)
    b = new() + 1. * air(120, 700, .85, 3) + .25 * air(2000, 7000, .9, 3); [add(b, u(), kn(r.uniform(60, 90), 8, .7), .10, p(), True) for _ in range(4)]; [add(b, u(), wd(r.uniform(140, 210), .4, 16), .07, p(), True) for _ in range(6)]; [add(b, q, bell(65, 2.8), .05, .5, True) for q in (3., 9.)]; lp('pier', b)
    b = new() + 1. * air(350, 1500, .8, 2) + .2 * air(3000, 9000, .8, 3); crowd(b, 8); far(b, 5); [add(b, u(), fil(nz(.9), 600, 2600) * np.sin(np.pi * tt(.9) / .9) ** 2, .05, p(), True) for _ in range(6)]; lp('roofs', b)
    b = new() + 1.5 * air(260, 1300, .85, 2) + .5 * air(1200, 4200, .9, 3); [add(b, u(), lay(1.2, (0, kn(52, 6, 1.1, 2), 1), (0, wd(170, .4, 20), .5)), .12, p(), True) for _ in range(4)]; [add(b, u(), mt((r.uniform(1900, 3100), r.uniform(3600, 5200)), (9, 12), .6), .04, p(), True) for _ in range(6)]; lp('peak', b)
def village():   # площадь: колокольчики, арфа, неторопливый хоровод
    s = Song(104, 16); P = chords('F C Dm Bb F Am Bb C F C Dm A7 Bb F Gm C')
    for b, c in enumerate(P): arp(s, b, c, harp, (0, 2, 3, 4, 3, 2, 3, 4), .08, -.35); low2(s, b, c, ((0, 1.4), (2, 1.4)), .15); pads(s, b, c, .014, choir, 24)
    s.play(0, mel('A5:1 C6:1 F6:1.5 E6:.5 E6:1 C6:1 G5:2 F5:1 A5:1 D6:1.5 C6:.5 Bb5:2 D6:2 C6:1 A5:1 F5:1 A5:1 C6:1.5 E6:.5 C6:2 D6:1 Bb5:1 F5:1 D5:1 E5:1 G5:1 C6:2'), lambda n, d: bell(n, min(d * .6 + .6, 1.8)), .07, .25)
    s.play(8, mel('F5:1 A5:1 C6:2 G5:1 E5:1 C6:1 Bb5:1 A5:1 D6:1 F6:1 D6:1 C#6:2 E6:1 A5:1 D6:1.5 C6:.5 Bb5:1 F5:1 A5:1 C6:1 F6:2 G6:1 D6:1 Bb5:1 G5:1 E6:1 D6:1 C6:2'), clar, .10, -.1)
    HD(s, range(16), [(jing, .4, [(q, .035) for q in range(4)] + [(q + .5, .018) for q in range(4)]), (frame, 0, [(0, .10), (2.5, .06)])]); s.out('m_x_village', .3, 2.4)
def rink():   # каток: вальс
    s = Song(138, 24, 3); P = chords('D A7 D G D Bm Em A7 D A7 D G Em A7 D D G D A7 D G Bm Em A7')
    for b, c in enumerate(P): s.put(b, 0, tuba(bas(c[0]) + 12, .4), .15); [s.put(b, q, pizz(voice(c, 24, k)), .10, .3) for q in (1, 2) for k in (1, 2)]; b % 2 == 0 and arp(s, b, c, harp, (0, 2, 3, 4, 5, 4), .05, -.45)
    s.play(0, mel('F#5:2 A5:1 G5:2 E5:1 F#5:1 A5:1 D6:1 B5:3 A5:2 F#5:1 D5:1 F#5:1 B5:1 G5:2 E5:1 C#5:3 F#5:2 A5:1 C#6:2 E6:1 D6:1 A5:1 F#5:1 G5:3 E5:1 G5:1 B5:1 A5:1 G5:1 E5:1 D5:3 A5:3'), bow, .11, -.1)
    s.play(16, mel('B5:2 D6:1 A5:2 F#5:1 E5:1 G5:1 C#6:1 D6:3 G5:1 B5:1 D6:1 F#6:2 D6:1 B5:1 G5:1 E5:1 C#6:3'), whist, .08, .2); HD(s, range(24), [(jing, .4, [(0, .03), (1, .018), (2, .018)])]); s.out('m_x_rink', .32, 2.4)
def snow():   # бой снежками: марш оловянной артиллерии
    s = Song(150, 16); P = chords('Am Am Dm E Am F Dm E C G Am Em F C Dm E')
    for b, c in enumerate(P): ost(s, b, c, (0, None, 1, 0, 2, None, 1, 0), .10, 12, acc=(0, 4)); low2(s, b, c, ((0, .7), (2, .7), (3, .4)), .19)
    s.play(0, mel('A5:.5 A5:.5 E5:1 A5:1 C6:1 B5:.5 A5:.5 E5:1 A5:2 D6:.5 D6:.5 A5:1 F5:1 A5:1 G#5:1 B5:1 E6:2 C6:.5 C6:.5 A5:1 C6:1 E6:1 F6:.5 E6:.5 C6:1 A5:2 D6:1 A5:1 F5:1 D5:1 E5:1 G#5:1 B5:2'), trum, .11, .1)
    s.play(8, mel('E6:1.5 D6:.5 C6:1 G5:1 D6:1.5 C6:.5 B5:1 G5:1 C6:1 A5:1 E5:1 A5:1 G5:1 B5:1 E6:2 F6:1 C6:1 A5:1 F5:1 E6:1 C6:1 G5:2 A5:.5 D6:.5 F6:1 A5:1 D6:1 B5:1 G#5:1 E5:2'), whist, .11, -.1)
    HD(s, range(16), [(snare, .1, [(q / 2, .09 if q % 2 == 0 else .05) for q in range(8)] + [(3.25, .05), (3.75, .05)]), (kick, 0, [(0, .22), (2, .20)]), (jing, -.4, [(1, .03), (3, .03)])]); s.out('m_x_snow', .2, 1.4)
def fire():   # война фейерверков: погоня медных по небу
    s = Song(172, 16); P = chords('Em Em C D Em G A B Am Em C G Am C B B')
    for b, c in enumerate(P): ost(s, b, c, (0, 1, 0, 2, 0, 1, 0, 2), .11, 12, acc=(0, 3, 6)); low2(s, b, c, ((0, .4), (1.5, .4), (3, .4)), .20); b % 2 and hits(s, b, c, ((0, .3), (1.5, .3)), .035); b >= 8 and pads(s, b, c, .02, choir, 24)
    s.play(0, mel('E5:1.5 B5:.5 E6:2 D6:1 B5:1 G5:2 E6:1.5 C6:.5 G5:1 C6:1 D6:1 F#6:1 A5:2 B5:1.5 E6:.5 G6:2 D6:1 B5:1 G5:2 C#6:1 E6:1 A6:1 E6:1 D#6:2 B5:2'), horn, .12, 0)
    s.play(8, mel('C6:1 E6:1 A6:2 G6:1 E6:1 B5:2 E6:1 G6:1 C7:1 G6:1 D6:1 B5:1 G5:2 A5:1 C6:1 E6:1 A6:1 G6:1 E6:1 C6:2 F#6:2 D#6:2 B5:4'), trum, .11, .1)
    HD(s, range(16), [(kick, 0, [(q, .22) for q in range(4)]), (snare, .1, [(1, .11), (3, .11), (3.5, .06)]), (timp38, 0, [(0, .14)])]); [s.put(b, 0, cym(), .14, .3, True) for b in (0, 4, 8, 12)]; s.out('m_x_fire', .24, 1.8)
def gift():   # кража подарков: на цыпочках, пиццикато и кларнет
    s = Song(126, 16); P = chords('Cm Cm G7 G7 Cm Fm G7 Cm Eb Bb Fm Cm Ab Fm G7 G7')
    for b, c in enumerate(P): [s.put(b, q, pizz(voice(c, 12, k)), .20, -.2) for q, k in ((0, 0), (1, 2), (2, 1), (3, 2))]; [s.put(b, q, pizz(voice(c, 24, k)), .08, .35) for q in (.5, 1.5, 2.5, 3.5) for k in (0, 1)]; low2(s, b, c, ((0, .3), (2, .3)), .13)
    s.play(0, mel('C5:.5 Eb5:.5 G5:.5 C6:.5 B5:1 -:1 C6:.5 G5:.5 Eb5:.5 G5:.5 C5:1 -:1 D5:.5 F5:.5 G5:.5 B5:.5 D6:1 -:1 F6:.5 D6:.5 B5:.5 G5:.5 F5:1 -:1 Eb5:1 G5:.5 C6:.5 Eb6:2 C6:1 Ab5:1 F5:2 G5:.5 B5:.5 D6:.5 F6:.5 D6:1 B5:1 C6:2 -:2'), clar, .12, .1)
    s.play(8, mel('G5:1 Bb5:1 Eb6:1.5 D6:.5 D6:1 Bb5:1 F5:2 Ab5:1 C6:1 F6:1 C6:1 Eb6:1 C6:1 G5:2 C6:1 Ab5:1 Eb5:1 Ab5:1 F5:1 Ab5:1 C6:2 B5:.5 -:.5 D6:.5 -:.5 F6:.5 -:.5 D6:.5 -:.5 G5:1 -:3'), mute, .10, -.15)
    HD(s, range(16), [(snip, .4, [(q + .5, .035) for q in range(4)]), (kick, 0, [(0, .15), (2.5, .09)]), (tick, -.4, [(1, .05), (3, .05)]), (jing, .5, [(0, .02)])]); s.out('m_x_gift', .2, 1.4)
def tree():   # безумная ёлка: галоп, у которого разбежались шары
    s = Song(178, 16); P = chords('G G C G Em Am D D7 C G Am Em C G D7 D7')
    for b, c in enumerate(P): [s.put(b, q, tuba(bas(c[0]) + 12 + k, .22), .20) for q, k in ((0, 0), (2, 7))]; [s.put(b, q, accord(voice(c, 24, k), .15), .035, .35) for q in (1, 3) for k in (0, 1, 2)]; arp(s, b, c, harp, (None, 3, None, 4, None, 5, None, 4), .04, -.5)
    s.play(0, mel('D6:.5 B5:.5 G5:.5 B5:.5 D6:1 G6:1 F#6:.5 G6:.5 D6:.5 B5:.5 G5:2 E6:.5 C6:.5 G5:.5 C6:.5 E6:1 G6:1 D6:2 B5:2 B5:.5 G5:.5 E5:.5 G5:.5 B5:1 E6:1 C6:.5 E6:.5 A6:1 E6:1 C6:1 F#6:.5 E6:.5 D6:.5 C6:.5 A5:1 F#5:1 D5:.5 F#5:.5 A5:.5 C6:.5 D6:2'), calli, .10, .1)
    s.play(8, mel('E6:1 G6:1 E6:1 C6:1 D6:1 B5:1 G5:2 A5:1 C6:1 E6:1 C6:1 B5:1 G5:1 E5:2 G5:1 C6:1 E6:1 G6:1 D6:1 G6:1 B5:2 A5:1 C6:1 F#6:1 A6:1 D6:3 -:1'), whist, .12, -.1)
    HD(s, range(16), [(jing, .4, [(q / 2, .035 if q % 2 else .05) for q in range(8)]), (kick, 0, [(0, .20), (2, .17)]), (snare, .1, [(1, .08), (3, .08)])]); s.out('m_x_tree', .22, 1.5)
def peak():   # ледяная гора: хор, литавры и ветер в спину
    s = Song(116, 16); P = chords('Bm Bm G A Bm D Em F# G D Em Bm G Em F# F#')
    for b, c in enumerate(P): ost(s, b, c, (0, None, 0, 1, 0, None, 2, 1), .11, 12, acc=(0, 6)); low2(s, b, c, ((0, 1.2), (2.5, .8)), .21); pads(s, b, c, .028, choir, 12); [s.put(b, q, glass(voice(c, 36, k), 1.2), .04, .5) for q, k in ((0, 2), (2, 1))]
    s.play(0, mel('B4:2 D5:1 F#5:1 B5:3 A5:1 G5:2 B5:1 D6:1 C#6:3 A5:1 D6:2 B5:1 F#5:1 A5:2 D5:1 F#5:1 G5:1 B5:1 E6:2 C#6:2 A#5:2'), horn, .14, 0)
    s.play(8, mel('D6:2 B5:1 G5:1 A5:2 F#5:1 D5:1 E5:1 G5:1 B5:1 E6:1 D6:2 F#5:2 G5:1 B5:1 D6:1 G6:1 E6:1.5 B5:.5 G5:2 A#5:2 C#6:2 F#6:4'), bow, .12, -.15)
    HD(s, range(16), [(timp38, 0, [(0, .20), (2.5, .12), (3.5, .10)]), (kick, 0, [(0, .20), (2, .12)]), (frame, .3, [(1, .10), (3, .10)])]); [s.put(b, 0, cym(), .10, .3, True) for b in (0, 8)]; s.out('m_x_peak', .34, 2.6)
def xwin():   # награждение
    s = Song(120, 12); P = chords('G C D G Em C Am D G C D G')
    for b, c in enumerate(P): low2(s, b, c, ((0, 1.2), (2, 1.2)), .17); arp(s, b, c, harp, (0, 2, 3, 4, 5, 4, 3, 2), .07, -.35); pads(s, b, c, .016, choir, 24)
    s.play(0, mel('D5:.5 G5:.5 B5:1 D6:2 E6:1 C6:1 G5:2 F#5:1 A5:1 D6:1 F#6:1 G6:3 -:1 E6:1 B5:1 G5:2 C6:1 E6:1 G6:2 E6:1 C6:1 A5:2 F#5:1 A5:1 D6:2 B5:1 D6:1 G6:2 E6:1 G6:1 C6:2 F#6:1 A6:1 D6:2 G6:4'), trum, .11, .05)
    HD(s, range(12), [(kick, 0, [(0, .20), (2, .16)]), (snare, .1, [(1, .06), (3, .06), (3.5, .03)]), (jing, -.4, [(q / 2, .03) for q in range(8)])]); [s.put(b, 0, cym(), .10, .3, True) for b in (0, 8)]; s.out('m_x_win', .28, 1.9)
def frost():   # сани, лесной склон: разудалая тройка
    s = Song(166, 16); P = chords('Am Am G C F C Dm E Am G F E Am Dm E Am')
    for b, c in enumerate(P): [s.put(b, q, tuba(bas(c[0]) + 12 + k, .22), .20) for q, k in ((0, 0), (2, 7))]; arp(s, b, c, banjo, (0, 1, 2, 1, 3, 2, 1, 2), .06, -.4, 24, .8)
    s.play(0, mel('E5:.5 A5:.5 C6:.5 A5:.5 E6:1 C6:1 D6:.5 C6:.5 B5:.5 C6:.5 A5:2 B5:.5 D6:.5 G6:1 D6:1 B5:1 C6:1 E6:1 G5:2 A5:.5 C6:.5 F6:1 C6:1 A5:1 G5:1 C6:1 E6:2 D6:.5 E6:.5 F6:1 D6:1 A5:1 B5:1 G#5:1 E5:2'), accord, .12, .1)
    s.play(8, mel('C6:1 A5:1 E6:1.5 D6:.5 B5:1 G5:1 D6:1.5 C6:.5 A5:1 F5:1 C6:1.5 B5:.5 G#5:1 B5:1 E6:2 E6:.5 F6:.5 E6:.5 D6:.5 C6:1 A5:1 F6:1 D6:1 A5:2 G#5:1 B5:1 D6:1 B5:1 A5:3 -:1'), bow, .12, -.1)
    HD(s, range(16), [(jing, .4, [(q / 2, .05 if q % 2 == 0 else .03) for q in range(8)]), (kick, 0, [(0, .22), (2, .20)]), (snare, .1, [(1, .09), (3, .09), (3.5, .05)])]); s.out('m_frost', .22, 1.5)
def yule():   # сани, праздничный город: свинг с медью
    s = Song(158, 16); P = chords('C Am Dm G7 C Am D7 G7 F F C A7 D7 G7 C G7'); sw = lambda q: q if q % 1 == 0 else q // 1 + .64
    for b, c in enumerate(P): low_(s, b, c, ((0, 0), (1, 4 if len(c[1]) and c[1][1] == 4 else 3), (2, 7), (3, 9)), .28, .8, .3); [s.put(b, sw(q), accord(voice(c, 24, k), .14), .035, .35) for q in (.5, 1.5, 2.5, 3.5) for k in (0, 1, 2)]
    M = lambda S: mel(S); s.play(0, M('G5:.64 A5:.36 C6:1 E6:1.64 C6:.36 A5:.64 C6:.36 E6:1 C6:2 D6:.64 F6:.36 D6:1 A5:1 F5:1 B5:.64 D6:.36 F6:1 D6:2 E6:.64 G6:.36 E6:1 C6:1 G5:1 A5:1 C6:1 E5:2 F#5:.64 A5:.36 C6:1 D6:1 F#6:1 F6:.64 D6:.36 B5:1 G5:2'), trum, .11, .05)
    s.play(8, M('A5:1.64 C6:.36 F6:2 E6:.64 F6:.36 C6:1 A5:2 G5:1 C6:1 E6:2 C#6:.64 E6:.36 G6:1 E6:2 D6:1 C6:1 A5:1 F#5:1 F6:1 D6:1 B5:1 G5:1 C6:.64 E6:.36 G6:1 E6:1 C6:1 D6:1 B5:1 G5:2'), clar, .12, -.1)
    HD(s, range(16), [(kick, 0, [(0, .20), (2, .16)]), (snare, .1, [(1, .10), (3, .10)]), (tick, .4, [(q, .05) for q in range(4)] + [(1.64, .035), (3.64, .035)]), (jing, -.4, [(1, .03), (3, .03)])]); s.out('m_yule', .22, 1.5)
def glacier():   # сани, ледник: быстро, прозрачно и страшновато
    s = Song(174, 16); P = chords('F#m F#m D E F#m A Bm C#7 D A E F#m D Bm C#7 C#7')
    for b, c in enumerate(P): ost(s, b, c, (0, 1, 2, 1, 0, 1, 2, 1), .10, 12, acc=(0, 3, 6)); low2(s, b, c, ((0, .5), (1.5, .4), (2.5, .5)), .20); arp(s, b, c, harp, (3, None, 4, None, 5, None, 4, None), .06, -.45, 24); pads(s, b, c, .014, choir, 24)
    s.play(0, mel('C#6:1.5 A5:.5 F#5:2 G#5:1 A5:1 C#6:2 D6:1.5 A5:.5 F#5:1 D5:1 E5:1 G#5:1 B5:2 C#6:1.5 F#6:.5 C#6:2 E6:1 C#6:1 A5:2 D6:1 B5:1 F#5:1 B5:1 G#5:2 C#6:2'), glass, .16, .1)
    s.play(8, mel('F#6:2 D6:1 A5:1 E6:2 C#6:1 A5:1 B5:1 G#5:1 E5:1 B5:1 A5:1 C#6:1 F#6:2 D6:1 F#6:1 A6:2 F#6:1 D6:1 B5:2 G#5:1 C#6:1 F6:2 C#6:4'), horn, .12, 0)
    HD(s, range(16), [(kick, 0, [(q, .22) for q in range(4)]), (snare, .1, [(1, .09), (3, .09), (3.75, .05)]), (tick, -.4, [(q / 2, .035) for q in range(8)]), (jing, .5, [(0, .03)])]); s.out('m_glacier', .28, 2.)
F = dict(fx=fx, ride=ride, beds=beds5, village=village, rink=rink, snow=snow, fire=fire, gift=gift, tree=tree, peak=peak, xwin=xwin, frost=frost, yule=yule, glacier=glacier)
def go5(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex: print(*ex.map(go5, sys.argv[1:] or list(F)))

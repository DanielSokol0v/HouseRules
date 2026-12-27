"""Музыка и звуки «Кучи малы» -> ../audio. python mess_sound.py [имена]. У каждой зоны своя тема и свой воздух"""
from tact_sound import *
from tact_sound import _r
S_ = lambda n, x, v=.7: save('o_' + n, np.tanh(1.4 * x / (np.abs(x).max() + 1e-9)) * np.minimum(1, np.arange(len(x))[::-1] / 200), v)
wd = lambda f, d=.4, k=26: mt((f, f * 1.83, f * 2.71, f * 3.9), (k, k * 1.4, k * 1.9, k * 2.4), d) + .5 * fil(nz(d), 200, 2600) * np.exp(-tt(d) * k * 1.8)
gl = lambda a, b, d, w=0.: np.sin(T * np.cumsum(a + (b - a) * (tt(d) / d) * (1 + w * np.sin(T * 9 * tt(d)))) / SR) * np.sin(np.pi * tt(d) / d) ** .6
def sfx():
    S_('take', lay(.25, (0, fil(nz(.12), 300, 2500) * np.exp(-tt(.12) * 40), 1), (.02, kn(190, 45, .15), .6)), .45); S_('tick', lay(.08, (0, ck(2300, 120, .08), 1)), .3)
    S_('glue', lay(.6, (0, gl(210, 520, .16), .7), (.05, fil(nz(.3), 250, 1600) * np.sin(np.pi * tt(.3) / .3) ** 2, .9), (.30, kn(140, 30, .25), .9)), .6)
    S_('suck', lay(.5, (0, gl(180, 700, .2), .9), (.17, fil(nz(.15), 400, 3500) * np.exp(-tt(.15) * 34), 1), (.18, kn(110, 26, .3), .9)), .6); S_('pop', lay(.3, (0, gl(380, 900, .07), .8), (.05, fil(nz(.12), 600, 6000) * np.exp(-tt(.12) * 60), 1), (.05, kn(320, 40, .2), .7)), .6)
    S_('crack', lay(.8, *[(q, wd(f, .35, 34) + .8 * fil(nz(.35), 900, 7500) * np.exp(-tt(.35) * 50), v) for q, f, v in ((0, 260, 1), (.05, 340, .7), (.11, 210, .8), (.22, 420, .3), (.31, 300, .2))]), .85)
    S_('metal', mt((310, 523, 874, 1390, 2210), (9, 13, 17, 24, 32), .9) + .6 * lay(.9, (0, ck(1300, 70), 1), (0, kn(95, 26, .3), 1.2)), .7); S_('knockw', lay(.35, (0, wd(230, .35, 30), 1), (0, kn(120, 30, .25), .7)), .6); S_('thud', lay(.45, (0, kn(72, 18, .45), 1.2), (0, fil(nz(.3), 80, 900) * np.exp(-tt(.3) * 20), 1)), .75)
    d = .9; t = tt(d); S_('creak', fil(saw(1., np.cumsum(70 + 45 * np.sin(np.pi * t / d) + 12 * np.sin(T * 7 * t)) / SR), 350, 2400) * np.sin(np.pi * t / d) ** 1.5, .4); S_('rope', lay(.5, (0, sl(.3, 500, 3500), .8), (.22, kn(170, 30, .2), .8), (.22, ck(900, 70), .5)), .5)
    S_('reel', lay(.3, *[(i * .055, ck(1500 + 90 * i, 100), .8) for i in range(5)]), .35); d = .9; t = tt(d); S_('boing', np.sin(T * np.cumsum(170 + 130 * np.exp(-t * 3) * np.sin(T * 13 * t)) / SR) * np.exp(-t * 4.5) + .35 * mt((640, 1130), (12, 16), d), .7)
    d = 1.7; t = tt(d); S_('rocket', 1.4 * fil(nz(d), 90, 3800) * np.minimum(1, t / .06) * np.minimum(1, (d - t) / .4) + .5 * fil(saw(62., t), 40, 500) * np.minimum(1, (d - t) / .4), .8); d = 1.; t = tt(d); S_('fuse', fil(nz(d), 2500, 10000) * (.4 + .6 * (fil(nz(d), 0, 70) > 0)) * np.minimum(1, t / .05), .35)
    d = 2.; n = int(d * SR); t = np.arange(n) / SR; x = fil(saw(45., t) + .7 * saw(90., t) * (.6 + .4 * np.sin(T * 22.5 * t)), 40, 1500) + .3 * fil(nz(d)[:n], 200, 1800) * (.5 + .5 * np.sin(T * 45 * t)) ** 2; k = 2000; x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k); save('o_motor', np.tanh(1.3 * x / np.abs(x).max())[:-k], .5, False, True)
    S_('lever', lay(.6, (0, ck(900, 60), .8), (.04, sl(.18, 400, 2600), .4), (.24, mt((420, 690, 1130), (15, 21, 28), .3), 1), (.24, kn(120, 28, .25), .8)), .6); S_('vend', lay(1.1, (0, ck(2100, 80), .5), *[(.08 + .07 * i, mt((988 * 2 ** (i / 6), 1976 * 2 ** (i / 6)), (18, 26), .2), .4) for i in range(5)], (.52, mt((2350, 3710, 5230), (9, 13, 18), .55), .8), (.72, kn(85, 20, .35), 1.1), (.72, wd(200, .3), .6)), .6)
    d = 1.8; t = tt(d); S_('steam', fil(nz(d), 1200, 8500) * np.minimum(1, t / .05) * np.exp(-t * 1.6) + .5 * fil(nz(d), 150, 900) * np.exp(-t * 3), .55); d = 3.; t = tt(d); S_('wind', (fil(nz(d), 180, 900) + .5 * gl(420, 610, d, .1) * fil(nz(d), 0, 8) * 4) * np.sin(np.pi * t / d) ** 1.3, .7)
    S_('ice', lay(1., *[(q, mt((f, f * 1.52, f * 2.37), (16, 24, 34), .5) + .7 * fil(nz(.5), 2200, 10000) * np.exp(-tt(.5) * 42), v) for q, f, v in ((0, 1450, 1), (.04, 2100, .7), (.12, 1750, .8), (.25, 2800, .4), (.38, 3300, .3))]), .7); d = 1.2; t = tt(d); S_('snow', 1.3 * fil(nz(d), 80, 1400) * np.exp(-t * 6) + .8 * kn(50, 9, d), .75)
    d = 4.5; S_('bell', sum(a * np.sin(T * f * tt(d)) * np.exp(-tt(d) * k) for f, a, k in ((147, .8, .5), (294, 1, .7), (352, .6, .9), (441, .4, 1.2), (590, .5, 1.6), (885, .25, 2.6))) + lay(d, (0, ck(1100, 50), .8)), .9)
    S_('flag', lay(1.5, *[(.10 * i, .8 * trum(n, .16), .8) for i, n in enumerate((67, 72, 76))], (.32, trum(79, .7), 1.), (.0, fil(nz(.5), 200, 1500) * np.sin(np.pi * tt(.5) / .5), .6)), .6); S_('duck', lay(.6, *[(q, fil(saw(1., np.cumsum((520 - 900 * tt(.17)) * (1 + .03 * np.sin(T * 40 * tt(.17)))) / SR), 700, 3200) * np.sin(np.pi * tt(.17) / .17) ** .5, v) for q, v in ((0, 1), (.24, .8))]), .55)
    d = 1.5; t = tt(d); S_('cannon', 2. * fil(nz(d), 150, 6000) * np.exp(-t * 34) + 1.5 * fil(nz(d), 40, 800) * np.exp(-t * 6) + 1.6 * kn(48, 7, d, 3), .95); S_('climb', lay(.35, (0, fil(nz(.3), 250, 2200) * np.sin(np.pi * tt(.3) / .3) ** 2, 1), (.2, kn(150, 38, .15), .5)), .35); S_('hammer', lay(1.4, (0, kn(46, 8, 1.2, 3), 1.4), (0, mt((190, 330, 560, 910), (4, 6, 9, 14), 1.4), .8), (0, fil(nz(.3), 100, 3000) * np.exp(-tt(.3) * 24), 1.2)), .9)
def beds3():   # воздух пяти зон
    r = np.random.default_rng(91); d = 12.; new = lambda: np.zeros((int(d * SR), 2)); n = int(d * SR); t = tt(d)[:n]
    def air(a, b, dep=.5, per=2): return np.stack([fil(r.normal(0, 1, n), a, b) for _ in range(2)], 1) * (1 - dep + dep * np.sin(np.pi * t * per / d) ** 2)[:, None]
    lp = lambda nm, b, v=.55: save(nm, rev(b, .25, 1.6, True).mean(1), v, False, True); u = lambda: r.uniform(0, d); p = lambda: r.uniform(-.8, .8)
    b = new() + .8 * air(120, 700, .7, 3); [add(b, u(), mt((r.uniform(400, 900), r.uniform(1000, 1900)), (7, 11), .8), .10, p(), True) for _ in range(7)]; [add(b, u(), wd(r.uniform(150, 260), .35), .12, p(), True) for _ in range(4)]; [add(b, q + .3 * k, gl(1300, 900, .22), .035, w, True) for q, w in ((2.8, .7), (8.6, -.6)) for k in range(3)]; lp('b_o0', b)
    b = new() + .5 * air(50, 260, .2, 2) + (.05 * np.sin(T * 55 * t))[:, None]; [add(b, i * .75, lay(.3, (0, ck(1100 if i % 2 else 800, 70), 1), (0, kn(90, 24, .25), .6)), .16, -.4 if i % 2 else .4, True) for i in range(16)]; [add(b, q, fil(nz(1.4), 1800, 8000) * np.sin(np.pi * tt(1.4) / 1.4) ** 2, .28, w, True) for q, w in ((3.2, .7), (9.4, -.7))]; lp('b_o1', b)
    b = new() + air(200, 900, .9, 2) + .3 * air(2500, 6500, .9, 3); [add(b, u() , gl(2100 + 300 * k % 700, 2900, .10, .1), .05, p(), True) for k in range(12)]; [add(b, u(), wd(r.uniform(280, 420), .4, 16), .07, p(), True) for _ in range(5)]; lp('b_o2', b)
    b = new() + 1.1 * air(250, 1100, .8, 2) + .35 * air(3000, 8000, .8, 3); [add(b, u(), mt((r.uniform(2100, 3600), r.uniform(4000, 6000)), (7, 10), .8), .04, p(), True) for _ in range(8)]; [add(b, q, gl(480, 620, 2.4, .05), .05, w, True) for q, w in ((1.5, -.5), (7.5, .5))]; lp('b_o3', b)
    b = new() + air(60, 420, .6, 2) + .4 * air(500, 1800, .95, 2); [add(b, q, bell(38, 5.), .22, w, True) for q, w in ((1., -.4), (7., .4))]; [add(b, u(), np.exp(-tt(.3) * 14) * fil(nz(.3), 1500, 7000) * (fil(nz(.3), 0, 60) > 0), .10, p(), True) for _ in range(10)]; lp('b_o4', b)
def junk():   # Свалка: хромой блюз на банджо и жестянках
    s = Song(104, 16); P = chords('G7 G7 C7 G7 C7 C7 G7 E7 A7 D7 G7 E7 A7 D7 G7 D7')
    for b, c in enumerate(P): arp(s, b, c, lute, (0, 2, 1, 3, None, 2, 1, 2), .09, -.3, 24); [s.put(b, q, tuba(bas(c[0]) + 12 + k, .32), .20) for q, k in ((0, 0), (2, 7 if b % 2 else 4))]
    s.play(0, mel('D5:1 F5:.5 G5:1.5 B4:1 D5:.5 C#5:.5 D5:1 B4:1 G4:1 E5:1 G5:.5 Bb5:1.5 G5:1 D5:2 -:2 E5:.5 G5:.5 C6:1 Bb5:1 G5:1 E5:1 C5:1 E5:2 D5:.5 F5:.5 D5:1 B4:1 G4:1 G#4:1 B4:1 D5:1 E5:1'), clar, .11, .2)
    s.play(8, mel('C#5:1 E5:.5 G5:1.5 E5:1 F#5:1 A5:.5 C6:1.5 A5:1 B5:1 G5:.5 F5:.5 D5:1 B4:1 G#4:1 B4:1 E5:1 D5:1 C#5:.5 E5:.5 A5:1 G5:1 E5:1 F#5:1 D5:1 C5:1 A4:1 G4:1 B4:.5 D5:.5 G5:2 -:1 A4:1 D5:1 -:1'), accord, .10, .2)
    HD(s, range(16), [(kick, 0, [(0, .22), (2, .18)]), (lambda: mt((880, 1390, 2310), (26, 34, 44), .2), .35, [(1, .05), (3, .06), (3.67, .03)]), (snip, -.4, [(q + .5, .035) for q in range(4)])]); s.out('m_o0', .2, 1.4)
def gears():   # Механический город: завод тикает семёрками
    s = Song(126, 16, 7); P = chords('Dm Dm Bb A7 Gm Dm Bb A7 F C Gm Dm Bb Gm A7 A7')
    for b, c in enumerate(P): ost(s, b, c, (0, None, 1, None, 0, None, 2, 1, 0, None, 1, None, 2, None), .08, 12); low2(s, b, c, ((0, .7), (2, .7), (4, .5), (5.5, .5)), .15); [s.put(b, q, mar(voice(c, 24, k)), .08, .35) for q, k in ((0, 0), (1, 1), (2.5, 2), (4, 1), (5, 3), (6, 2))]
    s.play(0, mel('D5:2 F5:1 A5:2 G5:1 F5:1 E5:2 F5:1 D5:4 F5:2 D5:1 Bb4:2 D5:1 F5:1 E5:2 C#5:1 A4:4 Bb4:2 D5:1 G5:2 F5:1 E5:1 F5:2 E5:1 D5:4 D5:2 F5:1 Bb5:2 A5:1 G5:1 A5:4 -:3'), mute, .10, -.1); s.play(8, mel('C6:2 A5:1 F5:2 A5:1 C6:1 G5:2 E5:1 C5:4 Bb5:2 G5:1 D5:2 G5:1 Bb5:1 A5:2 F5:1 D5:4 F5:2 Bb5:1 D6:2 C6:1 Bb5:1 G5:2 Bb5:1 D6:4 C#6:2 A5:1 E5:2 G5:1 C#6:1 A5:4 -:3'), horn, .10, .1)
    HD(s, range(16), [(kick, 0, [(0, .24), (2, .16), (4, .20)]), (tick, .4, [(q / 2, .05) for q in range(14)]), (lambda: anvil(1500), -.4, [(3, .05), (6, .035)])]); s.out('m_o1', .22, 1.6)
def sky():   # Небесная свалка: вальс на ветру, лидийский лад
    s = Song(138, 24, 3); P = chords('F G F G Am G F F C D7 F C Dm G C C F G Em Am Dm G C C')
    for b, c in enumerate(P): s.put(b, 0, bass(bas(c[0]) + 12, 1.1, .9), .17); [s.put(b, q, pizz(voice(c, 24, k)), .11, .3) for q, k in ((1, 1), (2, 2))]; arp(s, b, c, harp, (0, 1, 2, 3, 2, 1), .045, -.4, 36); pads(s, b, c, .016, ens)
    s.play(0, mel('C6:2 A5:1 B5:2 G5:1 A5:1 C6:1 F6:1 D6:3 E6:2 C6:1 B5:2 G5:1 A5:3 -:3 G5:2 E5:1 F#5:1 A5:1 D6:1 C6:2 A5:1 G5:3 F5:1 A5:1 D6:1 B5:2 G5:1 C6:3 -:3'), calli, .11, .1); s.play(16, mel('A5:1 C6:1 F6:1 G6:2 D6:1 E6:2 B5:1 C6:2 A5:1 F5:1 A5:1 D6:1 B5:1 D6:1 G5:1 C6:3 -:3'), accord, .09, -.1)
    HD(s, range(24), [(shak, .3, [(0, .05), (1, .03), (2, .03)]), (frame, -.2, [(0, .10)])]); s.out('m_o2', .32, 2.2)
def frost():   # Замёрзшая вершина: челеста и смычки, ритм шага по снегу
    s = Song(92, 16); P = chords('Em Em C G Am Em F#o B Em D C G Am C B B')
    for b, c in enumerate(P): ost(s, b, c, (0, None, 1, None, 0, None, 2, None), .06, 24); low2(s, b, c, ((0, 1.6), (2, 1.4)), .13); pads(s, b, c, .022, choir, 12); [s.put(b, q, glass(voice(c, 36, k), 1.2), .055, .35) for q, k in ((.5, 0), (1.5, 1), (2.5, 2), (3.5, 1))]
    s.play(0, mel('B5:2 G5:1 E5:1 F#5:1 G5:1 E5:2 C5:1 E5:1 G5:2 D5:3 -:1 E5:1 A5:1 C6:1.5 B5:.5 B5:2 G5:2 A5:1 C6:1 F#5:2 D#5:3 -:1 G5:1 B5:1 E6:2 D6:1 A5:1 F#5:2 E5:1 G5:1 C6:2 B5:3 -:1 C6:1 A5:1 E5:2 G5:1 E5:1 C5:2 D#5:2 F#5:2 B5:3 -:1'), horn, .11, 0)
    HD(s, range(16), [(jing, .4, [(q, .035) for q in range(4)]), (taiko, 0, [(0, .16), (2.5, .09)])]); s.out('m_o3', .36, 2.6)
def last():   # Последний подъём: марш, который не хочет кончаться
    s = Song(132, 24); P = chords('Dm Dm Bb C Dm Gm A A F C Gm Dm Bb Gm A A Dm Bb F C Gm Bb A A')
    for b, c in enumerate(P): ost(s, b, c, (0, 0, 1, 0, 2, 0, 1, 0), .10, 12, acc=(0, 4)); low2(s, b, c, ((0, .8), (1.5, .4), (2, .8), (3.5, .3)), .18); b >= 8 and hits(s, b, c, ((0, .5), (2.5, .3)), .035); b >= 16 and pads(s, b, c, .028, choir, 24)
    s.play(0, mel('D5:1.5 E5:.5 F5:1 A5:1 G5:1 F5:1 E5:2 F5:1.5 G5:.5 Bb5:1 D6:1 C6:3 -:1 A5:1.5 G5:.5 F5:1 D5:1 G5:1 Bb5:1 D6:2 C#6:2 A5:2 E5:3 -:1'), horn, .13, -.1); s.play(8, mel('C6:1.5 A5:.5 F5:1 C6:1 E6:2 C6:2 D6:1.5 Bb5:.5 G5:1 D6:1 F6:2 D6:2 F6:1 D6:1 Bb5:2 G5:1 Bb5:1 D6:2 E6:2 C#6:2 A5:3 -:1 A5:1.5 D6:.5 F6:2 D6:1.5 Bb5:.5 F5:2 A5:1.5 C6:.5 F6:2 E6:1 C6:1 G5:2 Bb5:1 D6:1 G6:2 F6:1 D6:1 Bb5:2 A5:1 C#6:1 E6:1 G6:1 A6:3 -:1'), trum, .10, .15)
    HD(s, range(24), [(timp38, 0, [(0, .22), (2.5, .14)]), (snare, .15, [(q / 2, .05 if q % 2 else .07) for q in range(8)])]); [s.put(b, 0, cym(), .16, .3, True) for b in (8, 16)]; s.out('m_o4', .25, 2.)
def owin():   # вершина взята
    s = Song(120, 12); P = chords('D G D A Bm G Em A D G A D')
    for b, c in enumerate(P): pads(s, b, c, .04, ens); low2(s, b, c, ((0, 1.5), (2, 1.5)), .18); hits(s, b, c, ((0, .4), (1.5, .3), (2, .8)), .04); arp(s, b, c, harp, (0, 1, 2, 3, 4, 3, 2, 1), .05, -.3, 36)
    s.play(0, mel('A5:1 F#5:.5 A5:.5 D6:2 B5:1 D6:1 G6:2 F#6:1.5 E6:.5 D6:2 C#6:1 E6:1 A5:2 D6:1 B5:1 F#5:2 G5:1 B5:1 E6:2 G5:1 E5:1 B5:2 A5:1 C#6:1 E6:2 F#6:1.5 E6:.5 D6:1 A5:1 G6:1.5 F#6:.5 E6:1 D6:1 E6:1 C#6:1 A5:2 D6:4'), trum, .11, .1)
    HD(s, range(12), [(timp38, 0, [(0, .24), (2, .16)]), (snare, .1, [(q / 2, .045) for q in range(8)])]); s.put(0, 0, cym(), .2, .3, True); s.out('m_owin', .28, 2.)
F = dict(sfx=sfx, beds3=beds3, junk=junk, gears=gears, sky=sky, frost=frost, last=last, owin=owin)
def go(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(6) as ex: print(*ex.map(go, sys.argv[1:] or list(F)))

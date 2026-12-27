"""Музыка арены -> ../audio. python arena_sound.py [имена]. Ровные размеры, мелодия в среднем регистре: её слышно и на динамиках ноутбука"""
from score import *
_r = np.random.default_rng(11)
def ens(n, d, cut=4200, at=.05, k=5):   # струнная группа
    f = hz(n); t = tt(d); x = 0
    for i in range(k): v = 1 + .0045 * np.sin(T * (4.8 + .35 * i) * t + i * 1.7) * np.minimum(1, t * 3); x = x + saw(1., np.cumsum(f * (1 + (i - k // 2) * .0032) * v) / SR + i * .37)
    return fil(x, 170, cut) * np.minimum(1, t / at) * np.minimum(1, (d - t) / min(.12, d * .3)) * .42
def spic(n, d=.16):   # короткий смычок
    f = hz(n); t = tt(d); x = sum(saw(f * c, t + i * .003) for i, c in enumerate((1, 1.005, .995))); return (fil(x, 120, 4600) * np.exp(-t * 15) + .25 * fil(nz(d), 1800, 6000) * np.exp(-t * 70)) * np.minimum(1, t / .006) * np.minimum(1, (d - t) / .02) * .55
def horn(n, d):   # валторны: мягкая атака, круглый тембр
    f = hz(n); t = tt(d); x = 0
    for c in (.997, 1., 1.0035): x = x + sum(np.sin(T * k * np.cumsum(f * c * (1 + .003 * np.sin(T * 5 * t) * np.minimum(1, t * 2))) / SR) * np.minimum(1, t / (.03 + .014 * k)) / k ** (1.05 + .10 * k ** .5) for k in range(1, 11))
    return x * np.minimum(1, (d - t) / min(.10, d * .3)) * (.82 + .18 * np.exp(-t * 4)) * .42
def trum(n, d):   # труба
    f = hz(n); t = tt(d); p = np.cumsum(f * (1 + .005 * np.sin(T * 5.5 * t) * np.minimum(1, t * 3))) / SR; x = sum(np.sin(T * k * p) * a * np.minimum(1, t / (.012 + .006 * k)) for k, a in enumerate((.7, 1, .9, .7, .5, .36, .26, .18, .12, .08), 1)); return x * np.minimum(1, (d - t) / min(.06, d * .3)) * (.75 + .25 * np.exp(-t * 6)) * .33
def timp(n, d=1.2): f = hz(n); t = tt(d); return (np.sin(T * f * t) + .5 * np.sin(T * f * 1.5 * t) * np.exp(-t * 5) + .25 * np.sin(T * f * 2 * t) * np.exp(-t * 6)) * np.exp(-t * 4) * np.minimum(1, t / .003) + .3 * fil(nz(d), 200, 1200) * np.exp(-t * 45)
def anvil(f=1900): t = tt(.7); return sum(a * np.sin(T * f * k * t) * np.exp(-t * q) for k, a, q in ((1, 1, 9), (1.51, .7, 11), (2.27, .5, 15), (3.13, .35, 22))) * .5 + .4 * fil(nz(.7), 3000, 9000) * np.exp(-t * 60)
bas = lambda n: n - 12 if n > 43 else n
def ost(s, b, c, pat, v, up=12, step=.5, p=-.25, d=.17, acc=(0,)): [s.put(b, i * step, spic(voice((bas(c[0]), c[1]), up, k), d), v * (1.45 if i in acc else 1.), p) for i, k in enumerate(pat) if k is not None]
def hits(s, b, c, L, v): [s.put(b, q, trum(bas(c[0]) + 24 + n, s.B * d), v, p) for q, d in L for n, p in zip(c[1], (-.35, .1, .4))]
def low2(s, b, c, L, v=.17): [(s.put(b, q, bass(bas(c[0]) + 12, s.B * d, .9), v), s.put(b, q, bass(bas(c[0]), s.B * d, .3), v * .55)) for q, d in L]
def arena():   # сбор на песке: марш вполголоса
    s = Song(100, 24); P = chords('Dm Dm Bb C Dm Gm A A Dm Bb F C Gm Dm A Dm F C Gm Dm Bb F Gm A')
    for b, c in enumerate(P): arp(s, b, c, harp, (0, 2, 3, 2, 4, 3, 2, 3), .085, -.35, 12, .5, 1.1); low2(s, b, c, ((0, 1.6), (2, 1.6)), .11); pads(s, b, c, .026, ens, 24); b >= 8 and ost(s, b, c, (0, None, 0, 0, 2, None, 0, 0), .055)
    A = mel('D5:1.5 E5:.5 F5:1 A5:1 G5:.5 F5:.5 E5:1 D5:2 D5:1 F5:1 Bb5:1.5 A5:.5 G5:3 E5:1 F5:1.5 E5:.5 D5:1 A5:1 Bb5:1.5 A5:.5 G5:1 D5:1 C#5:1 E5:1 A5:2 A5:3 -:1'); B_ = mel('A5:1.5 G5:.5 F5:1 D5:1 F5:1 Bb5:1 D6:2 C6:1.5 Bb5:.5 A5:1 F5:1 G5:1 E5:1 C5:2 Bb5:1.5 A5:.5 G5:1 D5:1 F5:1.5 E5:.5 D5:1 A4:1 C#5:1 E5:1 A5:1 G5:1 D5:3 -:1')
    s.play(0, A, clar, .075, .2); s.play(8, B_, horn, .13, .1, -12); s.play(8, B_, clar, .04, .35); s.play(16, mel('C6:2 A5:1 F5:1 G5:1.5 A5:.5 G5:1 E5:1 Bb5:2 G5:1 D5:1 A5:3 F5:1 D5:1 F5:1 Bb5:2 A5:1.5 G5:.5 F5:1 C5:1 D5:1 G5:1 Bb5:1 G5:1 A5:2 C#5:2'), horn, .13, .1, -12)
    s.drums(range(24), [(frame, .3, [(0, .16), (1.5, .08), (2, .13), (3, .08), (3.5, .06)])]); s.drums(range(8, 24), [(lambda: timp(38), 0, [(0, .30), (3, .16)]), (snare, .15, [(1, .05), (1.5, .03), (2.5, .03), (3, .05), (3.5, .04)])]); s.out('m_arena', .3, 2.)
def duel():   # бой в Колизее: валторны поверх острых струнных
    s = Song(136, 32); P = chords('Dm Dm Bb C Dm Bb Gm A Dm Dm F C Bb Gm A A F C Dm Bb F C Gm A Bb C Dm F Gm Bb A A')
    for b, c in enumerate(P): ost(s, b, c, (0, 0, 2, 0, 3, 0, 2, 0), .125, acc=(0, 3, 6)); low2(s, b, c, ((0, 1.3), (1.5, 1.3), (3, .9)), .17); hits(s, b, c, ((0, .5), (1.5, .4)) if b % 2 == 0 else ((0, .5),), .045); b >= 16 and pads(s, b, c, .030, choir)
    A = mel('D5:2 A5:1.5 G5:.5 F5:1 E5:1 D5:2 D5:1 F5:1 Bb5:2 G5:1.5 F5:.5 E5:1 C5:1 F5:2 A5:1 D6:1 D6:1.5 C6:.5 Bb5:1 F5:1 G5:1 Bb5:1 D6:1 Bb5:1 A5:4 D5:1 F5:1 A5:2 A5:1.5 G5:.5 F5:1 D5:1 C6:2 A5:1 F5:1 G5:1 E5:1 G5:2 F5:1 Bb5:1 D6:2 Bb5:1 G5:1 D5:1 G5:1 A5:2 C#6:2 A5:4')
    B_ = mel('C6:3 A5:1 G5:1.5 A5:.5 Bb5:1 G5:1 A5:2 D5:1 F5:1 Bb5:4 C6:1 F6:2 C6:1 E6:1.5 D6:.5 C6:1 G5:1 Bb5:1 D6:1 G5:1 Bb5:1 A5:4 D6:2 Bb5:1 F5:1 E5:1 G5:1 C6:2 D6:1.5 C6:.5 A5:1 F5:1 C6:2 A5:2 Bb5:1 G5:1 D5:1 G5:1 F5:1 Bb5:1 D6:2 C#6:2 E6:2 A5:3 -:1')
    s.play(0, A, horn, .20, .1, -12); s.play(8, cut(A, 32), ens, .05, .35); s.play(16, B_, trum, .11, .1, -12); s.play(16, B_, ens, .065, -.3); s.drums(range(32), [(taiko, 0, [(0, .5), (1.5, .28), (3, .34)]), (snare, .1, [(1, .14), (2, .05), (2.5, .05), (3, .16), (3.75, .05)]), (hat, .3, [(q / 2, .035) for q in range(8)])]); fills(s, (7, 15, 23, 31)); [s.put(b, 0, cym(), .10, .3, True) for b in (0, 8, 16, 24)]; s.out('m_duel', .2, 1.5)
def duel2():   # погоня: шесть восьмых, скрипки
    s = Song(204, 48, 3); P = chords('Em Em C D Em Em Am B Em G D C Am Em B B G D Em C G D Am B') * 2
    for b, c in enumerate(P): ost(s, b, c, (0, 2, 3), .13, step=1, acc=(0,)); strum(s, b, c, lute, (0, 1.5) if b % 2 else (0,), .045, .4, 24, .7); low2(s, b, c, ((0, 1.6), (2, .8)), .16); b >= 24 and b % 2 == 0 and hits(s, b, c, ((0, 1.2),), .040)
    A = mel('E5:1 G5:1 B5:1 B5:2 A5:1 G5:1 E5:1 C5:1 D5:1 F#5:1 A5:1 G5:2 F#5:1 E5:3 A5:1 C6:1 E6:1 D#6:2 B5:1 B5:2 E5:1 D5:1 G5:1 B5:1 A5:2 F#5:1 G5:1 E5:1 C5:1 C6:2 A5:1 B5:1 G5:1 E5:1 F#5:2 D#5:1 B4:3 D6:2 B5:1 A5:1 F#5:1 D5:1 G5:2 B5:1 C6:2 G5:1 B5:1 D6:1 G6:1 F#6:2 D6:1 C6:1 E6:1 A5:1 B5:3')
    s.play(0, A, ens, .13, .15); s.play(24, A, horn, .19, .1, -12); s.play(24, A, ens, .09, -.3); s.drums(range(48), [(taiko, 0, [(0, .45), (2, .22)]), (frame, .3, [(0, .16), (1, .07), (1.5, .06), (2, .11)]), (shak, -.3, [(q / 2, .05) for q in range(6)])]); s.drums(range(24, 48), [(snare, .1, [(1, .10), (2, .06)])]); [s.put(b, 0, cym(), .10, .3, True) for b in (0, 24, 40)]; s.out('m_duel2', .2, 1.4)
def duel3():   # решающий: марш чемпионов
    s = Song(118, 24); P = chords('Am Am F G Am F Dm E C G Am Em F C Dm E F G C Am F G E E')
    for b, c in enumerate(P): ost(s, b, c, (0, None, 0, 0, 2, 0, 3, 2), .12, acc=(0, 4)); low2(s, b, c, ((0, .9), (1, .9), (2, .9), (3, .9)), .15); hits(s, b, c, ((0, .7), (2, .7), (3.5, .35)), .042); b >= 8 and pads(s, b, c, .036, choir)
    M = mel('A5:2 E5:1 A5:1 C6:1.5 B5:.5 A5:2 A5:1 F5:1 C6:1 A5:1 B5:3 G5:1 A5:1 C6:1 E6:2 F6:1.5 E6:.5 C6:1 A5:1 D6:1 A5:1 F5:1 A5:1 G#5:2 B5:2 E6:2 C6:1 G5:1 D6:1.5 C6:.5 B5:1 G5:1 C6:2 A5:1 E5:1 B5:3 G5:1 A5:1 C6:1 F6:2 E6:1.5 D6:.5 C6:1 G5:1 F5:1 A5:1 D6:1 F6:1 E6:4 F6:1 C6:1 A5:2 G5:1 B5:1 D6:2 E6:2 C6:1 G5:1 A5:1 C6:1 E6:2 C6:1.5 A5:.5 F5:1 C6:1 B5:1 D6:1 G6:2 E6:2 B5:1 G#5:1 E5:3 -:1')
    s.play(0, M, horn, .20, .1, -12); s.play(8, cut(M, 32), trum, .08, .2, -12); s.play(8, cut(M, 32), ens, .055, -.35); s.drums(range(24), [(lambda: timp(45), 0, [(0, .38), (2, .30), (3.5, .18)]), (snare, .1, [(q / 2, .05 + .08 * (q % 4 == 2)) for q in range(8)] + [(3.75, .05)]), (taiko, -.1, [(0, .4)])]); fills(s, (7, 15, 23), 100); [s.put(b, 0, cym(), .11, .3, True) for b in (0, 8, 16)]; s.out('m_duel3', .26, 1.8)
def forge():   # Жерло: наковальни, медь, пятидольный шаг не нужен, ровная тяжёлая поступь
    s = Song(126, 32); P = chords('Cm Cm Ab Bb Cm Cm Fm G Cm Eb Bb Fm Ab Eb G G Ab Bb Cm Eb Fm Cm G G Ab Bb Eb Cm Fm Ab G G')
    for b, c in enumerate(P): ost(s, b, c, (0, 0, 0, 2, 0, 0, 3, 2), .135, 0 if b % 8 < 4 else 12, acc=(0, 3, 6)); low2(s, b, c, ((0, .7), (.75, .6), (1.5, .8), (3, .8)), .18); b % 2 == 0 and hits(s, b, c, ((0, 1.),), .055)
    A = mel('C5:1.5 D5:.5 Eb5:1 G5:1 G5:1.5 F5:.5 Eb5:1 D5:1 C5:1 Eb5:1 Ab5:2 F5:1.5 Eb5:.5 D5:2 G5:2 C6:1 G5:1 Eb5:1.5 D5:.5 C5:2 F5:1 Ab5:1 C6:2 B5:2 G5:2 C6:1.5 Bb5:.5 G5:1 Eb5:1 G5:1 Bb5:1 Eb6:2 D6:1.5 C6:.5 Bb5:1 F5:1 Ab5:2 F5:1 C5:1 C6:1 Ab5:1 Eb5:1 C5:1 G5:2 Bb5:2 B5:2 D6:2 G5:4')
    B_ = mel('Eb6:2 C6:1 Ab5:1 D6:1.5 C6:.5 Bb5:2 G5:1 C6:1 Eb6:2 Bb5:3 G5:1 Ab5:1 C6:1 F6:2 Eb6:1.5 D6:.5 C6:1 G5:1 D6:2 B5:2 G5:4 C6:1 Eb6:1 Ab6:2 F6:1.5 Eb6:.5 D6:1 Bb5:1 G5:1 Bb5:1 Eb6:2 G6:2 Eb6:1 C6:1 F6:2 C6:1 Ab5:1 C6:2 Eb6:2 D6:3 B5:1 G5:3 -:1')
    s.play(0, A, trum, .13, .1, -12); s.play(0, A, horn, .10, -.2, -12); s.play(16, B_, horn, .20, .1, -12); s.play(16, B_, ens, .07, .3, -12); s.drums(range(32), [(taiko, 0, [(0, .55), (1.5, .32), (2.5, .25)]), (anvil, .4, [(1, .10), (3, .10)]), (lambda: anvil(2500), -.45, [(3.5, .05)]), (snare, .1, [(3, .12)])]); fills(s, (7, 15, 23, 31), 90); [s.put(b, 0, cym(), .10, .3, True) for b in (0, 8, 16, 24)]; s.out('m_forge', .24, 1.7)
def cloister():   # Лунный монастырь: орган, колокол, быстрые скрипки
    s = Song(144, 32); P = chords('Am Am Dm E Am F Dm E Am C G Dm F C E E F G Am C Dm Am E E F G C Am Dm F E E')
    for b, c in enumerate(P): arp(s, b, c, spic, (0, 2, 3, 4, 3, 2, 3, 2), .085, -.3, 24, .5, .17); low2(s, b, c, ((0, 1.7), (2, 1.7)), .14); pads(s, b, c, .030 if b < 16 else .042, organ, 24); b % 8 == 0 and s.put(b, 0, bell(c[0] + 24, 4.), .10, .4); b >= 16 and pads(s, b, c, .030, choir)
    A = mel('E5:2 A5:1.5 B5:.5 C6:2 B5:1 A5:1 A5:1 F5:1 D5:2 E5:1 G#5:1 B5:2 C6:2 A5:1 E5:1 F5:1 A5:1 C6:2 D6:1.5 C6:.5 A5:1 F5:1 G#5:4 A5:1 C6:1 E6:2 E6:1.5 D6:.5 C6:1 G5:1 B5:1 D6:1 G5:2 A5:1 F5:1 D5:1 F5:1 A5:2 F5:1 C6:1 G5:1 C6:1 E6:2 E6:2 D6:1 B5:1 G#5:3 -:1')
    B_ = mel('F6:2 C6:1 A5:1 D6:1.5 C6:.5 B5:1 G5:1 C6:1 A5:1 E5:2 G5:1 C6:1 E6:2 F6:1.5 E6:.5 D6:1 A5:1 C6:1 E6:1 A5:2 B5:1 G#5:1 E5:1 G#5:1 B5:4 A5:1 C6:1 F6:2 D6:1 B5:1 G5:2 E6:1.5 D6:.5 C6:1 G5:1 A5:1 C6:1 E6:2 D6:2 F6:1 D6:1 C6:1 A5:1 F5:2 E5:1 G#5:1 B5:1 D6:1 E6:3 -:1')
    s.play(0, A, ens, .12, .15); s.play(16, B_, horn, .17, .1, -12); s.play(16, B_, ens, .08, -.3); s.drums(range(32), [(taiko, 0, [(0, .42), (2.5, .22)]), (frame, .3, [(0, .12), (1, .07), (1.5, .07), (3, .10), (3.5, .05)]), (hat, .3, [(q / 2, .03) for q in range(8)])]); s.drums(range(16, 32), [(snare, .1, [(1, .10), (3, .12)])]); fills(s, (15, 31)); [s.put(b, 0, cym(), .10, .3, True) for b in (0, 16)]; s.out('m_cloister', .32, 2.4)
def fx():   # звуки нового оружия
    st = lambda x, w=.12, sec=.8: rev(np.stack([x, x], 1) * .7, w, sec, False) + np.pad(np.stack([x, x], 1), ((0, 0), (0, 0))) if 0 else x
    kn = lambda f, k, d: np.sin(T * (f * tt(d) + 2.2 * (1 - np.exp(-tt(d) * 34)))) * np.exp(-tt(d) * k)
    d = 1.6; t = tt(d); save('d_blast', np.tanh(2.6 * (2. * fil(nz(d), 150, 8000) * np.exp(-t * 48) + 1.5 * fil(nz(d), 50, 900) * np.exp(-t * 11) + 1.3 * kn(50, 9, d) + .25 * fil(nz(d), 300, 2500) * np.exp(-t * 3.5))), .97)
    d = .6; t = tt(d); f = 190 * (1 + .25 * np.exp(-t * 30)); save('d_bow', np.tanh(1.5 * (sum(np.sin(T * k * np.cumsum(f) / SR) * np.exp(-t * (9 + 5 * k)) / k for k in range(1, 8)) * .8 + .9 * fil(nz(d), 900, 5000) * np.exp(-t * 38) + .35 * fil(nz(d), 2200, 7000) * np.exp(-((t - .09) / .05) ** 2))), .75)
    d = .55; t = tt(d); u = t / d; cr = (fil(nz(d), 0, 60) > .0) * 1.; save('d_draw', fil(nz(d), 500, 2600) * (cr * .7 + .2) * np.sin(np.pi * u) * .7 + .3 * np.sin(T * np.cumsum(120 + 160 * u) / SR) * np.sin(np.pi * u) * cr, .4)
    d = .28; t = tt(d); save('d_stick', np.tanh(2 * (kn(210, 26, d) + .8 * fil(nz(d), 700, 4000) * np.exp(-t * 60) + .3 * np.sin(T * 420 * t + 3 * np.sin(T * 31 * t)) * np.exp(-t * 14))), .7)
    d = .9; t = tt(d); u = t / d; save('d_cast', np.tanh(1.4 * (np.sin(T * np.cumsum(260 + 900 * u ** .5 + 40 * np.sin(T * 17 * t)) / SR) * np.exp(-t * 5) * .6 + fil(nz(d), 500, 3500) * np.sin(np.pi * u ** .4) ** 2 * np.exp(-t * 3) + .5 * fil(saw(98., t) + saw(147., t), 300, 1500) * np.exp(-t * 6) * np.minimum(1, t / .02))), .7)
    d = 1.3; t = tt(d); save('d_boom', np.tanh(2.2 * (1.3 * kn(62, 7, d) + fil(nz(d), 100, 2200) * np.exp(-t * 9) + .5 * np.sin(T * np.cumsum(900 * np.exp(-t * 5) + 110) / SR) * np.exp(-t * 5) + .3 * fil(nz(d), 2000, 8000) * np.exp(-t * 14))), .9)
    d = .7; t = tt(d); save('d_toss', np.tanh(1.5 * fil(nz(d), 350, 2400) * (.35 + .65 * np.abs(np.sin(T * 5.5 * t)) ** 2) * np.sin(np.pi * (t / d) ** .6)), .6)
    d = 1.9; t = tt(d); save('d_quake', np.tanh(2.6 * (1.4 * kn(38, 4.2, d) + fil(nz(d), 40, 600) * np.exp(-t * 5) + .7 * fil(nz(d), 600, 4000) * np.exp(-t * 16) + .5 * fil(nz(d), 900, 5000) * np.exp(-t * 4) * (fil(nz(d), 0, 35) > .02))), .97)
    b = np.zeros(int(1.6 * SR)); ck = lambda f, k=110: (sum(np.sin(T * f * q * tt(.1)) for q in (1, 1.71, 2.63)) * .4 + fil(nz(.1), 1500, 8000)) * np.exp(-tt(.1) * k)
    def at(q, x, v): i = int(q * SR); b[i:i + len(x)] += x[:len(b) - i] * v
    at(.05, ck(820), .8); at(.16, ck(1900, 60), .35); [(at(q, fil(nz(.1), 700, 4000) * np.exp(-tt(.1) * 40), .4), at(q + .07, ck(1300), .55)) for q in (.55, .85)]; at(1.24, ck(640, 70), 1.); save('d_shells', b, .7)
    b[:] = 0; [at(.1 + .11 * i, fil(nz(.14), 1200, 6000) * np.sin(np.pi * tt(.14) / .14) ** 2, .5 + .2 * (i % 2)) for i in range(5)]; at(.70, ck(1100, 80), .3); save('d_quiver', b[:int(1.0 * SR)], .45)
    d = 1.5; t = tt(d); u = t / d; save('d_charge', np.tanh(1.3 * (sum(np.sin(T * np.cumsum(f * (1 + .5 * u)) / SR + i) for i, f in enumerate((220, 277, 330, 440))) * .25 * np.sin(np.pi * u) ** .7 * (1 + .4 * np.sin(T * 11 * t)) + .5 * fil(nz(d), 1500, 7000) * u ** 2 * np.minimum(1, (1 - u) / .06))), .6)
F = dict(fx=fx, arena=arena, duel=duel, duel2=duel2, duel3=duel3, forge=forge, cloister=cloister)
def go(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(6) as ex: print(*ex.map(go, sys.argv[1:] or list(F)))

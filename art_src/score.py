"""Темы всех режимов -> ../audio. python score.py [имена]"""
from duel_sound import *
def save(n, x, v=.8, st=False, loop=False, _s=save):   # темы пишем в 32 кГц: выше 16 кГц в них пусто, а места на четверть меньше
    if not n.startswith('m_'): return _s(n, x, v, st, loop)
    m = int(round(len(x) * 32000 / SR)); X = np.fft.rfft(x, axis=0); Y = np.zeros((m // 2 + 1, 2), complex); k = min(len(X), len(Y)) - 1; Y[:k] = X[:k]; y = np.fft.irfft(Y, m, axis=0); y *= v / np.abs(y).max()
    with wave.open(f'{OUT}/{n}.wav', 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(32000); w.writeframes((y * 32767).astype('<i2').tobytes())
def _out(s, n, w=.18, sec=1.4): x = rev(s.b, w, sec, True) + s.d; save(n, np.tanh(x / (np.sqrt((x ** 2).mean()) * 5.2)), .72, True, True)
Song.out = _out
R0 = dict(C=36, D=38, E=40, F=41, G=43, A=45, B=47)
def chords(s):   # «Dm G7 Bb» -> [(бас, ступени)]
    o = []
    for q in s.split():
        k = R0[q[0]]; q = q[1:]
        if q[:1] in ('#', 'b') and q[:1]: k += 1 if q[0] == '#' else -1; q = q[1:]
        o.append((k, {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 7, 10), 'm7': (0, 3, 7, 10), 'M7': (0, 4, 7, 11), 'o': (0, 3, 6), '+': (0, 4, 8), 's': (0, 5, 7), 'm6': (0, 3, 7, 9), '5': (0, 7, 12), 'L': (0, 4, 6, 11)}[q]))
    return o
def voice(c, up, k): L = c[1]; return c[0] + up + L[k % len(L)] + 12 * (k // len(L))
def arp(s, b, c, f, pat, v, p=0., up=24, step=.5, d=.8, acc=4):
    for i, k in enumerate(pat):
        if k is not None: s.put(b, i * step, f(voice(c, up, k), d), v * (1.35 if i % acc == 0 else 1.), p + .25 * np.sin(i * 1.7))
def strum(s, b, c, f, beats, v, p=0., up=24, d=.35): [s.put(b, q + .012 * j, f(c[0] + up + n, d * s.B), v, p) for q in beats for j, n in enumerate(c[1])]
def low_(s, b, c, L, v, d=.9, gr=.5, up=0): [s.put(b, q, bass(c[0] + up + k, s.B * d, gr), v) for q, k in L]
def pads(s, b, c, v, f=pad, up=24, d=1.05): [s.put(b, 0, f(c[0] + up + n, s.B * s.n * d), v, p) for n, p in zip(c[1], (-.5, .05, .5, .2))]
def mar(n, d=.6): f = hz(n); t = tt(d); return (np.sin(T * f * t) * np.exp(-t * 7) + .32 * np.sin(T * f * 3.93 * t) * np.exp(-t * 20) + .12 * np.sin(T * f * 9.2 * t) * np.exp(-t * 45)) * np.minimum(1, t / .0015)
def harp(n, d=1.6): f = hz(n); t = tt(d); return sum(np.sin(T * f * k * t) * np.exp(-t * (2.2 + k * 1.3)) / k ** 1.3 for k in range(1, 9)) * np.minimum(1, t / .002)
def cemb(n, d=.8): f = hz(n); t = tt(d); return sum(np.sin(T * f * k * t) * np.exp(-t * (3.2 + k * .35)) / k ** .55 * abs(np.sin(np.pi * k * .11)) for k in range(1, 18)) * np.minimum(1, t / .001) * .7
def accord(n, d): f = hz(n); t = tt(d); return fil(sum(saw(1., np.cumsum(f * c * (1 + .003 * np.sin(T * 5 * t))) / SR) for c in (1, 1.007)), 150, 3200) * np.minimum(1, t / .035) * np.minimum(1, (d - t) / .05) * .5
def glass(n, d): f = hz(n); t = tt(d); return (np.sin(T * f * t) + .3 * np.sin(T * f * 2.01 * t) + .12 * np.sin(T * f * 3.03 * t)) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** .8 * (1 + .12 * np.sin(T * 4.4 * t))
def pizz(n, d=.35): f = hz(n); t = tt(d); return (sum(np.sin(T * f * k * t) * np.exp(-t * (11 + k * 4)) / k for k in range(1, 7)) + .2 * fil(nz(d), 200, 1600) * np.exp(-t * 90)) * np.minimum(1, t / .002)
def tuba(n, d): f = hz(n); t = tt(d); return fil(saw(f, t) + .6 * np.sin(T * f * t), 0, 420) * np.minimum(1, t / .03) * np.minimum(1, (d - t) / .06)
def rhod(n, d): f = hz(n); t = tt(d); return np.sin(T * f * t + 1.6 * np.exp(-t * 5) * np.sin(T * f * 2 * t)) * np.exp(-t * 1.6) * np.minimum(1, t / .003) * np.minimum(1, (d - t) / .05) * (1 + .15 * np.sin(T * 5 * t))
def mute(n, d): f = hz(n); t = tt(d); v = 1 + .009 * np.sin(T * 5.4 * t) * np.minimum(1, t * 3); x = saw(1., np.cumsum(f * v) / SR); return fil(x, 900, 2600) * np.minimum(1, t / .03) * np.minimum(1, (d - t) / .05) * 1.3   # труба с сурдиной
def bell(n, d=4.): f = hz(n); t = tt(d); return sum(a * np.sin(T * f * k * t) * np.exp(-t * q) for k, a, q in ((.5, .5, .7), (1, 1, 1.), (1.19, .6, 1.3), (1.5, .35, 1.8), (2, .5, 2.2), (2.74, .3, 3.2), (4.1, .15, 5)))
jing = lambda: sum(np.sin(T * f * tt(.22)) for f in (5230, 6110, 7340, 8420)) * np.exp(-tt(.22) * 26) * .25 + .3 * fil(nz(.22), 6000) * np.exp(-tt(.22) * 40)
snip = lambda: (fil(nz(.16), 2600, 9000) * np.exp(-((tt(.16) - .05) / .018) ** 2) + .6 * np.sin(T * 3400 * tt(.16)) * np.exp(-tt(.16) * 60)); shak = lambda: fil(nz(.09), 4200, 11000) * np.sin(np.pi * tt(.09) / .09)
gloop = lambda f=180: np.sin(T * np.cumsum(f * (1 + 1.6 * (tt(.22) / .22) ** 2)) / SR) * np.sin(np.pi * tt(.22) / .22); tick = lambda: wood(2100)
def cut(M, a, b=1e9):   # кусок мелодии с доли a до доли b
    r = []; t = 0
    for n, d in M: t >= a - 1e-6 and t < b - 1e-6 and r.append((n, d)); t += d
    return r
def fills(s, bars, f=110): s.drums(bars, [(lambda: tom(f), .2, [(s.n - 2 + q / 4, .22 + .05 * q) for q in range(8)])])
# ================= ПРИКЛЮЧЕНИЕ =================
def qmenu():   # выбор героя: пиццикато, фагот-хитрюга, маршик
    s = Song(100, 16); P = chords('D A Bm F#m G D Em A D A Bm F# G A D A')
    for b, c in enumerate(P): low_(s, b, c, ((0, 0), (2, 7)), .22, .7, .2); [strum(s, b, c, pizz, (q,), .16, .3) for q in (1, 3)]; arp(s, b, c, harp, (0, None, 2, None, 3, None, 4, 5), .07, -.4)
    M = mel('F#5:1 A5:.5 G5:.5 F#5:1 D5:1 E5:1 C#5:.5 E5:.5 A4:2 D5:1 F#5:.5 E5:.5 D5:1 B4:1 C#5:1 F#5:1 A4:2 B4:.5 D5:.5 G5:1 F#5:.5 E5:.5 D5:1 F#5:1 D5:.5 F#5:.5 A5:2 G5:1 F#5:.5 E5:.5 B4:1 G5:1 E5:2 C#5:1 -:1')
    N = mel('A5:1.5 F#5:.5 D5:1 F#5:1 E5:1.5 C#5:.5 A4:2 B4:.5 D5:.5 F#5:.5 B5:.5 A5:1 F#5:1 A#5:1 F#5:1 C#5:2 B5:1 G5:.5 B5:.5 D6:1 B5:1 C#6:1 A5:.5 C#6:.5 E6:2 D6:2 A5:1 F#5:1 E5:1 -:1 A4:1 -:1')
    s.play(0, M, clar, .10, .15); s.play(8, N, calli, .07, .2); s.play(8, N, clar, .05, -.3, -12); s.drums(range(16), [(frame, .2, [(0, .20), (1.5, .08), (2, .14), (3.5, .08)]), (tick, .4, [(1, .05), (3, .05)])]); s.out('m_qmenu', .24, 1.6)
def qvillage():   # деревня: вальс гармошки и скрипки
    s = Song(150, 32, 3); P = chords('G G C G Em Am D D G G C G Em D G G C C G Em Am D G G7 C Cm G Em Am D G D')
    for b, c in enumerate(P): low_(s, b, c, ((0, 0 if b % 2 == 0 else -5 if c[0] > 40 else 7),), .28, .9, .2); strum(s, b, c, accord, (1, 2), .045, -.35, 24, .5); strum(s, b, c, lute, (1, 2), .05, .35, 24, .9)
    A = mel('D5:1 G5:1 B5:1 A5:1.5 G5:.5 E5:1 G5:1 E5:1 C5:1 D5:3 E5:1 G5:1 B5:1 C6:1.5 B5:.5 A5:1 F#5:2 A5:1 D5:3 D5:1 G5:1 B5:1 D6:1.5 C6:.5 B5:1 C6:1 A5:1 E5:1 G5:3 B5:1 G5:1 E5:1 A5:1 F#5:1 D5:1 G5:3 -:3')
    B_ = mel('E5:1 G5:1 C6:1 B5:1.5 A5:.5 G5:1 D5:1 G5:1 B5:1 E5:3 A5:1 C6:1 E6:1 D6:1.5 C6:.5 A5:1 B5:3 F5:1 G5:1 B5:1 C6:1.5 G5:.5 E5:1 D#5:1 G5:1 C6:1 B5:1 D6:1 B5:1 G5:1.5 E5:.5 B4:1 C5:1 E5:1 A5:1 F#5:1 A5:1 D6:1 G5:3 -:3')
    s.play(0, A, accord, .10, .15); s.play(16, B_, bow, .10, .15); s.play(16, B_, calli, .04, -.3, 12)
    s.drums(range(32), [(frame, .2, [(0, .15)]), (tick, .4, [(1, .035), (2, .035)])]); s.out('m_qvillage', .2, 1.4)
def qforest():   # нитяной лес: арфа и далёкая дудочка, ми дорийский
    s = Song(84, 16); P = chords('Em Em A Em G D A Em C G A Em C Bm Am Bm')
    for b, c in enumerate(P): arp(s, b, c, harp, (0, 2, 3, 4, 5, 4, 3, 2), .11, -.2); pads(s, b, c, .03); low_(s, b, c, ((0, 0),), .13, 3.4, .1)
    M = mel('B4:1.5 E5:.5 F#5:1 G5:1 F#5:1.5 E5:.5 B4:2 C#5:1 E5:.5 A5:.5 G5:1 E5:1 F#5:4 D5:1.5 G5:.5 B5:1 A5:1 F#5:1 D5:1 A5:2 C#5:1 E5:1 C#6:1 A5:1 B5:4'); N = mel('G5:2 E5:1 C5:1 D5:1 G5:1 B5:2 A5:1 C#6:1 E6:1 C#6:1 B5:3 G5:1 E5:1 G5:1 C6:1 B5:1 F#5:2 D5:1 B4:1 C5:1 E5:1 A5:2 F#5:3 -:1')
    s.play(0, M, calli, .085, .3); s.play(8, N, calli, .08, .3); s.play(8, N, bow, .035, -.4, -12); r = np.random.default_rng(5)
    for i in range(14): t = tt(.12); f = r.uniform(2100, 3300); [s.put(r.integers(0, 16), r.uniform(0, 3.4) + j * .16, np.sin(T * np.cumsum(f + 900 * t * (-1) ** j) / SR) * np.sin(np.pi * t / .12), .022, r.uniform(-.9, .9)) for j in range(3)]
    s.out('m_qforest', .4, 3.)
def qswamp():   # болото: ленивый свинг, варган, бульканье
    s = Song(88, 16); P = chords('Dm Dm Gm Dm Bb A7 Dm A7 Gm Gm Dm Dm Bb A7 Dm Dm'); sw = lambda q: q if q % 1 == 0 else q // 1 + .66
    for b, c in enumerate(P):
        low_(s, b, c, ((0, 0), (1.66, 7), (2, 12), (3, 7)), .34, .8, .6, -12 if c[0] > 42 else 0); [s.put(b, q, jaw(38, s.B * .5), .16, -.4) for q in (0, .66, 1, 2, 2.66, 3)]; strum(s, b, c, banjo, (1, 3), .07, .4, 24, .8)
    M = mel('D5:.66 F5:.34 A5:1 G#5:.66 A5:.34 F5:1 D5:3 -:1 G5:.66 A#5:.34 D6:1 C#6:.66 D6:.34 A#5:1 A5:3 -:1 F5:1 D5:1 A#4:1 D5:1 E5:.66 G5:.34 C#5:1 A4:2 D5:1 F5:.66 E5:.34 D5:2 C#5:1 E5:1 A4:2'); N = mel('A#4:1 D5:1 G5:2 F#5:.66 G5:.34 A#5:1 G5:2 F5:1 A5:1 D5:2 A4:1 D5:1 F5:2 D5:.66 F5:.34 A#5:1 A5:1 F5:1 G5:.66 E5:.34 C#5:1 A4:2 D5:4 -:4')
    s.play(0, M, clar, .13, .15, -12); s.play(8, N, clar, .13, .15, -12); s.play(8, N, there, .03, -.4); r = np.random.default_rng(3); [s.put(r.integers(0, 16), r.uniform(0, 4), gloop(r.uniform(120, 420)), .14, r.uniform(-.8, .8)) for _ in range(34)]
    s.drums(range(16), [(brush, .2, [(1, .12), (1.66, .05), (3, .12), (3.66, .05)]), (kik, 0, [(0, .30), (2, .22)])]); s.out('m_qswamp', .24, 1.8)
def qgrave():   # кладбище: колокол, хор, скрипка, 3/4
    s = Song(72, 24, 3); P = chords('Gm Gm Eb D Gm Cm D D Eb Bb Cm Gm Eb Cm D D Gm F Eb D Cm D Gm Gm')
    for b, c in enumerate(P): arp(s, b, c, felt, (0, 2, 3, 4, 3, 2), .10, -.2, 12, .5, 2.); pads(s, b, c, .020, choir, 24, 1.3); s.put(b, 0, low(c[0], s.B * 3.6), .12); b % 4 == 0 and s.put(b, 0, bell(55), .10, .4)
    M = mel('D5:2 G5:1 F#5:1.5 G5:.5 A5:1 Bb5:2 G5:1 F#5:3 G5:1 D5:1 Bb4:1 C5:1 D5:1 Eb5:1 D5:3 -:3'); N = mel('G5:2 Bb5:1 F5:2 D5:1 Eb5:1 G5:1 C6:1 Bb5:3 G5:1 Eb5:1 Bb4:1 C5:1 Eb5:1 G5:1 F#5:3 -:3'); K = mel('Bb5:2 G5:1 A5:2 F5:1 G5:1 Eb5:1 Bb4:1 A4:2 D5:1 Eb5:1 G5:1 C5:1 D5:1 F#5:1 A4:1 G4:3 -:3')
    s.play(0, M, bow, .10, .2); s.play(8, N, bow, .10, .2); s.play(16, K, bow, .10, .2); s.play(16, K, box, .05, -.4, 12); s.out('m_qgrave', .5, 3.8)
def qpalace():   # у замка: клавесин и литавры, чопорный менуэт
    s = Song(116, 32, 3); P = chords('Cm G Cm Fm Bb Eb Ab G Cm G Cm Fm Ab G Cm Cm Eb Bb Cm G Ab Eb Fm G Cm Bb Ab G Fm G Cm G')
    for b, c in enumerate(P): low_(s, b, c, ((0, 0), (1, c[1][1]), (2, 7)), .20, .8, .2); arp(s, b, c, cemb, (0, 3, 2, 4, 3, 2), .075, -.3, 24, .5, .7, 6)
    A = mel('C5:1 Eb5:.5 D5:.5 C5:1 D5:1 B4:1 G4:1 C5:1 Eb5:1 G5:1 Ab5:2 F5:1 D5:1 F5:.5 Eb5:.5 D5:1 G5:2 Eb5:1 C5:1 Eb5:1 Ab5:1 G5:3 C6:1 Bb5:.5 Ab5:.5 G5:1 D5:1 F5:1 B4:1 C5:1 Eb5:1 G5:1 F5:1 Ab5:1 C6:1 C6:1 Ab5:1 Eb5:1 D5:1 G5:1 B4:1 C5:3 -:3')
    B_ = mel('G5:1 Bb5:1 Eb6:1 D6:1.5 C6:.5 Bb5:1 C6:1 G5:1 Eb5:1 D5:3 C5:1 Eb5:1 Ab5:1 G5:1.5 F5:.5 Eb5:1 F5:1 Ab5:1 C6:1 B5:3 Eb6:1 C6:1 G5:1 D6:1 Bb5:1 F5:1 C6:1 Ab5:1 Eb5:1 B5:1 G5:1 D5:1 Ab5:1 F5:1 C5:1 D5:1 G5:1 F5:1 Eb5:3 D5:2 B4:1')
    s.play(0, A, cemb, .17, .2); s.play(0, A, clar, .035, -.3, -12); s.play(16, B_, bow, .075, .2); s.play(16, B_, cemb, .10, -.2); s.drums(range(32), [(taiko, 0, [(0, .20)]), (frame, .3, [(1, .07), (2, .07), (2.5, .05)])]); s.out('m_qpalace', .28, 2.)
def qrock():   # Каменные Подушки: пять четвертей, маримба и глухие барабаны
    s = Song(112, 16, 5); P = chords('Am Am G Am F G Am Am Dm Dm Am Am F G E Am')
    for b, c in enumerate(P): arp(s, b, c, mar, (0, 2, 1, 2, 3, 2, 0, 2, 3, 4), .16, -.25, 24, .5, .6, 6); low_(s, b, c, ((0, 0), (3, 7)), .30, 1.6, .4); pads(s, b, c, .018, bow, 12)
    M = mel('A4:1.5 C5:.5 D5:1 E5:2 G5:1 E5:1 D5:1 C5:2 B4:1.5 D5:.5 G5:1 D5:2 E5:5 F5:1.5 E5:.5 C5:1 A4:2 B4:1 D5:1 G5:1 B5:2 A5:3 G5:1 E5:1 A5:5'); N = mel('D5:1 F5:1 A5:1 F5:2 G5:1 F5:1 E5:1 D5:2 E5:1 A5:1 C6:1 A5:2 G5:1 E5:1 C5:1 E5:2 C6:1.5 B5:.5 A5:1 F5:2 B5:1 G5:1 D5:1 G5:2 G#5:1 B5:1 E5:1 G#4:2 A4:5')
    s.play(0, M, calli, .085, .3, -0); s.play(8, N, calli, .085, .3); s.play(8, N, mar, .14, -.3, -12); s.drums(range(16), [(taiko, 0, [(0, .42), (3, .30)]), (lambda: tom(130), .3, [(1.5, .12), (2.5, .12), (4, .16), (4.5, .10)]), (shak, -.3, [(q + .5, .05) for q in range(5)])]); s.out('m_qrock', .3, 2.4)
def qshroom():   # грибной край: семь восьмых, лидийский лад, всё слегка кивает
    s = Song(230, 32, 7); P = chords('FL FL G G FL FL Em Am FL FL G G Bb C FL FL') * 2
    for b, c in enumerate(P): low_(s, b, c, ((0, 0), (4, 7)), .26, 1.7, .2); arp(s, b, c, mar, (0, 2, 1, 2, 3, 2, 1), .12, -.3, 24, 1, .5, 7); b % 2 or strum(s, b, c, glass, (0,), .022, .4, 36, 12)
    M = mel('C6:2 A5:1 B5:1 G5:3 E5:2 F5:2 A5:3 B5:2 G5:1 D5:1 G5:3 B5:4 -:3 A5:2 C6:1 E6:1 C6:3 B5:2 A5:2 F5:3 G5:2 E5:2 B5:3 A5:4 -:3 C6:2 A5:1 B5:1 G5:3 E5:2 F5:2 A5:3 D6:2 B5:1 G5:1 B5:3 D6:4 -:3 D6:2 Bb5:2 F5:3 E5:2 G5:2 C6:3 A5:4 G5:3 F5:4 -:3')
    s.play(0, M, whist, .085, .2); s.play(16, M, calli, .085, .2); s.play(16, M, mar, .13, -.35, -12); s.drums(range(32), [(lambda: gloop(150), 0, [(0, .20)]), (tick, .4, [(2, .05), (4, .05), (6, .04)]), (shak, -.4, [(q, .035) for q in range(7)])]); s.out('m_qshroom', .28, 2.)
def qsnow():   # Ватный склон: челеста, бубенцы, тихий хор
    s = Song(80, 16); P = chords('C Em F C Am Em F G C Em Am F Dm G C G')
    for b, c in enumerate(P): arp(s, b, c, box, (0, 2, 4, 3, 5, 4, 3, 2), .055, .3, 36, .5, 1.6); pads(s, b, c, .032); pads(s, b, c, .008, choir, 36); low_(s, b, c, ((0, 0),), .12, 3.4, .1); arp(s, b, c, harp, (0, None, 1, None, 2, None, 3, None), .07, -.4, 12)
    M = mel('E5:1.5 G5:.5 C6:1 B5:1 G5:2 E5:1 B4:1 A4:1 C5:1 F5:1 A5:1 G5:4 C6:1.5 B5:.5 A5:1 E5:1 G5:2 B5:1 G5:1 A5:1 F5:1 C5:1 F5:1 D5:4 E5:1.5 G5:.5 C6:1 E6:1 D6:1.5 B5:.5 G5:2 C6:1 A5:1 E5:2 F5:1 A5:1 C6:2 D6:1 A5:1 F5:1 D5:1 B4:1 D5:1 G5:2 C5:4 -:4')
    s.play(0, M, felt, .20, -.1); s.play(0, M, glass, .025, .3, 12); s.drums(range(16), [(jing, .3, [(q, .07 if q % 2 == 0 else .045) for q in range(4)] + [(3.5, .03)])]); s.out('m_qsnow', .45, 3.4)
def qnight():   # ночь: колыбельная для лютни
    s = Song(66, 16); P = chords('Dm Gm Dm A Bb F Gm A Dm Gm C F Bb Gm A Dm')
    for b, c in enumerate(P): arp(s, b, c, lute, (0, 2, 3, 2, 4, 2, 3, 2), .10, -.3, 12, .5, 1.); pads(s, b, c, .020, glass, 24); s.put(b, 0, low(c[0], s.B * 4.4), .07)
    M = mel('A5:1.5 G5:.5 F5:1 D5:1 G5:1 Bb5:1 D5:2 F5:1.5 E5:.5 D5:1 A4:1 C#5:3 -:1 D5:1 F5:1 Bb5:2 A5:1.5 G5:.5 F5:2 G5:1 D5:1 Bb4:1 G5:1 E5:3 -:1 A5:1.5 G5:.5 F5:1 A5:1 Bb5:1 G5:1 D5:2 E5:1 G5:1 C6:1 Bb5:1 A5:3 F5:1 D5:1 F5:1 Bb5:1 A5:1 G5:1 D5:1 G5:1 F5:1 E5:1 C#5:1 A4:2 D5:4')
    s.play(0, M, whist, .055, .25); s.out('m_qnight', .45, 3.4)
def qstorm():   # гроза: низкие струнные идут кругами
    s = Song(120, 16); P = chords('Em Em C C Am Am B B Em Em F F Am C B B')
    for b, c in enumerate(P): arp(s, b, c, stac, (0, 0, 2, 0, 1, 0, 2, 1), .20, -.2, 0, .5, .16, 4) if False else [s.put(b, i / 2, stac(voice(c, 0, k), .17), .22 + .10 * (i % 4 == 0), -.2) for i, k in enumerate((0, 2, 3, 2, 4, 2, 3, 2))]; s.put(b, 0, low(c[0], s.B * 4.4), .16); pads(s, b, c, .022, choir, 24)
    M = mel('B4:3 E5:1 G5:2 F#5:1 E5:1 C5:3 E5:1 G5:4 A5:3 G5:1 E5:2 C5:2 D#5:4 F#5:4 E5:3 G5:1 B5:4 A5:3 F5:1 C6:4 B5:1 A5:1 E5:2 G5:1 E5:1 C5:2 F#5:4 D#5:4'); s.play(0, M, bow, .09, .2); s.play(8, cut(M, 8 * s.n), brass, .05, -.2, -12); s.drums(range(16), [(taiko, 0, [(0, .5), (2.5, .26)]), (cym, .3, [(0, .025)])]); s.out('m_qstorm', .36, 2.6)
def qcave():   # пещера: капли, маримба внизу, дыхание
    s = Song(70, 16); P = chords('Dm Dm Eb Dm Cm Dm Eb C#o Dm Dm Eb Dm Cm Bb Eb A'); r = np.random.default_rng(2)
    for b, c in enumerate(P): s.put(b, 0, low(c[0], s.B * 4.8), .18); arp(s, b, c, mar, (0, None, 2, None, 1, None, None, 3), .15, -.3, 12, .5, .9); b % 2 or s.put(b, 0, choir(c[0] + 31, s.B * 7), .018, .4)
    M = mel('-:2 A4:1 D5:1 F5:1.5 E5:.5 D5:2 -:1 G5:1 Eb5:1 Bb4:1 A4:4 -:2 G4:1 C5:1 Eb5:1 D5:1 A4:2 G5:1.5 Eb5:.5 G5:2 E5:4'); s.play(0, M, felt, .14, .2); s.play(8, M, bow, .045, .2); [s.put(r.integers(0, 16), r.uniform(0, 4), box(int(r.choice([86, 89, 93, 94, 98])), 1.2), .035, r.uniform(-.9, .9)) for _ in range(30)]; s.out('m_qcave', .6, 4.4)
def qcastle():   # внутри замка: заводной механизм
    s = Song(108, 24); P = chords('Am E Am Dm Am F E E Am E Am Dm Am F E E Dm Am E Am F Dm E E')
    for b, c in enumerate(P): arp(s, b, c, cemb, (0, 2, 3, 2, 1, 2, 3, 4), .10, -.3, 12, .5, .5); low_(s, b, c, ((0, 0), (2, 0)), .24, 1.4, .5); b % 4 == 3 and pads(s, b, c, .022, choir)
    M = mel('E5:1 A5:1 G#5:.5 A5:.5 B5:1 G#5:2 E5:2 C6:1 B5:.5 A5:.5 E5:1 C5:1 D5:1 F5:1 A5:2 E5:1 C5:1 A4:2 A5:1 F5:1 C5:1 A4:1 B4:2 D5:1 G#5:1 E5:3 -:1'); N = mel('F5:1 A5:1 D6:2 C6:1 A5:1 E5:2 B5:1 G#5:1 E5:1 D5:1 C5:2 A4:2 A5:1 C6:1 F5:2 D5:1 F5:1 A5:1 F5:1 E5:1 G#5:1 B5:1 D6:1 E6:2 G#5:2')
    s.play(0, M, box, .11, .3); s.play(8, M, box, .10, .3); s.play(8, M, bow, .06, -.2, -12); s.play(16, N, bow, .08, .1); s.play(16, N, box, .08, .3, 12); s.drums(range(24), [(tick, .5, [(q, .055 if q % 2 == 0 else .035) for q in range(4)] + [(q + .5, .02) for q in range(4)]), (taiko, 0, [(0, .22)]), (snip, -.4, [(3.5, .05)])]); s.out('m_qcastle', .36, 2.6)
def qcrypt():   # склеп: орган и хор шёпотом
    s = Song(64, 16); P = chords('Cm Ab Fm G Cm Ab Db G Fm Cm Ab G Fm Db G Cm')
    for b, c in enumerate(P): pads(s, b, c, .030, organ, 12); pads(s, b, c, .022, choir, 24, 1.2); s.put(b, 0, low(c[0] - (12 if c[0] > 40 else 0), s.B * 4.4), .16); b % 4 == 0 and s.put(b, 0, bell(48, 5.), .11, -.4); arp(s, b, c, felt, (None, 3, None, 4, None, 5, None, 4), .06, .4, 24, .5, 1.6)
    M = mel('G5:3 Eb5:1 C5:2 Eb5:2 F5:1.5 Eb5:.5 C5:1 Ab4:1 B4:4 G5:2 C6:2 C6:1 Ab5:1 Eb5:2 F5:2 Ab5:1 Db5:1 D5:4 Ab5:2 F5:1 C5:1 Eb5:3 G5:1 C6:2 Ab5:2 G5:4 F5:1 Ab5:1 C6:2 Ab5:1 F5:1 Db5:2 D5:2 B4:2 C5:4'); s.play(0, M, glass, .06, .1); s.play(8, cut(M, 8 * s.n), there, .035, .2); s.out('m_qcrypt', .6, 4.6)
def qriddle():   # загадка и сюжетная вещь: любопытство на цыпочках
    s = Song(96, 16); P = chords('Em C#o C B7 Em C#o F#o B7 Am Em C B7 Am C#o B7 Em')
    for b, c in enumerate(P): arp(s, b, c, pizz, (0, None, 2, 1, None, 3, 2, None), .20, -.2, 12, .5, .35); s.put(b, 0, glass(c[0] + 36, s.B * 3.8), .025, .4); s.put(b, 2, glass(c[0] + 36 + c[1][1], s.B * 2), .02, -.4)
    M = mel('B5:.5 A#5:.5 B5:1 G5:1 E5:1 E5:.5 G5:.5 A#5:1 C#6:2 C6:.5 B5:.5 C6:1 G5:1 E5:1 D#5:2 -:2 B5:.5 A#5:.5 B5:1 E6:1 B5:1 A#5:1 G5:1 E5:2 F#5:1 A5:1 C6:2 B5:2 -:2 A5:1 C6:1 E6:1 C6:1 B5:1 G5:1 E5:2 C6:1 G5:1 E5:1 C5:1 D#5:1 F#5:1 B5:2 E6:1 C6:1 A5:2 G5:1 A#5:1 C#6:1 E6:1 D#6:1 B5:1 A5:1 F#5:1 E5:3 -:1'); s.play(0, M, box, .10, .25); s.play(8, cut(M, 8 * s.n), clar, .05, -.3, -12); s.drums(range(16), [(tick, .4, [(1, .05), (3, .05)]), (shak, -.4, [(q + .5, .025) for q in range(4)])]); s.out('m_qriddle', .4, 2.6)
def qfight2():   # бой в темноте: 6/8, флейта и бочки
    s = Song(264, 32, 6); P = chords('Em Em C D Em Em Am B Em G C D Am C B B') * 2
    for b, c in enumerate(P): [s.put(b, i, stac(voice(c, 0, k), .13), .26 + .12 * (i in (0, 3)), -.2) for i, k in enumerate((0, 2, 3, 2, 3, 2))]; low_(s, b, c, ((0, 0), (3, 0)), .26, 2.4, .8); strum(s, b, c, lute, (0, 2, 3, 5), .05, .4, 24, 1.8)
    M = mel('B5:2 A5:1 G5:2 F#5:1 E5:3 B4:3 C5:2 E5:1 G5:2 E5:1 F#5:2 A5:1 D5:3 G5:2 F#5:1 G5:2 A5:1 B5:6 C6:2 B5:1 A5:2 E5:1 D#5:3 F#5:3 E6:2 D6:1 B5:2 G5:1 D6:2 B5:1 G5:3 E5:2 G5:1 C6:2 B5:1 A5:2 F#5:1 D5:3 C6:3 A5:3 G5:2 E5:1 C5:3 B4:3 D#5:3 F#5:6')
    s.play(0, M, calli, .09, .2); s.play(16, M, bow, .08, .2); s.play(16, M, brass, .08, -.2, -12); s.drums(range(32), [(taiko, 0, [(0, .75), (3, .55)]), (frame, .3, [(q, .13) for q in range(6)]), (lambda: taiko(96, .5), -.3, [(4, .25), (5, .32)])]); [s.put(b, 0, cym(), .10, .3, True) for b in (0, 8, 16, 24)]; s.out('m_qfight2', .2, 1.4)
def qfight3():   # бой в подземелье: тяжёлый шаг, низкая медь
    s = Song(104, 16); P = chords('Dm Dm Eb Dm Dm Gm Eb A Dm Bb Gm A Dm Eb C#o A')
    for b, c in enumerate(P): [s.put(b, i / 2, stac(c[0] + (0, 0, 12, 0, 1, 0, 12, 7)[i] - (0 if c[0] < 44 else 12), .2), .36 + .1 * (i % 4 == 0), -.15) for i in range(8)]; [s.put(b, q, brass(c[0] + 12 + n, s.B * .8), .10, p) for q in (0, 1.5) for n, p in zip(c[1], (-.4, .1, .4))]; pads(s, b, c, .030, choir, 24)
    M = mel('D5:1.5 A4:.5 D5:1 F5:1 E5:.5 F5:.5 D5:3 G5:1.5 F5:.5 Eb5:1 Bb4:1 A4:4 F5:1.5 E5:.5 D5:1 A5:1 Bb5:2 G5:2 G5:1 F5:1 Eb5:1 G5:1 E5:2 C#5:2 A5:1.5 F5:.5 D5:1 A5:1 D6:2 Bb5:2 Bb5:1 A5:1 G5:1 D5:1 C#5:2 E5:2 F5:1 A5:1 D6:2 Eb6:1 Bb5:1 G5:2 G5:1 E5:1 Bb5:1 G5:1 A5:4'); s.play(0, M, brass, .12, .1, -12); s.play(8, cut(M, 8 * s.n), bow, .06, .3); s.drums(range(16), [(taiko, 0, [(0, .95), (2, .7), (2.75, .4)]), (lambda: tom(80), .3, [(1, .4), (3, .5), (3.5, .3)]), (lambda: pot(300), -.4, [(1, .10), (3, .10)])]); fills(s, (7, 15), 90); s.out('m_qfight3', .3, 2.2)
def qqueen():   # Королева Моль: вихрь-вальс
    s = Song(192, 48, 3); P = chords('Bm Bm F#7 F#7 G Em F#7 F#7 Bm Bm A A G F#7 Bm F#7') * 3
    for b, c in enumerate(P): low_(s, b, c, ((0, 0),), .34, 1.2, .7); strum(s, b, c, stac, (1, 2), .11, .3, 12, .5); arp(s, b, c, harp, (3, 4, 5, 6, 5, 4), .05, -.4, 24, .5, .5, 6); b >= 16 and pads(s, b, c, .022, choir, 24)
    M = mel('F#5:2 G5:1 F#5:1 D5:1 B4:1 A#4:2 C#5:1 F#5:3 B5:2 A5:1 G5:1 E5:1 B4:1 C#5:3 A#4:3 D5:2 F#5:1 B5:1 C#6:1 D6:1 C#6:2 A5:1 E5:3 D6:1 B5:1 G5:1 A#5:1 F#5:1 E5:1 D5:3 C#5:3'); s.play(0, M, bow, .10, .1); s.play(16, M, bow, .09, .1, 12); s.play(16, M, brass, .08, -.2, -12); s.play(32, M, brass, .12, .1, -12); s.play(32, M, bow, .08, .3); s.play(32, M, box, .06, -.4, 12)
    s.drums(range(48), [(taiko, 0, [(0, .7)]), (snare, .1, [(1, .07), (2, .10)]), (shak, .4, [(q / 2, .05) for q in range(6)])]); [s.put(b, 0, cym(), .11, .3, True) for b in range(0, 48, 8)]; s.out('m_qqueen', .28, 2.)
def qtailor():   # Закройщик: танго с ножницами
    s = Song(124, 24); P = chords('Am Am Dm Am E E Am E Dm Am Bb E Dm Am E Am') + chords('Am Dm E Am F Dm E E')
    for b, c in enumerate(P): low_(s, b, c, ((0, 0), (1.5, 7), (2, 0), (3, 7)), .36, .7, .7); strum(s, b, c, accord, (0, 1.5, 2, 3), .055, -.3, 24, .35); strum(s, b, c, stac, (0, 1.5, 2, 3), .07, .3, 12, .4)
    M = mel('E5:.75 F5:.25 E5:.5 D#5:.5 E5:1 A5:1 C6:1.5 B5:.5 A5:2 A5:.75 Bb5:.25 A5:.5 G5:.5 F5:1 D5:1 E5:3 -:1 G#5:.75 A5:.25 G#5:.5 F5:.5 E5:1 B4:1 D5:1.5 C5:.5 B4:2 C5:1 E5:1 A5:1 E5:1 G#5:2 B5:2 D6:1.5 A5:.5 F5:1 D5:1 C6:1.5 A5:.5 E5:2 Bb5:1 F5:1 D5:1 Bb4:1 G#5:4 F5:.5 A5:.5 D6:1 C6:.5 B5:.5 A5:1 E5:1 C6:2 A5:1 B5:.5 A5:.5 G#5:1 D5:1 E5:1 A5:3 -:1'); s.play(0, M, bow, .12, .1); s.play(16, cut(M, 0, 16) + mel('F5:1 A5:1 C6:2 D6:1 A5:1 F5:1 D5:1 E5:2 G#5:2 B5:2 E6:2'), bow, .11, .1, 0); s.play(16, cut(M, 0, 16), accord, .06, -.3, 12)
    s.drums(range(24), [(snip, .4, [(.5, .16), (2.5, .16), (3.5, .10)]), (taiko, 0, [(0, .55), (2, .4)]), (snare, -.1, [(3, .12), (3.5, .06), (3.75, .08)])]); [s.put(b, 0, cym(), .08, .3, True) for b in (0, 8, 16)]; s.out('m_qtailor', .22, 1.6)
def qclown():   # сам ведущий против вас: галоп, который злится
    s = Song(188, 32); P = chords('Cm Cm G7 G7 Fm Cm G7 Cm Cm Cm Db Db Fm G7 Cm G7') * 2
    for b, c in enumerate(P): [s.put(b, q, tuba(c[0] + k, s.B * .7), .30) for q, k in ((0, 0), (2, 7 if c[0] < 40 else -5))]; strum(s, b, c, organ, (1, 3), .06, .3, 24, .35); [s.put(b, i / 2, stac(c[0] + 12 * (i % 2), .12), .16, -.3) for i in range(8)]; b >= 16 and pads(s, b, c, .03, choir)
    M = mel('G5:.5 F#5:.5 G5:.5 G#5:.5 G5:1 Eb5:1 C5:.5 D5:.5 Eb5:.5 F5:.5 G5:2 F5:.5 E5:.5 F5:.5 F#5:.5 F5:1 D5:1 B4:.5 C5:.5 D5:.5 F5:.5 G4:2 Ab5:.5 G5:.5 Ab5:.5 C6:.5 Ab5:1 F5:1 G5:.5 F#5:.5 G5:.5 C6:.5 Eb5:2 D5:.5 G5:.5 B5:.5 D6:.5 F6:1 D6:1 C6:1 G5:1 C5:1 -:1 Eb6:.5 D6:.5 C6:.5 B5:.5 C6:1 G5:1 Eb5:.5 F5:.5 F#5:.5 G5:.5 C6:2 Db6:.5 C6:.5 Bb5:.5 Ab5:.5 F5:1 Db5:1 Ab5:1 F5:1 Db6:2 C6:.5 Ab5:.5 F5:.5 C5:.5 F5:1 Ab5:1 B5:.5 G5:.5 F5:.5 D5:.5 B4:1 G5:1 C6:1 Eb5:1 C5:2 G5:.5 A5:.5 B5:.5 C6:.5 D6:1 -:1')
    s.play(0, M, calli, .12, .1); s.play(16, M, brass, .13, .1, -12); s.play(16, M, calli, .10, .3); s.drums(range(32), [(kik, 0, [(0, .6), (2, .6)]), (snare, .1, [(1, .22), (3, .22), (3.5, .1)]), (taiko, -.2, [(0, .3)])]); [s.put(b, 0, crash(), .10, .3, True) for b in range(0, 32, 4)]; s.out('m_qclown', .2, 1.3)
def qgood():   # добрая концовка
    s = Song(112, 16); P = chords('D G D A Bm G Em A D G F#m Bm G A D D')
    for b, c in enumerate(P): strum(s, b, c, lute, (0, .5, 1.5, 2, 3, 3.5), .06, -.35, 24, .9); low_(s, b, c, ((0, 0), (2, 7)), .24, 1.7, .2); pads(s, b, c, .03); b >= 8 and strum(s, b, c, brass, (0,), .05, .3, 24, 1.6)
    M = mel('A5:1 F#5:.5 A5:.5 D6:2 B5:1 G5:.5 B5:.5 D6:2 A5:1 F#5:1 D5:1 F#5:1 E5:3 -:1 D6:1.5 C#6:.5 B5:1 F#5:1 G5:1 B5:1 D6:1 B5:1 G5:1 F#5:1 E5:1 B4:1 C#5:1 E5:1 A5:2 A5:1 F#5:.5 A5:.5 D6:1 F#6:1 G6:1.5 F#6:.5 D6:1 B5:1 C#6:1 A5:1 F#5:2 D6:1 B5:1 F#5:2 G5:1 B5:1 E6:2 C#6:1 B5:.5 A5:.5 E5:1 C#6:1 D6:4 -:4'); s.play(0, M, calli, .10, .2); s.play(0, M, bow, .05, -.3, -12); s.play(8, cut(M, 8 * s.n), brass, .06, .1, -12); s.drums(range(16), [(frame, .3, [(0, .22), (1.5, .08), (2, .16), (3, .1), (3.5, .08)]), (jing, -.3, [(1, .05), (3, .05)])]); s.drums(range(8, 16), [(taiko, 0, [(0, .3)])]); s.out('m_qgood', .28, 2.)
def qbad():   # печальная концовка: шкатулка заводится всё медленнее
    s = Song(60, 12); P = chords('Dm Gm A Dm Bb F Gm A Dm Bb A Dm')
    for b, c in enumerate(P): arp(s, b, c, felt, (0, 2, 3, 4, 3, 2, 1, 2), .09, -.2, 12, .5, 1.8); s.put(b, 0, low(c[0], s.B * 4.4), .10); pads(s, b, c, .012, choir)
    M = mel('A5:1 F5:1 D5:2 Bb5:1 G5:1 D5:2 E5:1 G5:1 C#5:2 D5:4 D6:1 Bb5:1 F5:2 C6:1 A5:1 F5:2 Bb5:1 A5:1 G5:1 D5:1 C#5:2 E5:2 A5:1 F5:1 D5:2 F5:1 D5:1 Bb4:2 A4:1 C#5:1 E5:2 D5:4'); s.play(0, M, box, .12, .2); s.play(4, M[12:], bow, .055, -.2, -12); s.out('m_qbad', .5, 3.6)
# ================= ПОДМЕНА =================
def stage():   # перед спектаклем: оркестр настраивается, кабаре
    s = Song(112, 16); P = chords('Dm Dm A7 A7 Gm Dm E7 A7 Dm D7 Gm Bb Dm A7 Dm A7')
    for b, c in enumerate(P): [s.put(b, q, tuba(c[0] + k, s.B * .8), .26) for q, k in ((0, 0), (2, 7 if c[0] < 41 else -5))]; strum(s, b, c, felt, (1, 3), .07, .3, 24, .8); strum(s, b, c, accord, (1, 3), .025, -.3, 24, .35)
    M = mel('A5:.66 G#5:.34 A5:1 F5:1 D5:1 F5:.66 E5:.34 D5:1 A4:2 G5:.66 F#5:.34 G5:1 E5:1 C#5:1 A4:3 -:1 Bb5:.66 A5:.34 G5:1 D5:1 G5:1 F5:1 A5:1 D5:2 G#5:.66 F#5:.34 E5:1 D5:1 B4:1 C#5:2 E5:2 A5:.66 G#5:.34 A5:1 D6:1 A5:1 C6:.66 Bb5:.34 A5:1 F#5:2 G5:1 Bb5:1 D6:1 Bb5:1 F5:1 D5:1 Bb4:2 A4:1 D5:1 F5:1 A5:1 G5:1 E5:1 C#5:1 E5:1 D5:3 -:1 A5:1 -:1 A4:1 -:1'); s.play(0, M, mute, .13, .15); s.play(8, cut(M, 8 * s.n), clar, .08, -.3, -12); s.drums(range(16), [(brush, .2, [(1, .16), (3, .16), (3.66, .06)]), (kik, 0, [(0, .35), (2, .3)]), (hat, .3, [(q + .66, .04) for q in range(4)])]); s.out('m_stage', .26, 1.8)
def crew():   # труппа за работой: нуар на цыпочках
    s = Song(92, 24); P = chords('Cm7 Cm7 Fm7 Cm7 Ab7 G7 Cm7 G7') * 3
    for b, c in enumerate(P):
        w = (0, c[1][1], 7, 10); [s.put(b, q, bass(c[0] - (12 if c[0] > 42 else 0) + k, s.B * .85, .3), .30) for q, k in enumerate(w)]; strum(s, b, c, rhod, (.66, 2.66) if b % 2 else (1.66,), .055, -.3, 24, 1.1)
    A = mel('G5:1.66 F#5:.34 G5:1 C5:1 Eb5:.66 D5:.34 C5:3 Ab5:1.66 G5:.34 F5:1 C5:1 Eb5:4 Eb5:.66 F5:.34 F#5:1 Eb5:1 C5:1 B4:1 D5:1 F5:1 G#5:1 G5:3 Eb5:1 D5:2 -:2'); B_ = mel('-:1 C6:.66 Bb5:.34 G5:1 Eb5:1 -:1 G5:.66 F#5:.34 G5:2 -:1 C6:.66 Ab5:.34 F5:1 Ab5:1 G5:3 -:1 F#5:.66 G5:.34 Ab5:1 C6:1 Eb6:1 D6:1 B5:1 Ab5:1 F5:1 Eb5:1.66 D5:.34 C5:2 -:4')
    s.play(0, A, mute, .11, .2); s.play(8, B_, rhod, .13, .2); s.play(16, A, clar, .09, .1, -12); s.play(16, B_, mute, .05, -.4); s.drums(range(24), [(brush, .2, [(1, .13), (3, .13)]), (hat, .35, [(0, .05), (1, .05), (1.66, .03), (2, .05), (3, .05), (3.66, .03)]), (tick, -.4, [(3.33, .03)])]); s.out('m_crew', .3, 2.2)
def crew2():   # спектакль почти готов, а доверия всё меньше
    s = Song(100, 16, 5); P = chords('Fm Fm Db C Fm Bbm Gb C Fm Db Bbm C Fm Gb C Fm')
    for b, c in enumerate(P): low_(s, b, c, ((0, 0), (1.5, 0), (3, 7), (4, 0)), .32, .7, .5, -12 if c[0] > 44 else 0); arp(s, b, c, pizz, (3, None, 2, 4, None, 3, 2, None, 4, 2), .12, .3, 24, .5, .3, 6); b % 2 or s.put(b, 0, choir(c[0] + 24, s.B * 9), .022, -.4)
    M = mel('C5:1.5 Db5:.5 C5:1 Ab5:2 G5:1 F5:1 C5:3 F5:1.5 Gb5:.5 F5:1 Db5:2 E5:5 Ab5:1.5 G5:.5 F5:1 C6:2 Bb5:1 F5:1 Db5:3 Bb5:1 Gb5:1 Db5:1 Bb4:2 C5:2 E5:3 C6:1.5 B5:.5 C6:1 Ab5:2 F5:1 Ab5:1 Db6:3 Db6:1 Bb5:1 F5:1 Db5:2 E5:1 G5:1 Bb5:1 G5:2 Ab5:1.5 G5:.5 F5:1 C5:2 Gb5:2 Bb5:3 G5:2 E5:3 F5:5'); s.play(0, M, bow, .075, .1, -12); s.play(8, cut(M, 8 * s.n), mute, .08, .25); s.drums(range(16), [(kik, 0, [(0, .4), (3, .3)]), (tick, .4, [(q, .045) for q in range(5)]), (brush, -.2, [(1.5, .10), (4, .14)])]); s.out('m_crew2', .32, 2.4)
def sabot():   # саботаж: тревога, шестерёнки
    s = Song(148, 16); P = chords('Em F Em F Em Bb A B Em F Em F Am Bb B B')
    for b, c in enumerate(P): [s.put(b, i / 2, stac(c[0] + (0, 0, 12, 0, 6, 0, 12, 11)[i], .15), .34 + .1 * (i % 4 == 0), -.2) for i in range(8)]; [s.put(b, q, mute(88 + (q % 2) * -1, s.B * .45), .055, .4) for q in range(4)]; low_(s, b, c, ((0, 0),), .30, 3.4, .9)
    M = mel('E5:2 F5:1 E5:1 A5:2 F5:2 B5:2 Bb5:1 G5:1 F5:4 E5:1 G5:1 B5:1 E6:1 D6:2 Bb5:2 C#6:1 A5:1 E5:2 D#5:4'); s.play(0, M, brass, .12, .1, -12); s.play(8, M, brass, .12, .1, -12); s.play(8, M, bow, .07, .3); s.drums(range(16), [(kik, 0, [(q, .6) for q in range(4)]), (snare, .1, [(1, .2), (3, .2), (3.5, .12)]), (lambda: pot(500), .4, [(q + .5, .08) for q in range(4)])]); fills(s, (7, 15)); s.out('m_sabot', .16, 1.1)
def meet():   # собрание: часы, косые взгляды
    s = Song(76, 16); P = chords('Am Am F E Am Dm Bo E Am C F E Dm Bo E E')
    for b, c in enumerate(P): s.put(b, 0, low(c[0] - (12 if c[0] > 44 else 0), s.B * 4.3), .14); arp(s, b, c, pizz, (0, None, None, 2, None, None, 1, None), .20, -.2, 12, .5, .35); b % 2 and pads(s, b, c, .016, bow, 24)
    M = mel('-:1 E5:.5 D#5:.5 E5:1 C5:1 -:1 B4:.5 C5:.5 A4:2 -:1 A5:.5 G#5:.5 A5:1 F5:1 E5:3 -:1 -:1 C6:.5 B5:.5 C6:1 A5:1 -:1 A5:.5 G#5:.5 F5:2 D5:1 F5:1 B5:1 A5:1 G#5:3 -:1'); s.play(0, M, clar, .10, .15, -12); s.play(8, M, felt, .14, .2); s.drums(range(16), [(tick, .4, [(q, .09 if q % 2 == 0 else .06) for q in range(4)]), (taiko, 0, [(0, .16)])]); s.out('m_meet', .34, 2.4)
def fall():   # подменыш победил: занавес
    s = Song(84, 12); P = chords('Cm Ab Fm G Cm Db Fm G Ab Fm G Cm')
    for b, c in enumerate(P): pads(s, b, c, .045, organ, 12); low_(s, b, c, ((0, 0), (2, 0)), .26, 1.8, .7); strum(s, b, c, accord, (1, 3), .04, .3, 24, .4)
    M = mel('G5:1 Ab5:.5 G5:.5 Eb5:1 C5:1 C6:1 Ab5:1 Eb5:2 F5:1 G5:.5 F5:.5 C5:1 Ab4:1 B4:2 D5:2 G5:1 Ab5:.5 G5:.5 C6:2 Db6:1 Ab5:1 F5:2 C6:1 Ab5:1 F5:1 C5:1 D5:4 Eb6:1 C6:1 Ab5:2 F5:1 Ab5:1 C6:2 B5:1 G5:1 D5:1 F5:1 C5:4'); s.play(0, M, there, .10, .1); s.play(0, M, box, .08, -.3, 12); s.drums(range(12), [(kik, 0, [(0, .4), (2, .3)]), (cym, .3, [(0, .03)])]); s.out('m_fall', .4, 3.)
# ================= ДУЭЛЬ, МАНЬЯК, ПОМЕСТЬЕ, ХОЛЛ =================
def duel2():   # второй раунд: восточный песок, 7/8
    s = Song(276, 32, 7); P = chords('D D Eb D Gm Cm Eb D D Cm Eb D Gm Eb Cm D') * 2; O = (0, 0, 7, 0, 12, 0, 13)
    for b, c in enumerate(P): [s.put(b, i, stac(c[0] + O[i] - (0 if c[0] < 43 else 12), .13), .32 + .12 * (i in (0, 3, 5)), -.2) for i in range(7)]; strum(s, b, c, lute, (0, 3, 5), .06, .4, 24, 1.4); low_(s, b, c, ((0, 0), (3, 0)), .28, 2.4, .9)
    M = mel('D5:2 Eb5:1 F#5:2 G5:2 A5:3 G5:2 F#5:2 G5:2 F#5:1 Eb5:2 F#5:2 D5:7 Bb5:2 A5:1 G5:2 D5:2 Eb5:3 G5:2 C6:2 Bb5:2 A5:1 G5:2 Eb5:2 F#5:4 A5:3 D6:3 C6:2 Bb5:2 C6:3 Bb5:2 G5:2 Bb5:2 A5:1 G5:2 Bb5:2 A5:4 F#5:3 G5:3 Bb5:2 D6:2 Eb6:3 D6:2 Bb5:2 C6:2 Bb5:1 G5:2 Eb5:2 D5:7'); s.play(0, M, clar, .12, .1); s.play(16, M, brass, .13, .1, -12); s.play(16, M, clar, .07, .3); s.drums(range(32), [(taiko, 0, [(0, .9), (3, .55), (5, .55)]), (frame, .3, [(q, .15) for q in range(7)]), (lambda: taiko(100, .5), -.3, [(1.5, .22), (6, .35), (6.5, .25)])]); [s.put(b, 0, cym(), .12, .3, True) for b in range(0, 32, 8)]; s.out('m_duel2', .2, 1.4)
def duel3():   # третий: марш гладиаторов, хор во весь голос
    s = Song(116, 24); P = chords('Am Am G Am F G E E Am C G Dm F G Am Am') + chords('F G Am C F Dm E E')
    for b, c in enumerate(P): [s.put(b, i / 2, stac(c[0] - (12 if c[0] > 44 else 0) + (0, 0, 7, 0, 12, 0, 7, 5)[i], .18), .36 + .1 * (i in (0, 3, 4)), -.2) for i in range(8)]; [s.put(b, q, brass(c[0] + 12 + n, s.B * d), .085, p) for q, d in ((0, .9), (1.5, .4), (2, 1.6)) for n, p in zip(c[1], (-.4, .1, .4))]; b >= 8 and pads(s, b, c, .040, choir)
    M = mel('A4:1.5 B4:.5 C5:1 E5:1 D5:.5 C5:.5 A4:3 B4:1.5 C5:.5 D5:1 G5:1 E5:4 F5:1.5 E5:.5 C5:1 F5:1 G5:1 F5:.5 E5:.5 D5:1 B4:1 E5:2 G#5:2 B5:4'); N = mel('C6:2 A5:1 E5:1 G5:2 E5:1 C5:1 D5:1 G5:1 B5:2 A5:3 F5:1 C6:1.5 B5:.5 A5:1 F5:1 B5:1 D6:1 B5:1 G5:1 A5:4 -:4'); s.play(0, M, brass, .14, .1, -12); s.play(8, N, brass, .14, .1, -12); s.play(8, N, bow, .06, .35); s.play(16, mel('A5:2 C6:2 B5:2 D6:2 C6:1.5 B5:.5 A5:2 G5:2 E5:2 F5:1 A5:1 C6:2 D6:1 A5:1 F5:2 E5:4 G#5:4'), brass, .14, .1, -12)
    s.drums(range(24), [(taiko, 0, [(0, .95), (1, .4), (2, .8), (3, .45), (3.5, .35)]), (snare, .1, [(q / 2, .07 + .07 * (q % 4 == 2)) for q in range(8)])]); fills(s, (7, 15, 23), 100); [s.put(b, 0, cym(), .13, .3, True) for b in (0, 8, 16)]; s.out('m_duel3', .26, 1.8)
def fire():   # костёр до начала: гитара и губная гармошка
    s = Song(96, 16); P = chords('G Em C D G Em Am D C G Am Em C D G G')
    for b, c in enumerate(P): arp(s, b, c, lute, (0, 2, 3, 4, 2, 3, 4, 3), .13, -.25, 12, .5, .9); low_(s, b, c, ((0, 0), (2, 7)), .12, 1.6, .1)
    M = mel('B5:1.5 A5:.5 G5:1 D5:1 E5:3 -:1 G5:1 E5:1 C5:1 E5:1 D5:4 B5:1.5 A5:.5 G5:1 B5:1 D6:2 B5:2 C6:1 A5:1 E5:1 A5:1 F#5:4 E5:1 G5:1 C6:1 G5:1 B5:2 D5:2 C5:1 E5:1 A5:1 C6:1 B5:3 -:1 C6:1 B5:1 A5:1 G5:1 F#5:1 A5:1 D5:2 G5:4 -:4'); s.play(0, M, accord, .055, .25); s.play(8, cut(M, 8 * s.n), whist, .04, -.3); s.out('m_fire', .26, 1.8)
def camp2():   # вторая половина ночи: детали найдены, сердце стучит
    s = Song(84, 16); P = chords('Am Am Dm Am F F E E Am Am Dm F Dm F E E')
    for b, c in enumerate(P): s.put(b, 0, low(c[0] - (12 if c[0] > 44 else 0), s.B * 4.4), .18); [s.put(b, i / 2, stac(voice(c, 0, (0, 2, 0, 1, 0, 2, 0, 3)[i]), .13), .10 + .05 * (i % 4 == 0), -.3) for i in range(8)]; [s.put(b, q, np.sin(T * 44 * tt(.6)) * np.exp(-tt(.6) * 7) * np.minimum(1, tt(.6) / .01), .6) for q in (0, .4)]
    M = mel('E5:2 F5:1 E5:1 -:4 A5:1.5 G#5:.5 F5:1 D5:1 C5:4 C6:2 A5:1 F5:1 -:4 B5:1 G#5:1 E5:1 D5:1 E5:4'); s.play(0, M, box, .12, .3); s.play(8, M, bow, .05, -.3); s.out('m_camp2', .42, 3.)
def hunter():   # тема самого Мясника: хромой шаг, цепь
    s = Song(76, 16); P = chords('Em Em F Em Em Bb F Em') * 2
    for b, c in enumerate(P): [s.put(b, q, tuba(c[0] - (12 if c[0] > 44 else 0), s.B * d), .34) for q, d in ((0, 1.2), (1.66, .3), (2, 1.2))]; s.put(b, 0, low(c[0], s.B * 4.4), .12); b % 2 and s.put(b, 0, choir(c[0] + 25, s.B * 4), .025, .4)
    M = mel('E5:1.5 F5:.5 E5:1 B4:1 Bb4:3 -:1 A4:1 C5:1 F5:1 E5:1 D#5:3 -:1 E5:1.5 F5:.5 G5:1 E5:1 F5:1 D5:1 Bb4:2 C5:1 A4:1 F4:2 E4:4'); s.play(0, M, bow, .10, .1, -12); s.play(8, M, there, .06, .2); s.play(8, M, box, .08, -.4, 12); s.drums(range(16), [(taiko, 0, [(0, .6), (2, .5)]), (jing, .4, [(1.66, .10), (3.66, .08)]), (lambda: pot(240), -.3, [(1, .12), (3, .12)])]); s.out('m_hunter', .36, 2.6)
def escape():   # ворота открыты: бегом!
    s = Song(172, 16); P = chords('Am G F E Am G F E Dm Am E Am Dm F E E')
    for b, c in enumerate(P): [s.put(b, i / 2, stac(c[0] - (12 if c[0] > 44 else 0) + (0, 12)[i % 2], .12), .34, -.2) for i in range(8)]; strum(s, b, c, twang, (0, 1.5, 3), .05, .35, 24, .8); low_(s, b, c, ((0, 0), (2, 0)), .30, 1.7, .8)
    M = mel('E5:1 A5:1 C6:1.5 B5:.5 B5:1 G5:1 D5:2 C5:1 F5:1 A5:1.5 G5:.5 G#5:2 E5:2 E5:1 A5:1 C6:1.5 E6:.5 D6:1 B5:1 G5:2 A5:1 C6:1 F6:1.5 E6:.5 E6:4 F5:1 A5:1 D6:2 C6:1 A5:1 E5:2 B5:1 G#5:1 D6:1 B5:1 C6:3 A5:1 D6:1 A5:1 F5:2 C6:1 A5:1 F5:2 E5:1 G#5:1 B5:1 D6:1 E6:4'); s.play(0, M, bow, .10, .1); s.play(0, M, brass, .08, -.2, -12); s.drums(range(16), [(kik, 0, [(0, .7), (1.5, .35), (2, .7)]), (snare, .1, [(1, .26), (3, .26)]), (hat, .3, [(q / 2, .08) for q in range(8)])]); fills(s, (7, 15)); s.out('m_escape', .16, 1.1)
def manor2():   # поместье, вторая часть: вальс тех, кто не дошёл до спальни
    s = Song(88, 32, 3); P = chords('Fm Fm C C Fm Bbm C C Db Ab Bbm Fm Gb Gb C C') * 2
    for b, c in enumerate(P): s.put(b, 0, felt(c[0], 2.6), .20, -.2); strum(s, b, c, felt, (1, 2), .055, -.1, 24, 1.6); b % 2 or s.put(b, 0, low(c[0] - (12 if c[0] > 44 else 0), s.B * 6.4), .12); b % 4 == 2 and pads(s, b, c, .014, choir, 24, 2)
    M = mel('C6:2 Ab5:1 F5:2 G5:1 E5:2 G5:1 C5:3 Ab5:2 F5:1 Db5:1 F5:1 Bb5:1 G5:3 -:3 F5:1 Ab5:1 Db6:1 C6:2 Ab5:1 Bb5:1 F5:1 Db5:1 C5:3 Bb5:2 Gb5:1 Db5:2 Bb4:1 E5:3 -:3'); s.play(0, M, box, .11, .3); s.play(16, M, bow, .05, .2); s.play(16, M, box, .06, -.4, 12); s.out('m_manor2', .5, 3.8)
def dawn():   # рассвет: дом отпустил
    s = Song(76, 16); P = chords('F C Dm Bb F Am Bb C F C Dm Am Bb C F F')
    for b, c in enumerate(P): arp(s, b, c, harp, (0, 2, 3, 4, 5, 4, 3, 2), .10, -.3, 12, .5, 1.4); pads(s, b, c, .035); s.put(b, 0, low(c[0], s.B * 4.4), .08); b >= 8 and pads(s, b, c, .012, choir, 36)
    M = mel('A5:1.5 G5:.5 F5:1 C5:1 E5:1 G5:1 C5:2 D5:1 F5:1 A5:1.5 G5:.5 F5:4 A5:1.5 Bb5:.5 C6:1 A5:1 G5:1 E5:1 C6:2 D6:1 Bb5:1 F5:1 D5:1 G5:4 C6:1.5 Bb5:.5 A5:1 F5:1 G5:1 C6:1 E6:2 D6:1 A5:1 F5:2 E5:1 A5:1 C6:2 D6:1 C6:1 Bb5:1 F5:1 G5:1 Bb5:1 E5:2 F5:4 -:4'); s.play(0, M, felt, .20, 0); s.play(8, cut(M, 8 * s.n), bow, .06, .25); s.out('m_dawn', .4, 3.)
def hall2():   # холл, другой вечер: ленивый регтайм на расстроенном пианино
    s = Song(100, 24); P = chords('Am Am E7 E7 Dm Am B7 E7') + chords('Am Am E7 E7 Dm Am E7 Am') + chords('F C Dm Am F C E7 E7')
    for b, c in enumerate(P): [s.put(b, q, felt(c[0] + k, .9), .24, -.3) for q, k in ((0, 0), (2, 7 if c[0] < 42 else -5))]; strum(s, b, c, felt, (1, 3), .065, -.1, 24, .7)
    M = mel('-:.5 E5:.5 A5:.5 C6:1 A5:.5 E5:1 C5:.5 E5:1 D#5:.5 E5:2 -:.5 E5:.5 G#5:.5 B5:1 G#5:.5 E5:1 D5:.5 F5:1 E5:.5 B4:2 -:.5 F5:.5 A5:.5 D6:1 A5:.5 F5:1 E5:.5 A5:1 C6:.5 E5:2 D#5:.5 F#5:1 A5:.5 B5:1 A5:1 G#5:1 B5:1 E5:2'); N = mel('A5:1 C6:.5 A5:1 F5:.5 C5:1 G5:1 E5:.5 C5:1 E5:.5 G5:1 F5:1 A5:.5 D6:1 C6:.5 A5:1 E5:3 -:1 A5:1 C6:.5 F6:1 E6:.5 C6:1 G5:1 E6:.5 D6:1 C6:.5 G5:1 G#5:1 B5:.5 D6:1 C6:.5 B5:1 E5:2 -:2')
    s.play(0, M, felt, .22, .25); s.play(8, M, felt, .20, .25); s.play(8, M, box, .06, -.3, 12); s.play(16, N, felt, .22, .25); s.play(16, N, organ, .018, -.4); s.drums(range(24), [(brush, .2, [(1, .05), (3, .05)])]); s.out('m_hall2', .3, 2.2)
# ================= ЗВУКИ МЕСТ НА ТРАССАХ =================
def beds():
    r = np.random.default_rng(21); d = 12.
    def loop(n, b, v=.6, w=.25): save(n, rev(b, w, 1.6, True).mean(1), v, False, True)
    new = lambda: np.zeros((int(d * SR), 2)); t = tt(d); slow = lambda k, p=0: .6 + .4 * np.sin(T * k * t / d + p); air = lambda lo, hi: fil(nz(d), lo, hi)[:, None]
    b = new() + air(120, 600) * slow(2)[:, None] * .5                                    # кладбище: ветер, вороны, колокол, цепь
    for u in (1.2, 1.7, 7.1, 7.5, 8.): q = tt(.32); f = 620 * (1 - .25 * q / .32); add(b, u, fil(saw(1., np.cumsum(f + 60 * np.sin(T * 45 * q)) / SR), 700, 2600) * np.sin(np.pi * q / .32) ** .6, .5, r.uniform(-.8, .8), True)
    add(b, 4.4, bell(53, 5.), .5, .3, True); [add(b, 9.8 + i * .13, np.sin(T * r.uniform(1800, 3200) * tt(.08)) * np.exp(-tt(.08) * 50), .15, -.5, True) for i in range(6)]; loop('b_grave', b)
    b = new() + air(80, 380) * .3                                                        # болото: лягушки, сверчки, пузыри
    for i in range(26): f = r.uniform(170, 420); q = tt(.2); u = r.uniform(0, d); [add(b, u + j * .24, fil(saw(1., np.cumsum(f + 120 * q) / SR), 250, 1600) * (np.sin(T * 34 * q) > 0) * np.sin(np.pi * q / .2), .34, r.uniform(-.9, .9), True) for j in range(r.integers(1, 4))]
    [add(b, r.uniform(0, d), gloop(r.uniform(110, 330)), .7, r.uniform(-.7, .7), True) for _ in range(20)]; b += (np.sin(T * 4300 * t) * (np.sin(T * 27 * t) > .3) * (np.sin(T * 5 * t / d) > 0) * .06)[:, None]; loop('b_swamp', b)
    b = new() + air(2500, 9000) * (.35 * (1 + fil(nz(d), 0, 12) / .02).clip(.2, 1.8))[:, None] * .5   # кухня: шкворчит, кипит, звенит посуда
    [add(b, r.uniform(0, d), gloop(r.uniform(180, 520)), .4, r.uniform(-.5, .5), True) for _ in range(60)]; [add(b, r.uniform(0, d), pot(r.uniform(700, 2400)), .35, r.uniform(-.9, .9), True) for _ in range(16)]; [add(b, 5. + i * .11, wood(1500), .5, .4, True) for i in range(14)]; loop('b_kitchen', b, .55, .15)
    b = new(); m = air(300, 1500) * slow(3)[:, None] * .5; b += m                        # карнавал: толпа, зазывалы, хлопушки, далёкая карусель
    for i in range(30): q = tt(.5); f = r.uniform(300, 900); add(b, r.uniform(0, d), fil(saw(1., np.cumsum(f * (1 + .35 * np.sin(np.pi * q / .5))) / SR), 600, 2300) * np.sin(np.pi * q / .5) ** 2, .20, r.uniform(-.9, .9), True)
    [add(b, u, fil(nz(.25), 400, 7000) * np.exp(-tt(.25) * 26), .6, p, True) for u, p in ((2.2, -.6), (6.7, .7), (6.95, .5), (10.4, -.3))]; [add(b, 8 + i * .25, calli(n, .22), .12, -.6, True) for i, n in enumerate((79, 76, 72, 76, 79, 84, 79, 76))]; loop('b_carnival', b)
    b = new() + (sum(np.sin(T * round(f * d) / d * t + 2 * np.sin(T * k * t / d)) for f, k in ((55, 1), (82.5, 2), (110.4, 1), (165, 3))) * .22)[:, None]   # луна: гул, сигналы, хрустальный звон
    for u in (1., 1.3, 1.6, 6.2, 6.5): add(b, u, np.sin(T * 1240 * tt(.12)) * np.sin(np.pi * tt(.12) / .12), .16, .6, True)
    [add(b, r.uniform(0, d), glass(int(r.choice([83, 86, 88, 91, 95, 98])), r.uniform(1.2, 2.6)), .16, r.uniform(-.9, .9), True) for _ in range(16)]; [add(b, u, np.sin(T * np.cumsum(np.geomspace(2600, 300, int(1.1 * SR))) / SR) * np.sin(np.pi * tt(1.1) / 1.1) ** 2, .14, -.5, True) for u in (4.1, 9.3)]; loop('b_moon', b, .5, .5)
    b = new() + air(60, 300) * slow(5)[:, None] * .6                                     # безумие: шёпот, смешки, скрип, тиканье не в такт
    for i in range(12): q = tt(.9); add(b, r.uniform(0, d), fil(nz(.9), 1800, 5200) * (np.sin(T * r.uniform(4, 8) * q) > -.2) * np.sin(np.pi * q / .9) ** 2, .4, r.choice([-.9, .9]), True)
    for u in (2.6, 8.4): [add(b, u + i * .15, fil(saw(1., np.cumsum(np.full(int(.11 * SR), 330. - 14 * i)) / SR), 500, 1900) * np.sin(np.pi * tt(.11) / .11), .5, .6 * (-1) ** int(u), True) for i in range(8)]
    [add(b, u, tick(), .5, .3, True) for u in np.cumsum(r.uniform(.35, .8, 20)) if u < d]; q = tt(1.8); add(b, 5.4, fil(((np.cumsum(35 + 30 * np.sin(T * .5 * q)) / SR) % 1 < .12) - .12, 600, 1900) * np.sin(np.pi * q / 1.8), 1.2, -.4, True); loop('b_mad', b)
def hzs():   # голоса помех на трассах: у каждой свой
    def sw(f0, f1, d, k=1.): t = tt(d); return np.sin(T * np.cumsum(f0 * (f1 / f0) ** ((t / d) ** k)) / SR)
    st = lambda x, w=.25, q=1.: rev(np.stack([x, x], 1), w, q); hump = lambda d, k=1.: np.sin(np.pi * np.clip(tt(d) / d, 0, 1)) ** k; wh = lambda d, a, b: fil(nz(d), a, b) * hump(d, 2)
    f = 190 + 70 * np.abs(np.sin(T * 4.5 * tt(.9))); save('z_jack', st(fil(saw(1., np.cumsum(f) / SR), 350, 1500) * (np.sin(T * 9 * tt(.9)) > -.3) * hump(.9, .5) + .5 * fil(nz(.9), 60, 260) * hump(.9)), .75)   # тыква катится и хохочет
    save('z_hand', st(wh(1., 200, 1400) + .5 * sw(160, 620, 1., .5) * hump(1., 2), .5, 1.8), .7)
    q = tt(1.1); save('z_log', st(1.2 * fil(((np.cumsum(30 + 26 * hump(1.1)) / SR) % 1 < .12) - .12, 300, 1500) * hump(1.1) + .8 * wh(1.1, 90, 520)), .75)
    q = tt(.7); save('z_tent', st(np.tanh(2 * (fil(nz(.7), 250, 1900) * np.exp(-q * 12) + .8 * sw(260, 70, .7) * np.exp(-q * 8))) + .5 * fil(nz(.7), 900, 4000) * np.exp(-((q - .12) / .04) ** 2)), .8)
    save('z_pin', st(fil(nz(2.4), 50, 340) * (1 + .7 * np.sin(T * 7 * tt(2.4))) * hump(2.4) + .25 * fil(nz(2.4), 600, 1800) * (np.sin(T * 7 * tt(2.4)) > .6) * hump(2.4)), .85)
    q = tt(.5); save('z_ball', st(np.sin(T * np.cumsum(150 + 190 * np.exp(-q * 16)) / SR) * np.exp(-q * 9) + .4 * fil(nz(.5), 300, 2400) * np.exp(-q * 30)), .75)
    q = tt(1.3); th = np.sin(T * np.cumsum(46 + 90 * np.exp(-q * 22)) / SR) * np.exp(-q * 6); save('z_chop', st(np.tanh(2.2 * (1.3 * th + .9 * fil(nz(1.3), 200, 2600) * np.exp(-q * 32))) + .30 * sum(np.sin(T * f * q) * np.exp(-q * k) for f, k in ((1130, 5), (1890, 6), (2870, 8), (4310, 10))) + .25 * fil(nz(1.3), 90, 500) * np.exp(-((q - .22) / .07) ** 2)), .9)
    q = tt(1.1); save('z_fork', st(sum(np.sin(T * f * q) * np.exp(-q * k) for f, k in ((1870, 4), (3120, 5), (4650, 7), (6240, 9))) * .4 + .8 * fil(nz(1.1), 900, 6000) * np.exp(-q * 45)), .7)
    q = tt(.9); save('z_box', st(np.sin(T * np.cumsum(320 + 240 * np.sin(T * 13 * q) * np.exp(-q * 3.5)) / SR) * np.exp(-q * 3.6) + .4 * fil(saw(1., np.cumsum(420 + 90 * np.sin(T * 6 * q)) / SR), 700, 2400) * (np.sin(T * 8 * q) > 0) * np.exp(-q * 2)), .7)
    q = tt(1.2); save('z_pend', st(wh(1.2, 120, 800) + .7 * bell(43, 1.2) * .5 + .5 * np.exp(-((q - .6) / .02) ** 2) * np.sin(T * 1500 * q)), .75)
    save('z_star', st(sw(3200, 420, 1.6, .8) * hump(1.6) * .4 + fil(nz(1.6), 700, 7000) * hump(1.6, 2) * .6, .45, 2.), .65)
    b = np.zeros((int(1.3 * SR), 2)); g_ = np.random.default_rng(6); [add(b, g_.uniform(0, .8), box(int(g_.integers(92, 110)), .5), .2, g_.uniform(-.8, .8)) for _ in range(22)]; add(b, 0, fil(((np.cumsum(np.full(int(1.2 * SR), 38.)) / SR) % 1 < .12) - .12, 700, 2300) * hump(1.2), .9); save('z_chand', rev(b, .35, 1.6), .65)
    q = tt(.8); save('z_eye', st(np.tanh(2 * fil(nz(.8), 200, 1300) * (np.sin(T * 11 * q) > -.1) * hump(.8)) + .6 * sw(140, 300, .8) * hump(.8)), .7)
    q = tt(.9); save('z_arm', st(fil(saw(1., np.cumsum(90 + 200 * hump(.9)) / SR), 200, 1100) * hump(.9) + .8 * fil(nz(.9), 800, 4500) * np.exp(-((q - .2) / .07) ** 2), .4, 1.4), .75)
F = {k: v for k, v in list(globals().items()) if callable(v) and k in 'qmenu qvillage qforest qswamp qgrave qpalace qrock qshroom qsnow qnight qstorm qcave qcastle qcrypt qriddle qfight2 qfight3 qqueen qtailor qclown qgood qbad stage crew crew2 sabot meet fall duel2 duel3 fire camp2 hunter escape manor2 dawn hall2 beds hzs'.split()}
def go(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(6) as ex: print(*ex.map(go, sys.argv[1:] or list(F)))

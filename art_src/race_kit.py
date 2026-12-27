# blender -b --factory-startup -P race_kit.py -- ПАПКА [имена] : большие вещи новых участков трасс (собор, болото, горки, жеода, библиотека). Начало и конец общие с кухней великана
import os; _s = open(os.path.dirname(os.path.abspath(__file__)) + '/giant_kit.py', encoding='utf8').read(); exec(_s[:_s.index('@prop\ndef tankard')])
def pier(K, x, z, h, r=1.05, m='stonew'):   # пучок колонн с базой и капителью
    K.lathe('p', m, (x, -1., z), [(r * 1.7, 0), (r * 1.7, 1.5), (r * 1.45, 1.75), (r * 1.25, 2.0), (r * 1.05, 2.3)], 12); [K.tube('p', m, [(x + r * .62 * cos(a), .9, z + r * .62 * sin(a)), (x + r * .62 * cos(a), h, z + r * .62 * sin(a))], r * .42, 9, True) for a in np.arange(6) / 6 * 2 * pi]
    K.lathe('p', m, (x, h - .2, z), [(r * 1.05, 0), (r * 1.25, .3), (r * 1.6, 1.0), (r * 1.7, 1.1), (r * 1.7, 1.5), (0, 1.5)], 12)
def goth(w, h, y0, n=13):   # стрельчатая арка: левая половина и правая
    R = (w * w + h * h) / (2 * w); a1 = np.arcsin(min(1., h / R)); L_ = [(-w + R - R * cos(a), y0 + R * sin(a)) for a in np.linspace(0, a1, n)]; return L_ + [(-x, y) for x, y in L_[::-1][1:]]
def nave(K, broken):
    W, H, D = 11.6, 9.0, 5.0; A = goth(W, 8.6, H + .8); r = rnd(5)
    for s in (-1, 1): pier(K, s * W, -D, H); K.box('p', 'stonew', (s * (W + 2.2), .9, 0), (1.0, 3.8, 9.9), .08).box('p', 'stoned', (s * (W + 2.2), 2.95, 0), (1.5, .35, 10), .06)
    B = A if not broken else A[:8]; K.tube('p', 'stonew', [(x, y, -D) for x, y in B], .62, 9); K.tube('p', 'stoned', [(x * .985, y - .55, -D) for x, y in B], .26, 7)
    if broken: K.tube('p', 'stonew', [(x, y, -D) for x, y in A[-6:]], .62, 9); [K.at((x, .2, z), a, a * .7, a * 1.3).box('p', 'stonew', (0, 0, 0), (q, q * .8, q * 1.2), .1) for x, z, a, q in ((8.9, 1, .4, 1.3), (-9.6, -2, 1.2, 1.1), (9.8, 3, 2., .8), (-9., 2.5, .1, .7))]; K.at()
    else:
        for sg in (-1, 1):   # своды крест-накрест и плиты потолка
            K.tube('p', 'stoned', [(x, y - .1, -D + (i / (len(A) - 1)) * 2 * D * 1.) if sg > 0 else (x, y - .1, D - (i / (len(A) - 1)) * 2 * D) for i, (x, y) in enumerate(A)], .30, 7)
        K.put('p', 'stone', [(x, y + .45, z) for z in (-D, D) for x, y in A], [[i, i + 1, len(A) + i + 1, len(A) + i] for i in range(len(A) - 1)], True, ref=(0, 3, 0)); K.put('p', 'roof', [(x * 1.12, y + 1.6, z) for z in (-D, D) for x, y in A], [[i, i + 1, len(A) + i + 1, len(A) + i] for i in range(len(A) - 1)], True, ref=(0, 3, 0, 1)); K.ball('p', 'gold', (0, A[12][1] - .6, 0), .5, 12)
    G_ = ('gblue', 'gviolet', 'gwarm', 'gpink', 'ggreen')
    for s in (-1, 1):   # витраж: ромбы в свинцовом переплёте
        x = s * (W + 2.2); O = [(z, y + 3.1) for z, y in goth(3.3, 4.2, 5.2)]; O = [(-3.3, 3.1)] + O + [(3.3, 3.1)]; K.tube('p', 'stonew', [(x, y, z) for z, y in O], .38, 8); K.tube('p', 'stonew', [(x, 3.1, 0), (x, 11.5, 0)], .16, 7)
        for i in range(6):
            for j in range(9):
                z, y = -2.75 + i * 1.1, 3.8 + j * 1.0; top = 8.3 + 4.2 * np.sqrt(max(0, 1 - (abs(z) / 3.3) ** 1.6))
                if y + .5 > top or (broken and r.random() < .55): continue
                m = G_[(i * i + j * 2 + (i + j) // 2) % 5]; K.quad('p', m, (x, y - .46, z), (x, y, z + .5), (x, y + .46, z), (x, y, z - .5), ref=(0, 5, 0))
        [K.tube('p', 'black', [(x, 3.3 + j * 1.0, -3.0 if j < 6 else -2.2), (x, 3.3 + j * 1.0, 3.0 if j < 6 else 2.2)], .05, 5) for j in range(1, 8)]
        Z = [(z, y) for z, y in O]; K.put('p', 'stonew', [(x, 3.1, -5), (x, 14, -5), (x, 14, 5), (x, 3.1, 5)] + [(x, y, z) for z, y in O], [[0, 1, 4 + len(O) // 2] + [4 + k for k in range(len(O) // 2 - 1, -1, -1)], [3] + [4 + k for k in range(len(O) - 1, len(O) // 2 - 1, -1)] + [2]] + [[1, 2, 4 + len(O) // 2]], False, ref=(0, 6, 0)) if not broken else None
        K.box('p', 'stonew', (s * (W + 3.6), 5, -D), (2.6, 12, 1.6), .15)
    [K.lathe('p', 'ivory', (s * 9.6, 0, 1.5), [(.24, 0), (.24, 1.5 + s * .3), (0, 1.5 + s * .3)], 9) for s in (-1, 1)] and [flame(K, (s * 9.6, 1.45 + s * .3, 1.5), .6) for s in (-1, 1)]
@prop
def bay(K): nave(K, False)
@prop
def bayb(K): nave(K, True)
@prop
def facade(K):   # фасад собора с двумя башнями, проезд в середине
    A = [(-11, 0)] + goth(11, 8.6, 9.0) + [(11, 0)]; n = len(A); O = [(-15, 0), (-15, 24), (0, 36), (15, 24), (15, 0)]
    for z, sg in ((-1.4, -1), (1.4, 1)):
        V = [(x, y, z) for x, y in A + O]; h = n // 2; K.put('p', 'stonew', V, [[n, n + 1] + [k for k in range(h // 2 + 2, -1, -1)], [n + 1, n + 2] + [k for k in range(h, h // 2 + 1, -1)], [n + 2, n + 3] + [k for k in range(n - 1 - h // 2 - 2, h - 1, -1)], [n + 3, n + 4] + [k for k in range(n - 1, n - 2 - h // 2 - 2, -1)]], False, ref=(0, 12, -sg * 50., 1))
        for q, w in ((0, .8), (1.1, .55), (2.0, .4)): K.tube('p', 'stoned' if q else 'stonew', [(x * (1 - q * .02), y - q * .5, z + sg * (.5 - q * .1)) for x, y in A], w, 9)
        K.tube('p', 'stonew', ring((0, 25.5, z + sg * .3), 4.3, 'z'), .55, 9); [K.tube('p', 'stonew', [(0, 25.5, z + sg * .3), (4.2 * cos(a), 25.5 + 4.2 * sin(a), z + sg * .3)], .16, 6) for a in np.arange(8) / 8 * 2 * pi]
        [K.slab('p', ('gblue', 'gviolet', 'gwarm', 'gpink')[i % 4], [(q * cos(b), 25.5 + q * sin(b)) for q, b in ((1.0, a), (4.0, a - .33), (4.1, a), (4.0, a + .33))], z + sg * .12, z + sg * .2) for i, a in enumerate(np.arange(8) / 8 * 2 * pi + pi / 8)]
        K.tube('p', 'stoned', [(-15, 24, z + sg * .3), (0, 36.3, z + sg * .3), (15, 24, z + sg * .3)], .6, 8)
    K.put('p', 'stone', [(x, y, z) for z in (-1.4, 1.4) for x, y in A], [[i, i + 1, n + i + 1, n + i] for i in range(n - 1)], True, ref=(0, 5, 0))
    for s in (-1, 1):
        x = s * 18; K.box('p', 'stonew', (x, 15, 0), (7, 34, 7), .3).box('p', 'stoned', (x, 32.3, 0), (8, 1.0, 8), .2).box('p', 'stoned', (x, 18.5, 0), (7.6, .7, 7.6), .15); K.lathe('p', 'roof', (x, 32.6, 0), [(5.6, 0), (3.2, 5), (1.2, 13), (0, 17)], 4, smooth=False); K.ball('p', 'gold', (x, 49.8, 0), .6, 10); [K.box('p', 'stonew', (x + a * 3.7, 12, b * 3.7), (1.3, 28, 1.3), .15).lathe('p', 'stonew', (x + a * 3.7, 26, b * 3.7), [(.9, 0), (0, 3.4)], 4, smooth=False) for a in (-1, 1) for b in (-1, 1)]
        for z, yw in ((3.56, 0), (-3.56, pi)):
            K.at((x, 21, z), yw).slab('p', 'pit', [(-1.4, 0)] + goth(1.4, 2., 5.) + [(1.4, 0)], -.1, .05).tube('p', 'stoned', [(a, b, .1) for a, b in [(-1.4, 0)] + goth(1.4, 2., 5.) + [(1.4, 0)]], .25, 7); K.lathe('p', 'bronze', (0, 2.0, .3), [(1.1, 0), (.8, .5), (.6, 1.6), (.2, 2.1), (0, 2.1)], 16); K.at((x, 6, z), yw).slab('p', 'gwarm', [(-.8, 0)] + goth(.8, 1.4, 3.) + [(.8, 0)], -.1, .06).tube('p', 'stoned', [(a, b, .1) for a, b in [(-.8, 0)] + goth(.8, 1.4, 3.) + [(.8, 0)]], .2, 7); K.at()
@prop
def _bell(K): K.lathe('p', 'bronze', (0, 0, 0), [(1.45, .1), (1.5, 0), (1.32, .25), (1.05, .8), (.92, 1.6), (.72, 2.2), (.3, 2.5), (0, 2.5)], 28).lathe('p', 'bonegold', (0, .55, 0), [(1.16, 0), (1.24, .08), (1.16, .16)], 28).lathe('p', 'pit', (0, .12, 0), [(1.4, 0), (0, .02)], 24).ball('p', 'iron', (0, .05, 0), .36, 12).tube('p', 'iron', ring((0, 2.7, 0), .3, 'z', 17), .09, 7).tube('p', 'coir', [(0, 2.9, 0), (0, 9.4, 0)], .10, 7, False); [K.ball('p', 'gred', (e * .34, 1.45, -.82), (.13, .17, .1), 9).ball('p', 'gred', (e * .34, 1.45, .82), (.13, .17, .1), 9) for e in (-1, 1)]
# --- болото
@prop
def hollow(K):   # кусок поваленного дуплистого ствола: едем насквозь
    R = 9.6; ax = lambda P: np.hypot(P[:, 0], (P[:, 1] - 3.6)); an = lambda P: np.arctan2(P[:, 1] - 3.6, P[:, 0]); out = lambda P: ax(P) - R - 1.5 - .55 * np.sin(an(P) * 9 + P[:, 2] * .12) - .25 * np.sin(an(P) * 23 + 1); inn = lambda P: R + .35 * np.sin(an(P) * 6 + 2) - ax(P); ho = [ell(p, s) for p, s in (((-7.6, 11.5, 1.5), (3., 3.2, 2.2)), ((9.6, 8, -2.5), (3., 2.2, 1.8)), ((2, 14, -4), (2.2, 3, 1.4)))]
    S(K, [(inn, 'woodlight'), 'bark'], lambda P: np.maximum(np.maximum(np.maximum(out(P), inn(P)), np.abs(P[:, 2]) - 6.05), np.maximum(-ho[0](P), np.maximum(-ho[1](P), np.maximum(-ho[2](P), -6 - P[:, 1])))), (-12.2, -6.4, -6.4), (12.2, 16.2, 6.4), .42)
    for a, z, s in ((.5, 3, 1.2), (2.7, -2, 1.5), (2.3, 4, .9), (.2, -4, 1.), (1.4, 3.5, .8)): c = np.array((cos(a) * (R - .3), 3.6 + sin(a) * (R - .3), z)); [K.ball('p', m, c + np.array((0, dy, dz)) * s, np.array(q) * s, 12) for m, dy, dz, q in (('mush', 0, 0, (1.2, .3, 1.1)), ('ggreen', -.18, 0, (1.05, .16, .95)), ('mush', .6, .7, (.8, .22, .7)), ('ggreen', .47, .7, (.7, .12, .6)))]
    [K.ball('p', 'moss', (R * 1.13 * cos(a), 3.6 + R * 1.13 * sin(a), z), (2.0, .8, 2.2), 13) for a, z in ((1.2, -1), (1.9, 3.5), (.9, 3), (1.6, -4.5))]; [K.tube('p', 'moss', [(x, 12.6 - abs(x) * .28, z), (x + .1, 11.0 - abs(x) * .28, z + .1), (x, 9.4 - abs(x) * .4 + (z % 1), z)], [.14, .10, .03], 6) for x, z in ((-3, -3.3), (-1, 2.4), (3.2, 3.7), (4.6, -1.2), (1.3, -5))]
@prop
def frog(K):   # жаба-великанша: сидит у дороги и смотрит
    f = add(.9, ell((0, 3.0, -.4), (3.6, 2.9, 3.4)), ell((0, 4.9, 1.0), (2.9, 1.8, 2.3)), ell((0, 2.4, 1.6), (2.7, 2.2, 1.9)), *[ell((s * 1.6, 6.4, 1.0), 1.05) for s in (-1, 1)], *[ell((s * 3.3, 1.5, -.9), (1.5, 1.5, 2.4)) for s in (-1, 1)], *[path([(s * 2.0, 2.4, 1.7), (s * 2.9, 1.1, 2.5), (s * 2.7, .35, 3.2)], [.7, .55, .5]) for s in (-1, 1)], *[cap((s * 3.6, .35, 1.2), (s * (3.6 + q), .15, 2.8), .4, .25) for s in (-1, 1) for q in (-.4, .3, 1.0)], *[cap((s * 2.7, .3, 3.2), (s * 2.7 + q, .15, 4.3), .32, .2) for s in (-1, 1) for q in (-.6, 0, .6)])
    g = rnd(3); wt = [ell((x, y, z), r) for x, y, z, r in zip(g.uniform(-3, 3, 40), g.uniform(3.6, 5.6, 40), g.uniform(-3.4, .4, 40), g.uniform(.22, .55, 40))]; mo = lambda P: np.abs(P[:, 1] - 4.45 - .035 * P[:, 0] ** 2) - .10
    S(K, [(lambda P: np.maximum(P[:, 1] - 4.4 - .035 * P[:, 0] ** 2, 1.9 - P[:, 2] + .12 * np.abs(P[:, 0]) ** 1.6), 'cheese'), 'leafd'], cut(.12, lambda P: np.minimum(f(P), np.minimum.reduce([np.maximum(q(P), f(P) - .22) for q in wt])), lambda P: np.maximum(mo(P), 2.0 - P[:, 2])), (-5.6, -.1, -4.4), (5.6, 7.8, 5.0), .2)
    for s in (-1, 1): K.ball('p', 'gwarm', (s * 1.62, 6.5, 1.42), (.80, .80, .72), 18).ball('p', 'black', (s * 1.66, 6.5, 2.02), (.52, .22, .20), 12)
    K.lathe('p', 'gold', (0, 6.35, .2), [(.95, 0), (1.0, .1), (1.05, .7), (.98, .7), (.93, .1)], 24); [K.lathe('p', 'gold', (1.02 * cos(a), 7.0, .2 + 1.02 * sin(a)), [(.2, 0), (0, .6)], 6).ball('p', 'gred' if i % 2 else 'gblue', (1.08 * cos(a), 6.75, .2 + 1.08 * sin(a)), .13, 8) for i, a in enumerate(np.arange(8) / 8 * 2 * pi)]
@prop
def stilt(K):   # дом на сваях
    r = rnd(8); [K.tube('p', 'bark', [(x * 1.25, -4, z * 1.2), (x, 0, z), (x * .98, 3.0, z)], [.34, .28, .24], 9) for x in (-3.2, 0, 3.2) for z in (-2.7, 2.7)]; [K.tube('p', 'beamd', [(a, .2, z), (b, 2.5, z)], .13, 6, False) for a, b in ((-3.2, 0), (3.2, 0)) for z in (-2.8, 2.8)]
    [K.at((0, 3.05, -4.0 + i * .74), 0, 0, r.uniform(-.012, .012)).box('p', 'beam', (r.uniform(-.2, .2), 0, 0), (8.6, .2, .70), .03) for i in range(12)]; K.at(); [K.box('p', 'beamd', (x, 5.2, -1.2 + s * 2.3), (.45, 4.2, .45), .05) for x in (-2.9, 2.9) for s in (-1, 1)]
    for z, y in ((1.05, 1), (-3.5, -1)): [K.box('p', 'beam', (-2.6 + i * .58, 5.2, z), (.54, 4.1, .2), .03) for i in range(10) if not (y > 0 and i in (4, 5, 7, 8))]; 
    [K.box('p', 'beam', (s * 2.9, 5.2, -3.1 + i * .58), (.2, 4.1, .54), .03) for s in (-1, 1) for i in range(8)]; K.box('p', 'beam', (0, 7.0, 1.05), (5.6, .55, .22), .03).box('p', 'beam', (1.75, 4.0, 1.05), (1.3, 1.6, .22), .03).box('p', 'gwarm', (1.75, 5.7, 1.0), (1.25, 1.9, .06), .01).box('p', 'pit', (0, 5, .95), (1.2, 4, .06), .01); [K.box('p', 'beamd', p, z, .03) for p, z in (((1.75, 5.7, 1.12), (.1, 1.9, .1)), ((1.75, 5.7, 1.12), (1.2, .1, .1)), ((0, 4.95, 1.02), (1.05, 3.6, .12)))]; K.ball('p', 'brass', (.36, 4.9, 1.14), .09, 8)
    for s in (-1, 1): [K.at((s * (1.05 + i * .86), 9.55 - i * .80, -1.2), 0, 0, -s * .75).box('p', 'straw', (0, 0, 0), (1.5, .42, 6.6 - .12 * i), .14, smooth=True) for i in range(4)]
    K.at((0, 0, 0)); K.tube('p', 'straw', [(0, 9.95, -4.7), (0, 10.1, -1.2), (0, 9.95, 2.3)], .42, 10); [K.put('p', 'beam', [(-2.9, 7.2, z), (2.9, 7.2, z), (0, 9.7, z)], [[0, 1, 2]], False, ref=(0, 8, -1.2, 1)) for z in (1.1, -3.55)]
    K.tube('p', 'beamd', [(-3.6, 3.1, 2.4), (-3.6, 6.2, 2.4), (-3.4, 6.5, 3.2)], .11, 7).lathe('p', 'iron', (-3.4, 5.5, 3.2), [(.05, .85), (.32, .62), (.05, .6)], 9).lathe('p', 'gwarm', (-3.4, 5.5, 3.2), [(.18, 0), (.25, .3), (.22, .6), (0, .62)], 10).tube('p', 'coir', [(-3.4, 6.5, 3.2), (-3.4, 6.3, 3.2)], .03, 5); [K.tube('p', 'coir', [(-3.9 + i * 1.3, 3.2, 4.2), (-3.9 + i * 1.3, 4.2, 4.2)], .10, 6) for i in range(7)]; K.tube('p', 'coir', [(-3.9 + i * .65, 4.15 - .15 * (i % 2), 4.2) for i in range(13)], .06, 5)
    [K.tube('p', 'coir', [(3.0 + .0 * i, 6.6 - .1 * i, .9 - i * .7), (3.35, 5.8 - .1 * i, .9 - i * .7)], .03, 4).ball('p', 'tinp', (3.35, 5.45 - .1 * i, .9 - i * .7), (.10, .38, .2), 8) for i in range(4)]
# --- карнавал
@prop
def loop(K):   # мёртвая петля горок
    R = 13.; t = np.linspace(-.12, 2 * pi + .12, 73); C = np.stack([R * np.sin(t), R + 1 - R * np.cos(t), -2.4 + 4.8 * t / (2 * pi)], 1); C = np.r_[[(-24, 1.2, -2.5)], [(-12, 1.0, -2.5)], C, [(12, 1.0, 2.5)], [(24, 1.2, 2.5)]]
    [K.tube('p', 'cyel', C + np.array((0, 0, s * .75)), .20, 8) for s in (-1, 1)]; K.tube('p', 'cred', C * (1.045, 1, 1) + np.array((0, -.0, 0)), .34, 9)
    for p, q in zip(C[2:-2:2], C[3:-1:2]): K.tube('p', 'cred', [p + (0, 0, -.8), p + (0, 0, .8)], .12, 6)
    for p in C[3:-3:4]: K.ball('p', 'gwarm', p + (0, 0, 1.0), .22, 8).ball('p', 'gpink', p + (0, 0, -1.0), .22, 8)
    for s in (-1, 1): [K.tube('p', 'ivory', [(s * 17, -.5, z * 1.8), (s * 12.9, 14, z * .6), (s * 6.5, 25.3, z * .3)], .28, 8) for z in (-1, 1)]; [K.tube('p', 'ivory', [(s * (16.6 - i), 1.5 + 3.4 * i, -1.7 + .2 * i), (s * (15.8 - i), 4.2 + 3.4 * i, 1.6 - .2 * i)], .12, 6) for i in range(4)]
    for i, k in enumerate((14, 17, 20)):   # тележки с мордами
        p, d = C[k], C[k + 1] - C[k - 1]; a = np.arctan2(d[1], d[0]); K.at(p, 0, 0, a).box('p', ('cred', 'cblue', 'cpurp')[i], (0, 1.0, 0), (2.7, 1.2, 1.8), .25, smooth=True).box('p', 'cyel', (0, 1.62, 0), (2.8, .18, 1.9), .06).box('p', 'velvetr', (-.6, 1.6, 0), (.4, 1.2, 1.5), .12, smooth=True); [K.ball('p', 'iron', (x, .25, z), (.32, .32, .14), 10) for x in (-.9, .9) for z in (-.9, .9)]; K.ball('p', 'ivory', (1.5, 1.1, 0), (.35, .6, .7), 14).ball('p', 'gred', (1.88, 1.05, 0), .2, 9) if i == 2 else None
    K.at()
@prop
def lollip(K):   # леденцовый фонарь-великан
    K.tube('p', 'ivory', [(0, -.5, 0), (0, 8, 0)], .30, 10); K.tube('p', 'cred', [(.31 * cos(t), t * .32, .31 * sin(t)) for t in np.linspace(0, 24.5, 90)], .09, 5)
    c = [np.array((q * t * cos(t), 10.6 + q * t * sin(t), 0)) for q in (.17,) for t in np.linspace(.3, 14.5, 90)]; K.tube('p', 'gpink', c, .50, 9).tube('p', 'ivory', [p + (0, 0, .0) + np.array((p[0], p[1] - 10.6, 0)) / max(.3, np.hypot(p[0], p[1] - 10.6)) * -.42 for p in c[8:]], .36, 8); K.at((0, 7.9, .3)).ball('p', 'cyel', (0, 0, 0), .35, 9); [K.ball('p', 'cyel', (s * .75, .1, 0), (.7, .45, .2), 11) for s in (-1, 1)]; K.at()
# --- лунная дорога
@prop
def geode(K):   # каменное кольцо с кристаллами внутрь: едем сквозь
    R = 13.; g = rnd(4); rr = lambda P: np.hypot(P[:, 0], P[:, 1] - 2.); an = lambda P: np.arctan2(P[:, 1] - 2., P[:, 0]); f = lambda P: np.maximum(np.maximum(rr(P) - R - 3.2 - .9 * np.sin(an(P) * 5 + P[:, 2] * .5) - .5 * np.sin(an(P) * 11 + 2 - P[:, 2] * .9), R - .3 * np.sin(an(P) * 9) - rr(P)), np.abs(P[:, 2]) - 5.4 - .7 * np.sin(an(P) * 7))
    S(K, [(lambda P: rr(P) - R - .35, 'cpurp'), (lambda P: rr(P) - R - .9, 'sky1'), 'skyb'], f, (-18, -16, -6.6), (18, 20.5, 6.6), .55)
    for i in range(80):
        a = g.uniform(0, 2 * pi); z = g.uniform(-4.8, 4.8); 
        if -2.35 < (a if a < pi else a - 2 * pi) < -.8: continue
        h = g.uniform(1.4, 4.2); r = h * .20; K.at((R * 1.01 * cos(a), 2 + R * 1.01 * sin(a), z), 0, g.uniform(-.5, .5), a + pi / 2 + g.uniform(-.35, .35)).lathe('p', ('gviolet', 'gblue', 'gpink', 'crystal2')[i % 4], (0, 0, 0), [(r * .8, -.3), (r, h * .4), (r * .85, h * .75), (0, h)], 6, smooth=False)
    K.at()
@prop
def ringg(K):   # кольцевая шестерня вокруг дороги
    n = 32; A = np.arange(n * 4) / (n * 4) * 2 * pi; ro = np.where((np.arange(n * 4) % 4) < 2, 16.4, 14.9); m = len(A); V = [(q * cos(a), q * sin(a), z) for z in (-.8, .8) for q_ in (ro, np.full(m, 12.6)) for q, a in zip(q_, A)]; k = 2 * m; j = lambda i: (i + 1) % m
    K.put('p', 'brass', V, [[i, m + i, m + j(i), j(i)] for i in range(m)] + [[k + i, k + j(i), k + m + j(i), k + m + i] for i in range(m)] + [[i, j(i), k + j(i), k + i] for i in range(m)] + [[m + i, k + m + i, k + m + j(i), m + j(i)] for i in range(m)]); [K.tube('p', 'gold', ring((0, 0, z), q, 'z', 65), .22, 7) for z in (-.85, .85) for q in (12.9, 14.6)]; [K.ball('p', 'gmoon' if i % 2 else 'gold', (13.75 * cos(a), 13.75 * sin(a), z), .45, 10) for i, a in enumerate(np.arange(16) / 16 * 2 * pi) for z in (-.8, .8)]
@prop
def observ(K):   # обсерватория с телескопом на острове
    K.lathe('p', 'marblew', (0, 0, 0), [(5.4, 0), (5.4, .6), (4.8, .8), (4.6, 5.4), (5.0, 5.8), (5.0, 6.3), (0, 6.3)], 36); a0 = .28
    for z in np.linspace(a0, 2 * pi - a0, 15)[:-1]: b = z + (2 * pi - 2 * a0) / 14; K.put('p', 'copper', [(4.7 * cos(t) * sin(q + pi / 2 * 0), 6.3 + 4.7 * sin(t), 4.7 * cos(t) * cos(q)) for q in (z, b) for t in np.linspace(0, 1.5, 9)], [[i, i + 1, 10 + i, 9 + i] for i in range(8)], True, ref=(0, 6, 0, 1))
    K.lathe('p', 'gwarm', (0, 6.35, 0), [(4.2, 0), (0, .1)], 24); K.at((0, 8.0, 1.0), 0, .75).lathe('p', 'brass', (0, 0, 0), [(.9, -2.2), (.9, 1.5), (1.05, 1.6), (1.05, 4.6), (1.25, 4.7), (1.25, 5.2), (1.0, 5.2), (1.0, 4.9), (0, 4.9)], 22).lathe('p', 'gblue', (0, 4.95, 0), [(1.0, 0), (0, .15)], 18); K.at()
    for a in np.arange(8) / 8 * 2 * pi + .39: K.tube('p', 'marblew', [(5.0 * cos(a), .5, 5.0 * sin(a)), (5.0 * cos(a), 5.6, 5.0 * sin(a))], .36, 10); K.ball('p', 'gmoon', (5.15 * cos(a), 6.6, 5.15 * sin(a)), .28, 9)
    K.at((0, .6, 4.72)).slab('p', 'gwarm', arch(.9, 2.2), -.1, .1).tube('p', 'gold', [(x, y, .15) for x, y in arch(.95, 2.2)], .14, 7); K.at()
# --- безумие
@prop
def mshelf(K):   # книжный шкаф до потолка
    r = rnd(6); K.box('p', 'coffin', (0, 4.4, .12), (6.0, 8.8, .2), .02); [K.box('p', 'coffin', (x, 4.4, .75), (.3, 8.8, 1.4), .04) for x in (-3, 0, 3)]; [K.box('p', 'coffin', (0, .15 + i * 1.42, .75), (6.2, .18, 1.35), .03) for i in range(7)]; K.box('p', 'coffin', (0, 9.0, .85), (6.7, .5, 1.8), .12); [K.lathe('p', 'gold', (x, 9.2, .9), [(.3, 0), (.18, .2), (.34, .6), (0, 1.0)], 12) for x in (-3, 0, 3)]
    C_ = ('velvetr', 'velvetp', 'navy', 'cgreen', 'copper', 'black', 'mint')
    for i in range(6):
        for x0 in (-2.8, .2):
            x = x0
            while x < x0 + 2.4:
                w, h, d = r.uniform(.14, .34), r.uniform(.75, 1.15), r.uniform(.7, .95); t = r.uniform(-.05, .05) if r.random() < .8 else r.uniform(.15, .3); K.at((x + w / 2, .26 + i * 1.42, .55), 0, 0, -t).box('p', C_[r.integers(0, 7)], (0, h / 2, 0), (w * .93, h, d), .03, smooth=True); K.box('p', 'gold', (0, h * .78, d / 2 + .005), (w * .9, .05, .02), .0) if r.random() < .6 else None; x += w + abs(t) * .9 + .02
    K.at(); [K.ball('p', 'ivory', (x, y, 1.0), (.33, .36, .34), 14).ball('p', 'gred', (x - .12, y + .04, 1.28), .08, 8).ball('p', 'gred', (x + .12, y + .04, 1.28), .08, 8).ball('p', 'ivory', (x, y - .28, 1.1), (.2, .16, .2), 10) for x, y in ((2.6, .62), (-.4, 4.9))]
@prop
def mtable(K):   # накрытый стол вверх ногами на потолке. Ноль у потолка, вещи свисают вниз
    f = lambda x, y, z: (x, -y, z); K.box('p', 'coffin', f(0, 2.4, 0), (5.2, .28, 2.6), .08); [K.lathe('p', 'coffin', (x, -2.3, z), [(.12, 0), (.24, .5), (.12, 1.1), (.22, 1.8), (.16, 2.3)], 12) for x in (-2.2, 2.2) for z in (-.95, .95)]; K.box('p', 'velvetr', f(0, 2.58, 0), (5.4, .08, 1.4), .02)
    for x in (-1.6, 0, 1.6): K.lathe('p', 'gold', (x, -3.5, 0), [(0, 0), (.06, 0), (.08, .5), (.05, .6), (.3, .85), (.34, .92)], 12); flame(K, (x, -3.55, 0), .4) if x == 0 else K.lathe('p', 'china', (x, -2.72, .3), [(.15, .0), (.62, .1), (.4, .12)], 18)
    for x, z, a in ((-1.4, 2.2, 0), (1.4, 2.2, .2), (-1.4, -2.2, pi), (1.4, -2.2, pi - .2)): K.at((x, 0, z), a).box('p', 'velvetp', (0, -1.5, 0), (1.2, .25, 1.2), .08, smooth=True); [K.tube('p', 'gold', [(u * .5, 0, v * .5), (u * .5, -1.5, v * .5)], .07, 7) for u in (-1, 1) for v in (-1, 1)]; K.box('p', 'velvetp', (0, -2.7, .55), (1.1, 1.9, .16), .08, smooth=True); K.at()
exec(_s[_s.index('\nW = '):].replace("'giant_kit'", "'race_kit'"))

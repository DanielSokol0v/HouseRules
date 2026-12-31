# blender -b --factory-startup -P sled_kit.py -- ПАПКА [имена] : сани, полозья, вещи и помехи санных трасс. Начало общее с кухней великана
import os; _s = open(os.path.dirname(os.path.abspath(__file__)) + '/giant_kit.py', encoding='utf8').read(); exec(_s[:_s.index('@prop\ndef tankard')])
SNOW, ICE = 'm4top', 'm4ice'; TT = lambda n: np.linspace(0, 2 * pi, n)
def cap(K, c, r, h, seed=0): q = rnd(seed); [K.ball('p', SNOW, (c[0] + q.uniform(-.3, .3) * r, c[1] + h * .3, c[2] + q.uniform(-.3, .3) * r), (r * q.uniform(.6, .9), h, r * q.uniform(.6, .9)), 12) for _ in range(3)]
def bulbs(K, P, sag, step=.42, g='p'):   # гирлянда от точки к точке
    for p, q in zip(P, P[1:]):
        p, q = np.array(p, float), np.array(q, float); n = max(3, round(np.linalg.norm(q - p) / step)); f = lambda t: tuple(p + (q - p) * t - [0, sag * 4 * t * (1 - t), 0]); K.tube(g, 'pinec', [f(t) for t in np.linspace(0, 1, n + 1)], .035, 5); [K.ball(g, ('bulb', 'neon', 'bulb')[i % 3], tuple(np.array(f((i + .5) / n)) - [0, .09, 0]), (.075, .10, .075), 7) for i in range(n)]
@prop
def firw(K):   # ель в снегу
    K.tube('p', 'bark', [(0, -.4, 0), (0, 3.6, 0)], [.17, .03], 8); q = rnd(2)
    for i in range(6):
        r = 1.3 - i * .20; y = .5 + i * .55; n = 11 - i; V = [(0, y + .8, 0)] + [(r * (1 if j % 2 else .66) * cos(j * pi / n + i), y + (-.14 if j % 2 else .12) + q.uniform(-.03, .03), r * (1 if j % 2 else .66) * sin(j * pi / n + i)) for j in range(2 * n)]; F = [[0, 1 + (j + 1) % (2 * n), 1 + j] for j in range(2 * n)]
        K.put('p', 'pinec', V, F, False, ref=(0, -90, 0, 1)); K.put('p', 'pinec', V[1:], [list(range(2 * n))], False, ref=(0, -90, 0)); K.put('p', SNOW, [(0, y + .86, 0)] + [(v[0] * .84, v[1] + .12, v[2] * .84) for v in V[1:]], F, True, ref=(0, -90, 0, 1))
def house_(K, wall, tr, w, d, h, ph, seed):   # дом под снегом, лицо в +Z
    q = rnd(seed); K.box('p', 'stoned', (0, 0, 0), (w + .2, 1.6, d + .2), .06).box('p', wall, (0, h / 2 + .4, 0), (w, h - .2, d), .03).slab('p', wall, [(-w / 2, h), (w / 2, h), (0, h + ph)], -d / 2, d / 2)
    [K.box('p', tr, (a * (w / 2 - .06), h / 2 + .4, b * (d / 2 - .02)), (.30, h - .2, .30), .03) for a in (-1, 1) for b in (-1, 1)]; [K.box('p', tr, (0, y, b * d / 2), (w + .06, .22, .16), .02) for y in (1.0, h) for b in (-1, 1)]; K.box('p', tr, (0, h + ph * .45, d / 2 + .02), (.18, ph * .9, .12), .02).box('p', tr, (0, h + ph * .34, d / 2 + .02), (w * .62, .16, .12), .02)
    an = np.arctan2(ph, w / 2); L_ = np.hypot(ph, w / 2) + .6
    for s in (-1, 1):
        c = lambda t, k: (s * (t * L_ * cos(an) + k * sin(an)), h + ph - t * L_ * sin(an) + k * cos(an)); K.slab('p', 'dwood', [c(0, 0), c(1, 0), c(1, .16), c(0, .16)], -d / 2 - .6, d / 2 + .6); n = 6
        for i in range(n): e = q.uniform(.88, 1.03); K.slab('p', SNOW, [c(0, .14), c(e, .14), c(e + .03, .28), c(e - .04, .44), c(.3, .52), c(0, .50)], -d / 2 - .66 + i * (d + 1.32) / n, -d / 2 - .66 + (i + 1) * (d + 1.32) / n, .06)
    K.tube('p', SNOW, [(0, h + ph + .44, -d / 2 - .6), (0, h + ph + .5, 0), (0, h + ph + .44, d / 2 + .6)], .24, 9); K.box('p', 'f_brk', (w * .26, h + ph * .6 + .7, -d * .2), (.8, 2.6, .8), .04).box('p', SNOW, (w * .26, h + ph * .6 + 2.1, -d * .2), (.96, .26, .96), .10)
def win_(K, x, y, z, w, h, yaw=0.):
    K.at((x, y, z), yaw).box('p', 'w_lit', (0, h / 2, .02), (w, h, .06), .01); [K.box('p', 'dwood', (u, h / 2, .06), (.09, h + .1, .08), .015) for u in (-w / 2, 0, w / 2)]; [K.box('p', 'dwood', (0, v, .06), (w + .16, .09, .08), .015) for v in (0, h / 2, h)]; K.box('p', SNOW, (0, -.02, .16), (w + .3, .14, .26), .06).at()
def door_(K, x, z):
    K.box('p', 'dwood', (x, 1.6, z + .03), (1.35, 2.5, .14), .03).box('p', 'x_red', (x, 1.55, z + .08), (1.1, 2.25, .12), .03).ball('p', 'bonegold', (x + .4, 1.5, z + .18), .07, 9).box('p', 'stoned', (x, .32, z + .6), (2., .5, 1.2), .05); K.tube('p', 'pinec', [(x + .32 * cos(t), 2.1 + .32 * sin(t), z + .2) for t in TT(15)], .10, 7); [K.ball('p', 'cred', (x + .32 * cos(t), 2.1 + .32 * sin(t), z + .30), .045, 7) for t in TT(7)[:-1]]
@prop
def housew(K):
    house_(K, 'plaster', 'beam', 7.5, 6., 4.2, 3.4, 3); door_(K, 0, 3.); [win_(K, s * 2.35, 1.6, 3.02, 1.2, 1.5) for s in (-1, 1)]; win_(K, 0, 5.0, 3.02, 1., 1.1); [win_(K, s * 3.77, 1.6, z, 1.1, 1.5, s * pi / 2) for s in (-1, 1) for z in (-1.4, 1.4)]; bulbs(K, [(-4.2, 4.1, 3.35), (0, 4.3, 3.35), (4.2, 4.1, 3.35)], .3)
@prop
def shopw(K):   # лавка с витриной
    house_(K, 'x_teal', 'x_cream', 8.2, 6.4, 4.6, 3.0, 5); door_(K, -2.5, 3.2); win_(K, 1.2, 1.4, 3.22, 3.6, 1.9); win_(K, -1.6, 5.3, 3.22, .9, 1.); win_(K, 1.6, 5.3, 3.22, .9, 1.); [win_(K, s * 4.12, 1.6, z, 1.1, 1.5, s * pi / 2) for s in (-1, 1) for z in (-1.4, 1.4)]
    for i in range(7): K.at((-1.02 + i * .74, 3.75, 3.25), 0, .5).box('p', 'x_red' if i % 2 else 'x_cream', (0, 0, .55), (.73, .07, 1.2), .02).at()
    bulbs(K, [(-4.5, 4.5, 3.6), (0, 4.6, 3.6), (4.5, 4.5, 3.6)], .3)
@prop
def lampw(K):
    K.lathe('p', 'cast', (0, -.1, 0), [(.26, 0), (.26, .2), (.17, .3), (.12, .8), (.07, .9), (.065, 3.6), (.12, 3.7), (.05, 3.8)], 14).tube('p', 'cast', [(0, 3.75, 0), (0, 3.95, .3), (0, 3.8, .75)], .035, 7).lathe('p', 'cast', (0, 3.55, .75), [(.22, 0), (.08, .2), (0, .28)], 6, False).lathe('p', 'w_lit', (0, 3.15, .75), [(.12, 0), (.18, .38)], 6, False).lathe('p', 'cast', (0, 3.08, .75), [(0, 0), (.14, .03), (.16, .08)], 6, False).ball('p', SNOW, (0, 3.78, .75), (.20, .09, .20), 10)
    K.tube('p', 'x_red', [(.085 * cos(t * 11), .9 + t * 2.6, .085 * sin(t * 11)) for t in np.linspace(0, 1, 46)], .028, 5).ball('p', SNOW, (0, 0, 0), (.6, .3, .6), 12)
@prop
def cane(K):   # полосатый леденец
    r = .55; P = [(0, t, 0) for t in np.linspace(-.2, 3.2, 14)] + [(r - r * cos(t), 3.2 + r * sin(t), 0) for t in np.linspace(.3, pi * 1.05, 9)]; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; f = lambda u: tuple(np.interp(u, d, np.array(P)[:, i]) for i in range(3)); N = 20
    [K.tube('p', 'cred' if i % 2 else 'ivory', [f(d[-1] * i / N), f(d[-1] * (i + 1) / N)], .15, 12, False) for i in range(N)]; [K.ball('p', m, p, .15, 10) for m, p in (('cred', P[-1]),)]; K.ball('p', SNOW, (0, 0, 0), (.6, .26, .6), 12)
def sman_(K, y0=0.):
    [K.ball('p', 'qsnow', (0, y0 + y, 0), r, 20) for y, r in ((.55, .68), (1.42, .48), (2.08, .35))]; [K.ball('p', 'black', (x, y0 + 2.17, .31), .045, 8) for x in (-.13, .13)]; [K.ball('p', 'black', (0, y0 + y, z), .042, 7) for y, z in ((1.6, .44), (1.4, .475), (1.2, .43))]; K.tube('p', 'f_corg', [(0, y0 + 2.07, .30), (0, y0 + 2.04, .68)], [.065, .01], 9); [K.ball('p', 'black', (.15 * cos(t), y0 + 2.02 + .1 * sin(t), .325), .02, 6) for t in np.linspace(pi * 1.12, pi * 1.88, 7)]
    K.tube('p', 'cred', [(.35 * cos(t), y0 + 1.76, .35 * sin(t)) for t in TT(16)], .09, 7).tube('p', 'cred', [(.17, y0 + 1.74, .35), (.23, y0 + 1.42, .47), (.22, y0 + 1.15, .52)], .075, 7).lathe('p', 'x_viol', (0, y0 + 2.34, 0), [(0, 0), (.44, 0), (.44, .05), (.28, .06), (.26, .48), (0, .5)], 18).lathe('p', 'bonegold', (0, y0 + 2.40, 0), [(.285, 0), (.28, .1)], 18); [K.tube('p', 'bark', [(q * .42, y0 + 1.5, 0), (q * .85, y0 + 1.8, .08), (q * 1.15, y0 + 2.1, .04)], [.045, .035, .015], 6) for q in (-1, 1)]
@prop
def sman(K): sman_(K); K.ball('p', SNOW, (0, 0, 0), (1.1, .3, 1.1), 14)
@prop
def icec(K):   # друза льда
    q = rnd(8)
    for i in range(9): a = i * 2.4; r = .34 * np.sqrt(i); h = q.uniform(1.6, 3.8) * (1 - i * .06); w = q.uniform(.32, .55); K.at((r * 2.1 * cos(a), -.3, r * 2.1 * sin(a)), a, 0, 0); t = .10 * i; K.put('p', ICE, [(w * cos(u), 0, w * sin(u)) for u in TT(7)[:-1]] + [(w * .82 * cos(u) + t * .5, h * .72, w * .82 * sin(u)) for u in TT(7)[:-1]] + [(t, h, 0)], [[j, (j + 1) % 6, 6 + (j + 1) % 6, 6 + j] for j in range(6)] + [[6 + j, 6 + (j + 1) % 6, 12] for j in range(6)], False, ref=(0, h * .3, 0, 1))
    K.at().ball('p', SNOW, (0, -.05, 0), (2.0, .4, 2.0), 14)
@prop
def gifts(K):
    q = rnd(4)
    for x, y, z, s, m, r in ((-.8, 0, 0, 1.3, 'x_red', 'bonegold'), (.7, 0, .2, 1.1, 'x_teal', 'x_cream'), (-.1, 0, 1.0, .8, 'x_blue', 'x_cream'), (-.5, 1.12, 0, .8, 'x_viol', 'bonegold'), (.8, .92, .2, .6, 'x_cream', 'x_red')):
        h = s * .86; K.at((x, y, z), q.uniform(-.4, .4)).box('p', m, (0, h / 2, 0), (s, h, s), .04).box('p', r, (0, h / 2, 0), (s + .03, h + .02, s * .16), .01).box('p', r, (0, h / 2, 0), (s * .16, h + .024, s + .03), .01); [K.tube('p', r, [(0, h, 0), (v * s * .22, h + s * .22, .02), (v * s * .32, h + s * .06, 0), (0, h + .01, 0)], s * .05, 7) for v in (-1, 1)]
    K.at()
@prop
def xtree(K):   # большая наряженная ёлка
    H, R = 15., 5.; K.lathe('p', 'x_red', (0, -.3, 0), [(1.7, 0), (1.9, .8), (2.0, .95), (0, 1.)], 24).tube('p', 'bark', [(0, .5, 0), (0, H - .5, 0)], [.6, .08], 10); n = 11
    for i in range(n):
        f = i / (n - 1); r = R * (1 - f) ** .85 + .4; y = 1.8 + (H - 3.) * f; m = int(20 - 9 * f); V = [(0, y + 2. - .6 * f, 0)] + [(r * (1 if j % 2 else .72) * cos(j * pi / m + i * .37), y - (.32 if j % 2 else -.02), r * (1 if j % 2 else .72) * sin(j * pi / m + i * .37)) for j in range(2 * m)]; F = [[0, 1 + (j + 1) % (2 * m), 1 + j] for j in range(2 * m)]; K.put('p', 'pinec', V, F, False, ref=(0, -90, 0, 1)); K.put('p', 'pinec', V[1:], [list(range(2 * m))], False, ref=(0, -90, 0)); K.put('p', SNOW, [(v[0] * .8, v[1] + .14, v[2] * .8) for v in V], F, True, ref=(0, -90, 0, 1))
        [K.ball('p', ('cred', 'bonegold', 'x_blue', 'x_viol')[k % 4], (r * .93 * cos(t + i * .6), y - .28, r * .93 * sin(t + i * .6)), .22, 11) for k, t in enumerate(TT(max(4, int(10 * (1 - f)) + 3))[:-1])]
    for i, f in enumerate(np.linspace(0, 1, 170)): q = (R * (1 - f) ** .85 + .45) * .96; K.ball('p', ('bulb', 'bulb', 'neon')[i % 3], (q * cos(f * 40), 1.6 + (H - 2.7) * f, q * sin(f * 40)), .085, 7)
    K.slab('p', 'bulb', [((1. if j % 2 == 0 else .42) * sin(j * pi / 5), H + .8 + (1. if j % 2 == 0 else .42) * cos(j * pi / 5)) for j in range(10)], -.15, .15, .05)
@prop
def arcw(K):   # праздничная арка через дорогу, полуширина 9.2
    [K.tube('p', 'cred' if i % 2 else 'ivory', [(s * 9.2, -.4 + i * .7, 0), (s * 9.2, .3 + i * .7, 0)], .34, 14, False) for s in (-1, 1) for i in range(9)]; P = [(9.2 * cos(t), 5.8 + 3.4 * sin(t), 0) for t in np.linspace(0, pi, 25)]; K.tube('p', 'pinec', P, .42, 10); [K.ball('p', ('cred', 'bonegold', 'x_blue')[i % 3], (x, y - .1, .42), .20, 11) for i, (x, y, _) in enumerate(P[1:-1])]; bulbs(K, [(x, y + .1, -.44) for x, y, _ in P[::4]], .0); bulbs(K, [(x, y + .1, .30) for x, y, _ in P[::4]], .0)
    K.slab('p', 'bonegold', [((1.1 if j % 2 == 0 else .46) * sin(j * pi / 5), 9.9 + (1.1 if j % 2 == 0 else .46) * cos(j * pi / 5)) for j in range(10)], -.16, .16, .05); [K.ball('p', SNOW, (s * 9.2, -.1, 0), (1.1, .5, 1.1), 14) for s in (-1, 1)]
@prop
def icearch(K):   # ледяная арка, едем насквозь
    q = rnd(6); k = 9; A = np.linspace(-.12, pi + .12, 23)
    for z0 in (-1.6, 1.6):
        C = [(10.4 * cos(t), 8.6 * sin(t) - .4, z0 * (1 + .1 * sin(t * 5))) for t in A]; K.tube('p', ICE, C, [1.05 + .5 * abs(cos(t)) + q.uniform(-.14, .16) for t in A], 7, False)
    [K.lathe('p', ICE, (x, y - (h := q.uniform(.7, 2.0)), z), [(0, 0), (.22, h)], 6, False) for t in np.linspace(.35, pi - .35, 13) for x, y, z in ((9.5 * cos(t), 7.8 * sin(t) - .4, q.uniform(-1.4, 1.4)),)]; [K.ball('p', SNOW, (10.6 * cos(t), 9.4 * sin(t) - .3, 0), (1.5, .45, 2.2), 12) for t in np.linspace(.5, pi - .5, 9)]; [K.ball('p', SNOW, (s * 11., -.3, 0), (2.4, 1., 3.2), 14) for s in (-1, 1)]
@prop
def seracs(K):   # ледяные глыбы вдоль ледника
    q = rnd(12)
    for i in range(6): s = q.uniform(1.6, 3.2); K.at((q.uniform(-3, 3), s * .3, q.uniform(-2, 2)), q.uniform(0, 6), q.uniform(-.25, .25), q.uniform(-.2, .2)).box('p', ICE if i % 2 else 'm4rock', (0, 0, 0), (s, s * q.uniform(1.1, 2.), s * .9), .22).ball('p', SNOW, (0, s * .78, 0), (s * .55, s * .16, s * .5), 12)
    K.at().ball('p', SNOW, (0, -.2, 0), (4.4, .8, 3.4), 14)
# помехи: ноль у шара в середине, у остальных на земле
@prop
def _snowb(K): q = rnd(3); K.ball('p', 'qsnow', (0, 0, 0), 1.0, 26); [K.ball('p', SNOW, tuple(.86 * v / np.linalg.norm(v)), q.uniform(.18, .34), 10) for v in q.normal(0, 1, (26, 3))]; [K.tube('p', 'bark', [tuple(v * .9), tuple(v * 1.25)], [.05, .015], 5) for v in [w / np.linalg.norm(w) for w in q.normal(0, 1, (4, 3))]]; [K.box('p', 'pinec', tuple(.98 * v / np.linalg.norm(v)), (.2, .1, .14), .03) for v in q.normal(0, 1, (5, 3))]
@prop
def _sman(K): sman_(K, -.1)
@prop
def _baub(K):   # ёлочный шар на цепи: качается, как колокол
    K.ball('p', 'cred', (0, 1.1, 0), 1.1, 28); [K.tube('p', 'bonegold', [(1.115 * cos(t) * cos(a), 1.1 + 1.115 * sin(a), 1.115 * sin(t) * cos(a)) for t in TT(29)], .05, 7) for a in (-.35, 0, .35)]; K.lathe('p', 'bonegold', (0, 2.1, 0), [(.34, 0), (.34, .24), (.12, .3), (.05, .32)], 14); [K.tube('p', 'bonegold', ring((0, 2.62 + i * .42, 0), .20, 'z' if i % 2 else 'x', 11), .05, 6) for i in range(17)]
@prop
def _icic(K): K.lathe('p', ICE, (0, -1.0, 0), [(0, 0), (.32, .7), (.62, 1.8), (.80, 2.6), (.55, 2.9), (0, 3.)], 9, False); [K.lathe('p', ICE, (.7 * cos(a), .4 - .3 * sin(a * 3), .7 * sin(a)), [(0, 0), (.18, .6), (.3, 1.3), (0, 1.5)], 6, False) for a in TT(6)[:-1]]; K.ball('p', SNOW, (0, 1.95, 0), (.95, .25, .95), 12)
@prop
def _spike(K): q = rnd(5); [K.at((x, -.2, z), a, 0, 0).put('p', ICE, [(w * cos(u), 0, w * sin(u)) for u in TT(7)[:-1]] + [(.1, h, 0)], [[j, (j + 1) % 6, 6] for j in range(6)], False, ref=(0, .3, 0, 1)) for x, z, a, w, h in ((0, 0, 0, .55, 2.7), (.5, .2, 1, .36, 1.9), (-.5, .1, 2, .38, 2.0), (.1, -.5, 3, .34, 1.7), (-.1, .5, 4, .32, 1.6))]; K.at().ball('p', SNOW, (0, -.05, 0), (1.2, .22, 1.), 12)
# ================= сани: верх подушки там, где SEAT в kart_look.gd; сзади две ракеты
def rockets(K, c='x_red', y=.50):
    for s in (-1, 1): K.tube('k', c, [(s * .26, y, .60), (s * .26, y, 1.0)], .085, 14).tube('k', 'bonegold', [(s * .26, y, .94), (s * .26, y, 1.03)], .092, 14, False).tube('k', 'bonegold', [(s * .26, y, .62), (s * .26, y, .68)], .092, 14, False).lathe('k', 'black', (s * .26, y - .001, 1.03), [(0, 0), (.001, 0)], 4).box('k', 'dwood', (s * .26, y - .11, .80), (.05, .12, .36), .012)
def seat_(K, m='velvetr', z=.12): K.box('k', m, (0, .41, z), (.62, .10, .50), .045, smooth=True).box('k', m, (0, .60, z + .33), (.60, .36, .12), .055, smooth=True); [K.ball('k', 'bonegold', (x, y, z + .265), .016, 8) for x in (-.16, 0, .16) for y in (.54, .66)]
def s_wood(K):   # дощатые санки с загнутым носом
    for i in range(6):
        x = (i - 2.5) * .155; K.tube('k', 'wood', [(x, .335, .95), (x, .335, -.55), (x, .37, -.80), (x, .48, -.98), (x, .66, -1.05)], .001, 4); P = [(.95, .34), (-.55, .34), (-.80, .375), (-.98, .49), (-1.04, .66)]
        for (z0, y0), (z1, y1) in zip(P, P[1:]): d = np.array((z1 - z0, y1 - y0)); l = np.hypot(*d); n_ = np.array((d[1], -d[0])) / l * .022; K.put('k', 'wood', [(x + a * .068, y + b * n_[1] * -1, z + b * n_[0] * -1) for z, y in ((z0, y0), (z1, y1)) for a in (-1, 1) for b in (-1, 1)], [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]], False, along=2)
    [K.box('k', 'dwood', (0, .30, z), (.92, .05, .10), .012) for z in (-.5, .1, .7)]; K.tube('k', 'dwood', [(-.46, .66, -1.05), (.46, .66, -1.05)], .035, 9); K.tube('k', 'cred', [(-.40, .68, -1.05), (-.36, .60, -.75), (-.20, .60, -.45)], .018, 6).tube('k', 'cred', [(.40, .68, -1.05), (.36, .60, -.75), (.20, .60, -.45)], .018, 6)
    [K.tube('k', 'dwood', [(s * .44, .36, .60), (s * .46, .60, .50), (s * .46, .62, -.12), (s * .44, .37, -.22)], .026, 8) for s in (-1, 1)]; seat_(K, 'cred'); [K.ball('k', 'bonegold', (x, .70, -1.08), .045, 10) for x in (-.3, 0, .3)]; rockets(K, 'x_teal')
def s_bob(K):   # боб: пуля с полосой
    prof = [(-1.18, .03, .06), (-1.10, .20, .15), (-.90, .34, .24), (-.55, .44, .30), (0, .47, .32), (.5, .46, .32), (.95, .38, .28)]; n = 20; V = []; M_ = []
    for z, w, h in prof:
        for j in range(n): t = j / n * 2 * pi; y = sin(t); V.append((w * np.sign(cos(t)) * abs(cos(t)) ** .8, .50 + h * y * (.62 if y > 0 else .72), z))
    F = []; mats = []
    for i in range(len(prof) - 1):
        for j in range(n):
            t = (j + .5) / n * 2 * pi; up = sin(t) > .35; zc = (prof[i][0] + prof[i + 1][0]) / 2
            if up and -.45 < zc < .5: continue   # кокпит открыт
            F.append([i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j]); mats.append('x_cream' if abs(cos(t)) < .24 or .1 < sin(t) < .30 else 'x_red')
    F.append(list(range(n))); mats.append('x_red'); F.append(list(range((len(prof) - 1) * n, len(prof) * n))); mats.append('x_red'); K.put('k', mats, V, F, True, ref=(0, .5, 0, 1)); K.put('k', 'dwood', [(v[0] * .93, .50 + (v[1] - .50) * .93, v[2] * .95) for v in V[n * 2:n * 6]], [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(3) for j in range(n) if sin((j + .5) / n * 2 * pi) < .3], True, ref=(0, .7, 0))
    K.tube('k', 'bonegold', [(s * x, y, z) for s, x, y, z in ((-1, .43, .585, .5), (-1, .455, .59, 0), (-1, .42, .58, -.55), (-1, .22, .66, -.62), (1, 0, .69, -.64), (1, .22, .66, -.62), (1, .42, .58, -.55), (1, .455, .59, 0), (1, .43, .585, .5))], .028, 8); K.lathe('k', 'x_cream', (0, .62, -.93), [(.0, .0), (.13, .0), (.13, .018), (0, .02)], 18); K.slab('k', 'black', [(-.012, .60), (.03, .60), (.03, .60), (-.012, .60)], -.9, -.9); seat_(K, 'velvetp'); rockets(K, 'x_blue')
    K.slab('k', 'x_red', [(.70, .70), (1.0, .66), (1.08, 1.0), (.92, 1.02)], -.02, .02) if 0 else None
def s_tube(K):   # ватрушка на полозьях
    C = lambda t, r=.52, y=.44: (r * .92 * cos(t), y, r * 1.55 * sin(t) - .05); n = 12
    for i in range(n): a, b = i / n * 2 * pi, (i + 1) / n * 2 * pi; K.tube('k', ('x_teal', 'x_cream', 'x_viol', 'x_cream')[i % 4], [C(t) for t in np.linspace(a, b, 5)], .185, 14, False); K.tube('k', 'bonegold', [tuple(np.array(C(a)) + .19 * (np.array((cos(q) * cos(a), sin(q), cos(q) * sin(a))))) for q in TT(13)], .014, 5)
    K.box('k', 'dwood', (0, .33, -.05), (.74, .05, 1.35), .03); [K.tube('k', 'cred', [tuple(np.array(C(t + s * .22)) + (0, .17, 0)) for s in (-1, 1)][:1] + [tuple(np.array(C(t, .60)) + (0, .24, 0))] + [tuple(np.array(C(t + .22)) + (0, .17, 0))], .024, 7) for t in (0., pi, .8, pi - .8)]; seat_(K, 'x_red'); rockets(K, 'bonegold')
    K.ball('k', 'cred', (0, .62, -.86), (.10, .07, .10), 12); [K.ball('k', 'bonegold', (s * .10, .64, -.86), .03, 8) for s in (-1, 1)]
def s_royal(K):   # расписные сани с завитком и бубенцами
    P = [(.98, .34), (-.70, .34), (-1.0, .50), (-1.08, .74), (-.98, .82), (-.72, .66), (-.30, .56), (.15, .60), (.42, .86), (.78, 1.0), (.98, .92)]
    for s in (-1, 1):
        V = [(s * (.43 + b * .03), y, z) for b in (0, 1) for z, y in P]; n = len(P); K.put('k', 'w_wine', V, [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], False); K.tube('k', 'bonegold', [(s * .46, y, z) for z, y in P[2:]], .026, 8); K.tube('k', 'bonegold', [(s * .475, .46 + .10 * sin(t) * (1 - t / 9), -.15 + .16 * cos(t) * (1 - t / 9)) for t in np.linspace(0, 8, 26)], .014, 6); K.tube('k', 'bonegold', [(s * .475, .62 + .12 * sin(t) * (1 - t / 9), .62 + .16 * cos(t) * (1 - t / 9)) for t in np.linspace(0, 8, 26)], .014, 6)
    K.box('k', 'dwood', (0, .345, .14), (.86, .05, 1.70), .012).box('k', 'w_wine', (0, .62, .97), (.86, .58, .05), .02).box('k', 'w_wine', (0, .58, -.99), (.84, .36, .05), .02).ball('k', 'bonegold', (0, .82, -1.04), .075, 12); [K.ball('k', 'bonegold', (x, .40, -1.045), .045, 10) for x in np.linspace(-.34, .34, 5)]; seat_(K, 'velvetr'); K.tube('k', 'qsnow', [(-.32, .82, .46), (0, .86, .48), (.32, .82, .46)], .07, 9); rockets(K, 'x_red', .50)
def run_(K, m, r, sh):   # пара полозьев от носа до пяток, верх стоек на 0.31
    for s in (-1, 1):
        x = s * .40; P = [(x, .60, -1.20), (x, .42, -1.32), (x, .20, -1.26), (x, r + .015, -1.02), (x, r, -.6), (x, r, .9), (x, r + .03, 1.08)]; [K.tube('k', 'cast', [(x, r, z), (x, .31, z * .97)], .026, 8).box('k', 'cast', (x, .30, z * .97), (.12, .04, .14), .012) for z in (-.62, 0, .66)]
        if sh == 0: K.tube('k', m, P, r, 9)
        else:
            for (x0, y0, z0), (x1, y1, z1) in zip(P, P[1:]): d = np.array((z1 - z0, y1 - y0)); d /= np.hypot(*d); w = .085 if sh == 1 else .018; h = .018 if sh == 1 else .055; K.put('k', m, [(x + a * w, y - b * h * d[0], z + b * h * d[1]) for z, y in ((z0, y0 + (h - r if sh == 2 else 0)), (z1, y1 + (h - r if sh == 2 else 0))) for a in (-1, 1) for b in (-1, 1)], [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]], False, along=2)
    [K.tube('k', 'cast', [(-.40, .22, z), (.40, .22, z)], .022, 8, False) for z in (-.60, .64)]
SL = dict(kb_swood=s_wood, kb_sbob=s_bob, kb_stube=s_tube, kb_sroyal=s_royal, kw_rsteel=lambda K: run_(K, 'steel', .028, 0), kw_rski=lambda K: run_(K, 'wood', .022, 1), kw_rblade=lambda K: run_(K, 'bonegold', .03, 2)); L.update(SL)
for n, f in L.items():
    if ONLY and n not in ONLY: continue
    K = Kit(SC); f(K); obs = [K.mesh(k) for k in K.g]; z = max(max(o.dimensions) for o in obs); [bake(o, max(.35, z * .10), 14) for o in obs]; write(f"{OUT}/{'h' + n if n[0] == '_' else n if n in SL else 'p_' + n}.bin", obs, False, ('warm', 'dark')); print('МОДЕЛЬ', n, sum(len(o.data.polygons) for o in obs)); [bpy.data.objects.remove(o) for o in obs]
print('ГОТОВО')

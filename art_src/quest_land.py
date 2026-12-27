# quest_land.py: дома, замок, пещеры, подземелья и кабинет ведущего для «Приключения». Лоскутная страна: крыши из ткани, пуговицы вместо окошек на фронтонах
from quest_kit import *
RF = ['qroofr', 'qroofb', 'qroofy', 'qroofg', 'qroofp']
def clothroof(K, w, d, y, h, over=.45, main=0, seed=1, rows=4, sag=.16):   # двускатная лоскутная крыша, конёк вдоль X: квадраты ткани, провис, стежки
    g = np.random.default_rng(seed); L = np.hypot(h, d / 2) ; cols = max(3, round((w + 2 * over) / .85)); W = w + 2 * over
    def P(s, u, t, k=0.): z = s * (d / 2 + over * .8) * t; yy = y + h + sag * 1.1 + .07 - (h + over * .8 * h / (d / 2)) * t - sag * sin(pi * t) - .06 * sin(pi * u) * (1 - t); return np.array((-W / 2 + W * u, yy + k, z))
    for s in (-1, 1):
        for r in range(rows):
            for c in range(cols):
                m = RF[main] if g.random() < .52 else RF[g.integers(0, 5)]; V = []; N = 4; t0, t1 = r / rows - .012, (r + 1) / rows + .012; u0, u1 = c / cols - .006, (c + 1) / cols + .006; k = .030 + .012 * ((r + c) % 2)
                for i in range(N + 1):
                    for j in range(N + 1): a, b = i / N, j / N; V.append(P(s, min(1, max(0, u0 + (u1 - u0) * a)), min(1, max(0, t0 + (t1 - t0) * b)), k + .055 * sin(pi * a) * sin(pi * b)))
                K.put('p', m, V, [[i * (N + 1) + j, i * (N + 1) + j + 1, (i + 1) * (N + 1) + j + 1, (i + 1) * (N + 1) + j] for i in range(N) for j in range(N)], True, ref=(0, y + 60, 0))
        for r in range(1, rows):
            for i in range(cols * 4): u = (i + .5) / (cols * 4); q = P(s, u, r / rows, .058); K.tube('p', 'ivory', [tuple(P(s, u, r / rows - .035, .052)), tuple(q + (0, .012, 0)), tuple(P(s, u, r / rows + .035, .052))], .011, 5)
        V = [P(s, u, t, -.03) for t in np.linspace(0, 1, 7) for u in (0, 1)]; K.put('p', 'wood', V, [[i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2] for i in range(6)], True, ref=(0, y - 60, 0))
        for u in (0, 1): K.tube('p', 'woodlight', [tuple(P(s, u, t, .0)) for t in np.linspace(0, 1, 7)], .060, 8)
        K.tube('p', 'woodlight', [tuple(P(s, 0, 1, .0)), tuple(P(s, 1, 1, .0))], .050, 8)
    K.tube('p', RF[(main + 2) % 5], [tuple(P(1, u, 0, .06)) for u in np.linspace(0, 1, 7)], .095, 10)
def gable(K, x, y, D, rh, n=6):   # фронтон сеткой
    V = [(x, y + rh * i / n, (j / n - .5) * D * (1 - i / n)) for i in range(n + 1) for j in range(n + 1)]; K.put('p', 'qwallw', V, [[i * (n + 1) + j, i * (n + 1) + j + 1, (i + 1) * (n + 1) + j + 1, (i + 1) * (n + 1) + j] for i in range(n - 1) for j in range(n)] + [[(n - 1) * (n + 1) + j, (n - 1) * (n + 1) + j + 1, n * (n + 1)] for j in range(n)], ref=(0, y, 0, 0))
def slabw(K, m, c, z, step=.45):   # гладкая коробка, кладка лежит ровно; стены в сетку, чтобы тень в углах не заливала всю стену
    c, z = np.array(c, float), np.array(z, float)
    for ax in range(3):
        u, v = [i for i in range(3) if i != ax]; a, b = max(1, int(np.ceil(z[u] / step))), max(1, int(np.ceil(z[v] / step)))
        for s in (-1, 1):
            V = []
            for i in range(a + 1):
                for j in range(b + 1): q = c.copy(); q[ax] += s * z[ax] / 2; q[u] += (i / a - .5) * z[u]; q[v] += (j / b - .5) * z[v]; V.append(tuple(q))
            K.put('p', m, V, [[i * (b + 1) + j, i * (b + 1) + j + 1, (i + 1) * (b + 1) + j + 1, (i + 1) * (b + 1) + j] for i in range(a) for j in range(b)], False, ref=(*c, 0))
def frame(K, w, d, y0, h, m='dwood', doors=(), wins=()):   # фахверк: стены, стойки, укосины
    slabw(K, 'qwallw', (0, y0 + h / 2, 0), (w, h, d)); t = .13
    for sx in (-1, 1):
        for sz in (-1, 1): K.box('p', m, (sx * w / 2, y0 + h / 2, sz * d / 2), (t * 1.5, h, t * 1.5), .025)
    for y in (y0 + .08, y0 + h - .08):
        for s in (-1, 1): K.box('p', m, (0, y, s * d / 2), (w, t * 1.1, t * 1.15), .02).box('p', m, (s * w / 2, y, 0), (t * 1.15, t * 1.1, d), .02)
    for s in (-1, 1): K.tube('p', m, [(s * w / 2 + s * .02, y0 + .1, -d / 2 + .1), (s * w / 2 + s * .02, y0 + h - .1, -d / 2 + .1 + h * .55)], .055, 6, False).tube('p', m, [(s * w / 2 + s * .02, y0 + .1, d / 2 - .1), (s * w / 2 + s * .02, y0 + h - .1, d / 2 - .1 - h * .55)], .055, 6, False)
def window(K, p, yaw, w=.7, h=.8, m='gwarm', box=True):   # окно: свет, рама, занавески, цветы
    K.at(p, yaw); K.box('p', m, (0, 0, -.035), (w, h, .03), .004).box('p', 'woodlight', (0, 0, -.06), (.05, h, .05), .01).box('p', 'woodlight', (0, 0, -.06), (w, .05, .05), .01); [K.box('p', 'woodlight', (s * w / 2, 0, -.05), (.08, h + .14, .10), .015).box('p', 'woodlight', (0, s * h / 2, -.05), (w + .16, .08, .10), .015) for s in (-1, 1)]
    if box: K.box('p', 'dwood', (0, -h / 2 - .14, -.14), (w + .1, .15, .18), .02); g = np.random.default_rng(int(abs(p[0]) * 100 + p[1] * 10)); [K.ball('p', ('cred', 'cyel', 'cpink', 'cgreen', 'cgreen')[g.integers(0, 5)], (-w / 2 + (i + .5) * w / 9, -h / 2 - .03 + g.uniform(-.02, .03), -.15 + g.uniform(-.04, .04)), .055, 8) for i in range(9)]
    K.at()
def hdoor(K, p, yaw, w=.95, h=1.75, m='dwood'):   # закрытая дверь с кованой петлёй и круглым верхом
    K.at(p, yaw); [K.box('p', m, (-w / 2 + (i + .5) * w / 5, h / 2 - (.06 if i in (0, 4) else 0), -.04), (w / 5 - .012, h - (.12 if i in (0, 4) else 0), .07), .012) for i in range(5)]; [K.box('p', 'iron', (-.05, y, -.085), (w * .8, .06, .02), .006) for y in (.35, h - .45)]; K.tube('p', 'bronze', [(w * .32 + .05 * cos(a), h * .5 + .05 * sin(a), -.10) for a in np.linspace(0, 2 * pi, 15)], .010, 6); [K.box('p', 'qwalls', (s * (w / 2 + .10), h / 2, -.03), (.17, h + .1, .14), .03) for s in (-1, 1)]; K.box('p', 'qwalls', (0, h + .12, -.03), (w + .42, .20, .16), .04).box('p', 'qwalls', (0, .04, -.22), (w + .3, .10, .36), .03); K.at()
def chimney(K, x, y, z, h=1.1): K.box('p', 'brick', (x, y, z), (.42, h, .42), .02).box('p', 'qwalls', (x, y + h / 2, z), (.52, .10, .52), .02).lathe('p', 'copper', (x, y + h / 2 + .05, z), [(.10, 0), (.12, .22), (0, .22)], 12)
def ivy(K, x, y0, y1, z, side, seed, nx=0., n=46):   # плющ по стене: лозы и листья. side: куда смотрит стена по Z, nx: по X
    g = np.random.default_rng(seed)
    for q in range(3):
        P = []; u = g.uniform(-.15, .15)
        for i in range(8): t = i / 7; u += g.uniform(-.10, .10); P.append((x + (0 if nx else u), y0 + (y1 - y0) * t * (1 - .18 * q), z + (u if nx else 0)))
        P = [(a + nx * .03, b, c + side * .03) for a, b, c in P]; K.tube('p', 'bark', P, [.030 * (1 - .8 * i / 7) for i in range(8)], 5)
        for i in range(n // 3):
            t = g.uniform(.12, 1.) * 6.99; j = int(t); a = np.array(P[j]) + (np.array(P[j + 1]) - P[j]) * (t - j); o = g.uniform(-.17, .17); a = a + (nx * .04, g.uniform(-.06, .08), side * .04) + (np.array((0, 0, o)) if nx else np.array((o, 0, 0))); r = g.uniform(.055, .095); K.ball('p', 'qroofg' if g.random() < .3 else 'qivy', tuple(a), (r * (.35 if nx else 1), r * .9, r * (1 if nx else .35)), 6)
def shutters(K, p, yaw, w=.7, h=.8, m='cblue'):   # ставни на петлях, чуть приоткрыты
    for s in (-1, 1):
        K.at(p, yaw); x = s * (w / 2 + .05 + .20); K.box('p', m, (x, 0, -.055), (.36, h + .04, .045), .012); [K.box('p', m, (x, y, -.085), (.32, .07, .03), .01) for y in (-h * .32, h * .32)]; btn(K, (x, .0, -.082), .055, 0, .2, 'ivory')
    K.at()
def stones(K, w, d, seed, y=.30):   # цоколь: камни разного размера вокруг дома
    g = np.random.default_rng(seed)
    for ax in (0, 1):
        L, D = (w, d) if ax == 0 else (d, w)
        for s in (-1, 1):
            u = -L / 2 - .1
            while u < L / 2: k = g.uniform(.24, .46); hh = g.uniform(.20, .34); c = (u + k / 2, .04 + hh / 2, s * (D / 2 + .10)); K.box('p', 'qwalls', c if ax == 0 else (c[2], c[1], c[0]), (k - .02, hh, .20) if ax == 0 else (.20, hh, k - .02), .05); u += k
    for sx in (-1, 1):
        for sz in (-1, 1): [K.box('p', 'qwalls', (sx * (w / 2 + .02), .40 + .24 * i, sz * (d / 2 + .02)), (.34 if i % 2 else .24, .21, .24 if i % 2 else .34), .05) for i in range(3)]
def bunting(K, a, b, seed, n=9):   # верёвка с флажками
    a, b = np.array(a, float), np.array(b, float); P = [a + (b - a) * t - np.array((0, .28 * sin(pi * t), 0)) for t in np.linspace(0, 1, 13)]; K.tube('p', 'coir', [tuple(q) for q in P], .012, 5)
    for i in range(n): t = (i + .5) / n * 12; j = int(t); q = P[j] + (P[j + 1] - P[j]) * (t - j); e = (b - a) / np.linalg.norm(b - a) * .095; V = [tuple(q - e), tuple(q + e), tuple(q - (0, .24, 0))]; m = RF[(i + seed) % 5]; K.put('p', m, V, [[0, 1, 2]], ref=(q[0], q[1], q[2] - 9)); K.put('p', m, [(x, y, z + .004) for x, y, z in V], [[0, 1, 2]], ref=(q[0], q[1], q[2] + 9))
def dormer(K, x, y, z, m, seed):   # слуховое окошко на крыше
    K.box('p', 'qwallw', (x, y, z + .35), (.80, .80, .9), .02); window(K, (x, y + .02, z - .09), 0, .46, .50, box=False); K.put('p', 'qwallw', [(x - .42, y + .40, z - .10), (x + .42, y + .40, z - .10), (x, y + .82, z - .10)], [[0, 1, 2]], ref=(x, y, z - 9)); btn(K, (x, y + .56, z - .11), .09, 0, 0, 'cyel')
    for s in (-1, 1): V = [(x + s * .60 * t, y + .92 - .60 * t - .05 * sin(pi * t) + k, zz) for k in (0,) for zz in (z - .30, z + .95) for t in np.linspace(0, 1, 5)]; K.put('p', RF[m], V, [[i, i + 1, i + 6, i + 5] for i in range(4)], True, ref=(x, y + 60, z)); K.put('p', 'wood', [(a, b - .04, c) for a, b, c in V], [[i, i + 1, i + 6, i + 5] for i in range(4)], True, ref=(x, y - 60, z)); K.tube('p', 'woodlight', V[:5], .045, 7)
    K.tube('p', RF[(m + 2) % 5], [(x, y + .94, z - .34), (x, y + .94, z + .95)], .06, 8)
def cosy(K, w, d, h, seed, two):   # обжитость: цоколь, ставни, плющ, навес над дверью, дрова, коврик
    g = np.random.default_rng(seed); stones(K, w, d, seed); col = ('cblue', 'cred', 'cgreen')[seed % 3]; shutters(K, (w * .27, 1.35, -d / 2), 0, m=col); shutters(K, (w / 2, 1.35, 0), -pi / 2, m=col)
    if two: [K.box('p', 'dwood', (s * (w / 2 + .10), .25 + h - .28, z), (.10, .50, .10), .02) for s in (-1, 1) for z in (-d / 2 + .1, d / 2 - .1)]
    x = -w * .20; [K.tube('p', 'dwood', [(x + s * .62, 1.72, -d / 2 - .02), (x + s * .62, 2.06, -d / 2 - .42)], .035, 7) for s in (-1, 1)]; V = [(x + u, 2.34 - .28 * t - .04 * sin(pi * t) - .03 * cos(u * 9), -d / 2 - .62 * t) for t in np.linspace(0, 1, 4) for u in np.linspace(-.78, .78, 9)]; F = [[j * 9 + i, j * 9 + i + 1, j * 9 + i + 10, j * 9 + i + 9] for j in range(3) for i in range(8)]; K.put('p', RF[(seed + 1) % 5], V, F, True, ref=(x, 60, -d / 2)); K.put('p', 'qlinen', [(a, b - .03, c) for a, b, c in V], F, True, ref=(x, -60, -d / 2)); K.tube('p', 'woodlight', V[27:], .035, 7)
    K.box('p', 'velvetr', (x, .035, -d / 2 - .72), (.80, .03, .46), .012); ivy(K, w / 2 - .16, .2, .25 + h + (.6 if two else .0), -d / 2 - .06, -1, seed); ivy(K, -w / 2 - .07, .2, .25 + h * .95, d * .22, 0, seed + 1, -1.)
    for r in range(3): [K.lathe('p', 'woodlight', (0, 0, 0), [(0, -.24), (.085, -.24), (.09, -.22), (.09, .22), (.085, .24), (0, .24)], 9) for i in range(5 - r) if K.at((w / 2 + .42, .12 + r * .155, -d / 2 + .75 + (i + r * .5) * .185), 0, 0, pi / 2)]
    K.at()
def house(w, d, h, rh, main, seed, two=False):
    def f(K):
        cosy(K, w, d, h, seed, two)
        K.box('p', 'qwalls', (0, .12, 0), (w + .22, .40, d + .22), .06); frame(K, w, d, .25, h); K.solid((0, (h + rh) / 2, 0), (w + .2, h + rh, d + .2)); y = .25 + h
        if two: frame(K, w + .45, d + .45, y, h * .82); [K.box('p', 'dwood', (x, y - .06, s * (d / 2 + .16)), (.12, .14, .4), .02) for s in (-1, 1) for x in np.linspace(-w / 2, w / 2, 5)]; [window(K, (x, y + h * .42, -d / 2 - .225), 0, .62, .72) for x in (-w * .28, w * .28)]; [window(K, (x, y + h * .42, d / 2 + .225), pi, .62, .72, box=False) for x in (0,)]; y += h * .82
        W, D = (w + .45, d + .45) if two else (w, d); [gable(K, s * W / 2, y, D, rh) for s in (-1, 1)]; [btn(K, (s * (W / 2 + .03), y + rh * .38, 0), .24, -s * pi / 2, 0, 'cred' if seed % 2 else 'cblue') for s in (-1, 1)]
        clothroof(K, W, D, y, rh, main=main, seed=seed); dormer(K, -w * .16, y + rh * .52, -D / 2 + .42, (main + 1) % 5, seed); bunting(K, (-W / 2, y - .12, -D / 2 - .42), (W / 2, y - .12, -D / 2 - .42), seed); hdoor(K, (-w * .20, .22, -d / 2), 0); window(K, (w * .27, 1.35, -d / 2), 0); window(K, (w / 2, 1.35, 0), -pi / 2); window(K, (-w / 2, 1.35, .1), pi / 2, box=False); window(K, (0, 1.35, d / 2), pi, box=False); shutters(K, (0, 1.35, d / 2), pi, m='cgreen'); chimney(K, w * .28, y + rh * .75, d * .22); lantern(K, -w * .20 + .75, 1.75, -d / 2 - .22, .5); K.tube('p', 'iron', [(-w * .20 + .75, 2.02, -d / 2), (-w * .20 + .75, 2.05, -d / 2 - .22)], .018, 6)
    return f
M['qhouse0'] = house(3.6, 3.0, 2.0, 1.6, 0, 3); M['qhouse1'] = house(3.0, 3.0, 1.9, 1.7, 1, 6, True); M['qhouse2'] = house(4.4, 3.2, 2.0, 1.8, 3, 9)
@mdl
def qtavern(K):
    house(5.6, 4.2, 2.2, 2.2, 2, 12, True)(K); K.tube('p', 'iron', [(-2.6, 3.0, -2.2), (-2.6, 3.05, -3.3)], .035, 8); [K.tube('p', 'iron', [(-2.6, 3.04, z), (-2.6, 2.86, z)], .014, 5) for z in (-2.7, -3.15)]; K.at((-2.6, 2.45, -2.92), pi / 2); K.box('p', 'woodlight', (0, 0, 0), (.80, .80, .07), .03); btn(K, (0, 0, 0), .001) if 0 else None
    K.at(); [btn(K, (-2.6 + s * .045, 2.45, -2.92), .28, -s * pi / 2, 0, 'cyel') for s in (-1, 1)]; [barrel(K, p) for p in ((2.0, 0, -2.6), (2.7, 0, -2.5))]; K.at((2.35, .0, -2.55), .2)
    K.at(); [K.solid(p, (.7, 1.2, .7)) for p in ((2.0, .5, -2.6), (2.7, .5, -2.5))]
@mdl
def qforge(K):   # кузница: навес, горн, наковальня
    [log(K, (x, -.2, z), (x, 2.3, z), .11, 'dwood', 9) for x in (-1.9, 1.9) for z in (-1.5, 1.5)]; [K.solid((x, 1.1, z), (.26, 2.4, .26)) for x in (-1.9, 1.9) for z in (-1.5, 1.5)]; clothroof(K, 3.9, 3.1, 2.25, 1.2, main=0, seed=21, rows=3); planks(K, -1.9, 1.9, -1.5, 1.5, .04)
    K.box('p', 'qwalls', (-.7, .5, .95), (1.6, 1.0, .9), .06).box('p', 'pit', (-.7, 1.0, .90), (1.1, .06, .6), .02); K.solid((-.7, .9, .95), (1.7, 1.9, 1.0)); g = np.random.default_rng(1); [K.ball('p', 'gred' if i % 2 else 'pit', (-.7 + g.uniform(-.45, .45), 1.04, .9 + g.uniform(-.24, .24)), .085, 7) for i in range(16)]; K.lathe('p', 'brick', (-.7, 1.5, 1.05), [(.70, 0), (.34, .7), (.28, 2.2), (0, 2.2)], 4, False); [K.box('p', 'qwalls', (-.7 + s * .68, 1.25, 1.1), (.2, .6, .5), .03) for s in (-1, 1)]
    log(K, (.9, -.1, -.2), (.9, .48, -.2), .24, 'bark', 12, seg=.3); K.box('p', 'iron', (.9, .55, -.2), (.34, .14, .24), .02).box('p', 'iron', (.9, .66, -.2), (.22, .12, .16), .02).box('p', 'steel', (.9, .78, -.2), (.62, .14, .24), .025).tube('p', 'steel', [(1.2, .80, -.2), (1.36, .81, -.2), (1.50, .83, -.2)], [.09, .06, .01], 10); K.solid((.9, .45, -.2), (.7, .9, .5)); barrel(K, (1.4, .04, 1.0)); [K.tube('p', 'steel', [(1.35 + .08 * i, .5, 1.0 + .05 * i), (1.30 + .16 * i, 1.35, 1.05)], .02, 6) for i in range(3)]
@mdl
def qwell(K):
    for j in range(3): [K.box('p', 'qwalls', (0, 0, 0), (.40, .24, .26), .05) for i in range(12) if K.at((.80 * cos((i + .5 * (j % 2)) / 12 * 2 * pi), .14 + j * .25, .80 * sin((i + .5 * (j % 2)) / 12 * 2 * pi)), -(i + .5 * (j % 2)) / 12 * 2 * pi + pi / 2)]
    K.at(); K.lathe('p', 'gteal', (0, .42, 0), [(0, 0), (.68, 0), (0, .01)], 24); [log(K, (s * .86, 0, 0), (s * .86, 1.9, 0), .075, 'dwood', 8) for s in (-1, 1)]; log(K, (-1.05, 1.45, 0), (1.05, 1.45, 0), .07, 'woodlight', 9); clothroof(K, 1.7, 1.2, 1.75, .7, .3, 1, 31, 2, .05); [K.tube('p', 'coir', ring((x, 1.45, 0), .085, 'x', 13) if 0 else [(x, 1.45 + .085 * cos(a), .085 * sin(a)) for a in np.linspace(0, 2 * pi, 13)], .014, 5) for x in np.arange(-.12, .13, .03)]; K.tube('p', 'coir', [(0, 1.38, .06), (0, .98, .06)], .012, 5); K.lathe('p', 'woodlight', (0, .72, .06), [(0, 0), (.12, 0), (.15, .24), (.135, .24), (.11, .03), (0, .03)], 14); K.solid((0, .5, 0), (1.7, 1.1, 1.7))
@mdl
def qstall(K):   # прилавок торговца
    [log(K, (x, -.2, z), (x, 2.2 if z > 0 else 1.95, z), .06, 'woodlight', 8) for x in (-1.3, 1.3) for z in (-.7, .7)]; K.box('p', 'wood', (0, .82, -.55), (2.7, .08, .75), .02); [K.box('p', 'woodlight', (-1.3 + (i + .5) * 2.6 / 9, .42, -.85), (2.6 / 9 - .02, .76, .05), .01) for i in range(9)]; K.solid((0, .5, -.55), (2.8, 1.0, .8)); [K.solid((x, 1.0, z), (.14, 2.0, .14)) for x in (-1.3, 1.3) for z in (-.7, .7)]; K.solid((0, 2.1, 0), (3.0, .4, 2.0))
    n = 9
    for i in range(n): x0, x1 = -1.5 + i * 3. / n, -1.5 + (i + 1) * 3. / n; V = [(x, 2.32 - .34 * t - .10 * sin(pi * t), .95 - 2.1 * t) for t in np.linspace(0, 1, 6) for x in (x0, x1)] + [(x0, 1.84, -1.16), ((x0 + x1) / 2, 1.72, -1.17), (x1, 1.84, -1.16)]; F = [[j * 2, j * 2 + 1, j * 2 + 3, j * 2 + 2] for j in range(5)] + [[10, 11, 14, 13, 12]]; m = 'ban' if i % 2 else 'qlinen'; K.put('p', m, V, F, True, ref=(0, 30, -30)); K.put('p', m, [(x, y - .012, z + .008) for x, y, z in V], F, True, ref=(0, -20, 20))
    g = np.random.default_rng(6); [K.lathe('p', ('ggreen', 'gviolet', 'gred', 'gblue')[i % 4], (-1.1 + .16 * i, .86, -.45), [(0, 0), (.055, 0), (.065, .05), (.022, .10), (.022, .15), (.03, .155), (0, .16)], 12) for i in range(5)]; [K.ball('p', ('cred', 'cgreen')[g.integers(0, 2)], (.1 + g.uniform(-.2, .2), .91 + g.uniform(0, .08), -.6 + g.uniform(-.15, .15)), .065, 9) for i in range(14)]; K.tube('p', 'woodlight', ring((.1, .90, -.6), .30, 'y', 21), .035, 7); crate(K, (1.0, 0, .3), (.55, .55, .55)); [btn(K, (.65 + .17 * i, .90, -.6), .09, .2, .9, ('cblue', 'cyel', 'cred', 'cgreen')[i]) for i in range(4)]
@mdl
def qboard(K):   # доска заданий
    [log(K, (x, -.3, 0), (x, 1.95, 0), .075, 'dwood', 8) for x in (-.95, .95)]; K.box('p', 'woodlight', (0, 1.15, 0), (1.85, 1.15, .08), .02); clothroof(K, 1.9, .6, 1.85, .35, .16, 4, 41, 1, .02); g = np.random.default_rng(8); K.solid((0, 1, 0), (2.1, 2.1, .3))
    for i in range(7): x, y = -.65 + .43 * (i % 4), 1.42 - .52 * (i // 4) ; K.at((x + g.uniform(-.04, .04), y, -.052), 0, 0, g.uniform(-.12, .12)); K.box('p', 'page', (0, 0, 0), (.32, .42, .008), .002); [K.box('p', 'pit', (g.uniform(-.02, .02), .13 - .05 * j, -.006), (.22 - .05 * (j % 3), .010, .002), .0005) for j in range(6)]; K.ball('p', ('cred', 'cblue', 'cyel')[i % 3], (0, .18, -.02), .022, 9); K.at()
@mdl
def qmill(K):   # ветряная мельница: каменный низ, шатёр, ось крыльев на (0, 4.6, -1.75)
    K.lathe('p', 'qwalls', (0, -.2, 0), [(2.0, 0), (1.9, 1.7), (1.95, 1.75), (1.95, 1.9), (1.75, 1.92)], 10, False); K.lathe('p', 'qwallw', (0, 1.7, 0), [(1.72 - .47 * i / 6, 2.6 * i / 6) for i in range(7)] + [(0, 2.6)], 30, False); [K.tube('p', 'dwood', [(1.74 * cos(a), 1.7, 1.74 * sin(a)), (1.27 * cos(a), 4.3, 1.27 * sin(a))], .07, 6, False) for a in np.arange(10) / 10 * 2 * pi]; K.lathe('p', 'dwood', (0, 4.2, 0), [(1.45, 0), (1.45, .14), (0, .16)], 10, False)
    for i in range(10): a0, a1 = i / 10 * 2 * pi, (i + 1) / 10 * 2 * pi; V = [(r * cos(a), y, r * sin(a)) for r, y in ((1.6, 4.25), (1.15, 5.0), (.6, 5.65), (.05, 6.05)) for a in (a0, (a0 + a1) / 2, a1)]; V = [(x * (1 + .03 * (k % 3 == 1)), y, z * (1 + .03 * (k % 3 == 1))) for k, (x, y, z) in enumerate(V)]; K.put('p', RF[(i * 2) % 5], V, [[j * 3 + q, j * 3 + q + 1, j * 3 + q + 4, j * 3 + q + 3] for j in range(3) for q in range(2)], True, ref=(0, 4, 0, 0))
    K.ball('p', 'cyel', (0, 6.1, 0), .12, 12); hdoor(K, (0, 0, -1.93), 0, 1.0, 1.7); window(K, (0, 3.0, -1.52), 0, .6, .7); window(K, (1.55, 2.8, 0), -pi / 2, .6, .7); K.tube('p', 'dwood', [(0, 4.6, 0), (0, 4.6, -1.75)], .13, 10); K.solid((0, 2.5, 0), (3.5, 5.4, 3.5))
@mdl
def qsails(K):   # крылья мельницы, ось Z
    K.lathe('p', 'bronze', (0, 0, 0), [(0, -.12), (.2, -.10), (.2, .10), (0, .16)], 14) if 0 else K.ball('p', 'bronze', (0, 0, -.05), (.2, .2, .14), 16)
    for i in range(4):
        K.at((0, 0, 0), 0, 0, i * pi / 2 + .2); K.box('p', 'woodlight', (0, 1.35, 0), (.10, 2.7, .08), .02); [K.box('p', 'woodlight', (.28, .6 + .42 * j, .01), (.62, .045, .04), .01) for j in range(5)]; K.box('p', 'woodlight', (.58, 1.45, .01), (.05, 1.9, .04), .01)
        for j in range(4): V = [(.06 + .5 * a, .62 + .42 * (j + b), .035 - .05 * sin(pi * a) * sin(pi * b)) for b in np.linspace(0, 1, 4) for a in np.linspace(0, 1, 4)]; F = [[q * 4 + r, q * 4 + r + 1, q * 4 + r + 5, q * 4 + r + 4] for q in range(3) for r in range(3)]; m = RF[(i + j) % 5]; K.put('p', m, V, F, True, ref=(.3, 1.4, -5)); K.put('p', m, [(x, y, z + .012) for x, y, z in V], F, True, ref=(.3, 1.4, 5))
    K.at()
@mdl
def qhay(K): K.at((0, .52, 0), 0, 0, pi / 2); K.lathe('p', 'qhay', (0, -.45, 0), [(0, 0), (.50, 0), (.54, .05), (.54, .85), (.50, .90), (0, .90)], 26); [K.tube('p', 'coir', ring((0, y, 0), .545, 'y', 27), .016, 5) for y in (-.22, .22)]; K.at(); g = np.random.default_rng(3); [K.tube('p', 'qhay', [(g.uniform(-.5, .5), .03, g.uniform(-.5, .5)), (g.uniform(-.7, .7), .05, g.uniform(-.7, .7))], .012, 4) for _ in range(16)]; K.solid((0, .5, 0), (1.0, 1.1, 1.1))
@mdl
def qscare(K):   # пугало
    log(K, (0, -.2, 0), (0, 1.9, 0), .05, 'bark', 7); log(K, (-.75, 1.35, 0), (.75, 1.35, 0), .045, 'bark', 7); K.lathe('p', 'ban', (0, .75, 0), [(.30, 0), (.26, .3), (.24, .62), (.10, .72), (0, .72)], 18, squash=.7); [K.tube('p', 'ban', [(s * .15, 1.36, 0), (s * .62, 1.35, 0)], [.13, .10], 12) for s in (-1, 1)]; [K.tube('p', 'qhay', [(s * .62, 1.35, 0), (s * .80, 1.35 + .05 * q, .04 * (q % 2))], [.03, .008], 5) for s in (-1, 1) for q in (-2, -1, 0, 1, 2)]; K.ball('p', 'qlinen', (0, 1.72, 0), (.20, .21, .19), 18); [btn(K, (s * .075, 1.76, -.175), .045, -s * .3) for s in (-1, 1)]; seam(K, [(-.09, 1.64, -.165), (0, 1.61, -.185), (.09, 1.64, -.165)], 6, .025, 'pit', (0, 0, -1))
    K.at((.02, 1.88, .0), 0, 0, -.12); K.lathe('p', 'qhay', (0, 0, 0), [(.36, -.03), (.37, -.01), (.18, .03), (.13, .20), (0, .22)], 22); K.at(); patch(K, (.08, 1.0, -.185), 0, .05, .13, 'cblue', .2); K.solid((0, 1, 0), (.4, 2, .4))
@mdl
def qwheat(K): g = np.random.default_rng(5); [(K.sway(.35, (0, 0, 0), g.random()), K.tube('p', 'qhay', [(x, 0, z), (x + dx * .4, .42, z + dz * .4), (x + dx, .80, z + dz)], [.012, .010, .008], 4), K.ball('p', 'qhay', (x + dx, .88, z + dz), (.034, .11, .034), 7)) for x, z, dx, dz in ((*g.uniform(-.5, .5, 2), *g.uniform(-.10, .10, 2)) for _ in range(22))]; K.sway()
# ---------- замок ----------
def merlon(K, x, y, z, w=.55, m='qstoneg'): K.box('p', m, (x, y + .28, z), (w, .56, .34), .04)
def blocks(K, w, h, d, m, c, seed=0, bw=.95, bh=.48, amt=.35):   # кладка: гладкая стена и выступающие камни
    g = np.random.default_rng(seed); slabw(K, m, c, (w, h, d))
    for s in (-1, 1):
        for j in range(int(h / bh)):
            for i in range(int(w / bw) + 1):
                if g.random() < amt: x = -w / 2 + (i + .5 * (j % 2)) * bw; x0, x1 = max(-w / 2 + .02, x), min(w / 2 - .02, x + bw - .04); (K.box('p', m, (c[0] + (x0 + x1) / 2, c[1] - h / 2 + (j + .5) * bh, c[2] + s * d / 2), (x1 - x0, bh - .04, .09), .03) if x1 - x0 > .2 else None)
@mdl
def qcwall(K): blocks(K, 6.0, 3.6, .9, 'qstoneg', (0, 1.6, 0), 2); [merlon(K, -2.6 + 1.04 * i, 3.4, -.28) for i in range(6)]; K.box('p', 'qstoneg', (0, 3.42, .0), (6.0, .14, 1.1), .03); K.solid((0, 1.9, 0), (6.0, 4.2, .95))
@mdl
def qctower(K):   # башня: каменный ствол, лоскутный колпак, флажок
    K.lathe('p', 'qstoneg', (0, -.3, 0), [(1.75, 0), (1.55, .6), (1.45, 4.6), (1.75, 5.1), (1.75, 5.5), (1.5, 5.5), (0, 5.5)], 16, False); g = np.random.default_rng(4)
    for j in range(9):
        for i in range(10):
            if g.random() < .34: a = (i + .5 * (j % 2)) / 10 * 2 * pi; K.at((1.50 * cos(a), .8 + j * .44, 1.50 * sin(a)), -a + pi / 2); K.box('p', 'qstoneg', (0, 0, 0), (.62, .36, .16), .04)
    K.at(); [K.box('p', 'qstoneg', (1.62 * cos(a), 5.45, 1.62 * sin(a)), (.4, .5, .4), .05) for a in np.arange(8) / 8 * 2 * pi]
    for i in range(12): a0, a1 = i / 12 * 2 * pi, (i + 1) / 12 * 2 * pi; V = [(r * cos(a), y, r * sin(a)) for r, y in ((2.0, 5.55), (1.5, 6.3), (.85, 7.3), (.30, 8.4), (.02, 9.2)) for a in (a0, (a0 + a1) / 2, a1)]; K.put('p', RF[(4, 1)[i % 2]], [(x * (1 + .035 * (k % 3 == 1)), y, z * (1 + .035 * (k % 3 == 1))) for k, (x, y, z) in enumerate(V)], [[j * 3 + q, j * 3 + q + 1, j * 3 + q + 4, j * 3 + q + 3] for j in range(4) for q in range(2)], True, ref=(0, 5, 0, 0))
    K.lathe('p', 'dwood', (0, 5.5, 0), [(0, 0), (1.98, .03), (0, .06)], 12); K.tube('p', 'bronze', [(0, 9.1, 0), (0, 10.1, 0)], .035, 7); K.ball('p', 'gold', (0, 10.1, 0), .09, 10); K.sway(.5, (0, 9.9, 0)); poly(K, 'cred', [(.03, 10.0), (.95, 9.8), (.03, 9.55)], .008, .002); K.sway(); [window(K, (1.50 * sin(a), 3.4, -1.50 * cos(a)), -a if 0 else a * -1, .45, .8, box=False) for a in (0, 2.1, 4.2)]; K.solid((0, 3, 0), (2.7, 6.5, 2.7))
@mdl
def qcgate(K):   # ворота замка: проём 3 м, решётка поднята
    [blocks(K, 1.5, 4.6, 1.5, 'qstoneg', (s * 2.25, 2.1, 0), 5 + s) for s in (-1, 1)]; [K.solid((s * 2.25, 2.2, 0), (1.5, 5, 1.5)) for s in (-1, 1)]; P = [(-3.0, 3.0), (-3.0, 4.6), (3.0, 4.6), (3.0, 3.0), (1.5, 3.0)] + [(1.5 * cos(a), 2.6 + 1.0 * sin(a)) for a in np.linspace(.35, pi - .35, 9)] + [(-1.5, 3.0)]
    for a in np.linspace(0, pi, 10): K.at((1.62 * cos(a), 2.55 + 1.25 * sin(a), 0), 0, 0, a); K.box('p', 'qstonew', (0, 0, 0), (.36, .52, 1.62), .05)
    K.at(); K.box('p', 'qstoneg', (0, 4.25, 0), (3.2, .9, 1.4), .04); [merlon(K, -2.6 + 1.04 * i, 4.66 if abs(i - 2.5) < 2 else 4.38, s * .5) for i in range(6) for s in (-1, 1)]; [K.box('p', 'iron', (-1.2 + .4 * i, 3.45, -.1), (.07, 1.0, .07), .01) for i in range(7)]; [K.lathe('p', 'iron', (-1.2 + .4 * i, 2.8, -.1), [(0, 0), (.05, .16), (0, .17)], 6) for i in range(7)]; btn(K, (0, 4.2, -.75), .42, 0, 0, 'gold'); [lantern(K, s * 2.25, 2.3, -.98, .7) for s in (-1, 1)]; [K.box('p', 'iron', (s * 2.25, 2.72, -.85), (.06, .06, .3), .01) for s in (-1, 1)]
@mdl
def qkeep(K):   # донжон: крыльцо, большая дверь, две башенки
    blocks(K, 7.0, 5.0, 5.0, 'qstoneg', (0, 2.4, 0), 9); K.solid((0, 2.6, 0), (7.2, 5.6, 5.2)); [merlon(K, -3.2 + 1.06 * i, 4.9, s * 2.4) for i in range(7) for s in (-1, 1)]; [K.box('p', 'qstoneg', (s * 3.35, 5.18, z), (.34, .56, .55), .04) for s in (-1, 1) for z in (-1.4, -.4, .6, 1.6)]; hdoor(K, (0, .32, -2.55), 0, 1.7, 2.3); [K.box('p', 'qstonew', (0, .06 + .1 * i, -2.95 + .22 * i - .2), (3.0 - .3 * i, .12, 1.3 - .3 * i), .02) for i in range(3)]
    for s in (-1, 1): window(K, (s * 2.4, 2.9, -2.52), 0, .75, 1.3, box=False); K.lathe('p', 'qstoneg', (s * 3.3, 3.2, -2.3), [(0, -.6), (.75, 0), (.80, 2.9), (.95, 3.1), (.95, 3.4), (0, 3.4)], 12, False); [K.put('p', RF[(0, 2)[i % 2]], [(s * 3.3 + r * cos(a), y, -2.3 + r * sin(a)) for r, y in ((1.15, 6.55), (.6, 7.5), (.02, 8.7)) for a in (i / 10 * 2 * pi, (i + 1) / 10 * 2 * pi)], [[0, 1, 3, 2], [2, 3, 5, 4]], True, ref=(s * 3.3, 6, -2.3, 0)) for i in range(10)]; K.ball('p', 'gold', (s * 3.3, 8.75, -2.3), .10, 10)
    btn(K, (0, 3.9, -2.6), .5, 0, 0, 'cred'); [K.put('p', 'velvetr', [(s * 1.3 + x, 3.6 - 1.6 * t - (.18 if abs(x) < .1 and t == 1 else 0), -2.62) for t in (0, 1) for x in (-.28, 0, .28)], [[0, 1, 4, 3], [1, 2, 5, 4]], True, ref=(0, 2, -30)) for s in (-1, 1)]
# ---------- природа ----------
@mdl
def qcavem(K):   # вход в пещеру: груда скал и чёрная пасть с зубами-сталактитами
    g = np.random.default_rng(12)
    for i, a in enumerate(np.linspace(-.25, pi + .25, 9)): rk = 1.15 + .25 * sin(i * 2.3); K.at((2.25 * cos(a), .2 + 2.15 * max(0, sin(a)), .4 + .25 * sin(i * 1.7)), i * 1.3); rockf(K, rk, 40 + i, 'qrockb', .8)
    for i in range(7): K.at((g.uniform(-2.6, 2.6), .1 + g.uniform(0, 1.9), 2.2 + g.uniform(-.4, .8)), i); rockf(K, 1.6, 60 + i, 'qrockb', .8)
    K.at(); K.lathe('p', 'pit', (0, 0, 0), [(0, 0)], 3) if 0 else None; V = [(1.75 * cos(a), .1 + 1.95 * sin(a), 1.15) for a in np.linspace(0, pi, 15)]; K.put('p', 'pit', V, [list(range(15))], ref=(0, 1, -9)); [tooth(K, (x, 2.35 - .28 * abs(x), -.25), .62 - .16 * abs(x), .13, (0, -1, 0), 'qrockb') for x in (-1.2, -.7, -.2, .35, .85, 1.3)]; [K.ball('p', 'gteal', (x, y, .35), .05, 8) for x, y in ((-.6, 1.2), (-.38, 1.2), (.7, .7), (.86, .7))]
    K.solid((-2.3, 1, .6), (1.7, 3, 2.6)); K.solid((2.3, 1, .6), (1.7, 3, 2.6)); K.solid((0, 1.5, 1.9), (6, 4, 1.4))
@mdl
def qsnowman(K): K.ball('p', 'qsnow', (0, .42, 0), (.55, .48, .55), 24).ball('p', 'qsnow', (0, 1.05, 0), (.38, .34, .38), 22).ball('p', 'qsnow', (0, 1.52, 0), (.27, .25, .27), 20); [btn(K, (s * .10, 1.58, -.24), .05, -s * .35) for s in (-1, 1)]; K.tube('p', 'pumpkin', [(0, 1.50, -.25), (0, 1.47, -.55)], [.05, .006], 9); [btn(K, (0, .95 + .17 * i, -.375 + .02 * abs(i - 1)), .045, 0, .1, 'cred') for i in range(3)]; [K.tube('p', 'bark', [(s * .33, 1.12, 0), (s * .62, 1.35, -.04), (s * .82, 1.40, -.05)], [.03, .022, .008], 6) for s in (-1, 1)]; K.tube('p', 'ban', ring((0, 1.32, 0), .27, 'y', 25), .065, 9).tube('p', 'ban', [(.14, 1.32, -.24), (.20, 1.10, -.36), (.20, .88, -.42)], [.06, .06, .05], 8); K.lathe('p', 'dleatd', (0, 1.70, .02), [(0, 0), (.24, 0), (.25, .03), (.19, .05), (.18, .22), (0, .24)], 20); K.solid((0, .8, 0), (1, 1.7, 1))
@mdl
def qicec(K):   # ледяные кристаллы
    g = np.random.default_rng(7)
    for i in range(9): a = i * .7 * 2; h = g.uniform(.7, 2.3) * (1 if i else 1.2); r = g.uniform(.14, .30); d = np.array((cos(a) * .32, 1, sin(a) * .32)) if i else np.array((0, 1, 0)); o = np.array((cos(a) * .38, -.1, sin(a) * .38)) * (i > 0); K.tube('p', 'qice', [tuple(o), tuple(o + d * h * .78), tuple(o + d * h)], [r, r * .92, .01], 6, False)
    K.solid((0, .8, 0), (1.2, 2, 1.2))
@mdl
def qhive(K): log(K, (0, 0, 0), (0, .55, 0), .09, 'bark', 8); K.box('p', 'woodlight', (0, .56, 0), (.62, .07, .62), .02); K.lathe('p', 'qhay', (0, .6, 0), [(.27, 0), (.32, .10), (.31, .24), (.25, .38), (.14, .50), (0, .54)], 24); [K.tube('p', 'coir', ring((0, .62 + .075 * i, 0), np.interp(.02 + .075 * i, (0, .1, .24, .38, .5), (.275, .325, .315, .255, .145)), 'y', 27), .014, 5) for i in range(6)]; K.at((0, .72, -.315), 0, -pi / 2); K.lathe('p', 'pit', (0, 0, 0), [(0, 0), (.055, 0), (0, .012)], 14); K.at(); K.solid((0, .6, 0), (.7, 1.2, .7))
@mdl
def qmono(K):   # камень с руной
    V = []; Y = (0, .7, 1.7, 2.5, 2.85); W = (.62, .60, .50, .38, .16); 
    for y, w in zip(Y, W): V += [(w * cos(a) * (1.0 + .06 * sin(a * 3 + y * 3)), y - .15, w * .52 * sin(a) + .05 * sin(y * 2)) for a in np.arange(9) / 9 * 2 * pi]
    K.put('p', 'qstoneg', V, [[i * 9 + j, i * 9 + (j + 1) % 9, i * 9 + 9 + (j + 1) % 9, i * 9 + 9 + j] for i in range(4) for j in range(9)] + [list(range(36, 45))], False); z = -.335; [K.tube('p', 'gteal', [(x0, y0, z + .03 * abs(y0 - 1.2)), (x1, y1, z + .03 * abs(y1 - 1.2))], .030, 6) for x0, y0, x1, y1 in ((0, .6, 0, 1.9), (0, 1.9, .20, 1.6), (.20, 1.6, 0, 1.35), (0, 1.0, -.20, 1.3), (-.12, .6, .12, .6))]; K.solid((0, 1.2, 0), (1.0, 2.8, .7))
@mdl
def qshrine(K):   # алтарь-напёрсток: лечит
    K.lathe('p', 'qwalls', (0, 0, 0), [(.95, 0), (.95, .16), (.75, .17), (.75, .32), (.5, .33), (0, .33)], 8, False); K.lathe('p', 'steel', (0, .33, 0), [(.40, 0), (.42, .02), (.40, .08), (.33, .62), (.26, .72), (0, .75)], 28); [K.tube('p', 'iron', ring((0, .45 + .09 * i, 0), .385 - .018 * i, 'y', 29), .010, 5) for i in range(5)]; K.tube('p', 'gteal', ring((0, .345, 0), .47, 'y', 31), .016, 6); [K.ball('p', 'gwarm', (.62 * cos(a), .43, .62 * sin(a)), (.03, .05, .03), 8).lathe('p', 'ivory', (.62 * cos(a), .32, .62 * sin(a)), [(0, 0), (.04, 0), (.036, .075), (0, .08)], 10) for a in np.arange(6) / 6 * 2 * pi]; K.solid((0, .5, 0), (1.3, 1.1, 1.3))
@mdl
def qidol(K): K.lathe('p', 'qstonew', (0, 0, 0), [(.6, 0), (.6, .3), (.45, .32), (.42, .5), (0, .5)], 8, False); K.ball('p', 'qstonew', (0, .95, 0), (.42, .50, .38), 18); [K.ball('p', 'pit', (s * .16, 1.05, -.33), (.09, .11, .05), 12).ball('p', 'gred', (s * .16, 1.05, -.375), .03, 8) for s in (-1, 1)]; K.ball('p', 'qstonew', (0, .95, -.38), (.07, .08, .07), 10); K.tube('p', 'pit', [(-.22, .78, -.33), (0, .68, -.37), (.22, .78, -.33)], .03, 7); [K.tube('p', 'qstonew', [(s * .25, 1.35, 0), (s * .45, 1.60, 0), (s * .40, 1.82, 0)], [.13, .09, .03], 8) for s in (-1, 1)]; K.solid((0, .9, 0), (1.1, 1.9, 1.0))
@mdl
def qbridge(K): [K.box('p', 'woodlight', (0, .05 + .30 * sin(pi * (i + .5) / 14), -2.1 + (i + .5) * .3), (1.7, .07, .27), .015) for i in range(14)]; [K.tube('p', 'dwood', [(s * .8, .0 + .30 * sin(pi * t), -2.1 + 4.2 * t) for t in np.linspace(0, 1, 11)], .07, 8) for s in (-1, 1)]; [log(K, (s * .84, -.1, z), (s * .84, .98 + .30 * sin(pi * (z + 2.1) / 4.2), z), .055, 'dwood', 8) for s in (-1, 1) for z in (-1.9, 0, 1.9)]; [K.tube('p', 'coir', [(s * .84, .92 + .30 * sin(pi * t) - .10 * abs(sin(pi * t * 2)), -1.9 + 3.8 * t) for t in np.linspace(0, 1, 17)], .025, 6) for s in (-1, 1)]
@mdl
def qedge(K):   # кант плитки длиной 24: деревянная рейка вровень с землёй, снизу срез: войлок, фанера
    w = 24.0; K.box('p', 'qshelfw', (0, -.24, 0), (w + .30, .56, .52), .06); [K.box('p', 'gold', (x, .045, 0), (3.2, .012, .10), .003) for x in np.linspace(-9, 9, 4)]; [K.ball('p', 'gold', (x, .04, 0), (.13, .035, .13), 14) for x in (-11.4, -6, 0, 6, 11.4)]
@mdl
def qskirt(K): w = 24.0; [K.box('p', m, (0, y, 0), (w + .5, h, .5), .04) for m, y, h in (('qroofg', -.62, .24), ('woodlight', -.95, .40), ('qshelfw', -1.34, .36), ('woodlight', -1.70, .36))]
@mdl
def qmolehill(K): g = np.random.default_rng(2); [K.ball('p', 'qrockb', (g.uniform(-.35, .35), g.uniform(0, .16), g.uniform(-.35, .35)), g.uniform(.14, .26), 8, False) for _ in range(12)]; K.ball('p', 'pit', (0, .33, -.02), (.16, .05, .16), 12)
# ---------- сундук, добыча, ключи сюжета ----------
def chestb(K, m='wood'):
    K.box('p', m, (0, .20, 0), (.76, .40, .50), .025); K.box('p', 'pit', (0, .398, 0), (.66, .01, .40), .002); [K.box('p', 'bronze', (x, .20, 0), (.06, .415, .515), .010) for x in (-.27, .27)]; K.box('p', 'bronze', (0, .03, 0), (.78, .06, .515), .012); K.box('p', 'bronze', (0, .33, -.255), (.13, .15, .03), .008).box('p', 'pit', (0, .32, -.272), (.025, .05, .006), .002); [K.tube('p', 'iron', [(s * .385, .22, -.07), (s * .43, .18, -.05), (s * .43, .18, .05), (s * .385, .22, .07)], .012, 6) for s in (-1, 1)]
def chestl(K, m='wood'):   # крышка: петля в нуле, вперёд -Z
    for i in range(6): a = i / 6 * pi, (i + 1) / 6 * pi; P = [(-.25 + .25 * cos(q), .20 * sin(q)) for q in a]; V = [(x, y, z) for x in (-.38, .38) for z, y in P]; K.put('p', m, V, [[0, 1, 3, 2]], ref=(0, 0, -.25, 0))
    [K.put('p', m, [(s * .38, .20 * sin(q), -.25 + .25 * cos(q)) for q in np.linspace(0, pi, 9)], [list(range(9))], ref=(0, 0, -.25, 0)) for s in (-1, 1)]; [K.tube('p', 'bronze', [(x, .206 * sin(q), -.25 + .256 * cos(q)) for q in np.linspace(0, pi, 13)], .024, 6, False) for x in (-.27, .27)]; K.put('p', 'pit', [(-.36, -.0, -.02), (.36, 0, -.02), (.36, 0, -.48), (-.36, 0, -.48)], [[0, 1, 2, 3]], ref=(0, -9, 0)); K.box('p', 'bronze', (0, .0, -.51), (.10, .10, .025), .006)
@mdl
def qchest_b(K): chestb(K); K.solid((0, .3, 0), (.8, .65, .55)); g = np.random.default_rng(1); [K.lathe('p', 'gold', (g.uniform(-.28, .28), .39 + g.uniform(0, .05), g.uniform(-.16, .16)), [(0, 0), (.045, 0), (.045, .012), (0, .012)], 12) for _ in range(26)]
@mdl
def qchest_l(K): chestl(K)
@mdl
def qmimic_b(K): chestb(K, 'qshelfw'); [tooth(K, (-.30 + .10 * i, .39, -.215), .11, .026, (0, 1, 0)) for i in range(7)]; [K.tube('p', 'qshelfw', [(s * .26, .06, 0), (s * .34, .0, -.05), (s * .36, -.0, -.16)], [.06, .05, .04], 9) for s in (-1, 1)]; K.tube('p', 'cpink', [(0, .40, .05), (0, .43, -.20), (.02, .30, -.36), (.05, .12, -.40), (.05, .07, -.50)], [.09, .10, .09, .075, .03], 12)
@mdl
def qmimic_h(K): chestl(K, 'qshelfw'); [tooth(K, (-.30 + .10 * i, .0, -.465), .11, .026, (0, -1, 0)) for i in range(7)]; [eye(K, (s * .14, .19, -.36), .075, white='cyel') for s in (-1, 1)]; [K.tube('p', 'pit', [(s * .05, .235, -.42), (s * .23, .29, -.36)], .016, 6) for s in (-1, 1)]
# ---------- подземелья: клетка 4 м ----------
TH = {'cave': 'qrockb', 'crypt': 'qstoneg', 'castle': 'qstonew'}
def dwall(t, arch=False):
    def f(K):
        m = TH[t]; h = 3.4; g = np.random.default_rng(len(t) + arch)
        parts = [(0, 4.0)] if not arch else [(-1.45, 1.1), (1.45, 1.1)]
        for x, w in parts:
            if t == 'cave':
                n, k = max(3, int(w / .45) + 1), 9; V = []; 
                for j in range(k):
                    for i in range(n): u, v = i / (n - 1), j / (k - 1); e = 0 if i in (0, n - 1) else 1; q = .26 * (sin(i * 2.1 + j * 1.3 + x) * .5 + g.uniform(-.5, .5)) * e; V.append((x - w / 2 + w * u, h * v, .02 + q + .35 * v ** 3 + .20 * (1 - v) ** 4))
                K.put('p', m, V, [[j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i] for j in range(k - 1) for i in range(n - 1)], False, ref=(x, h / 2, 9)); K.solid((x, h / 2, -.1), (w, h, .7))
            else:
                slabw(K, m, (x, h / 2, -.15), (w, h, .3)); K.solid((x, h / 2, -.12), (w, h, .5))
                for j in range(7):
                    for i in range(int(w / .8) + 1):
                        if g.random() < .5: x0 = x - w / 2 + (i + .5 * (j % 2)) * .8; x1 = min(x + w / 2, x0 + .77); (K.box('p', m, ((x0 + x1) / 2, .24 + j * .48, .0), (x1 - x0, .45, .10), .03) if x1 - x0 > .15 else None)
                K.box('p', m, (x, .10, .06), (w, .20, .14), .03).box('p', m, (x, h - .12, .07), (w, .22, .18), .03)
        if arch:
            for a in np.linspace(0, pi, 9): K.at((1.05 * cos(a), 2.0 + 1.0 * sin(a), -.1), 0, 0, a); K.box('p', m, (0, 0, 0), (.34, .46, .62), .05)
            K.at(); P = [(-1.95, h), (-1.95, 2.0)] + [(-1.05 * cos(a), 2.0 + 1.0 * sin(a)) for a in np.linspace(0, pi, 11)] + [(1.95, 2.0), (1.95, h)]; V = [(x, y, z) for z in (.02, -.30) for x, y in P]; n = len(P)
            for z, o in ((.02, 0), (-.30, n)): K.put('p', m, [(x, y, z) for x, y in P[2:-2]] + [(x, h, z) for x, _ in P[2:-2]], [[i, i + 1, i + 12, i + 11] for i in range(10)], ref=(0, 2.7, -.14, 0))
    return f
def dfloor(t):
    def f(K):
        m = TH[t]; g = np.random.default_rng(7); K.solid((0, -.25, 0), (4.0, .5, 4.0))
        if t == 'cave': n = 9; V = [(-2 + 4 * i / (n - 1), (0 if i in (0, n - 1) or j in (0, n - 1) else g.uniform(-.05, .06)), -2 + 4 * j / (n - 1)) for j in range(n) for i in range(n)]; K.put('p', m, V, [[j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i] for j in range(n - 1) for i in range(n - 1)], True, ref=(0, 9, 0)); [K.ball('p', m, (g.uniform(-1.8, 1.8), .02, g.uniform(-1.8, 1.8)), g.uniform(.05, .14), 7, False) for _ in range(10)]
        else:
            K.box('p', 'pit', (0, -.10, 0), (4.0, .12, 4.0), .001); s = 4 / 5
            for i in range(5):
                for j in range(5): K.box('p', m, (-2 + (i + .5) * s, -.05 + g.uniform(-.012, .012), -2 + (j + .5) * s), (s - .035, .10, s - .035), .022)
            if t == 'castle': K.box('p', 'velvetr', (0, .012, 0), (1.7, .02, 4.0), .004); [K.box('p', 'gold', (q * .78, .024, 0), (.06, .006, 4.0), .002) for q in (-1, 1)]
    return f
def dceil(t):
    def f(K):
        m = TH[t]; g = np.random.default_rng(17)
        if t == 'cave': n = 7; V = [(-2 + 4 * i / (n - 1), 3.4 + (0 if i in (0, n - 1) or j in (0, n - 1) else g.uniform(-.25, .5)), -2 + 4 * j / (n - 1)) for j in range(n) for i in range(n)]; K.put('p', m, V, [[j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i] for j in range(n - 1) for i in range(n - 1)], False, ref=(0, -40, 0)); [tooth(K, (g.uniform(-1.6, 1.6), 3.6, g.uniform(-1.6, 1.6)), g.uniform(.5, 1.1), .16, (0, -1, 0), m) for _ in range(5)]
        else: slabw(K, m, (0, 3.5, 0), (4.0, .2, 4.0)); [K.box('p', 'dwood' if t == 'castle' else m, (x, 3.30, 0), (.22, .26, 4.0), .03) for x in (-1.98, 0, 1.98)]
    return f
def dpill(t):
    def f(K):
        m = TH[t]; K.solid((0, 1.7, 0), (.62, 3.4, .62))
        if t == 'cave': K.lathe('p', m, (0, 0, 0), [(.62, -.05), (.38, .5), (.26, 1.4), (.24, 2.1), (.36, 2.8), (.70, 3.5)], 9, False)
        else: K.box('p', m, (0, .16, 0), (.72, .32, .72), .04).box('p', m, (0, 3.25, 0), (.72, .32, .72), .04); K.lathe('p', m, (0, .32, 0), [(.28, 0), (.25, .1), (.23, 1.4), (.25, 2.6), (.30, 2.76)], 14); (K.lathe('p', 'gold', (0, .40, 0), [(.27, 0), (.28, .03), (.27, .06)], 16).lathe('p', 'gold', (0, 2.92, 0), [(.27, 0), (.28, .03), (.27, .06)], 16) if t == 'castle' else [(K.at((.235 * cos(a), 2.36, .235 * sin(a)), pi / 2 - a), K.ball('p', 'bone', (0, .03, 0), (.088, .092, .095), 14).box('p', 'bone', (0, -.055, .045), (.090, .062, .075), .02), [K.ball('p', 'pit', (s * .034, .022, .078), (.024, .027, .018), 10) for s in (-1, 1)], K.ball('p', 'pit', (0, -.014, .090), (.011, .015, .010), 8), [K.box('p', 'pit', (x, -.058, .083), (.004, .040, .004), .0005) for x in (-.026, -.009, .009, .026)]) for a in (0, pi / 2, pi, 3 * pi / 2)], K.at())
    return f
for t in TH: M['qw_' + t] = dwall(t); M['qa_' + t] = dwall(t, True); M['qf_' + t] = dfloor(t); M['qc_' + t] = dceil(t); M['qp_' + t] = dpill(t)
@mdl
def qddoor(K):   # дверь подземелья в арку: петля в нуле, вправо 2.0
    w, P = 1.96, []; [K.box('p', 'dwood', ((i + .5) * w / 7, (2.0 + 1.0 * sin(np.arccos(max(-1, min(1, ((i + .5) * w / 7 - w / 2) / (w / 2 + .05)))))) / 2, 0), (w / 7 - .014, 2.0 + 1.0 * sin(np.arccos(max(-1, min(1, ((i + .5) * w / 7 - w / 2) / (w / 2 + .05)))) ) - .06, .10), .014) for i in range(7)]; [K.box('p', 'iron', (w / 2, y, 0), (w - .04, .10, .135), .014) for y in (.45, 1.75)]; [K.ball('p', 'iron', (.14 + .24 * i, y, s * .07), .028, 7) for i in range(8) for y in (.45, 1.75) for s in (-1, 1)]; [K.tube('p', 'bronze', [(w - .30 + .085 * cos(a), 1.08 + .085 * sin(a), s * .085) for a in np.linspace(0, 2 * pi, 17)], .015, 6) for s in (-1, 1)]; K.solid((w / 2, 1.4, 0), (w, 2.8, .14))
@mdl
def qexit(K):   # выход наверх: каменный портал у стены, спина в нуле, лицо в +Z
    [K.box('p', 'qwalls', (s * 1.13, .23 + .44 * i, .10), (.40 if i % 2 else .32, .42, .42 if i % 2 else .36), .04) for s in (-1, 1) for i in range(5)]; g = np.random.default_rng(6)
    [(K.at((1.13 * cos(a), 2.16 + .98 * sin(a), .10), 0, 0, a - pi / 2), K.box('p', 'qwalls', (0, 0, 0), (.36, .34, .40 + g.uniform(-.03, .05)), .04)) for a in (np.arange(9) + .5) / 9 * pi]; K.at((0, 3.16, .14)); K.box('p', 'qwalls', (0, 0, 0), (.36, .46, .50), .05).ball('p', 'gold', (0, 0, .26), (.10, .10, .04), 14); K.at()
    K.box('p', 'pit', (0, 1.45, -.06), (2.1, 2.9, .08), .01); w = 1.96; f = lambda x: 2.0 + 1.0 * sin(np.arccos(max(-1, min(1, x / (w / 2 + .05)))))
    [K.box('p', 'dwood', (x, f(x) / 2 + .10, .10), (w / 7 - .012, f(x) - .06, .09), .014) for x in ((i + .5) * w / 7 - w / 2 for i in range(7))]; [K.box('p', 'iron', (0, y, .11), (w - .06, .11, .10), .014) for y in (.55, 1.85)]; [K.ball('p', 'iron', (-.84 + .24 * i, y, .165), .028, 8) for i in range(8) for y in (.55, 1.85)]
    K.tube('p', 'bronze', [(.68 + .085 * cos(a), 1.18 + .085 * sin(a), .175) for a in np.linspace(0, 2 * pi, 21)], .015, 7).ball('p', 'bronze', (.68, 1.27, .155), .030, 10); K.box('p', 'qwalls', (0, .04, .42), (2.6, .18, .62), .04).box('p', 'qwalls', (0, -.02, .80), (2.9, .14, .50), .04)
    [K.lathe('p', 'iron', (s * 1.13, 1.95, .34), [(0, 0), (.05, .02), (.07, .10), (.06, .12), (0, .10)], 10).ball('p', 'gwarm', (s * 1.13, 2.11, .34), (.035, .065, .035), 10).tube('p', 'iron', [(s * 1.13, 1.90, .26), (s * 1.13, 1.93, .34)], .014, 6) for s in (-1, 1)]; K.solid((0, 1.6, .05), (2.6, 3.2, .4))
@mdl
def qtorch(K): K.box('p', 'iron', (0, 0, .04), (.10, .26, .05), .012).tube('p', 'iron', [(0, -.04, .06), (0, -.02, .22)], .018, 7); K.tube('p', 'dwood', [(0, -.22, .16), (0, .20, .27)], [.022, .034], 8); K.lathe('p', 'iron', (0, .20, .27), [(0, 0), (.05, 0), (.08, .09), (.06, .09), (0, .04)], 12).ball('p', 'gwarm', (0, .30, .27), (.045, .08, .045), 10)
@mdl
def qthrone(K): [K.box('p', 'qstonew', (0, .10 + .2 * i, .1 * i), (3.4 - .6 * i, .20, 2.6 - .5 * i), .03) for i in range(2)]; K.box('p', 'velvetr', (0, .82, .10), (.95, .16, .85), .05).box('p', 'gold', (0, .62, .10), (1.1, .30, .95), .04).box('p', 'gold', (0, 1.75, .58), (1.15, 2.2, .16), .05).box('p', 'velvetr', (0, 1.75, .49), (.85, 1.75, .06), .03); [K.box('p', 'gold', (s * .56, 1.05, .1), (.16, .14, .95), .04).ball('p', 'gold', (s * .56, 1.14, -.36), .11, 12).ball('p', 'cred', (s * .52, 2.95, .58), .12, 12) for s in (-1, 1)]; btn(K, (0, 2.45, .42), .26, 0, 0, 'cred', 'gold'); K.solid((0, .2, .1), (3.4, .4, 2.6)); K.solid((0, 1.6, .5), (1.2, 2.8, .5))
@mdl
def qcoffin(K): P = [(-.38, -1.0), (.38, -1.0), (.52, .45), (.30, 1.05), (-.30, 1.05), (-.52, .45)]; K.at((0, 0, 0), 0, -pi / 2); K.slab('p', 'qstoneg', P, 0, .62, .04); K.slab('p', 'qstoneg', [(x * 1.08 + .05, y * 1.05) for x, y in P], .63, .78, .04); K.at((0, .80, -.15)); K.ball('p', 'bone', (0, .02, 0), (.16, .07, .16), 12); K.at(); K.solid((0, .4, 0), (1.05, .85, 2.1))
@mdl
def qspikes(K): K.box('p', 'iron', (0, -.10, 0), (1.8, .25, 1.8), .008); [K.box('p', 'qwalls', p, s, .03) for p, s in (((0, -.09, .96), (2.08, .30, .16)), ((0, -.09, -.96), (2.08, .30, .16)), ((.96, -.09, 0), (.16, .30, 1.78)), ((-.96, -.09, 0), (.16, .30, 1.78)))]; [K.lathe('p', 'steel', (-.7 + .35 * i, .02, -.7 + .35 * j), [(.045, 0), (0, .42)], 6, False) for i in range(5) for j in range(5)]
@mdl
def qrub(K): g = np.random.default_rng(9); [K.ball('p', 'qstoneg', (g.uniform(-.9, .9) * (1 - y), y * .6, g.uniform(-.6, .6) * (1 - y)), g.uniform(.12, .30), 7, False) for y in g.uniform(0, .8, 18)]
# ---------- кабинет ведущего ----------
@mdl
def qroom(K):   # 13 x 11 x 5.2: панели, книжные полки, камин в торце +Z, балки. Дверь в -Z
    W, D, H = 13., 11., 5.2; planks(K, -W / 2, W / 2, -D / 2, D / 2, 0, 'floorwood', .32); K.solid((0, -.25, 0), (W, .5, D)); K.box('p', 'dwood', (0, H + .1, 0), (W, .2, D), .02); [K.box('p', 'dwood', (0, H - .15, z), (W, .34, .30), .04) for z in np.linspace(-4.6, 4.6, 5)]
    for s in (-1, 1): slabw(K, 'wallvio', (0, H / 2, s * (D / 2 + .1)), (W, H, .2)); slabw(K, 'wallvio', (s * (W / 2 + .1), H / 2, 0), (.2, H, D)); K.solid((0, H / 2, s * (D / 2 + .1)), (W + .5, H, .3)); K.solid((s * (W / 2 + .1), H / 2, 0), (.3, H, D + .5)); K.box('p', 'qshelfw', (0, .12, s * (D / 2 - .04)), (W, .24, .08), .02).box('p', 'qshelfw', (s * (W / 2 - .04), .12, 0), (.08, .24, D), .02).box('p', 'qshelfw', (0, H - .4, s * (D / 2 - .04)), (W, .16, .10), .02).box('p', 'qshelfw', (s * (W / 2 - .05), H - .4, 0), (.10, .16, D), .02)
    g = np.random.default_rng(11); BC = ['velvetr', 'velvetp', 'sleepb', 'qroofg', 'dleat', 'qroofy', 'qcoat', 'dleatd']
    def case(x, z, yaw, w=2.6, h=4.1):
        K.at((x, 0, z), yaw); K.box('p', 'qshelfw', (0, h / 2, .24), (w, h, .05), .01); [K.box('p', 'qshelfw', (s * w / 2, h / 2, 0), (.08, h, .5), .015) for s in (-1, 1)]; K.box('p', 'qshelfw', (0, h + .06, -.02), (w + .2, .14, .6), .03); n = 7
        for j in range(n):
            y = .12 + j * (h - .1) / n; K.box('p', 'qshelfw', (0, y, 0), (w, .05, .48), .008); u = -w / 2 + .10
            while u < w / 2 - .14:
                if g.random() < .10: K.ball('p', ('gold', 'ivory', 'gteal', 'cred')[g.integers(0, 4)], (u + .10, y + .12, -.05), .085, 12); u += .24; continue
                t = g.uniform(.05, .11); b = g.uniform(.30, .45); m = BC[g.integers(0, 8)]; K.box('p', m, (u + t / 2, y + .025 + b / 2, -.03 + g.uniform(-.03, .03)), (t - .006, b, .30), .008); [K.box('p', 'gold', (u + t / 2, y + .025 + b * q, -.185), (t - .004, .014, .02), .002) for q in ((.2, .8) if g.random() < .5 else ())]; u += t
        K.at(); K.solid((x, h / 2, z), (w + .1, h, .6) if abs(sin(yaw)) < .5 else (.6, h, w + .1))
    for z in (-3.6, -.8, 2.0): case(-W / 2 + .34, z, -pi / 2); case(W / 2 - .34, z, pi / 2)
    case(-4.6, D / 2 - .34, 0 if 0 else 0.0); case(4.6, D / 2 - .34, 0.0)
    K.box('p', 'qwalls', (0, 1.5, D / 2 - .35), (3.6, 3.0, .7), .05).box('p', 'pit', (0, .95, D / 2 - .72), (1.8, 1.5, .06), .02); [K.box('p', 'qstonew', (s * 1.25, .95, D / 2 - .80), (.42, 1.9, .30), .05) for s in (-1, 1)]; K.box('p', 'qstonew', (0, 2.0, D / 2 - .82), (3.3, .30, .45), .05).box('p', 'qwalls', (0, 4.1, D / 2 - .25), (2.6, 2.3, .5), .04); K.solid((0, 1.5, D / 2 - .4), (3.6, 3, .9)); [log(K, (-.6 + .1 * i, .25 + .12 * (i // 3), D / 2 - .95 + .12 * (i % 3)), (.6 - .1 * i, .27 + .12 * (i // 3), D / 2 - .90 + .12 * (i % 3)), .09, 'bark', 9) for i in range(5)]
    K.lathe('p', 'gold', (0, 2.15, D / 2 - .85), [(0, 0), (.14, 0), (.10, .06), (.04, .12), (.12, .26), (.14, .40), (0, .42)], 18); [K.lathe('p', 'ivory', (s * .8, 2.15, D / 2 - .85), [(0, 0), (.05, 0), (.045, .30), (0, .31)], 12).ball('p', 'gwarm', (s * .8, 2.52, D / 2 - .85), (.03, .06, .03), 8) for s in (-1, 1)]; hdoor(K, (0, 0, -D / 2 + .06), pi, 1.6, 2.6); [window(K, (s * 3.6, 2.4, -D / 2 + .05), pi, 1.6, 2.2, 'gblue', False) for s in (-1, 1)]
    K.lathe('p', 'velvetr', (0, .01, 0), [(0, 0), (4.1, 0), (4.1, .015), (0, .018)], 48); K.lathe('p', 'gold', (0, .012, 0), [(3.75, .015), (3.85, .018), (3.85, .0)], 48)
@mdl
def qtable(K):   # круглый стол R=1.55, высота .80, карта
    R = 1.55; K.lathe('p', 'qshelfw', (0, .70, 0), [(0, 0), (R - .05, 0), (R, .03), (R, .08), (R - .04, .10), (0, .10)], 48); K.lathe('p', 'qroofg', (0, .802, 0), [(0, .004), (R - .20, .004), (R - .20, 0)], 48); K.tube('p', 'gold', ring((0, .806, 0), R - .20, 'y', 49), .014, 6); K.lathe('p', 'qshelfw', (0, 0, 0), [(.62, 0), (.60, .08), (.24, .16), (.18, .35), (.26, .55), (.55, .70), (0, .70)], 24); [K.ball('p', 'gold', (.60 * cos(a), .05, .60 * sin(a)), .075, 12) for a in np.arange(4) / 4 * 2 * pi]; K.solid((0, .4, 0), (2.5, .85, 2.5)); K.at((0, .81, 0), .2); K.box('p', 'page', (0, 0, 0), (1.35, .008, 1.05), .002); C = ['qroofg', 'qroofb', 'qroofy', 'qsnow', 'qroofr', 'qroofp', 'qhay']
    for i, (x, z) in enumerate([(0, 0)] + [(.30 * cos(a), .30 * sin(a)) for a in np.arange(6) / 6 * 2 * pi + pi / 6]): K.lathe('p', C[i], (x, .004, z), [(0, .012), (.155, .012), (.165, 0)], 6, False)
    K.at(); [K.lathe('p', 'ivory', (x, .80, z), [(0, 0), (.07, 0), (.075, .02), (.045, .03), (.04, h), (0, h + .01)], 14).ball('p', 'gwarm', (x, .86 + h, z), (.022, .045, .022), 8) for x, z, h in ((1.15, .45, .20), (1.02, .66, .13), (-1.12, .52, .17))]; [K.box('p', m, (-1.0, .83 + .06 * i, -.62), (.42, .055, .30), .01) for i, m in enumerate(('velvetp', 'dleat', 'velvetr'))]
@mdl
def qchair(K): K.box('p', 'velvetr', (0, .42, 0), (.50, .10, .48), .04).box('p', 'qshelfw', (0, .35, 0), (.54, .07, .52), .02); [K.tube('p', 'qshelfw', [(sx * .23, .34, sz * .21), (sx * .25, .0, sz * .24)], [.034, .024], 8) for sx in (-1, 1) for sz in (-1, 1)]; [K.tube('p', 'qshelfw', [(s * .24, .34, .22), (s * .25, 1.0, .27)], .030, 8).ball('p', 'gold', (s * .25, 1.03, .27), .042, 10) for s in (-1, 1)]; K.box('p', 'velvetr', (0, .72, .245), (.42, .40, .05), .02).box('p', 'qshelfw', (0, .96, .265), (.50, .10, .05), .02); K.solid((0, .25, 0), (.5, .5, .5))
def ico():   # вершины и грани двадцатигранника
    p = (1 + 5 ** .5) / 2; V = [norm(v) for v in [(-1, p, 0), (1, p, 0), (-1, -p, 0), (1, -p, 0), (0, -1, p), (0, 1, p), (0, -1, -p), (0, 1, -p), (p, 0, -1), (p, 0, 1), (-p, 0, -1), (-p, 0, 1)]]
    return V, [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
@mdl
def qdie(K):   # D20 радиусом 1: грани чуть утоплены, рёбра золотые. Цифры ставит игра
    V, F = ico(); U = [np.array(v) for v in V]; E = set()
    for f in F: c = sum(U[i] for i in f) / 3; K.put('p', 'qdie', [tuple(c + (U[i] - c) * .93) for i in f], [[0, 1, 2]], ref=(0, 0, 0, 0)); [E.add(tuple(sorted((f[i], f[(i + 1) % 3])))) for i in range(3)]
    [K.tube('p', 'gold', [tuple(U[a] * .985), tuple(U[b] * .985)], .036, 7) for a, b in E]; [K.ball('p', 'gold', tuple(u * .985), .052, 9) for u in U]
# ---------- обжитая деревня и живые пещеры ----------
@mdl
def qbunt(K):   # гирлянда флажков между фонарями: 7.6 м вдоль X, концы на высоте 0
    P = [np.array((-3.8 + 7.6 * t, -.62 * sin(pi * t), 0)) for t in np.linspace(0, 1, 25)]; K.tube('p', 'coir', [tuple(q) for q in P], .016, 5)
    for i in range(19):
        t = (i + .5) / 19 * 24; j = int(t); q = P[j] + (P[j + 1] - P[j]) * (t - j); e = np.array((.15, 0, 0)); K.sway(.25, tuple(q), i * .37)
        for z, r in ((0, -9), (.006, 9)): V = [tuple(q + (u * .15 * (1 - v), -.36 * v, z + .03 * sin(3 * v + i))) for v in (0, .33, .66, 1) for u in (-1, 1)]; K.put('p', RF[i % 5], V, [[k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2] for k in range(3)], True, ref=(q[0], q[1], r))
    K.sway(); [K.ball('p', 'gwarm', tuple(P[i] - (0, .05, 0)), .045, 8) for i in range(2, 24, 4)]
@mdl
def qbed(K):   # клумба: камни кольцом, цветы-пуговицы
    g = np.random.default_rng(4); [K.box('p', 'qwalls', (0, 0, 0), (.34, .24, .22), .07) for i in range(16) if K.at((1.0 * cos(i / 16 * 2 * pi), .10, 1.0 * sin(i / 16 * 2 * pi)), -i / 16 * 2 * pi + pi / 2, g.uniform(-.1, .1))]; K.at(); K.lathe('p', 'dhay' if 0 else 'qrockb', (0, .0, 0), [(.95, .10), (.6, .22), (0, .27)], 18)
    for i in range(34):
        a, r = i * 2.39996, .86 * np.sqrt((i + .5) / 34); x, z = r * cos(a), r * sin(a); y = .27 - .14 * r; h = g.uniform(.22, .44); m = ('cred', 'cyel', 'cpink', 'cblue', 'ccream')[i % 5]; K.sway(.3, (x, y, z), g.random()); K.tube('p', 'qivy', [(x, y - .04, z), (x + .02, y + h, z)], .012, 5); [K.ball('p', m, (x + .02 + .050 * cos(b), y + h + .01, z + .050 * sin(b)), (.036, .018, .036), 7) for b in np.arange(5) / 5 * 2 * pi]; K.ball('p', 'cyel' if m != 'cyel' else 'cred', (x + .02, y + h + .02, z), .026, 7); [K.ball('p', 'qivy', (x + s * .05, y + h * .4, z), (.05, .012, .024), 6) for s in (-1, 1)]
    K.sway(); K.solid((0, .15, 0), (1.9, .4, 1.9))
@mdl
def qbench(K): [K.box('p', 'woodlight', (0, .45, -.12 + .15 * i), (1.6, .055, .13), .015) for i in range(3)]; [K.box('p', 'woodlight', (0, .70 + .17 * i, .30 + .03 * i), (1.6, .13, .05), .015) for i in range(2)]; [(K.box('p', 'iron', (s * .62, .42, .04), (.07, .04, .46), .01), K.tube('p', 'iron', [(s * .62, .42, -.16), (s * .66, .2, -.24), (s * .62, .02, -.20)], .028, 8), K.tube('p', 'iron', [(s * .62, .02, .26), (s * .62, .42, .24), (s * .62, .95, .37)], .028, 8), K.ball('p', 'gold', (s * .62, .97, .375), .045, 9)) for s in (-1, 1)]; K.box('p', 'velvetr', (-.42, .52, .02), (.44, .10, .40), .05); K.solid((0, .4, .05), (1.6, .9, .55))
@mdl
def qfence(K):   # плетень 2.4 м с горшком
    [log(K, (x, -.25, 0), (x, .95, 0), .05, 'dwood', 7) for x in (-1.15, -.4, .4, 1.15)]
    for j in range(7): K.tube('p', 'qhay' if j % 3 else 'woodlight', [(-1.25 + 2.5 * t, .10 + .105 * j + .012 * sin(t * 9 + j), .055 * sin((t * 3.2 + j) * pi)) for t in np.linspace(0, 1, 21)], .040, 6)
    K.lathe('p', 'brick', (.4, .86, 0), [(.0, .24), (.09, .24), (.13, .10), (.09, .01), (.11, 0), (.08, 0)], 14); K.solid((0, .45, 0), (2.5, 1.0, .16))
@mdl
def qglow(K):   # светящиеся кристаллы пещеры
    g = np.random.default_rng(12); [K.ball('p', 'qrockb', (g.uniform(-.55, .55), .02, g.uniform(-.35, .35)), g.uniform(.18, .32), 7, False) for _ in range(8)]
    for i in range(13):
        a = g.uniform(0, 2 * pi); r = g.uniform(.05, .5); h = g.uniform(.35, 1.35) * (1.15 - r); w = .07 + .07 * h; t = r * .75; K.at((r * cos(a), .05, r * sin(a) * .7), -a, 0, -t); K.lathe('p', ('qgcy', 'qgcy', 'qgvi')[i % 3], (0, 0, 0), [(w * .75, 0), (w, h * .62), (0, h)], 6, False)
    K.at(); K.solid((0, .5, 0), (1.1, 1.0, .8))
@mdl
def qgshroom(K):   # грибы-ночники
    g = np.random.default_rng(3)
    for x, z, h, r in ((0, 0, .85, .34), (.42, .12, .52, .22), (-.38, .10, .60, .25), (.15, -.34, .30, .15), (-.20, -.30, .24, .12), (.58, -.20, .20, .10)): K.tube('p', 'ivory', [(x, -.03, z), (x + .04, h * .5, z), (x, h, z)], [r * .26, r * .17, r * .22], 10); K.lathe('p', 'qgmu', (x, h - r * .16, z), [(0, 0), (r * .96, .0), (r, r * .10), (r * .82, r * .48), (r * .42, r * .72), (0, r * .80)], 20); [K.ball('p', 'white', (x + r * .72 * cos(b), h + r * .24, z + r * .72 * sin(b)), (r * .11, r * .09, r * .11), 7) for b in np.arange(6) / 6 * 2 * pi + h]
@mdl
def qroots(K):   # корни с потолка, начало в нуле, вниз
    g = np.random.default_rng(8)
    for i in range(9):
        x, z = g.uniform(-.8, .8), g.uniform(-.5, .5); L = g.uniform(.6, 1.7); P = [(x, .15, z)]; q = np.array((x, 0., z))
        for j in range(6): q = q + (g.uniform(-.14, .14), -L / 6, g.uniform(-.14, .14)); P.append(tuple(q))
        K.sway(.2, (x, 0, z), g.random()); K.tube('p', 'bark', P, [.07 * (1 - k / 7.5) for k in range(7)], 6)
    K.sway()

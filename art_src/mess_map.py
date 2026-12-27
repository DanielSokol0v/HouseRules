# blender -b --factory-startup -P mess_map.py -- ПАПКА [лучей] : гора «Куча мала» -> mm_<клетка>.bin, mess_col.bin, art/mess.json
import sys, os, json; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); A_ = sys.argv[sys.argv.index('--') + 1:]; OUT = A_[0]; SPP = int(A_[1]) if len(A_) > 1 else 32
import numpy as np, bpy; from numpy import pi, cos, sin; from kit import Kit, write_col; import mess_lay as M, tact_look as L
bpy.ops.wm.read_factory_settings(use_empty=True); MAT = json.load(open(HERE + '/mats.json', encoding='utf8')); SC = {k: v['scale'] for k, v in MAT.items()}
g = np.random.default_rng(77); K = Kit(SC); ST = 21.
cell = lambda x, z: f'{int(np.clip((x + 84) // ST, 0, 7))}{int(np.clip((z + 84) // ST, 0, 7))}'
L.G_ = g; L.K = K; L.cell = cell; L.J = {}; L.S = L.STYLE['factory']; At = L.At; rnd = L.rnd; pick = L.pick
COL = []; BOX = []; INFO = dict(disp=[], rings=[], movers=[], vents=[], floes=[], ducks=[], lamps=[], fire=[], camps=[], signs=[])
def tri(V, F): V = np.array(V, float); COL.append((V, [(f[0], f[1], f[2], f[3] if len(f) > 3 else f[2]) for f in F]))
def hard(a, c, z, yaw=0.):   # твёрдая коробка в осях вещи
    k = Kit(SC); k.at(a.w((0, 0, 0)), a.yaw + yaw); k.solid(c, z); COL.extend(k.col)
# ---------- шум и рельеф
def fbm(x, z, s, f, o=4):
    r = np.random.default_rng(s); y = 0; a = 1.; t = 0
    for i in range(o):
        P = r.random((64, 64)); u, v = x * f + r.random() * 64, z * f + r.random() * 64; i0, j0 = np.floor(u).astype(int), np.floor(v).astype(int); fu, fv = u - i0, v - j0; fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv); q = lambda a_, b_: P[a_ % 64, b_ % 64]; y = y + a * ((q(i0, j0) * (1 - fu) + q(i0 + 1, j0) * fu) * (1 - fv) + (q(i0, j0 + 1) * (1 - fu) + q(i0 + 1, j0 + 1) * fu) * fv); t += a; a *= .5; f *= 2
    return y / t
HS = np.array([M.hs(s) for s in np.linspace(-9, M.TOT, 4000)]); hs = lambda s: np.interp(s, np.linspace(-9, M.TOT, 4000), HS); GAPS = [(M.S1[i], M.S1[i] + q[4]) for i, q in enumerate(M.SEC) if q[4] > 0]
def height(x, z):   # -> высота, зона, насколько это дорога
    ro, th = np.hypot(x, z), np.arctan2(z, x) - M.A0; th = th % (2 * pi); n1, n2 = fbm(x, z, 5, .35, 3) - .5, fbm(x, z, 6, .35, 3) - .5; y = np.full(x.shape, np.nan); zone = np.zeros(x.shape, int); road = np.zeros(x.shape)
    CH = [np.zeros(x.shape, bool)]; T = []   # витки: внутренний край, внешний край, высота, дорога ли
    T.append((np.zeros_like(x), np.full_like(x, M.RC) + n1 * .8, np.full_like(x, M.TOP), np.ones(x.shape, bool), np.full_like(x, M.TOT)))
    for k in range(3, -2, -1):
        f = th + 2 * pi * k; s = np.interp(f, M.FI, M.SS) + np.minimum(0, f) * M.R0 + n1 * .9; ok = (f > -.16) & (f < M.F); gap = np.zeros(x.shape, bool)
        for a, b in GAPS: gap |= (s > a) & (s < b)
        r = np.interp(f, M.FI, M.RR); w = M.W + .0 * r; T.append((r - w + n2 * .7, r + w + n1 * 1.1, hs(s) - 15. * gap, ok, s)); CH.append(gap)
    CH.append(np.zeros(x.shape, bool)); T.append((np.full_like(x, 82.), np.full_like(x, 99.), np.full_like(x, -20.), np.ones(x.shape, bool), np.zeros_like(x)))
    ao, ah, as_ = T[0][1], T[0][2], T[0][4]; done = ro <= ao; y[done] = M.TOP; zone[done] = 4; road[done] = 1; strat = fbm(x * .4, z * .4, 9, .5, 3)
    for (ri, rx, h, ok, s), gap in zip(T[1:], CH[1:]):
        between = ~done & ok & (ro < ri); t = np.clip((ri - ro) / np.maximum(.3, ri - ao), 0, 1); m = 5.; q = t * m + strat * 1.5; st = np.floor(q) + np.clip((q % 1 - .35) / .45, 0, 1); f = np.clip(t * .55 + (st - strat * 1.5) / m * .45, 0, 1); f = np.where(t < .02, 0, np.where(t > .98, 1, f)); yy = h + (ah - h) * f + (fbm(x, z, 11, .22, 4) - .5) * 5.5 * np.minimum(1, 4 * t * (1 - t)); y = np.where(between, yy, y); zs = np.where(t > .5, as_, s); zone = np.where(between, np.interp(zs, ZS, ZI).round().astype(int), zone); done |= between
        band = ~done & ok & (ro <= rx); y = np.where(band, h, y); zone = np.where(band, np.interp(s, ZS, ZI).round().astype(int), zone); road = np.where(band & ~gap, 1, road); done |= band; ao, ah, as_ = np.where(ok, rx, ao), np.where(ok, h, ah), np.where(ok, s, as_)
    return y, zone, road
ZS, ZI = [], []
for i, q in enumerate(M.SEC): ZS += [M.S0[i] + .01, (M.S0[i + 1] if i + 1 < len(M.SEC) else M.TOT + 9) - .01]; ZI += [q[0], q[0]]
N = 226; X = np.linspace(-84, 84, N); gx, gz = np.meshgrid(X, X, indexing='ij'); Yh, ZO, RD = height(gx, gz); Yh = np.nan_to_num(Yh, nan=-20.)
for _ in range(3):   # скалы без гребёнки, дорога остаётся ровной
    P0 = np.pad(Yh, 1, mode='edge'); Yb = (P0[1:-1, 1:-1] * 4 + 2 * (P0[:-2, 1:-1] + P0[2:, 1:-1] + P0[1:-1, :-2] + P0[1:-1, 2:]) + P0[:-2, :-2] + P0[2:, 2:] + P0[:-2, 2:] + P0[2:, :-2]) / 16; Yh = np.where((RD > 0) | (Yh < -19), Yh, Yb)
gsx, gsz = np.gradient(Yh, X, X); stp = np.clip(np.hypot(gsx, gsz) - .8, 0, 1) * (RD < 1); q_ = lambda s: fbm(gx * .5 + Yh * .45, gz * .5 - Yh * .33, s, .9, 3) - .5
gx = gx + stp * q_(31) * .9; gz = gz + stp * q_(32) * .9
V = np.stack([gx, Yh, gz], -1); top = {0: 'm1top', 1: 'm2top', 2: 'm3top', 3: 'm4top', 4: 'm5top'}; side = {0: 'm1rock', 1: 'm2rock', 2: 'm3rock', 3: 'm4rock', 4: 'm5rock'}; B = {}
for i in range(N - 1):
    for j in range(N - 1):
        q = V[i, j], V[i, j + 1], V[i + 1, j + 1], V[i + 1, j]
        if max(p[1] for p in q) < -13.5: continue
        n = np.cross(q[2] - q[0], q[3] - q[1]); up = abs(n[1]) / (np.linalg.norm(n) + 1e-9); c = (q[0] + q[2]) / 2; z = int(ZO[i, j]); B.setdefault((cell(c[0], c[2]), top[z] if up > (.80 if z != 3 else .62) else side[z]), []).append((i, j))
id_ = lambda i, j: i * N + j; VV = V.reshape(-1, 3)
for (c, m), Q in B.items():
    F = [[id_(i, j), id_(i, j + 1), id_(i + 1, j + 1), id_(i + 1, j)] for i, j in Q]; u, inv = np.unique(np.array(F).ravel(), return_inverse=True); f = inv.reshape(-1, 4); K.at(); K.put(c, m, VV[u], f.tolist(), True, ref='keep'); tri(VV[u], f.tolist())
gy = lambda x, z: float(np.interp(z, X, [np.interp(x, X, Yh[:, j]) for j in range(N)])) if 0 else float(Yh[int(np.clip(round((x + 84) / 168 * (N - 1)), 0, N - 1)), int(np.clip(round((z + 84) / 168 * (N - 1)), 0, N - 1))])
# ---------- парящие острова
def island(p, r, h, zt='m3top', zs='m3rock', sq=1., seed=0):
    q = np.random.default_rng(seed + 5); n = 18; ph = q.uniform(0, 6, 4); rr = [r * (1 + .10 * sin(2 * t + ph[0]) + .07 * sin(3 * t + ph[1]) + .05 * sin(5 * t + ph[2])) for t in np.arange(n) / n * 2 * pi]; prof = [(0., .0), (.6, .0), (.95, -.02), (1.05, -.10), (.96, -.25), (.70, -.48), (.44, -.75), (.12, -1.), (0., -1.06)]; V_ = []
    for k, (a, b) in enumerate(prof): V_ += [(p[0] + a * rr[j] * cos(t) * (1 + .10 * sin(k * 2.1 + j)) * (1 if k else 1), p[1] + b * h * (1 + .16 * sin(j * 1.9 + k)) if k > 2 else p[1] + b * h, p[2] + a * rr[j] * sin(t) * sq) for j, t in enumerate(np.arange(n) / n * 2 * pi)]
    INFO.setdefault('hull', []).append([round(float(v), 3) for q_ in V_[n:] for v in q_])
    F = [[k * n + j, k * n + (j + 1) % n, (k + 1) * n + (j + 1) % n, (k + 1) * n + j] for k in range(len(prof) - 1) for j in range(n)]; c = cell(p[0], p[2]); K.at(); K.put(c, zt, V_, F[:2 * n], True, ref='keep'); K.put(c, zs, V_, F[2 * n:], True, ref='keep'); tri(V_, F)
P = lambda s, d=0., y=0.: M.at(s, d, y); a_ = lambda s, d=0., y=0., turn=0.: At(P(s, d, y), M.yaw(s) + turn)
def ring(p): INFO['rings'].append([round(float(v), 3) for v in p]); a = At(p, 0.); a(); a.tube('cast', [(0, .0, 0), (0, -.10, 0)], .035, 7).tube('brass', [(.17 * cos(t), -.27 + .17 * sin(t), 0) for t in np.linspace(0, 2 * pi, 17)], .032, 7)
def post(s, d, h=3.2, m='beam', arm=0.):   # столб с кольцом для верёвки
    a = a_(s, d); a(); a.tube(m, [(0, -.6, 0), (.03, h * .5, .02), (0, h, 0)], [.13, .11, .10], 9).lathe('cast', (0, h - .25, 0), [(.12, 0), (.13, .02), (.13, .14), (.12, .16)], 9); hard(a, (0, h / 2, 0), (.24, h, .24)); [a.tube('coir', [(.125 * cos(t), .7 + i * .045, .125 * sin(t)) for t in np.linspace(0, 2 * pi, 10)], .02, 5) for i in range(4)]; ring(a.w((0, h - .02, .0 if arm == 0 else arm)))
    if arm: a(); a.tube(m, [(0, h - .10, -.3), (0, h, arm)], .06, 8).tube(m, [(0, h - .9, 0), (0, h - .1, arm * .6)], .045, 7)
def mover(k, m, s, d, y, z, **q): p = P(s, d, y); INFO['movers'].append(dict(k=k, m=m, p=[round(float(v), 3) for v in p], yaw=round(M.yaw(s) + q.pop('turn', 0.), 4), size=z, **q))
# ---------- вещи
def junk(a, r, h, n=26):   # куча хлама на холмике
    c = a.w((0, 0, 0)); m = 12; V_ = [tuple(c + np.array([0, h * .72, 0]))]; [V_.append(tuple(c + np.array([r * f * cos(t) * (1 + .12 * sin(3 * t)), h * .72 * (1 - f) ** .8 * (1 if f < 1 else 0) - (.3 if f == 1 else 0), r * f * sin(t)]))) for f in (.35, .7, 1.) for t in np.arange(m) / m * 2 * pi]; F = [[0, 1 + (j + 1) % m, 1 + j] for j in range(m)] + [[1 + k * m + j, 1 + k * m + (j + 1) % m, 1 + (k + 1) * m + (j + 1) % m, 1 + (k + 1) * m + j] for k in range(2) for j in range(m)]; K.at(); K.put(a.g, 'm_junk', V_, F, True, ref='keep'); tri(V_, F)
    for i in range(n):
        t = rnd(0, 6.28); f = rnd(.05, .92) ** .7; p = c + np.array([r * f * cos(t), h * .72 * (1 - f) ** .8 - .05, r * f * sin(t)]); b = At(p, rnd(0, 6)); b.g = a.g; b((0, 0, 0), 0, rnd(-.7, .7), rnd(-.7, .7)); k = int(g.integers(9)); q = rnd(.6, 1.25)
        if k == 0: b.tube('rubber', [(.30 * q * cos(u), .1, .30 * q * sin(u)) for u in np.linspace(0, 2 * pi, 15)], .10 * q, 8)
        elif k == 1: b.tube('rusty', [(-.7 * q, 0, 0), (.7 * q, .1, 0)], .07, 9).tube('cast', [(-.7 * q, 0, 0), (-.63 * q, .01, 0)], .10, 9)
        elif k == 2: L.drum(b, .55, .8 * q, .55)
        elif k == 3: b.box(pick('w_steel', 'teal', 'cred', 'mint'), (0, .2, 0), (.8 * q, .7, .7), .06).box('dark', (0, .2, .352), (.5 * q, .42, .01), .01).lathe('cast', (0, .2, .36), [(.16, 0), (.17, .01)], 14)
        elif k == 4: L.wheel(b, (0, .1, 0), .42 * q, ax='x', n=8)
        elif k == 5: b.box('f_cor', (0, .05, 0), (1.5 * q, .04, .8), .01)
        elif k == 6: b.box('w_leaf', (0, .14, 0), (1.3 * q, .24, .6), .08).box('w_leaf', (0, .42, -.26), (1.3 * q, .5, .16), .06)
        elif k == 7: b.lathe('brass', (0, 0, 0), [(.05, 0), (.06, .3), (.05, .55), (.12, .72), (.34, .95), (.36, .96), (.12, .74)], 16)
        else: b.box('woodlight', (0, .2, 0), (.7, .5, .5), .02).box('beam', (0, .2, .255), (.62, .08, .02), .005)
def lattice(a, h, w, m='f_cor', st=1.8):   # решётчатая башня
    n = round(h / st); [a.tube(m, [(x * w / 2, -.4, z * w / 2), (x * w / 2 * .8, h, z * w / 2 * .8)], .07, 7) for x in (-1, 1) for z in (-1, 1)]
    for i in range(n):
        y0, y1 = h * i / n, h * (i + 1) / n; k0, k1 = (w / 2 * (1 - .2 * y / h) for y in (y0, y1))
        for s in (-1, 1): a.tube(m, [(-k0, y0, s * k0), (k1, y1, s * k1)], .035, 5).tube(m, [(s * k0, y0, k0), (s * k1, y1, -k1)], .035, 5).tube(m, [(-k1, y1, s * k1), (k1, y1, s * k1)], .035, 5).tube(m, [(s * k1, y1, -k1), (s * k1, y1, k1)], .035, 5)
def gearw(a, c, r, m='rusty', z=.0, t=.35):   # шестерня стоймя
    n = max(10, round(r * 9)); P_ = [(c[0] + (r if (i // 2) % 2 else r * .86) * cos(u), c[1] + (r if (i // 2) % 2 else r * .86) * sin(u)) for i, u in enumerate(np.arange(n * 2) / (n * 2) * 2 * pi)]; a.slab(m, P_, z, z + t, .03); a.slab('cast', [(c[0] + r * .62 * cos(u), c[1] + r * .62 * sin(u)) for u in np.linspace(0, 2 * pi, 25)[:-1]], z + t, z + t + .05); [a.tube(m, [(c[0], c[1], z + t + .08), (c[0] + r * .72 * cos(u), c[1] + r * .72 * sin(u), z + t + .08)], .09, 7) for u in np.arange(6) / 6 * 2 * pi]; a.tube('brass', [(c[0], c[1], z), (c[0], c[1], z + t + .22)], r * .16, 14, False)
def house(a, w, h, d=1.2, m='f_brk'):   # фасад, вросший в скалу
    a.box(m, (0, h / 2 - .5, -d / 2), (w, h + 1, d), .02); hard(a, (0, h / 2, -d / 2), (w, h, d)); a.box('f_concd', (0, h + .1, -d / 2 + .06), (w + .3, .24, d + .3), .03); [a.box('f_concd', (s * (w / 2 - .12), h / 2, .05), (.30, h, .16), .02) for s in (-1, 1)]; n = max(1, int((w - .8) // 1.5))
    for y in np.arange(1.2, h - 1.3, 2.0):
        for i in range(n): b = At(a.w(((i - (n - 1) / 2) * 1.5, y, .0)), a.yaw); b(); b.g = a.g; L.window(b, .8, 1.15, 'cast', pick('w_lit', 'w_lit', 'pane2'), (3, 3), 'f_concd')
    a()
def chimney(a, h, r=.9, m='f_brk'): a.lathe(m, (0, -2, 0), [(r, 0), (r * .72, h + 2)], 20).lathe('f_concd', (0, h - .1, 0), [(r * .72, 0), (r * .86, .1), (r * .86, .4), (r * .6, .42), (r * .55, .1)], 20); [a.lathe('n_cream', (0, h * f, 0), [(r * (1.01 - .28 * f), 0), (r * (1.01 - .28 * f), .5)], 20) for f in (.72, .86)]; INFO['vents'].append(dict(k='smoke', p=[round(float(v), 2) for v in a.w((0, h + .3, 0))]))
def lamp(s, d, h=2.7, e=.8): a = a_(s, d); a(); a.tube('cast', [(0, -.3, 0), (0, h * .5, 0), (0, h - .2, 0)], .045, 7).tube('cast', [(0, h - .22 + .25 * sin(t), .25 - .25 * cos(t)) for t in np.linspace(0, pi, 11)], .035, 7).ball('cast', (0, h - .2, 0), .06, 8).lathe('cast', (0, h - .40, .5), [(.20, 0), (.05, .18), (.03, .16), (.18, -.01)], 14).ball('bulb', (0, h - .40, .5), .08, 10).lathe('cast', (0, 0, 0), [(.16, 0), (.12, .08), (.05, .2)], 9); hard(a, (0, h / 2, 0), (.14, h, .14)); q = a.w((0, h - .55, .5)); INFO['lamps'].append([*[round(float(v), 2) for v in q], e])
def pine(p, s=1.):
    a = At(p, rnd(0, 6)); a(sc=s); a.tube('bark', [(0, -.4, 0), (0, 2.6, 0)], [.16, .04], 8)
    for i in range(5): r = 1.05 - i * .19; y = .55 + i * .50; a.lathe('pinec', (0, y, 0), [(r, 0), (r * .55, .32), (.05, .74)], 11).lathe('m4top', (0, y + .05, 0), [(r * .93, .0), (r * .62, .30), (.05, .75)], 11)
def crystal(p, h, n=5, m='m4ice'):
    for i in range(n): a = At(p, rnd(0, 6)); a((rnd(-.4, .4) * h * .4, -.2, rnd(-.4, .4) * h * .4), 0, rnd(-.45, .45), rnd(-.45, .45)); k = h * rnd(.5, 1.); a.lathe(m, (0, 0, 0), [(k * .13, 0), (k * .17, k * .55), (k * .02, k)], 6, False)
def column(a, h, r=.6, broken=False, m='m_ruin'):
    a.box(m, (0, .16, 0), (r * 2.7, .32, r * 2.7), .05); n = max(2, round(h / 1.1)); [a.lathe(m, (0, .32 + (h - .7) * i / n, 0), [(r * (.98 - .1 * i / n), 0), (r * (1. - .1 * i / n), .03), (r * (1. - .1 * i / n), (h - .7) / n - .03), (r * (.98 - .1 * i / n), (h - .7) / n)], 18) for i in range(n)]; hard(a, (0, h / 2, 0), (r * 1.9, h, r * 1.9))
    if not broken: a.box(m, (0, h - .22, 0), (r * 2.6, .34, r * 2.6), .05).box(m, (0, h - .45, 0), (r * 2.2, .16, r * 2.2), .04)
def hull(a, l=9., r=2.):   # разбитый дирижабль: ткань на шпангоутах и гондола
    n = 15; X_ = np.linspace(-1, 1, n); pr = [r * max(.05, (1 - x ** 4) ** .8) * (1 - .25 * max(0, x)) for x in X_]
    for k in range(12):
        if k in (2, 3, 7): continue
        t0, t1 = k / 12 * 2 * pi, (k + 1) / 12 * 2 * pi; V_ = [(x * l / 2, p * sin(t), p * cos(t)) for x, p in zip(X_, pr) for t in (t0, (t0 + t1) / 2, t1)]; F = [[i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3] for i in range(n - 1) for j in (0, 1)]; K.put(a.g, 'm_env' if k % 2 else 'm_env2', V_, F, True, ref='keep'); K.put(a.g, 'm_env' if k % 2 else 'm_env2', V_, [f[::-1] for f in F], True, ref='keep')
    [a.tube('beam', [(X_[i] * l / 2, pr[i] * .985 * sin(t), pr[i] * .985 * cos(t)) for t in np.linspace(0, 2 * pi, 21)], .05, 6) for i in range(1, n - 1, 2)]; [a.tube('beam', [(x * l / 2, p * .97 * sin(t), p * .97 * cos(t)) for x, p in zip(X_, pr)], .045, 6) for t in np.arange(6) / 6 * 2 * pi + .2]
    for s in (-1, 1): a.slab('m_hull', [(-l / 2 - .9, s * r * .2), (-l / 2 + .9, s * r * .2), (-l / 2 + .4, s * r * 1.25), (-l / 2 - 1.1, s * r * 1.25)][::s], -.05, .05)
def prop(a, c, r, n=4, m='brass'): a.lathe('cast', (c[0], c[1], c[2]), [(.14, -.1), (.16, .1)], 12); [a.tube(m, [(c[0], c[1], c[2]), (c[0] + r * cos(t), c[1] + r * sin(t), c[2])], [.10, .20], 6) for t in np.arange(n) / n * 2 * pi]
# ---------- расстановка: уступы и препятствия
ic = {i: q[3] for i, q in enumerate(M.SEC)}
for i, (z, l, up, kind, gl, gu) in enumerate(M.SEC):
    s0, s1 = M.S0[i], M.S1[i]; m = s0 + l / 2; IN, EX = -M.W + 1.0, M.W - .7
    INFO['disp'].append([*[round(float(v), 3) for v in P(s1 - 4.2, IN + .3)], round(M.yaw(s1 - 4.2), 3), i])
    if i % 2 == 0 or i == 17: INFO['camps'].append([*[round(float(v), 3) for v in P(s0 + 2.6, IN + 1.2)], round(M.yaw(s0 + 2.6), 3), i])
    for d in np.arange(s0 + 1.5, s1 - .5, 2.6):   # край уступа: у каждой зоны своя кромка
        a = a_(d, M.W + .1 + rnd(-.1, .2)); a()
        if rnd(0, 1) < .45: continue
        if z == 0: a.tube('rubber', [(.30 * cos(t), .02, .30 * sin(t)) for t in np.linspace(0, 2 * pi, 15)], .11, 8)
        elif z == 1: [a.tube('cast', [(x, -.2, 0), (x, .8, 0)], .035, 6) for x in (-.6, .6)]; a.tube('f_haz', [(-.7, .78, 0), (.7, .78, 0)], .04, 7).tube('cast', [(-.7, .42, 0), (.7, .42, 0)], .025, 6)
        elif z == 2: [a((x, 0, rnd(-.2, .2))).tube('leafd', [(0, 0, 0), (rnd(-.1, .1), .25, rnd(-.1, .1)), (rnd(-.25, .25), .4, .1)], [.02, .014, .004], 4).ball(pick('cyel', 'cpink', 'white'), (0, .3, 0), .05, 7) for x in np.linspace(-.8, .8, 6)]
        elif z == 3: crystal(P(d, M.W + .1), rnd(.5, 1.1), 3)
        else: a((0, 0, 0), rnd(-.2, .2), 0, rnd(-.1, .1)).box('m_ruin', (0, .14, 0), (1.3, .5, .5), .07)
    if z == 0:
        junk(a_(s0 + 6.0, IN - .9), 1.9, rnd(2.2, 3.2)); junk(a_(s1 - 7.6, IN - 1.2), 1.7, 2.2, 18); [L.lorry, lambda a, *w: L.wagon(a, *w), L.boiler, lambda a, *w: L.gears(a, 1.8, 1.4, 1.)][i](a_(s0 + 9.2, IN - .2, 0, pi / 2 if i < 2 else 0)(), 1.6, 1.7, 3.0); hard(a_(s0 + 9.2, IN - .2, 0, pi / 2 if i < 2 else 0), (0, .8, 0), (1.6, 1.6, 2.6)); lamp(s0 + 4.2, EX - .1, 2.6)
        if i in (0, 2): a = a_(s0 + 7.5, -M.W - 2.5, 0); a(); lattice(a, 9, 1.8); a.tube('f_cor', [(-1, 9.2, 0), (2, 9.4, 5.5)], .10, 7); a.tube('cast', [(2, 9.4, 5.5), (2, 6.5, 5.5)], .03, 5); L.wheel(a, (2, 6.2, 5.5), .4, ax='x')
    elif z == 1:
        house(a_(s0 + 4.6, -M.W + .2), 4.6, rnd(4.8, 7.)); house(a_(s1 - 7.2, -M.W + .1), 3.2, rnd(6.5, 9.), 1.4, pick('f_brk', 'f_conc')); a = a_(s0 + 7.6, -M.W - .4); a(); gearw(a, (0, 3.6), rnd(1.5, 2.1)); chimney(a_(m, -M.W - 3.2)(), rnd(9, 13)); lamp(s0 + 2.2, EX); lamp(s1 - 2.4, EX, e=.6); a = a_(m, -M.W + .5); a(); L.pipe(a, [(-5, .5, 0), (-2, .5, 0), (-2, 2.8, 0), (3, 2.8, 0), (3, .5, 0)], .11, 'copper')
        a = a_(s1 - 9.6, IN + .2)(); L.barrel(a, .7, .95, .7); hard(a, (0, .47, 0), (.6, .95, .6))
    elif z == 2:
        for k in range(3):
            t = a_(s0 + 3 + k * 3.6, -M.W - .3 + rnd(-.5, .3)); t(sc=rnd(.8, 1.2)); t.tube('bark', [(0, -.4, 0), (.1, 1.1, 0), (0, 2.1, .1)], [.18, .13, .08], 8); [t.ball(pick('leafy', 'leafd'), (rnd(-.7, .7), 2.2 + rnd(-.3, .7), rnd(-.6, .6)), rnd(.55, .9), 12) for _ in range(5)]
        if i in (8, 10): a = At(P(m, -M.W - 3.5, 3.2), M.yaw(m) + .3); a(roll=.18, pitch=.2); hull(a, 10., 2.1)
        else: a = a_(m, -M.W - 1.2); a(); a.lathe('planks' if 0 else 'n_cream', (0, -1, 0), [(1.3, 0), (.8, 5.2)], 12).lathe('qroofr', (0, 4.2, 0), [(1.1, 0), (.05, 1.4)], 12); prop(a, (0, 4.0, 1.3), 2.4, 4, 'sail'); hard(a, (0, 2, 0), (2., 5, 2.))
        lamp(s1 - 2.2, EX, 2.2)
    elif z == 3:
        [pine(P(s0 + 2 + k * 3.1, -M.W - .2 + rnd(-.6, .2)), rnd(.8, 1.3)) for k in range(4)]; crystal(P(s1 - 6.6, IN - .6), 2.4, 7); a = a_(s0 + 6.5, IN - .4)(); L.sacks(a, 1.2, .6, .6) if 0 else None; lamp(s0 + 2.4, EX, 2.4)
        if i == 13: a = a_(m, -M.W - 1.); a(); [a.tube('m4ice', [(-2.6 + .25 * k, -.4, 0), (-2.2 + .2 * k, 3.2 + .3 * k, 0), (0, 4.8 + .3 * k, 0), (2.2 - .2 * k, 3.2 + .3 * k, 0), (2.6 - .25 * k, -.4, 0)], .42 - .08 * k, 9) for k in range(2)]
    else:
        for k in range(3): column(a_(s0 + 2.2 + k * 3.6, IN - .35)(), rnd(2.4, 5.4), .5, k != 1)
        a = a_(s0 + 5.8, -M.W + .15); a(); L.banner(a, 1.3, 2.6, 'w_plum', 'brass', 'face', 'gold', 3.6); b = a_(s1 - 2.0, EX - .1)(); L.brazier(b, .7, 1.0, .7); hard(b, (0, .4, 0), (.5, .9, .5)); q = b.w((0, .95, 0)); INFO['fire'].append([*[round(float(v), 2) for v in q], .9]); INFO['lamps'].append([*[round(float(v), 2) for v in b.w((0, 1.5, 0))], .9])
    # --- препятствия
    e = s1 + gl; y1 = M.H1[i]; y2 = y1 + gu; mid = s1 + gl / 2
    rel = lambda y, s: y - M.hs(s)   # точка на своей высоте независимо от уклона дороги
    if kind == 'gap': post(s1 - .8, EX - .6, 3.4); post(e + .9, EX - .6, 3.4)
    elif kind == 'wall': post(e + 1.0, 1.2, 1.5); [(L.crate(a_(s1 - 1.6, d_)(), .9, .9, .9), hard(a_(s1 - 1.6, d_), (0, .45, 0), (.9, .9, .9))) for d_ in (-2.6,)]
    elif kind == 'car':   # посреди провала ржавый фургон на столбе из покрышек
        a = a_(mid, .2, rel(y1 - .55, mid)); a(); [a.tube('rubber', [(.62 * cos(t) + .05 * sin(k * 2.), -.35 - k * .42, .62 * sin(t)) for t in np.linspace(0, 2 * pi, 17)], .23, 9) for k in range(26)]; hard(a, (0, -5, 0), (1.3, 9.6, 1.3)); L.lorry(a((0, -.16, 0)), 1.7, 1.6, 2.9); hard(a, (0, .62, 0), (1.7, 1.55, 2.9)); post(e + .9, EX - .6, 3.2)
    elif kind == 'crane': mover('swing', 'm_box', mid - .3, .0, rel(y1 + 1.4, mid - .3), [2.6, 1.5, 1.6], amp=[0, 1.9, 0], per=9., wait=.25); post(e + 1.0, -1.4, 1.6); a = a_(mid, -M.W - 1.2, rel(y1, mid)); a(); lattice(a, 11, 1.6); a.tube('f_haz', [(0, 11, -1), (0, 11.2, 5.6)], .14, 7); INFO['ropes'] = INFO.get('ropes', []) + [[*[round(float(v), 2) for v in a.w((0, 11.1, 5.4))], len(INFO['movers']) - 1]]
    elif kind == 'gears': mover('spin', 'm_gear', s1 + 2.9, .3, rel(y1 - .15, s1 + 2.9), [4.4, .4, 4.4], rate=.42); mover('spin', 'm_gear', s1 + 7.2, -.5, rel(y1 + .45, s1 + 7.2), [4.4, .4, 4.4], rate=-.42); [a_(q, w_, rel(y1 + dy, q))().tube('cast', [(0, -9, 0), (0, 0, 0)], .32, 12) for q, w_, dy in ((s1 + 2.9, .3, -.3), (s1 + 7.2, -.5, .25))]
    elif kind == 'lift':
        mover('lift', 'm_lift', mid - .4, .3, rel(y1 + .02, mid - .4), [3.0, .22, 3.0], up=round(gu + .1, 2), need='power', sock=[round(float(v), 3) for v in P(s1 - 1.6, EX - .9)]); a = a_(mid - .4, .3, rel(y1, mid - .4)); a(); [a.tube('cast', [(x * 1.75, -7, z_ * 1.75), (x * 1.75, gu + 3.4, z_ * 1.75)], .10, 8) for x in (-1, 1) for z_ in (-1, 1)]; [a.tube('cast', [(-1.75, gu + 3.4, z_ * 1.75), (1.75, gu + 3.4, z_ * 1.75)], .08, 7).tube('cast', [(z_ * 1.75, gu + 3.4, -1.75), (z_ * 1.75, gu + 3.4, 1.75)], .08, 7) for z_ in (-1, 1)]; gearw(a, (0, gu + 3.6), .8, 'brass', -.2, .2)
        island(P(mid + .2, -3.6, rel(y1 + 2.7, mid)), 1.5, 2.6, 'm2top', 'm2rock', seed=3)   # полка для тех, кто лезет сам
    elif kind == 'steam': [(INFO['vents'].append(dict(k='steam', p=[round(float(v), 3) for v in P(q, d_, rel(y1 - .2, q))], v=9.5, on=1.6, off=2.6, ph=ph)), L.At(P(q, d_, rel(y1 - .25, q)), M.yaw(q))().lathe('cast', (0, -9, 0), [(.7, 0), (.7, 8.7), (.95, 8.8), (.95, 9.), (.6, 9.02)], 18), hard(At(P(q, d_, rel(y1 - .25, q)), M.yaw(q)), (0, -4.5, 0), (1.6, 9, 1.6))) for q, d_, ph in ((s1 + 2.9, .6, 0.), (s1 + 7.0, -.6, 1.4))]
    elif kind == 'draw': mover('draw', 'm_draw', s1 + .1, 0., rel(y1 - .1, s1 + .1), [gl + .5, .24, 2.4], rise=1.25, crank=[round(float(v), 3) for v in P(s1 - 1.8, EX - .8)], plate=[round(float(v), 3) for v in P(s1 - 3.4, .6)]); post(e + .9, EX - .6, 3.2)
    elif kind == 'updraft': island(P(mid, .2, rel(y1 + 1.6, mid)), 1.7, 3., seed=8); INFO['vents'].append(dict(k='wind', p=[round(float(v), 3) for v in P(s1 + 1.6, .4, rel(y1 - 6, s1 + 1.6))], r=1.7, h=14., v=7., on=5., off=3.5, ph=0.)); INFO['vents'].append(dict(k='wind', p=[round(float(v), 3) for v in P(e - 1.6, -.2, rel(y1 - 6, e - 1.6))], r=1.7, h=17., v=8., on=5., off=3.5, ph=4.))
    elif kind == 'swing': island(P(s1 + 3.4, .8, rel(y1 + .2, s1 + 3.4)), 1.5, 3., seed=9); mover('pend', 'm_plat', s1 + 8.4, .2, rel(y1 + .7, s1 + 8.4), [2.4, .2, 2.4], amp=[2.4, 0, 0], per=6.5, wait=0.); p = P(s1 + 8.4, .2, rel(y1 + 9., s1 + 8.4)); island(p, 1.7, 2.4, seed=10); post(s1 - .9, 1.6, 3.2); post(e + .9, 1.6, 3.2)
    elif kind == 'ship': mover('sail', 'm_ship', mid, .2, rel(y1 + .95, mid), [4.6, .5, 2.4], amp=[4.5, .95, 0], per=17., wait=.18); island(P(mid, -4.4, rel(y1 + 1., mid)), 1.4, 3., seed=12)
    elif kind == 'wind': island(P(s1 + 3., -1.0, rel(y1 + .6, s1 + 3.)), 1.3, 2.6, seed=13); island(P(s1 + 6.6, 1.2, rel(y1 + 1.7, s1 + 6.6)), 1.3, 2.6, seed=14); INFO['vents'].append(dict(k='gust', p=[round(float(v), 3) for v in P(mid, 0, rel(y1 + 1, mid))], r=6., v=4.2, on=2.4, off=4., ph=0., dir=[round(float(v), 3) for v in (P(mid, 1.) - P(mid, 0.)) * [1, 0, 1]])); post(e + .9, 1.6, 3.2)
    elif kind in ('crack', 'floe'):
        for k, q in enumerate(np.arange(s1 + .9, e - .3, 1.85)): d_ = (.2 if kind == 'crack' else (-1.1 if k % 2 else 1.1)); INFO['floes'].append([*[round(float(v), 3) for v in P(q, d_, rel(y1 + gu * (q - s1) / gl - .32, q))], round(M.yaw(q), 3), 1.0 if kind == 'crack' else 1.15])
        crystal(P(s1 - .3, -M.W + .6), 1.8, 5); crystal(P(e + .4, -M.W + .6), 1.8, 5); post(e + 1., 1.8, 3.)
    elif kind == 'icewall': island(P(s1 - .3, -1.7, rel(y1 + 1.3, s1)), 1.1, 1.8, 'm4ice', 'm4rock', seed=21); island(P(s1 - .2, 1.2, rel(y1 + 2.7, s1)), 1.0, 1.6, 'm4ice', 'm4rock', seed=22); post(e + 1., .4, 1.5)
    elif kind == 'pillars': [mover('pump', 'm_pillar', s1 + 1.7 + k * 2.55, (-.7 if k % 2 else .7), rel(y1 + gu * k / 4 - .1, s1 + 1.7 + k * 2.55), [1.7, 8., 1.7], amp=[0, 1.7, 0], per=8., wait=.3, ph=k * 1.9) for k in range(4)]
    elif kind == 'hammer': [a_(s1 - 2.9 + k * 1.5, d_)().box('m_ruin', (0, h_ / 2 - .4, 0), (1.5, h_ + .8, 1.4), .08) and hard(a_(s1 - 2.9 + k * 1.5, d_), (0, h_ / 2 - .4, 0), (1.5, h_ + .8, 1.4)) for k, (d_, h_) in enumerate(((2.6, 1.1), (2.4, 2.4)))]; mover('ham', 'm_hammer', s1 - 1.6, .2, 7.6, [.9, .9, 1.4], arm=6.2, amp=.95, per=4.6); post(e + 1., -1.6, 1.5); a = a_(s1 - 1.6, 0); a(); [a.box('m_ruin', (0, 3.9, q), (.9, 8.4, .9), .08) for q in (-3.9, 4.1)]; a.box('m_ruin', (0, 7.9, 0), (1., .8, 9.2), .08); [hard(a, (0, 3.9, q), (.9, 8.4, .9)) for q in (-3.9, 4.1)]
# ---------- вершина: арка с колоколом, кругом колонны
c = At((0, M.TOP, 0), 0.); c(); [column(At((5.2 * cos(t), M.TOP, 5.2 * sin(t)), -t)(), 3.4 if k % 2 else 2.2, .42, k % 2 == 0) for k, t in enumerate(np.arange(7) / 7 * 2 * pi)]; c(); [c.box('m_ruin', (s * 1.7, 2.1, 0), (.8, 4.2, .8), .06) for s in (-1, 1)]; [hard(c, (s * 1.7, 2.1, 0), (.8, 4.2, .8)) for s in (-1, 1)]; c.tube('m_ruin', [(1.9 * cos(t), 4.2 + 1.3 * sin(t), 0) for t in np.linspace(0, pi, 13)], .42, 8, False); c.box('m5top', (0, .10, 0), (4.6, .2, 3.), .04); hard(c, (0, .1, 0), (4.6, .2, 3.)); INFO['bell'] = [0, round(M.TOP + 4.3, 2), 0]
[island(P(q, d_, y_), r_, h_, zt, zs, seed=int(q)) for q, d_, y_, r_, h_, zt, zs in ((190, 15, 5, 3.2, 5, 'm3top', 'm3rock'), (205, 22, -3, 4.2, 7, 'm3top', 'm3rock'), (225, 17, 8, 2.6, 4, 'm3top', 'm3rock'), (240, 24, 1, 3.8, 6, 'm3top', 'm3rock'), (262, 20, 9, 3., 5, 'm4top', 'm4rock'))]
for q, d_ in ((21, -3.0), (66, 3.6), (128, -3.4), (196, 3.2), (251, -3.3), (300, 3.4)): INFO['ducks'].append([round(float(v), 3) for v in P(q, d_, .1)])   # спрятанные уточки
# толстая дорога: поверхность из треугольников тонкие доски пропускает, а выпуклые плиты нет
INFO['slab'] = []
for i, q in enumerate(M.SEC):
    n = max(1, round(q[1] / 1.25)); S_ = np.linspace(M.S0[i] - (.1 if i else .0), M.S1[i], n + 1)
    for a, b in zip(S_[:-1], S_[1:]): INFO['slab'].append([round(float(v), 3) for s, d in ((a, -M.W), (a, M.W - .35), (b, M.W - .35), (b, -M.W)) for v in M.at(s, d, -.012)])
INFO.update(ledge=[[round(M.S0[i], 2), round(M.S1[i], 2), M.SEC[i][0], *[round(float(v), 2) for v in P((M.S0[i] + M.S1[i]) / 2)], *[round(float(v), 2) for v in P(M.S0[i] + 3)], round(M.yaw(M.S0[i] + 3), 3)] for i in range(len(M.SEC))], zones=M.ZN, top=M.TOP, kinds=[q[3] for q in M.SEC])
for k_ in ('fire',): INFO[k_] += [q for q in L.INFO.get(k_, [])]
json.dump(INFO, open(f'{HERE}/../art/mess.json', 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':')); K.col = COL; write_col(f'{OUT}/mess_col.bin', K)
import vlight; vlight.light(K, MAT, SC, L.AIR('5a8ad8', 'e8c8a8', 1.15, ([.55, .62, -.55], 'ffe2b0', 2.6), 'ffc68c'), INFO['lamps'], SPP, OUT, 'mm'); print('ГОТОВО')

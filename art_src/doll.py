# doll.py: набор для девушек кодом (призраки гонок, горничные холла). Поле расстояний для тела, головы, кистей и одежды, отдельные сетки для
# прядей, глаз и украшений, запекание в одну текстуру. Как пользоваться: girls.py. Оси Godot: Y вверх, лицо в -Z. Всё симметричное считается по |x|.
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
_s = open(HERE + '/animals.py', encoding='utf8').read(); exec(_s[:_s.index('class Carved(Body)')])
from skin import *
from skin import ThreadPoolExecutor
from mathutils.bvhtree import BVHTree
from mathutils import Vector
pi = np.pi; WHO = sys.argv[-1]; V = lambda *a: np.array(a, float)
clip = np.clip; hyp = np.hypot
# ---------- поля ----------
def smin(a, b, k): h = clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def smax(a, b, k): return -smin(-a, -b, k)
def mir(p): q = np.array(p); q[..., 0] = np.abs(q[..., 0]); return q
class F(Body):   # куча слитых форм без цвета и костей
    def e(s, c, r, k=.02, rot=0., tilt=0.): return s.ell(c, r, '000000', 'hips', k, rot, tilt)
    def c(s, a, b, ra, rb, k=.02): return s.cap(a, b, ra, rb, '000000', 'hips', k)
    def p(s, pts, rs, k=.02): [s.c(a, b, ra, rb, k) for a, b, ra, rb in zip(pts, pts[1:], rs, rs[1:])]; return s
    def f(s, fn, k=.02): return s.add(fn, '000000', 'hips', k)
def spl(P, n):   # гладкая кривая через точки
    P = np.asarray(P, float); Q = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]); u = np.linspace(0, len(P) - 1 - 1e-9, n); i = u.astype(int); t = (u - i).reshape((-1,) + (1,) * (P.ndim - 1)); a, b, c, d = Q[i], Q[i + 1], Q[i + 2], Q[i + 3]
    return .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)
def prof(Y, v): t = spl(np.c_[Y, v], 300); return lambda y: np.interp(y, t[:, 0], t[:, 1])
def loft(tab, cz=0.):   # тело по поперечным срезам: высота, полуширина, вперёд, назад
    tab = np.array(tab, float); w, f, b = [prof(tab[:, 0], tab[:, i]) for i in (1, 2, 3)]; y0, y1 = tab[0, 0], tab[-1, 0]
    def d(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2] - cz; yc = clip(y, y0, y1); W = w(yc); D = np.where(z < 0, f(yc), b(yc)); k0 = np.sqrt((x / W) ** 2 + (z / D) ** 2) + 1e-6; k1 = np.sqrt((x / W ** 2) ** 2 + (z / D ** 2) ** 2) + 1e-6; q = k0 * (k0 - 1) / k1; e = np.maximum(y - y1, y0 - y); return np.where(e > 0, np.hypot(np.maximum(q, 0), e), q)
    return d
def limb(tab):   # нога по срезам: высота, середина x и z, полуширина, вперёд, назад
    tab = np.array(tab, float); cx, cz, w, f, b = [prof(tab[::-1, 0], tab[::-1, i]) for i in range(1, 6)]; y0, y1 = tab[-1, 0], tab[0, 0]
    def d(p): yc = clip(p[..., 1], y0, y1); x, z = p[..., 0] - cx(yc), p[..., 2] - cz(yc); W = w(yc); D = np.where(z < 0, f(yc), b(yc)); k0 = np.sqrt((x / W) ** 2 + (z / D) ** 2) + 1e-6; k1 = np.sqrt((x / W ** 2) ** 2 + (z / D ** 2) ** 2) + 1e-6; q = k0 * (k0 - 1) / k1; e = np.maximum(p[..., 1] - y1, y0 - p[..., 1]); return np.where(e > 0, np.hypot(np.maximum(q, 0), e), q)
    return d
def ray(f, o, d, n=70):   # луч снаружи до поверхности
    p = np.array(np.broadcast_to(o, np.broadcast_shapes(np.shape(o), np.shape(d))), float); d = unit(np.asarray(d, float))
    for _ in range(n): p = p + d * clip(f(p), -.02, .05)[..., None] * .85
    return p
def grad_(f, p, e=.0012): return unit(sum(k * f(p + k * e)[:, None] for k in TE))
def near(f, lo, hi):   # поле с быстрым отказом вдали от своей коробки
    lo, hi = np.array(lo), np.array(hi)
    def g(p):
        o = np.linalg.norm(np.maximum(np.maximum(lo - p, p - hi), 0), axis=-1); m = o < .02; r = o + .01
        if m.any(): r[m] = f(p[m])
        return r
    return g
def fix(P, N, T): c = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); b = (c * N[T].sum(1)).sum(-1) > 0; T = T.copy(); T[b] = T[b][:, ::-1]; return T   # Godot: лицевая сторона по часовой стрелке
def shell(f, lo, hi, vx, tris):   # поле -> сетка
    lo, hi = V(*lo), V(*hi); S = np.ceil((hi - lo) / vx).astype(int); K = 14; D = np.full(S, .2, np.float32)
    def block(o):
        q = [np.arange(o[i], min(o[i] + K, S[i])) for i in range(3)]; G = np.stack(np.meshgrid(*[lo[i] + q[i] * vx for i in range(3)], indexing='ij'), -1); c = G.reshape(-1, 3); v = float(f((c.min(0) + c.max(0))[None] / 2)[0]); D[np.ix_(*q)] = f(c).reshape(G.shape[:3]) if abs(v) < K * vx * 1.7 else np.sign(v) * .2
    with ThreadPoolExecutor(8) as ex: list(ex.map(block, [(i, j, k) for i in range(0, S[0], K) for j in range(0, S[1], K) for k in range(0, S[2], K)]))
    g = vdb.FloatGrid(1.); g.copyFromArray(np.ascontiguousarray(D)); P, T3, Q = g.convertToPolygons(isovalue=0., adaptivity=0.); P = lo + P * vx; T = np.concatenate([T3, Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]).astype(int)
    for _ in range(2): P = P - grad_(f, P) * clip(f(P), -vx, vx)[:, None]
    me = bpy.data.meshes.new('s'); me.from_pydata(P.tolist(), [], T.tolist()); o = bpy.data.objects.new('s', me); bpy.context.scene.collection.objects.link(o); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, tris / len(T)); o2 = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); P = np.empty(len(o2.vertices) * 3); o2.vertices.foreach_get('co', P); P = P.reshape(-1, 3); T = np.empty(len(o2.polygons) * 3, int); o2.polygons.foreach_get('vertices', T); T = T.reshape(-1, 3); bpy.data.objects.remove(o)
    P = P - grad_(f, P) * clip(f(P), -.004, .004)[:, None]; N = grad_(f, P); return P, N, fix(P, N, T)
# ---------- фигура ----------
SH, EL, WR = V(.138, 1.374, .012), V(.243, 1.150, .026), V(.329, .950, -.028); LG, KN, AN = V(.082, .915, .002), V(.088, .500, -.004), V(.095, .125, .014)
HP, SP, HD = .985, 1.10, V(0, 1.475, .005); DA, DF = unit(EL - SH), unit(WR - EL)
TO = F(); TO.f(loft([(.880, .100, .070, .085), (.907, .140, .082, .098), (.945, .150, .087, .104), (.99, .143, .087, .098), (1.04, .125, .083, .080), (1.10, .107, .077, .068), (1.16, .107, .078, .069), (1.23, .120, .086, .078), (1.30, .131, .090, .086), (1.36, .126, .078, .084), (1.40, .112, .058, .072), (1.44, .060, .040, .055)], .004))
TO.e((.056, 1.283, -.070), (.053, .055, .050), .030, .12).e((.064, .925, .058), (.078, .078, .062), .045).c((.012, 1.445, .026), (.124, 1.390, .016), .030, .027, .035).c((.018, 1.392, -.046), (.125, 1.404, -.012), .010, .010, .022)
TO.c((0, 1.37, .026), (0, 1.53, .008), .043, .039, .028)
AR = F().e(tuple(SH + (.003, -.012, 0)), (.041, .050, .043), .02).p([SH, SH * .55 + EL * .45, EL], [.038, .0345, .0295], .02).e(tuple(EL * .80 + WR * .20), (.034, .052, .036), .025, .38).p([EL, EL * .6 + WR * .4, WR], [.031, .031, .0225], .02)
LE = F().f(limb([(.94, .080, .002, .079, .078, .081), (.86, .083, .000, .0790, .080, .083), (.76, .085, -.004, .0725, .076, .072), (.66, .0865, -.005, .0620, .067, .060), (.56, .0880, -.005, .0500, .054, .047), (.50, .088, -.004, .0445, .048, .041), (.45, .0895, .003, .0445, .042, .047), (.38, .0920, .010, .0520, .040, .060), (.32, .0930, .013, .0475, .036, .057), (.24, .0935, .015, .0355, .031, .042), (.17, .0945, .014, .0280, .028, .031), (.11, .0955, .014, .0280, .029, .034)])).e((.0885, .506, -.038), (.021, .027, .014), .022)
def skinf(p): q = mir(p); d = smin(smin(TO.dist(q), LE.dist(q), .040), AR.dist(q), .026); return smax(d, -ell(q, (0, 1.083, -.085), (.0065, .010, .014)), .010)
# голова: череп, лицо, скулы, подбородок, нос, губы, уши
EC, ER, EA, MY = (.0405, 1.6060), (.0395, .0400), .30, 1.5425   # глаз: середина, размер, поворот наружу; высота линии рта
HF = F().e((0, 1.662, .012), (.080, .096, .098), .02).e((0, 1.600, -.022), (.0655, .083, .070), .04).e((0, 1.535, -.053), (.028, .026, .032), .045).e((0, 1.5195, -.0735), (.0120, .0105, .0115), .024).e((.0400, 1.5830, -.0490), (.0240, .0210, .0245), .034).e((.029, 1.558, -.016), (.025, .027, .038), .035).e((.0320, 1.5600, -.0450), (.0230, .0240, .0260), .035)
HF.c((0, 1.602, -.0850), (0, 1.5735, -.0945), .0024, .0036, .016).e((0, 1.5675, -.0975), (.0048, .0046, .0058), .010).e((.0054, 1.5655, -.0905), (.0034, .0028, .0045), .007)
HF.c((.0015, MY + .0040, -.0885), (.0150, MY + .0040, -.0805), .0056, .0018, .0075).c((0, MY - .0057, -.0885), (.0120, MY - .0020, -.0825), .0070, .0026, .0075)
HF.e((.080, 1.606, .016), (.0085, .031, .019), .006, .16, .12)
SMIRK = 1.   # с какой стороны приподнят угол улыбки
smirk = lambda x: .0042 * ss(.004, .023, x * SMIRK) * ss(.050, .026, x * SMIRK)
def headf(p):
    q = mir(p); q[..., 1] = q[..., 1] - smirk(p[..., 0]) * ss(MY - .024, MY - .006, p[..., 1]) * ss(MY + .020, MY + .007, p[..., 1]) * (p[..., 2] < -.04); d = HF.dist(q); d = smin(d, TO.dist(q), .022); d = smax(d, -ell(q, (*EC, -.1020), (.0340, .0255, .0230)), .022)
    x = q[..., 0]; g = np.abs(q[..., 1] - MY - 4.5 * x * x) - .0004; m = np.maximum(np.maximum(g, x - .0185), q[..., 2] + .070); return smax(d, -m - .0012, .0025)
def eyep(u, v):   # точка глаза на лице: плоскость глаза повёрнута к виску
    d = V(-np.sin(EA), 0, np.cos(EA)); o = ray(headf, V(*EC, -.3)[None], V(0, 0, 1))[0]; eyep.z = o[2]; return ray(headf, o + np.outer(u, (np.cos(EA) * ER[0], 0, np.sin(EA) * ER[0])) + np.outer(v, (0, ER[1], 0)) - d * .1, d)
def hand(kind):   # левая кисть: open спокойная, fist держит древко. Возвращает поле кисти, поле ладони (под перчатку) и ногти
    D = DF; N = unit(V(-1, 0, 0) - D * -D[0]); Z = V(0, 0, -1); Z = unit(Z - D * (Z @ D) - N * (Z @ N)); at = lambda d, z, n: WR + D * d + Z * z + N * n; h, g = F(), F(); nails = []
    for q in (h, g): q.p([WR - D * .012, at(.022, 0, 0)], [.0228, .0205], .02); [q.p([at(.020, .004 * i, 0), at(.080, .0165 * i, -.002)], [.0165, .0115], .014) for i in (-1.45, -.5, .5, 1.45)]
    A = dict(open=(.28, .62, .85), fist=(1.05, 2.45, 3.45))[kind]
    for i, L in zip((-1.45, -.5, .5, 1.45), (.80, .98, 1.04, .94)):
        p = at(.082, .0165 * i, -.002); pts = [p]; a0 = (1.45 - i) * .07 if kind == 'open' else 0.
        for a, l in zip(A, (.041, .026, .020)): d = D * np.cos(a + a0) + N * np.sin(a + a0) + Z * (.05 * i if kind == 'open' else -.02 * i); p = p + d * l * L; pts.append(p)
        rs = V(.0098, .0086, .0076, .0062) * (.92 if i < -1 else 1); h.p(pts, rs, .006); g.p([pts[0], pts[0] * .45 + pts[1] * .55], rs[:2] + .0004, .006); a = A[2] + a0; nails.append((pts[3] - d * .001 + (-N * np.cos(a) + D * np.sin(a)) * .0048, d, -N * np.cos(a) + D * np.sin(a)))
    t = [at(.018, .016, .004), at(.046, .036, .012), at(.072, .040, .020), at(.094, .037, .026)] if kind == 'open' else [at(.018, .016, .006), at(.044, .034, .018), at(.068, .030, .036), at(.076, .012, .050)]
    h.p(t, [.0150, .0118, .0096, .0070], .010); g.p([t[0], t[0] * .4 + t[1] * .6], [.0152, .0128], .010); d = unit(t[3] - t[2]); o = unit((Z if kind == 'open' else N) - d * ((Z if kind == 'open' else N) @ d)); nails.append((t[3] + o * .0052, d, o)); return h, g, nails
# ---------- вес костей ----------
# tail1 и tail2: верхние ресницы левого и правого глаза, jaw: серьги
def bones(knotL=(.08, 1.75, 0), knotR=(-.08, 1.75, 0), chain=False):
    m = lambda q: (-q[0], q[1], q[2]); return [('hips', None, (0, HP, 0)), ('spine', 'hips', (0, SP, 0)), ('head', 'spine', tuple(HD)), ('knotL', 'head', knotL), ('knotR', 'knotL' if chain else 'head', knotR), ('jaw', 'head', (0, 1.578, .0145)), ('armL', 'spine', tuple(SH)), ('foreL', 'armL', tuple(EL)), ('armR', 'spine', m(SH)), ('foreR', 'armR', m(EL)), ('legL', 'hips', tuple(LG)), ('footL', 'legL', tuple(KN)), ('legR', 'hips', m(LG)), ('footR', 'legR', m(KN)),
     ('tail1', 'head', (*EC, -.055)), ('tail2', 'head', (-EC[0], EC[1], -.055)), ('handL', 'foreL', tuple(WR)), ('handR', 'foreR', m(WR)), ('toeL', 'footL', tuple(AN)), ('toeR', 'footR', m(AN))]
NB = [q[0] for q in bones()]; BI = {n: i for i, n in enumerate(NB)}
def weigh(p, only=None):   # вес от места: одинаковое место под тканью и на ткани двигается одинаково
    W = np.zeros((len(p), len(NB)))
    if callable(only): return only(p)
    if only: W[:, BI[only]] = 1; return W
    q = mir(p); L = p[:, 0] > 0; x, y, z = q.T; i = np.arange(len(p)); side = lambda n: np.where(L, BI[n + 'L'], BI[n + 'R']); a = ss(-.045, .055, (q - SH) @ DA) * ss(.016, -.016, np.minimum(AR.dist(q), cap(q, WR, WR + DF * .2, .05, .05)) - np.minimum(TO.dist(q), LE.dist(q))); a = np.where(y < .70, 0., a); a = np.where((x > .20) & (y < 1.30) & (AR.dist(q) < .05), 1., a); e = ss(-.032, .032, (q - EL) @ unit(DA + DF)); h = ss(-.018, .012, (q - WR) @ DF)
    g = ss(LG[1] + .055, LG[1] - .075, y - .25 * np.maximum(z, 0)) * (a < .5); k = ss(KN[1] + .055, KN[1] - .055, y); t = ss(AN[1] + .035, AN[1] - .020, y); s = ss(HP + .01, SP + .06, y); hd = ss(1.462, 1.515, y + .25 * (z - .01)) * (x < .12); o = (1 - ss(.0, .022, x)) * ss(.845, .885, y)
    b = 1 - a; W[:, BI['head']] = b * hd; b = b * (1 - hd); W[:, BI['spine']] = b * s; b = b * (1 - s); W[:, BI['hips']] = b * (1 - g); b = b * g; oth = np.where(L, BI['legR'], BI['legL'])
    np.add.at(W, (i, side('leg')), b * (1 - k) * (1 - o * .5)); np.add.at(W, (i, oth), b * (1 - k) * o * .5); np.add.at(W, (i, side('foot')), b * k * (1 - t)); np.add.at(W, (i, side('toe')), b * k * t); np.add.at(W, (i, side('arm')), a * (1 - e)); np.add.at(W, (i, side('fore')), a * e * (1 - h)); np.add.at(W, (i, side('hand')), a * e * h)
    W[W < .01] = 0; return W / W.sum(1, keepdims=True)
# ---------- мелочи отдельными сетками: цвет в вершинах, UV.x шероховатость, UV.y свечение (минус: металл) ----------
TRIM, HAIR, PARTS, EYE = [], [], [], []
def trim(P, N, T, col, rough=.35, glow=0., only=None): P, N, T = np.asarray(P, float), np.asarray(N, float), np.asarray(T, int); C = np.broadcast_to(hexc(col) if isinstance(col, str) else col, P.shape); TRIM.append((P, N, fix(P, N, T), C, np.tile((rough, glow), (len(P), 1)), weigh(P, only)))
def frames(P, ref=None, closed=False):
    t = np.roll(P, -1, 0) - np.roll(P, 1, 0) if closed else np.gradient(P, axis=0); t = unit(t)
    if ref is None:
        n = [unit(np.cross(t[0], V(.3, .8, .52)))]
        for i in range(1, len(P)): q = n[-1] - t[i] * (n[-1] @ t[i]); n.append(unit(q))
        n = np.array(n)
        if closed: d = np.arctan2(np.cross(n[-1], n[0]) @ t[0], n[-1] @ n[0]) * np.arange(len(P)) / len(P); n = n * np.cos(d)[:, None] + np.cross(t, n) * np.sin(d)[:, None]
    else: n = np.broadcast_to(ref, P.shape); n = unit(n - t * (n * t).sum(-1, keepdims=True))
    return t, n, np.cross(t, n)
def sweep(P, n, b, w, h, m=6, closed=False):   # сечение вдоль линии: w вбок (b), h по нормали (n)
    a = np.arange(m) / m * 2 * pi; k = len(P); w, h = np.broadcast_to(w, k), np.broadcast_to(h, k); X = P[:, None] + b[:, None] * (np.cos(a)[None] * w[:, None])[..., None] + n[:, None] * (np.sin(a)[None] * h[:, None])[..., None]; N = unit(b[:, None] * (np.cos(a)[None] * h[:, None])[..., None] + n[:, None] * (np.sin(a)[None] * w[:, None])[..., None])
    r = np.arange(k if closed else k - 1); i, j = [q.ravel() for q in np.meshgrid(r, np.arange(m), indexing='ij')]; i2, j2 = (i + 1) % k, (j + 1) % m; q = lambda u, v: u * m + v; return X.reshape(-1, 3), N.reshape(-1, 3), np.r_[np.c_[q(i, j), q(i2, j), q(i2, j2)], np.c_[q(i, j), q(i2, j2), q(i, j2)]]
def tube(P, r, col, closed=False, m=6, **k): P = np.asarray(P, float); t, n, b = frames(P, None, closed); trim(*sweep(P, n, b, r, r, m, closed), col, **k)
def ribbon(P, ref, w, h, col, closed=False, **k): P = np.asarray(P, float); t, n, b = frames(P, ref, closed); trim(*sweep(P, n, b, w, h, 8, closed), col, **k)
def ring(c, ax, R, r, col, n=28, m=6, sq=1., up=None, **k): ax = unit(V(*ax)); u = unit(np.cross(ax, V(*up) if up is not None else (V(0, 1, 0) if abs(ax[1]) < .8 else V(1, 0, 0)))); v = np.cross(ax, u); a = np.arange(n) / n * 2 * pi; tube(V(*c) + (u * np.cos(a)[:, None] + v * np.sin(a)[:, None] * sq) * R, r, col, True, m, **k)
def ball(c, r, col, R=None, n=12, **k):
    u, v = np.meshgrid(np.linspace(0, 2 * pi, n + 1), np.linspace(0, pi, n // 2 + 1)); q = np.stack([np.sin(v) * np.cos(u), np.cos(v), np.sin(v) * np.sin(u)], -1).reshape(-1, 3); r = V(1, 1, 1) * r; P, N = q * r, unit(q / r); R = np.eye(3) if R is None else np.array(R); i = (np.arange(n // 2)[:, None] * (n + 1) + np.arange(n)).ravel(); trim(P @ R + c, N @ R, np.r_[np.c_[i, i + 1, i + n + 2], np.c_[i, i + n + 2, i + n + 1]], col, **k)
def around(f, c, ax, n=48, off=0., y=None, u=None):   # кольцо по поверхности вокруг оси; y(угол) сдвиг вдоль оси
    ax = unit(V(*ax)); u = unit(np.cross(ax, V(0, 0, 1)) if u is None else V(*u)); v = np.cross(ax, u); a = np.arange(n) / n * 2 * pi; d = u * np.cos(a)[:, None] + v * np.sin(a)[:, None]; o = V(*c) + (ax * (y(d))[:, None] if y else 0.); return ray(f, o + d * .22, -d) + d * off
def on(f, xy, side=-1, off=0., dense=0):   # рисунок в плоскости XY на тело спереди (-1) или сзади (1)
    q = np.array(xy, float); q = spl(q, dense) if dense else q; P = ray(f, np.c_[q, np.full(len(q), side * .32)], V(0, 0, -side)); N = grad_(f, P); return P + N * off, N
both = lambda P: [np.array(P), np.array(P) * (-1, 1, 1)]
# ---------- волосы ----------
def lock(pts, w, th, ref, col, n=14, tip=.9, root=.35, bone=None, m=6):   # прядь: точки, полуширина, полутолщина, куда смотрит наружу
    P = spl(pts, n); t = np.linspace(0, 1, n); k = (root + (1 - root) * ss(0, .22, t)) * np.where(t < 1 - tip, 1, np.sqrt(clip(1 - clip((t - 1 + tip) / tip, 0, 1) ** 2.2, 0, 1))) + .02; ref = ref(P) if callable(ref) else np.broadcast_to(ref, P.shape); T, N, B = frames(P, ref); X, NN, F_ = sweep(P, N, B, w * k, th * np.sqrt(k), m)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; uv = np.c_[np.tile(np.arange(m) / m * 2, n), np.repeat(s, m)]; uv[:, 0] = np.where(uv[:, 0] > 1, 2 - uv[:, 0], uv[:, 0]); r_ = lock.g.random(); uv[:, 0] += np.floor(r_ * 60)
    c = hexc(col) * (.90 + .2 * lock.g.random()); W = np.zeros((len(X), len(NB)))
    for b, v in (bone or {'head': 1.}).items(): W[:, BI[b]] = np.repeat(np.broadcast_to(v(P) if callable(v) else v, n), m)
    HAIR.append((X, NN, fix(X, NN, F_), np.broadcast_to(c, X.shape), uv, W, np.repeat(T, m, 0)))
lock.g = np.random.default_rng(3)
def hair_mesh(P, N, T, col, pole, bone='head'):   # гладкая основа под пряди, штрихи сходятся к точке pole
    c = V(0, 1.655, .012); d, a = unit(P - c), unit(V(*pole) - c); u = unit(np.cross(a, V(1, 0, 0))); v = np.cross(a, u); W = weigh(P, bone); tg = a - d * (d @ a)[:, None]; HAIR.append((P, N, T, np.broadcast_to(hexc(col), P.shape), np.c_[np.arctan2(d @ u, d @ v) * 4.5, np.arccos(clip(d @ a, -1, 1)) * .1], W, unit(tg)))
# ---------- глаза ----------
def eyes(off=.0012, nx=22, ny=16):
    for s in (1, -1): u, v = [q.ravel() for q in np.meshgrid(np.linspace(-1, 1, nx), np.linspace(-1, 1, ny))]; P = eyep(u, v); N = grad_(headf, P, .006); P = P + V(0, 0, -off) - np.c_[0 * u, 0 * u, .0026 * ss(1.3, .2, hyp(u, v))]; P[:, 0] *= s; N[:, 0] *= s; i, j = [q.ravel() for q in np.meshgrid(np.arange(ny - 1), np.arange(nx - 1), indexing='ij')]; q = i * nx + j; EYE.append((P, N, fix(P, N, np.r_[np.c_[q, q + 1, q + nx + 1], np.c_[q, q + nx + 1, q + nx]]), np.c_[u, v] * (.5, -.5) + .5, s))
def lashes(col='0c0a14'):   # длинные ресницы у внешнего угла
    for s in (1, -1):
        for u, l in ((.42, .0050), (.58, .0062), (.73, .0074), (.86, .0084), (.94, .0088)):
            a = eyep([.72 * u], [.29 * (1 - u * u) ** .52 * (1 - .06 * u) + .17 * u + .02])[0] + (0, 0, -.0022); P = spl([a, a + V(.25 + .35 * u, .45, -.75) * l * .55, a + V(.45 + .55 * u, 1. - .25 * u, -.95) * l], 6) * (s, 1, 1); tube(P, np.array([.00085, .0008, .0007, .00055, .0004, .0001]), col, m=4, rough=.6, only='tail1' if s > 0 else 'tail2')
# ---------- сборка ----------
def part(tag, f, lo, hi, vx, tris, sides=(1,), only=None, skin=False):
    P, N, T = shell(f, lo, hi, vx, tris)
    for s in sides: p, n = P * (s, 1, 1), N * (s, 1, 1); PARTS.append([tag, p, n, fix(p, n, T), only, skin])
    print('   часть', tag, len(T), flush=True)
def skirt_w(p):   # подол идёт за ногами наполовину, без разрыва посередине
    W = np.zeros((len(p), len(NB))); g = .55 * ss(.98, .84, p[:, 1]); l = ss(-.09, .09, p[:, 0]); W[:, BI['hips']] = 1 - g; W[:, BI['legL']] = g * l; W[:, BI['legR']] = g * (1 - l); return W
def join(L): o = np.r_[0, np.cumsum([len(q[0]) for q in L])]; return [np.concatenate([q[i] + o[j] if i == 2 else q[i] for j, q in enumerate(L)]) for i in range(len(L[0]))]
def vis(bv, P, N, k=26, far=.16):   # сколько неба видно, и видно ли точку вообще
    g = np.random.default_rng(1); d = unit(g.normal(size=(k, 3))); ao, op = np.zeros(len(P)), np.zeros(len(P))
    for i, (p, n) in enumerate(zip(P, N)):
        a, o, w = 0., 0, 0.; q = Vector(p + n * .0016)
        for e in d: c = float(e @ n); e = e if c > 0 else -e; c = abs(c); h = bv.ray_cast(q, Vector(e), 1.2)[3]; w += c; a += c * (1. if h is None else min(1., h / far)); o += h is None
        ao[i], op[i] = a / w, o / k
    return ao, op
def finish(look, metal=(), B=None, S=2048, out='art_src', face=2.0):
    t0 = time.time(); say = lambda w: print('     ', w, round(time.time() - t0, 1), 'с', flush=True); os.makedirs(out + '/skins', exist_ok=True)
    cl = [(q[1], q[2], q[3]) for q in PARTS if not q[5]]; bc = BVHTree.FromPolygons(join(cl)[0].tolist(), join(cl)[2].tolist())
    for q in PARTS:
        if q[5]:   # кожа под тканью не нужна: иначе проткнёт её при движении
            co = np.array([(lambda h: h is not None and h < .03)(bc.ray_cast(Vector(p + n * .0002), Vector(n))[3]) for p, n in zip(q[1], q[2])]); un = np.zeros(len(co), bool); fr = ~co
            for _ in range(2): m = fr[q[3]].any(1); fr[q[3][m].ravel()] = True   # запас у края ткани
            q[3] = q[3][fr[q[3]].any(1)]
    al = [(q[1], q[2], q[3]) for q in PARTS] + [q[:3] for q in HAIR] + [q[:3] for q in TRIM]; A_ = join(al); bv = BVHTree.FromPolygons(A_[0].tolist(), A_[2].tolist()); say('дерево'); P, N, T = join([(q[1], q[2], q[3]) for q in PARTS]); tag = np.concatenate([[i] * len(q[1]) for i, q in enumerate(PARTS)]); names = [q[0] for q in PARTS]; W = np.concatenate([weigh(q[1], q[4]) for q in PARTS])
    ao, op = vis(bv, P, N); sk = np.array([q[5] for q in PARTS])[tag]; ao = np.where(sk, .55 + .45 * ao, ao); ao = ao * (1 - .5 * ss(.045, .010, np.abs(P[:, 0])) * ss(.775, .80, P[:, 1]) * ss(.905, .875, P[:, 1]));   # между ногами без свечения края
    T = T[(op[T] > 0).any(1)]; us, inv = np.unique(T, return_inverse=True); P, N, W, tag, ao = P[us], N[us], W[us], tag[us], ao[us]; T = inv.reshape(-1, 3); say(f'видимость, осталось {len(T)}')
    # развёртка: лицо цилиндром одним куском и крупнее, остальное само
    me = bpy.data.meshes.new('u'); me.from_pydata(P.tolist(), [], T.tolist()); o = bpy.data.objects.new('u', me); bpy.context.scene.collection.objects.link(o); [q.select_set(False) for q in bpy.context.selected_objects]; bpy.context.view_layer.objects.active = o; o.select_set(True); ed = lambda: (bpy.ops.object.mode_set(mode='EDIT'), bpy.ops.mesh.select_all(action='SELECT')); ob = lambda: bpy.ops.object.mode_set(mode='OBJECT'); ed(); bpy.ops.uv.smart_project(angle_limit=1.1, island_margin=.002, area_weight=.3); ob()
    a = np.empty(len(T) * 6); me.uv_layers.active.data.foreach_get('uv', a); UV = a.reshape(-1, 3, 2); hd = np.array([n == 'head' for n in names])[tag[T[:, 0]]]; ce = P[T].mean(1) - V(0, 0, .01); hd &= (unit(ce * (1, 0, 1)) * unit(N[T].sum(1))).sum(-1) > .22; ar = lambda q: np.abs(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])); k = np.sqrt(ar(UV[~hd]).sum() / np.linalg.norm(np.cross(P[T[~hd, 1]] - P[T[~hd, 0]], P[T[~hd, 2]] - P[T[~hd, 0]]), axis=1).sum())
    X = P[T[hd]]; th = np.arctan2(X[..., 0], -X[..., 2] + .01); th = np.where((th.max(1) - th.min(1) > pi)[:, None] & (th < 0), th + 2 * pi, th); UV[hd] = np.stack([th * .078, X[..., 1] - 1.6], -1) * k * face + 3.; me.uv_layers.active.data.foreach_set('uv', UV.ravel()); ed(); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=False, scale=True, margin=.0025, margin_method='ADD', shape_method='CONCAVE'); ob(); me.uv_layers.active.data.foreach_get('uv', a); UV = a.reshape(-1, 3, 2).copy(); UV[..., 1] = 1 - UV[..., 1]; bpy.data.objects.remove(o); say('развёртка')
    key = np.round(np.c_[T.ravel(), UV.reshape(-1, 2) * 8192]).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); vi = T.ravel()[first]; T_ = inv.reshape(-1, 3); uv = UV.reshape(-1, 2)[first]; p, n = P[vi], N[vi]; tg = np.broadcast_to(V(0, -1, .2), p.shape); tg = unit(tg - n * (tg * n).sum(-1, keepdims=True))
    I, Bc = raster(UV, S); m = I >= 0; tri = T_[I[m]]; w = Bc[m][..., None]; at = lambda a: (a[tri] * w).sum(1); q, ni, ti, ao_ = at(p), unit(at(n)), at(tg), at(ao[vi][:, None])[:, 0]; tx = tag[vi][tri[:, 0]]; c = np.zeros((len(q), 3)); h, r = np.zeros(len(q)), np.full(len(q), .5); say(f'точки, занято {m.mean():.2f}')
    for nm in sorted(set(names)):
        j = np.nonzero(np.isin(tx, [i for i, x in enumerate(names) if x == nm]))[0]
        if len(j): c[j], h[j], r[j] = par(lambda a, b: (lambda o: (o[0], o[1] + np.zeros(len(a)), o[2] + np.zeros(len(a))))(look[nm](a, b)), len(j), q[j], ni[j], step=60000)
    say('узор'); full = lambda a: (lambda z: (z.__setitem__(m, a), z)[1])(np.zeros((S, S) + a.shape[1:], np.float32)); PM, HM = full(q.astype(np.float32)), full(h.astype(np.float32)); IM = np.where(m, full(tx.astype(np.float32) + 1), 0)
    def der(ax):
        f, k = np.roll(m, -1, ax) & (np.roll(IM, -1, ax) == IM), np.roll(m, 1, ax) & (np.roll(IM, 1, ax) == IM); dp1, dp0 = np.roll(PM, -1, ax) - PM, PM - np.roll(PM, 1, ax); dh1, dh0 = np.roll(HM, -1, ax) - HM, HM - np.roll(HM, 1, ax); f = f & (np.linalg.norm(dp1, axis=-1) < .006); k = k & (np.linalg.norm(dp0, axis=-1) < .006); s = np.maximum(f.astype(int) + k, 1); return ((dp1 * f[..., None] + dp0 * k[..., None]) / s[..., None])[m], ((dh1 * f + dh0 * k) / s)[m]
    Pu, hu = der(1); Pv, hv = der(0); D = (np.cross(Pu, Pv) * ni).sum(-1); ok = np.abs(D) > 1e-10; G = (hu[:, None] * np.cross(Pv, ni) + hv[:, None] * np.cross(ni, Pu)) / np.where(ok, D, 1)[:, None] * ok[:, None]; G = G * np.minimum(1, 1.4 / (np.linalg.norm(G, axis=1, keepdims=True) + 1e-9)); nd = unit(ni - G); bi = np.cross(ni, ti); nx, ny = (nd * unit(ti)).sum(-1), (nd * unit(bi)).sum(-1); k = np.maximum(1, hyp(nx, ny) / .95)
    path = f'{out}/skins/{WHO}'; al = dilate(full(clip(c, 0, 1).astype(np.float32)), m); nm = dilate(full(np.c_[nx / k * .5 + .5, ny / k * .5 + .5, np.sqrt(clip(1 - (nx / k) ** 2 - (ny / k) ** 2, 0, 1)) * .5 + .5].astype(np.float32)), m); nm[~(nm.sum(-1) > 0)] = (.5, .5, 1); png(path + '.png', al); png(path + '_n.png', nm); png(path + '_m.png', dilate(full(np.c_[ao_, clip(r, .08, 1), 0 * r].astype(np.float32)), m)); say('текстуры')
    one = lambda n: np.ones((n, 1)); mt = np.array([x in metal for x in names])[tag[vi]] * 1.; X = [('body', p, n, np.c_[tg, one(len(p))], np.c_[0 * mt, mt, 0 * mt, 0 * mt + 1], uv, W[vi], T_)]
    ep, en, et, eu, es = join([(P, N, T, u, np.full(len(P), s)) for P, N, T, u, s in EYE]); X.append(('glow', ep, en, np.tile((1., 0, 0, 1), (len(ep), 1)), np.c_[0 * es, 0 * es, es * .5 + .5, 0 * es + 1], eu, weigh(ep, 'head'), et))
    sh = lambda P, N: (.42 + .58 * vis(bv, P, N, 14, .06)[0])[:, None]
    tp, tn, tt, tc, tu, tw = join(TRIM); X.append(('trim', tp, tn, np.tile((1., 0, 0, 1), (len(tp), 1)), np.c_[tc, one(len(tp))], tu, tw, tt))
    hp, hn, ht, hc, hu_, hw, htg = join(HAIR); say('почти'); X.append(('hair', hp, hn, np.c_[htg, one(len(hp))], np.c_[hc * sh(hp, hn), one(len(hp))], hu_, hw, ht))
    skin_write(f'{out}/{WHO}.bin', X); B = B or bones(); json.dump([dict(name=a, parent=q, at=list(map(float, c))) for a, q, c in B], open(HERE + f'/../art/bones_{WHO}.json', 'w')); print('ДЕВУШКА', WHO, {q[0]: len(q[7]) for q in X}, 'всего', sum(len(q[7]) for q in X)); say('готово')
from skin import write as skin_write
# ---------- общее для всех: линия роста волос, голова, кожа, лицо краской ----------
HC = V(0, 1.655, .012); HL = prof([0, .45, .80, 1.15, 1.45, 1.70, 2.1, 2.6, 3.1416], [1.7070, 1.7030, 1.6780, 1.6330, 1.5980, 1.5980, 1.5800, 1.5480, 1.5380])   # азимут от лица -> высота
azim = lambda p: np.abs(np.arctan2(p[..., 0], -(p[..., 2] - HC[2])))
dirf = lambda a: np.stack([np.sin(a), 0 * np.asarray(a, float), -np.cos(a)], -1)
def skull(d, off=0.): d = unit(np.asarray(d, float)); P = ray(headf, HC + d * .25, -d); return P + d * (off if np.isscalar(off) else np.asarray(off)[:, None])
def root(a): a = np.atleast_1d(np.asarray(a, float)); return ray(headf, np.c_[np.zeros((len(a), 1)), HL(np.abs(a)), np.full((len(a), 1), HC[2])] + dirf(a) * .2, -dirf(a))
def slerp(a, b, t): w = np.arccos(clip(a @ b, -1, 1)); t = np.asarray(t, float)[:, None]; return (a * np.sin((1 - t) * w) + b * np.sin(t * w)) / np.sin(w)
def cap_(col, pole, off=.0045, tris=3500): P, N, T = shell(lambda p: smax(headf(p) - off, (HL(azim(p)) - p[..., 1]) * .8, .006), (-.12, 1.50, -.13), (.12, 1.79, .14), .0045, tris); hair_mesh(P, N, T, col, pole)
def figure(head=12000, body=12000):   # голова и открытое тело; кожу под тканью уберёт finish
    part('head', lambda p: smax(headf(p), 1.462 - p[..., 1], .001), (-.11, 1.445, -.13), (.11, 1.78, .13), .0024, head, skin=True, only=None); part('skin', lambda p: smax(skinf(p), p[..., 1] - 1.476, .001), (-.40, .06, -.16), (.40, 1.49, .17), .0042, body, skin=True)
def hands(L='open', R='fist', nail='c2264e', tris=2600):
    o = {}
    for s, k in ((1, L), (-1, R)):
        h, g, nl = hand(k); o[s] = g; part('skin', h.dist, WR - (.10, .22, .13), WR + (.11, .09, .10), .0021, tris, sides=(s,), skin=True)
        for c, d, n in nl: b = np.cross(d, n); ball(c * (s, 1, 1), (.0040, .0012, .0072), nail, R=np.array([b, n, d]) * (s, 1, 1), n=8, rough=.15, only='handL' if s > 0 else 'handR')
    return o
def skin_look(col, warm='d8685a', belly=True):
    def f(p, n):
        q = mir(p); x, y, z = q.T; z1 = fbm(p, 9, 2); c = hexc(col) * (.97 + .05 * z1)[:, None]; w = 0 * x
        for a, r in (((.146, 1.385, 0), .055), ((.252, 1.150, .045), .040), ((.088, .505, -.045), .050), ((.338, .90, -.03), .10), ((.05, 1.42, -.05), .06), ((0, 1.083, -.08), .03)): w = np.maximum(w, ss(r, r * .2, np.linalg.norm(q - a, axis=1)))
        c = ov(c, warm, w * .20); h = 0 * x
        if belly: l = ss(.016, .0, x) * ss(1.03, 1.10, y) * ss(1.21, 1.14, y) * (z < -.03); c = ov(c, warm, l * .10); h = -.0006 * l
        return c, h, np.full(len(p), .46)
    return f
def face_look(col, lip, shade, brow, blush='f0647a', warm='d8685a', mole=None, liner='1a1422', arch=1.):
    sk = skin_look(col, warm, False)
    def f(p, n):
        c, h, r = sk(p, n); x, y, z = p.T; X = np.abs(x); fr = ss(-.02, -.045, z); eyep([0], [0]); u, v = ((X - EC[0]) * np.cos(EA) + (z - eyep.z) * np.sin(EA)) / ER[0], (y - EC[1]) / ER[1]
        c = ov(c, warm, fr * ss(1.2, .1, hyp(x / .010, (y - 1.567) / .008)) * .20); c = ov(c, blush, fr * ss(1.3, .0, hyp((X - .050) / .024, (y - 1.5800 - .5 * (X - .050)) / .012)) * .22); c = ov(c, hexc(warm) * .55, fr * ss(1., .3, hyp(X / .0062, (y - 1.5632) / .0022)) * .38)
        c = ov(c, warm, fr * ss(1.4, .7, hyp(u, v * 1.2)) * .16); c = ov(c, shade, fr * ss(1.25, .50, hyp((u - .12) / .92, (v - .22 - .16 * u) / .56)) * ss(-.10, .20, v - .15 * u) * .55); lid = .36 * np.sqrt(clip(1 - (u / .84) ** 2, 0, 1)) + .19 * u + .12; c = ov(c, liner, fr * ss(.040, .012, np.abs(v - lid)) * ss(.80, .55, np.abs(u)) * .55)
        c = ov(c, 'fff0e4', fr * ss(1.2, .0, hyp((X - .050) / .016, (y - 1.5865 - .4 * (X - .050)) / .006)) * .14)
        t = clip((X - .0165) / .046, 0, 1); by = 1.6410 + arch * .0100 * np.sin(pi * t ** 1.15 * .80) + .0032 * ss(.012, .030, x * SMIRK); th = .0034 * (1 - .88 * t ** 1.2) * ss(-.10, .14, (X - .0165) / .046); e = .0001 * np.sin(X * 2600 + (y - by) * 900); m = fr * (X > .015) * (X < .0625) * ss(th + .0007, th - .0004, np.abs(y - by) + e); c = ov(c, brow, m * .95); h = h + .0002 * m
        yy = y - MY - 4. * X * X - smirk(x); k = clip(X / .0225, 0, 1); up = .0088 * (1 - k ** 1.7) * (1 - .30 * np.exp(-(X / .0042) ** 2)); lo = .0112 * (1 - k ** 2.8); L = fr * (X < .0225) * ss(-.0006, .0006, up - yy) * ss(-.0007, .0007, yy + lo); c = ov(c, lip, L * .88); c = ov(c, 'ffffff', L * (ss(.0042, .0006, hyp(X * .40, yy + .0062)) * .34 + ss(.0016, .0004, np.abs(yy - .0058)) * ss(.012, .004, X) * .14)); c = ov(c, hexc(lip) * .30, fr * ss(.0010, .0002, np.abs(yy)) * ss(.0235, .0200, X) * .8); c = ov(c, warm, fr * ss(1, .2, hyp(X / .011, (y - MY + .0150) / .0032)) * .20); r = np.where(L > .5, .15, .54)
        if mole: c = ov(c, '4a2a2a', fr * ss(.0014, .0009, hyp(x - mole[0], y - mole[1])) * .85)
        return c, h, r
    return f
flat_ = lambda col, r=.5, h=0.: lambda p, n: (hexc(col) * (.94 + .10 * fbm(p, 22, 2))[:, None], h * fbm(p, 60, 2), np.full(len(p), r))
def leather(col, folds=.0028, r=.34): return lambda p, n: (lambda f, g: (hexc(col) * (.82 + .30 * f + .06 * g)[:, None], folds * f + .00018 * g, r + .14 * f))(fbm(p * (1, .6, 1), 17, 3), val(p, 520))

def bangs(part, ends, cols, w=.0150, vol=.010):   # чёлка: пряди от пробора дугой вбок и вниз по лбу. ends: (азимут, высота конца)
    g = lock.g
    for i, (az, y) in enumerate(ends):
        a = unit(skull(V(part + .016 * np.sign(az - part * 8) * g.uniform(.1, 1), .088, -.034 - .010 * g.random())[None])[0] - HC); y = y + g.uniform(-.004, .004); b = unit(root([az])[0] * (1, 0, 1) + (0, y, 0) - HC); t = np.linspace(0, 1, 8); a0, e0, e1 = np.arctan2(a[0], -a[2]), np.arcsin(a[1]), np.arcsin(b[1])
        A = a0 + (az - a0) * t ** 1.1; E_ = e0 + (e1 - e0) * t; D = np.stack([np.sin(A) * np.cos(E_), np.sin(E_), -np.cos(A) * np.cos(E_)], -1)
        lock(skull(D, .0045 + .0008 * i + vol * np.sin(pi * t ** .8)), w * g.uniform(.9, 1.1), .0036, lambda P: unit(P - HC), cols[g.integers(len(cols))], 18, tip=.75, root=.35)
def waves(part_x, cols, y1=1.375, n=54, wave=.017, vol=.024, face=.92):   # распущенные волнистые волосы от пробора, до плеч. face: с какого азимута пряди спускаются вдоль лица
    g = lock.g; out = lambda P: unit((P - HC) * (1, .35, 1)); bn = dict(head=lambda P: ss(1.52, 1.66, P[:, 1]), knotL=lambda P: (1 - ss(1.52, 1.66, P[:, 1])) * (P[:, 0].mean() > 0), knotR=lambda P: (1 - ss(1.52, 1.66, P[:, 1])) * (P[:, 0].mean() <= 0))
    for lay, (cnt, dl) in enumerate(((n, 0.), (n // 2, .011))):
        for i in range(cnt):
            a = -pi + 2 * pi * (i + g.uniform(.1, .9)) / cnt; A = abs(a); s = np.sign(a); b = s * max(A, face + g.uniform(0, .10)); f_ = ss(pi, .4, A); st = skull(V(part_x * (.5 + .5 * f_), .10, .035 - .092 * f_ ** 1.3)[None], .004 + dl)[0]; d0 = unit(st - HC); v = vol * g.uniform(.90, 1.08) + dl; L_ = y1 + g.uniform(-.02, .035) + .03 * ss(1.5, .9, A); ph = g.uniform(0, .6) + i * .22 + lay * 1.5
            P = [st]
            for t, el in ((.35, 1.02), (.68, .58)): d = dirf(np.array(a + (b - a) * t ** 1.5)) * np.cos(el) + V(0, np.sin(el), 0); P.append(skull(d[None], .006 + v * t * 1.1)[0])
            q = dirf(np.array(b)); R = np.hypot(*(ray(headf, V(0, 1.625, HC[2]) + q[None] * .2, -q[None])[0] - HC)[[0, 2]]) + .004 + v; h = np.linspace(1.632, L_, 7); u = np.linspace(0, 1, 7); tn = V(-q[2], 0, q[0])
            for k in range(7): w = wave * u[k] ** .6 * np.sin(ph + u[k] * 7.5); P.append(V(0, h[k], HC[2]) + q * (R + .020 * np.sin(u[k] * 2.6) + w * .7 - .030 * u[k] ** 3) * (1, 1, 1 - .10 * u[k]) + tn * w)
            lock(P, g.uniform(.0150, .0215), .0062, out, cols[g.integers(len(cols))], 24, tip=.62, root=.45, bone=bn)

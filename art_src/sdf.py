"""sdf.py : лепка полем расстояний. Плавно слитые шары, капсулы и вырезы -> сетка четырёхугольников (surface nets). Без Blender.
f(P[n,3]) -> расстояние, меньше нуля внутри. net(f, lo, hi, шаг) -> точки, грани лицом наружу"""
import numpy as np
A = np.asarray
def ell(c, r, R=None):   # эллипсоид; R: поворот 3x3
    c = A(c, float); r = np.ones(3) * r
    def f(P): q = P - c; q = q @ R if R is not None else q; k = np.linalg.norm(q / r, axis=1); g = np.linalg.norm(q / (r * r), axis=1) + 1e-9; return k * (k - 1) / g
    return f
def cap(a, b, ra, rb=None):   # капсула с разными концами
    a, b = A(a, float), A(b, float); rb = ra if rb is None else rb; d = b - a; L = d @ d + 1e-12
    def f(P): h = np.clip((P - a) @ d / L, 0, 1); return np.linalg.norm(P - a - h[:, None] * d, axis=1) - (ra + (rb - ra) * h)
    return f
def path(pts, rs):   # цепочка капсул
    rs = np.ones(len(pts)) * rs; L = [cap(p, q, r, s) for p, q, r, s in zip(pts, pts[1:], rs, rs[1:])]; return lambda P: np.min([g(P) for g in L], axis=0)
def rbox(c, h, r=.02, R=None):   # скруглённая коробка, h половины сторон
    c, h = A(c, float), A(h, float) - r
    def f(P): q = P - c; q = np.abs(q @ R if R is not None else q) - h; return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r
    return f
def tor(c, R0, r, ax=1):
    c = A(c, float); o = [i for i in range(3) if i != ax]
    return lambda P: np.hypot(np.hypot(P[:, o[0]] - c[o[0]], P[:, o[1]] - c[o[1]]) - R0, P[:, ax] - c[ax]) - r
def smin(a, b, k):
    if k <= 0: return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * .25
def add(k, *F): return lambda P: __import__('functools').reduce(lambda x, y: smin(x, y, k), [g(P) for g in F])
def cut(k, a, *B): return lambda P: __import__('functools').reduce(lambda x, y: -smin(-x, y, k), [g(P) for g in B], a(P))   # a минус всё из B
def both(k, a, b): return lambda P: -smin(-a(P), -b(P), k)
def mir(f, ax=0): return lambda P: f(np.where(np.arange(3) == ax, np.abs(P), P))   # зеркально
def turn(f, yaw=0., pitch=0., roll=0., at=(0, 0, 0)):
    from math import cos, sin; Y = A([[cos(yaw), 0, sin(yaw)], [0, 1, 0], [-sin(yaw), 0, cos(yaw)]]); X = A([[1, 0, 0], [0, cos(pitch), -sin(pitch)], [0, sin(pitch), cos(pitch)]]); Z = A([[cos(roll), -sin(roll), 0], [sin(roll), cos(roll), 0], [0, 0, 1]]); M = Y @ X @ Z; at = A(at, float); return lambda P: f((P - at) @ M)
def wob(f, amp, fr, seed=0):   # мелкая неровность
    r = np.random.default_rng(seed); D = r.normal(size=(6, 3)); D /= np.linalg.norm(D, axis=1, keepdims=True); ph = r.uniform(0, 6.28, 6); w = r.uniform(.7, 1.6, 6)
    return lambda P: f(P) + amp * sum(np.sin(P @ d * fr * k + p) for d, p, k in zip(D, ph, w)) / 3
def net(f, lo, hi, h):
    lo, hi = A(lo, float), A(hi, float); n = np.ceil((hi - lo) / h).astype(int) + 1; ax = [lo[i] + np.arange(n[i]) * h for i in range(3)]; G = np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3)
    F = np.concatenate([f(g) for g in np.array_split(G, max(1, len(G) // 200000))]).reshape(n); s = F < 0; m = n - 1
    acc = np.zeros((*m, 3)); cnt = np.zeros(m); I = np.stack(np.meshgrid(*[np.arange(k) for k in m], indexing='ij'), -1)
    for a in range(3):
        o = [i for i in range(3) if i != a]
        for p in (0, 1):
            for q in (0, 1):
                b = np.zeros(3, int); b[o[0]] = p; b[o[1]] = q; e = b.copy(); e[a] = 1
                g = lambda X, d: X[d[0]:d[0] + m[0], d[1]:d[1] + m[1], d[2]:d[2] + m[2]]; f0, f1 = g(F, b), g(F, e); x = g(s, b) != g(s, e); t = np.where(x, f0 / np.where(f0 == f1, 1, f0 - f1), 0); pos = np.broadcast_to(b, (*m, 3)).astype(float).copy(); pos[..., a] = t; acc += pos * x[..., None]; cnt += x
    use = cnt > 0; idx = np.full(m, -1); idx[use] = np.arange(use.sum()); V = lo + (I[use] + acc[use] / cnt[use][:, None]) * h; Q = []
    for a in range(3):
        u, w = (a + 1) % 3, (a + 2) % 3; sl = [slice(1, -1)] * 3; sl[a] = slice(0, -1); s2 = list(sl); s2[a] = slice(1, None); x0, x1 = s[tuple(sl)], s[tuple(s2)]; c = np.argwhere(x0 != x1)
        if not len(c): continue
        fl = x0[tuple(c.T)]; off = np.ones(3, int); off[a] = 0; c = c + off; k = []
        for du, dw in ((-1, -1), (0, -1), (0, 0), (-1, 0)): e = c.copy(); e[:, u] += du; e[:, w] += dw; k.append(idx[tuple(e.T)])
        k = np.stack(k, 1); Q.append(np.where(fl[:, None], k, k[:, ::-1]))
    Q = np.concatenate(Q); e = h * .25
    for _ in range(2): g = np.stack([(f(V + d) - f(V - d)) / (2 * e) for d in np.eye(3) * e], 1); d = f(V); V = V - g * (np.clip(d, -h * .5, h * .5) / np.maximum((g * g).sum(1), .2))[:, None]
    return V, Q
def sculpt(K, m, f, lo, hi, h, grp='k', uv=None):   # m: имя материала или [(поле, имя)...] плюс имя по умолчанию последним
    V, Q = net(f, lo, hi, h); mat = m
    if not isinstance(m, str): C = V[Q].mean(1); mat = np.full(len(Q), len(m) - 1); [mat.__setitem__((fld(C) < 0) & (mat == len(m) - 1), i) for i, (fld, _) in enumerate(m[:-1])]; N = [q[1] for q in m[:-1]] + [m[-1]]; mat = [N[i] for i in mat]
    K.put(grp, mat, V, Q.tolist(), True, uv); return K

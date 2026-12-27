# blender -b --factory-startup -P manor_check.py : ищет в поместье мигающие плоскости, вещи друг в друге, двери в мебели и незамкнутые сетки
import sys, os; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); import numpy as np, bake as BK
G = {}; BK.bake = lambda n, K, L, I, *a, **k: G.update(K=K, I=I)
import kit, inspect
def tag():   # строка manor.py и имя мебели, которая это поставила
    f = sys._getframe(2); w = []
    while f:
        c = f.f_code
        if c.co_filename.endswith('manor.py'):
            if c.co_name in ('tilewall', 'small', 'vase', 'fallen', 'spot', 'leaf', '<listcomp>', '<lambda>', 'f'): w += [c.co_name] if c.co_name[0] != '<' else []; f = f.f_back; continue
            w.append(f'{f.f_lineno}'); break
        if c.co_name not in ('put', 'box', 'solid', 'lathe', 'ball', 'tube', 'slab', 'quad', '<listcomp>', '<lambda>'): w.append(c.co_name)
        f = f.f_back
    return ':'.join(w[::-1])
TP, TS = {}, []; p0, s0 = kit.Kit.put, kit.Kit.solid; CNT = [0]
def put(s, grp, *a, **k): r = p0(s, grp, *a, **k); TP.setdefault(grp, []).append((tag(), s.T.copy(), s.M.copy())); return r
def solid(s, *a, **k): r = s0(s, *a, **k); TS.append((len(s.col) - 1, tag())); return r
kit.Kit.put = put; kit.Kit.solid = solid; sys.argv = ['x', '--', '.', '1', '1']
src = open(os.path.join(HERE, 'manor.py'), encoding='utf8').read(); exec(compile(src, os.path.join(HERE, 'manor.py'), 'exec'), {'__name__': 'm', '__file__': os.path.join(HERE, 'manor.py')})
K, I = G['K'], G['I']; from collections import defaultdict
def nrm(p): return sum((np.cross(p[i] - p[0], p[i + 1] - p[0]) for i in range(1, len(p) - 1)), np.zeros(3))
# 1. плоскости в одном месте
PL = defaultdict(list); CB = [(1, 0, 0), (0, 1, 0), (0, 0, 1)]
for g in ('room', 'props'):
    for q, (mat, W, *_r) in enumerate(K.g[g]):
        rf = _r[4]; ce = W.mean(0)
        for f in _r[1]:
            p = W[f]; n = nrm(p); n = n if n @ ((np.array(rf[:3]) - p.mean(0)) * (1 if len(rf) == 3 else -1) if rf is not None and not isinstance(rf, str) else p.mean(0) - ce) > 0 else -n; sg = np.sign(n[np.abs(n).argmax()]); a = np.linalg.norm(n) / 2
            if a < .012: continue
            n = np.abs(n) / (2 * a); ax = int(n.argmax())
            if n[ax] < .9999: continue
            o = [i for i in range(3) if i != ax]; lo, hi = p[:, o].min(0), p[:, o].max(0); PL[ax, sg, round(p[0, ax] / .002)].append((p[0, ax], lo, hi, mat if isinstance(mat, str) else mat[0], TP[g][q][0], g, q))
seen = {}
for (ax, sg, k), v in list(PL.items()):
    w = v + PL.get((ax, sg, k + 1), [])
    for i, a in enumerate(v):
        for b in w[i + 1:]:
            if a[5:] == b[5:] or abs(a[0] - b[0]) > .0025: continue
            d = np.minimum(a[2], b[2]) - np.maximum(a[1], b[1])
            if (d > .02).all() and d[0] * d[1] > .006:
                if a[3] == b[3] and a[4] == b[4]: continue
                key = (a[4], a[3], b[4], b[3]); s = seen.setdefault(key, [0, 0, None]); s[0] += d[0] * d[1]; s[1] += 1; s[2] = (ax, round(a[0], 3), np.round(np.maximum(a[1], b[1]), 2).tolist())
print('== ПЛОСКОСТИ', len(seen)); [print('П %.2f' % s[0], s[1], k, s[2]) for k, s in sorted(seen.items(), key=lambda q: -q[1][0])[:70]]
# 2. тела друг в друге (по повёрнутым коробкам, SAT)
S = [(np.array(K.col[i][0]), t) for i, t in TS]
def sat(a, b):
    m = 9.
    for V in (a, b):
        for e in ((0, 1), (0, 2), (0, 4)):
            n = V[e[1]] - V[e[0]]; n = n / (np.linalg.norm(n) + 1e-9); x, y = a @ n, b @ n; m = min(m, min(x.max(), y.max()) - max(x.min(), y.min()))
            if m <= .03: return 0
    return m
SK = ('wall', 'slab', 'stairs', 'ramp'); W_ = [any(k in t for k in SK) for _, t in S]; print('== ТЕЛА')
for i in range(len(S)):
    for j in range(i + 1, len(S)):
        if W_[i] and W_[j] or S[i][1] == S[j][1] and 'small' not in S[i][1] and S[i][1].count(':') and np.allclose(S[i][0].mean(0), S[j][0].mean(0), atol=1.2): continue
        m = sat(S[i][0], S[j][0])
        if m > (.10 if W_[i] or W_[j] else .03): print('Т %.2f' % m, S[i][1], S[j][1], np.round(S[i][0].mean(0), 2).tolist(), np.round(S[j][0].mean(0), 2).tolist())
GR = defaultdict(list)
for q, (mat, W, *_r) in enumerate(K.g['props']):
    t, T_, M_ = TP['props'][q]; GR[(t, tuple(np.round(T_, 3)), tuple(np.round(M_, 3).ravel())) + ((q,) if not np.abs(T_).any() or 'small' in t or 'book' == t else ())].append(W)
OB = []
for k, v in GR.items():
    V = np.concatenate(v); M_ = np.array(k[2]).reshape(3, 3); L_ = V @ M_; lo, hi = L_.min(0), L_.max(0)
    if (hi - lo).min() < .035: continue
    lo, hi = lo + .02, hi - .02; OB.append((np.array([[(hi if i >> a & 1 else lo)[a] for a in range(3)] for i in range(8)]) @ M_.T, k[0]))
print('== ВЕЩИ', len(OB)); C_ = np.array([o[0].mean(0) for o in OB])
for i in range(len(OB)):
    for j in np.where(np.linalg.norm(C_[i + 1:] - C_[i], axis=1) < 3)[0] + i + 1:
        if OB[i][1] == OB[j][1] and np.linalg.norm(C_[i] - C_[j]) < .02: continue
        m = sat(OB[i][0], OB[j][0])
        if m > .03: print('В %.2f' % m, OB[i][1], OB[j][1], np.round(C_[i], 2).tolist(), np.round(C_[j], 2).tolist())
# 3. двери: сектор петля..петля+1.62
print('== ДВЕРИ')
for l in I['leaves']:
    p = np.array(l['p']); c, s = np.cos(l['yaw']), np.sin(l['yaw']); R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]); h = p + R @ np.array([-.71, 0, 0]); out = {}
    for g in ('room', 'props'):
        for q, (mat, W, *_r) in enumerate(K.g[g]):
            t = TP[g][q][0]
            if any(k in t for k in ('wall', 'leaf', 'slab', 'floor', 'stairs')): continue
            v = (W - h) @ R; v[:, 2] *= l.get('sg', 1); ok = (W[:, 1] - p[1] > .06) & (W[:, 1] - p[1] < 2.3)   # в осях двери: x вдоль полотна
            r = np.hypot(v[:, 0], v[:, 2]); a = np.arctan2(-v[:, 2], v[:, 0]); bad = ok & (r < 1.44) & (r > .12) & (a > .06) & (a < 1.70)
            if bad.any(): e = out.setdefault(t, [0, 9., np.zeros(3)]); e[0] += int(bad.sum()); e[1] = min(e[1], float(a[bad].min())); e[2] = np.round(W[bad].mean(0), 2)
    if out: print('Д', l['id'], np.round(p, 2).tolist(), '; '.join(f'{k} {v[0]} с {v[1]:.2f} {v[2].tolist()}' for k, v in out.items()))
# вещи, которые появляются на местах: не внутри ли они мебели
print('== МЕСТА')
for s in I['spots'] + [dict(p=v['pos'], k='ст ' + k) for k, v in I['stations'].items()]:
    p = np.array(s['p']); y = .12 if s['k'] == 'low' else .10 if s['k'] == 'top' else .4; c = np.array([[(i >> a & 1) * 2 - 1 for a in range(3)] for i in range(8)]) * (.10, .06, .10) + p + (0, y, 0)
    for V, t in S:
        if sat(c, V): print('М', s['k'], np.round(p, 2).tolist(), t, np.round(V.mean(0), 2).tolist())
# 4. незамкнутые сетки без указанной стороны
print('== ОТКРЫТЫЕ'); op = defaultdict(int)
for g in K.g:
    for q, (mat, W, L, F, sm, uv, ref, *_r) in enumerate(K.g[g]):
        if ref is not None: continue
        E = defaultdict(int); key = [tuple(np.round(x, 5)) for x in W]
        for f in F:
            for i in range(len(f)):
                e = tuple(sorted((key[f[i]], key[f[(i + 1) % len(f)]])))
                if e[0] != e[1]: E[e] += 1
        n = sum(v == 1 for v in E.values())
        if n: op[TP.get(g, [('?',)] * 9999)[q][0] if g in TP else g, mat if isinstance(mat, str) else mat[0]] += 1
[print('О', *k, v) for k, v in op.items()]

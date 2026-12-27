# kit.py: набор для лепки из Blender. Координаты Godot (Y вверх). Пишет .bin: части по материалам, UV в метрах, свет в вершинах или в карте.
import numpy as np, bpy, struct
R3 = lambda yaw=0., pitch=0., roll=0.: (lambda cy, sy, cp, sp, cr, sr: np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]]) @ np.array([[cr, -sr, 0], [sr, cr, 0], [0, 0, 1]]))(np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch), np.cos(roll), np.sin(roll))
class Kit:
    def __init__(s, scale=None): s.g = {}; s.col = []; s.sc = scale or {}; s.M = np.eye(3); s.T = np.zeros(3); s.S = np.ones(3); s.sw = None
    def at(s, pos=(0, 0, 0), yaw=0., pitch=0., roll=0., scale=1.): s.M = R3(yaw, pitch, roll); s.T = np.array(pos, float); s.S = np.ones(3) * scale; return s
    def sway(s, w=0., pivot=None, ph=0., pw=1.5): s.sw = (w, np.array(pivot, float), ph, pw) if w else None; return s   # всё, что добавят дальше, качается вокруг точки
    def put(s, grp, mat, V, F, smooth=False, uv=None, ref=None, along=None):
        V = np.asarray(V, float); L = V * s.S; W = L @ s.M.T + s.T; s.g.setdefault(grp, []).append((mat, W, L, F, smooth, uv, ref, along, s.sw)); return s
    def box(s, grp, mat, c, z, bv=.02, col=False, smooth=False):   # коробка с фаской
        c = np.array(c, float); h = np.array(z, float) / 2; b = min(bv, h.min() * .49)
        if col: s.solid(c, z)
        V, idx = [], {}
        for i in range(8):
            q = np.array([(i >> k & 1) * 2 - 1 for k in range(3)])
            for a in range(3): v = q * (h - b); v[a] = q[a] * h[a]; idx[i, a] = len(V); V.append(c + v)
        F = []
        for a in range(3):
            u, w = (a + 1) % 3, (a + 2) % 3
            for sg in (0, 1): F.append([idx[sg << a | p << u | r << w, a] for p, r in ((0, 0), (1, 0), (1, 1), (0, 1))])
            for p in (0, 1):
                for r in (0, 1): k = p << u | r << w; F.append([idx[k, u], idx[k | 1 << a, u], idx[k | 1 << a, w], idx[k, w]])
        for i in range(8): F.append([idx[i, 0], idx[i, 1], idx[i, 2]])
        return s.put(grp, mat, V, F, smooth, along=int(np.argmax(h)))
    def solid(s, c, z):
        h = np.array(z, float) / 2; V = np.array([[(i >> k & 1) * 2 - 1 for k in range(3)] for i in range(8)]) * h + np.array(c, float); s.col.append((V * s.S @ s.M.T + s.T, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])); return s
    fine = 1.   # во сколько раз глаже круглое
    def lathe(s, grp, mat, c, prof, n=16, smooth=True, squash=1., arc=1.):   # тело вращения вокруг Y: [(радиус, высота)]
        n = round(n * s.fine) if smooth else n
        a = np.arange(n + (arc < 1)) / n * 2 * np.pi * arc; m = len(a); V = [(c[0] + r * np.cos(t), c[1] + y, c[2] + r * np.sin(t) * squash) for r, y in prof for t in a]; F = [[i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j] for i in range(len(prof) - 1) for j in range(n if arc >= 1 else m - 1)]
        if arc >= 1: F += [list(range(m)), list(range((len(prof) - 1) * m, len(prof) * m))]
        rr = max(p[0] for p in prof); C_ = max(1, round(2 * np.pi * rr * .8 / s.sc.get(mat, 1.))) if s.sc.get(mat, 1.) < 2 * np.pi * rr else 2 * np.pi * rr / s.sc.get(mat, 1.); vl = np.r_[0, np.cumsum([np.hypot(b[0] - a_[0], b[1] - a_[1]) for a_, b in zip(prof[:-1], prof[1:])])] / s.sc.get(mat, 1.); G = [[(j / n * C_, vl[i]), ((j + 1) / n * C_, vl[i]), ((j + 1) / n * C_, vl[i + 1]), (j / n * C_, vl[i + 1])] for i in range(len(prof) - 1) for j in range(n if arc >= 1 else m - 1)]
        return s.put(grp, mat, V, F, smooth, along=G)
    def ball(s, grp, mat, c, r, n=14, sm=True): n = round(n * s.fine) if sm else n; r = np.ones(3) * r; k = max(5, n // 2 + 1); t = np.linspace(.02, np.pi - .02, k); a = np.arange(n) / n * 2 * np.pi; V = [(c[0] + r[0] * np.sin(i) * np.cos(j), c[1] - r[1] * np.cos(i), c[2] + r[2] * np.sin(i) * np.sin(j)) for i in t for j in a]; F = [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(k - 1) for j in range(n)] + [list(range(n)), list(range((k - 1) * n, k * n))]; q = np.pi * r.mean() / s.sc.get(mat, 1.); G = [[(j / n * 2 * q, i / (k - 1) * q), ((j + 1) / n * 2 * q, i / (k - 1) * q), ((j + 1) / n * 2 * q, (i + 1) / (k - 1) * q), (j / n * 2 * q, (i + 1) / (k - 1) * q)] for i in range(k - 1) for j in range(n)]; return s.put(grp, mat, V, F, sm, along=G)
    def tube(s, grp, mat, P, r, n=8, smooth=True):   # трубка по точкам, r число или список
        P = np.array(P, float); r = np.ones(len(P)) * r; V = []
        if smooth and 3 <= len(P) <= 7:   # мало точек: плавная кривая через них
            Q = np.r_[[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]; t = np.linspace(0, 1, 4)[:-1, None]; N_ = [.5 * (2 * Q[i] + (Q[i + 1] - Q[i - 1]) * t + (2 * Q[i - 1] - 5 * Q[i] + 4 * Q[i + 1] - Q[i + 2]) * t ** 2 + (-Q[i - 1] + 3 * Q[i] - 3 * Q[i + 1] + Q[i + 2]) * t ** 3) for i in range(1, len(P))]; r = np.interp(np.r_[np.arange(0, len(P) - 1, 1 / 3)[:3 * (len(P) - 1)], len(P) - 1], np.arange(len(P)), r); P = np.r_[np.concatenate(N_), [P[-1]]]
        up = np.array([.13, 1, .21])
        for i, p in enumerate(P): d = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]; d /= np.linalg.norm(d) + 1e-9; a = np.cross(d, up); a /= np.linalg.norm(a) + 1e-9; b = np.cross(d, a); V += [p + r[i] * (np.cos(t) * a + np.sin(t) * b) for t in np.arange(n) / n * 2 * np.pi]
        k_ = s.sc.get(mat, 1.); L_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))] / k_
        return s.put(grp, mat, V, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(len(P) - 1) for j in range(n)] + [list(range(n)), list(range((len(P) - 1) * n, len(P) * n))], smooth, along=[[(j / n * 2 * np.pi * r[i] / k_, L_[i]), ((j + 1) / n * 2 * np.pi * r[i] / k_, L_[i]), ((j + 1) / n * 2 * np.pi * r[i] / k_, L_[i + 1]), (j / n * 2 * np.pi * r[i] / k_, L_[i + 1])] for i in range(len(P) - 1) for j in range(n)])
    def slab(s, grp, mat, poly, z0, z1, bv=.0, smooth=False):   # контур в плоскости XY, вытянутый по Z, с фаской спереди (z1)
        P = np.array(poly, float); n = len(P); q = np.roll(P, -1, 0) - np.roll(P, 1, 0); nr = np.stack([q[:, 1], -q[:, 0]], 1); nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-9; area = (P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1]).sum(); nr *= np.sign(area); sg = np.sign(z1 - z0)
        R = [(P, z0), (P, z1 - bv * sg)] + ([(P - nr * bv, z1)] if bv else []); V = [(a, b, z) for p, z in R for a, b in p]; F = [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(len(R) - 1) for j in range(n)] + [list(range(n)), list(range((len(R) - 1) * n, len(R) * n))]; return s.put(grp, mat, V, F, smooth)
    def quad(s, grp, mat, a, b, c, d, uv=None, ref=(0, 5, 6)): return s.put(grp, mat, [a, b, c, d], [[0, 1, 2, 3]], False, uv, ref)   # ref: точка, к которой обращена лицевая сторона
    def mesh(s, grp):   # -> объект Blender, UV0 по материалу
        V, F, MI, SM, UV, mats, SW = [], [], [], [], [], [], []; o = 0; RF = {}; KP = {}
        for mat, W, L, Fs, sm, uv, ref, al, sw in s.g[grp]:
            ml = mat if isinstance(mat, list) else None   # материал на каждую грань
            for m_ in (dict.fromkeys(ml) if ml else [mat]): (mats.append(m_) if m_ not in mats else None)
            mat = ml[0] if ml else mat; k = s.sc.get(mat, 1.)
            if isinstance(ref, str): KP.update((len(F) + q, sum((np.cross(W[f[i]] - W[f[0]], W[f[i + 1]] - W[f[0]]) for i in range(1, len(f) - 1)), np.zeros(3))) for q, f in enumerate(Fs))   # 'keep': сторона по порядку вершин
            elif ref is not None: RF.update((len(F) + q, np.array(ref, float)) for q in range(len(Fs)))
            for fi, f in enumerate(Fs):
                p = L[f]; nr = sum((np.cross(p[i] - p[0], p[(i + 1) % len(f)] - p[0]) for i in range(1, len(f) - 1)), np.zeros(3)); a = np.abs(nr).argmax(); F.append([o + i for i in f]); MI.append(mats.index(ml[fi] if ml else mat)); SM.append(sm)
                if uv is not None: UV += [uv[i] for i in f]
                elif isinstance(al, list):
                    if fi < len(al): UV += al[fi]
                    else: UV += [(p_[0] / k, p_[2] / k) for p_ in p]   # крышка
                elif al is not None and al != a: UV += [(p_[3 - a - al], p_[al]) / np.float64(k) for p_ in p]   # волокна вдоль длинной стороны
                else: UV += [((p_[2], p_[1]) if a == 0 else (p_[0], p_[2]) if a == 1 else (p_[0], p_[1])) / np.float64(k) for p_ in p]
            V.append(W); o += len(W); q = np.zeros((len(W), 4)); (q.__setitem__((slice(None), 0), sw[0] * np.linalg.norm(W - sw[1], axis=1) ** sw[3]), q.__setitem__((slice(None), 1), sw[2])) if sw else None; SW.append(q)
        V = np.concatenate(V); B = np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1); me = bpy.data.meshes.new(grp); me.from_pydata(B.tolist(), [], F); me.polygons.foreach_set('material_index', MI); me.polygons.foreach_set('use_smooth', SM); u = me.uv_layers.new(name='UV0'); u.data.foreach_set('uv', np.array(UV, float).ravel())
        for m in mats: me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        wa = me.color_attributes.new('warm', 'FLOAT_COLOR', 'CORNER'); vi = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', vi); wa.data.foreach_set('color', np.concatenate(SW)[vi].ravel())
        ob = bpy.data.objects.new(grp, me); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
        for i, r in RF.items(): q = me.polygons[i]; c, n = np.array(q.center), np.array(q.normal); (q.flip() if ((np.array([r[0], -r[2], r[1]]) - c) @ n < 0) == (len(r) == 3) else None)   # ref из четырёх чисел: смотреть ОТ этой точки
        for i, r in KP.items(): q = me.polygons[i]; (q.flip() if np.array(q.normal) @ (r[0], -r[2], r[1]) < 0 else None)
        me.update(); me.set_sharp_from_angle(angle=.9); ob.select_set(False); return ob
def bake(ob, far=.45, k=18):   # затенение в стыках и под навесами: лучи из каждой вершины
    from mathutils.bvhtree import BVHTree; from mathutils import Vector
    me = ob.data; me.calc_loop_triangles(); co = [v.co[:] for v in me.vertices]; T = BVHTree.FromPolygons(co, [tuple(t.vertices) for t in me.loop_triangles]); nl = len(me.loops); nn = np.empty(nl * 3); me.corner_normals.foreach_get('vector', nn); nn = nn.reshape(-1, 3); vi = np.empty(nl, int); me.loops.foreach_get('vertex_index', vi)
    i = np.arange(k) + .5; z = 1 - i / k * .92; r = np.sqrt(1 - z * z); a = i * 2.399963; D = np.stack([r * np.cos(a), r * np.sin(a), z], 1); key = {}; A = np.ones((nl, 4)); ws = z / z.sum()
    for l in range(nl):
        n = nn[l]; q = (vi[l], round(n[0], 1), round(n[1], 1), round(n[2], 1))
        if q not in key:
            t = np.array((0, 0, 1.) if abs(n[2]) < .9 else (1., 0, 0)); u = np.cross(t, n); u /= np.linalg.norm(u) + 1e-9; w = np.cross(n, u); d = D @ np.stack([u, w, n]); p = Vector(np.array(co[vi[l]]) + n * .006); o = 0.
            for j in range(k):
                h = T.ray_cast(p, Vector(d[j]), far)[3]
                if h is not None: o += ws[j] * (1 - h / far) ** .6
            key[q] = 1 - min(1., o * 1.15)
        A[l, 0] = key[q]
    c = me.color_attributes.new('dark', 'FLOAT_COLOR', 'CORNER'); c.data.foreach_set('color', A.ravel())
def write(path, obs, uv2=False, light=()):   # light: имена цветовых слоёв
    out = []
    for ob in obs:
        me = ob.data; me.calc_loop_triangles(); nl = len(me.loops); vi = np.empty(nl, int); me.loops.foreach_get('vertex_index', vi); co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)[vi]; nn = np.empty(nl * 3); me.corner_normals.foreach_get('vector', nn); nn = nn.reshape(-1, 3)
        def uvs(n): a = np.empty(nl * 2); me.uv_layers[n].data.foreach_get('uv', a); a = a.reshape(-1, 2); a[:, 1] = 1 - a[:, 1]; return a
        u0 = uvs('UV0'); u1 = uvs('LM') if uv2 else np.zeros((nl, 2)); C = []
        for l in ('warm', 'dark'):
            if l in light: a = np.empty(nl * 4); me.color_attributes[l].data.foreach_get('color', a); C.append(a.reshape(-1, 4))
            else: C.append(np.zeros((nl, 4)))
        tr = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get('loops', tr); tr = tr.reshape(-1, 3); mi = np.empty(len(tr), int); me.loop_triangles.foreach_get('material_index', mi); ma = np.stack([co[:, 0], co[:, 2], -co[:, 1]], 1); na = np.stack([nn[:, 0], nn[:, 2], -nn[:, 1]], 1); A = np.concatenate([ma, na, u0, u1, *C], 1).astype('<f4')
        for i, m in enumerate(me.materials):
            t = tr[mi == i]
            if not len(t): continue
            K = np.unique(np.round(A[t.ravel()], 4), axis=0, return_index=True, return_inverse=True); out.append((f'{ob.name}|{m.name}', A[t.ravel()][K[1]], K[2].reshape(-1, 3)[:, ::-1]))
    with open(path, 'wb') as f:
        f.write(struct.pack('<i', len(out)))
        for n, a, t in out:
            f.write(struct.pack('<48sii', n.encode(), len(a), len(t)))
            for x, y in ((0, 3), (3, 6), (6, 8), (8, 10), (10, 14), (14, 18)): f.write(a[:, x:y].tobytes() if x < 10 else a[:, x:y].astype('<f2').tobytes())
            f.write(np.ascontiguousarray(t).astype('<i4').tobytes())
    print('ФАЙЛ', path.split('/')[-1], sum(len(t) for *_, t in out), 'треугольников')
def write_col(path, k): V = np.concatenate([v[[i for q in f for i in (q[0], q[1], q[2], q[0], q[2], q[3])]] for v, f in k.col]); np.ascontiguousarray(V).astype('<f4').tofile(path)

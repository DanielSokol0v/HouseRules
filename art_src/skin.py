# skin.py: развёртка и запекание текстур для слепленных моделей. Для каждой точки текстуры считается место на поверхности,
# материал (мех, вязка, джинса, чешуя, перо, кожа...) даёт цвет, рельеф, глянец. Итог: цвет, нормали, карта (затенение, шероховатость, высота).
import numpy as np, bpy, struct, time
from concurrent.futures import ThreadPoolExecutor
from pngw import png
RV = np.random.default_rng(11).random((64, 64, 64)).astype(np.float32); T2 = 2 * np.pi
def hexc(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def val(p, f, o=0.):   # гладкий шум 0..1
    q = p * f + o; i = np.floor(q).astype(np.int32); t = (q - i).astype(np.float32); t = t * t * (3 - 2 * t); a, b = i & 63, (i + 1) & 63; x, y, z = t[..., 0], t[..., 1], t[..., 2]; g = lambda u, v, w: RV[u[..., 0], v[..., 1], w[..., 2]]
    c = lambda w: (g(a, a, w) * (1 - x) + g(b, a, w) * x) * (1 - y) + (g(a, b, w) * (1 - x) + g(b, b, w) * x) * y
    return c(a) * (1 - z) + c(b) * z
def fbm(p, f, n=4, o=0.): return sum(val(p, f * 2 ** i, o + i * 7.3) * .5 ** i for i in range(n)) / sum(.5 ** i for i in range(n))
def cells(p, f, jit=.75):   # ближайшая клетка: расстояние, смещение от центра, случайное число, зазор до соседней
    q = p * f; i = np.floor(q).astype(np.int32); b1 = np.full(len(p), 9., np.float32); b2 = b1.copy(); v1 = np.zeros((len(p), 3), np.float32); r1 = np.zeros(len(p), np.float32)
    for a in range(-1, 2):
        for b in range(-1, 2):
            for c in range(-1, 2):
                k = i + (a, b, c); m = k & 63; o = np.stack([RV[m[:, 0], m[:, 1], m[:, 2]], RV[m[:, 1], m[:, 2], m[:, 0]], RV[m[:, 2], m[:, 0], m[:, 1]]], -1); d = q - (k + .5 + (o - .5) * jit); l = np.sqrt((d * d).sum(-1)); n = l < b1
                b2 = np.where(n, b1, np.minimum(b2, l)); v1[n] = d[n]; r1[n] = o[n, 0]; b1 = np.where(n, l, b1)
    return b1, v1, r1, b2 - b1
def lic(p, n, flow, cell, steps=9, o=0.):   # штрихи вдоль направления роста
    s = val(p, 1 / cell, o); 
    for sg in (1, -1):
        q = p.copy()
        for _ in range(steps): v = flow(q); v = v - n * (v * n).sum(-1, keepdims=True); q = q + sg * cell * .75 * v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-6); s = s + val(q, 1 / cell, o)
    s = s / (2 * steps + 1); return np.clip(.5 + (s - .5) * 1.25 * np.sqrt(2 * steps + 1) * .75, 0, 1)
def unwrap(P, T, margin=.004):
    me = bpy.data.meshes.new('u'); me.from_pydata(P.tolist(), [], T.tolist()); o = bpy.data.objects.new('u', me); bpy.context.scene.collection.objects.link(o); [q.select_set(False) for q in bpy.context.selected_objects]; bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=margin, area_weight=.3, correct_aspect=True, scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    a = np.empty(len(T) * 6); me.uv_layers.active.data.foreach_get('uv', a); bpy.data.objects.remove(o); return a.reshape(-1, 3, 2)
def raster(UV, S):   # -> номер треугольника и доли вершин для каждой точки
    I = np.full((S, S), -1, np.int32); B = np.zeros((S, S, 3), np.float32); X = UV * S - .5
    for t, q in enumerate(X):
        (ax, ay), (bx, by), (cx, cy) = q; x0, x1 = max(0, int(np.floor(min(ax, bx, cx)))), min(S - 1, int(np.ceil(max(ax, bx, cx)))); y0, y1 = max(0, int(np.floor(min(ay, by, cy)))), min(S - 1, int(np.ceil(max(ay, by, cy)))); d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(d) < 1e-12: continue
        y, x = np.mgrid[y0:y1 + 1, x0:x1 + 1]; u = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / d; v = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / d; w = 1 - u - v; m = (u > -.03) & (v > -.03) & (w > -.03); I[y[m], x[m]] = t; B[y[m], x[m]] = np.stack([u[m], v[m], w[m]], -1)
    return I, B
def par(f, n, *a, step=6000):   # f по кускам в потоках
    with ThreadPoolExecutor(5) as ex: r = list(ex.map(lambda i: f(*[q[i:i + step] for q in a]), range(0, n, step)))
    return tuple(np.concatenate(c) for c in zip(*r)) if isinstance(r[0], tuple) else np.concatenate(r)
unit = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)
TE = np.array([(1, 1, 1), (1, -1, -1), (-1, 1, -1), (-1, -1, 1)], float)
def grad4(b, p, e=.0025): return unit(sum(k * b.dist(p + k * e)[:, None] for k in TE))
def dilate(a, m, n=8):
    for _ in range(n):
        s = np.zeros_like(a); c = np.zeros(m.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)): q = np.roll(m, (dy, dx), (0, 1)); s += np.roll(a, (dy, dx), (0, 1)) * q[..., None]; c += q
        f = ~m & (c > 0); a = a.copy(); a[f] = s[f] / c[f][:, None]; m = m | f
    return a
def bake(b, P, N, T, look, tang, path, S=1024, aos=((.012, .25), (.045, .4), (.11, .35))):
    """look(p, n, b) -> цвет 0..1, высота в метрах, шероховатость, мех 0..1; tang(p) -> направление роста. Возвращает развёрнутую сетку."""
    t0 = time.time(); say = lambda w: print('     ', w, round(time.time() - t0, 1), 'с', flush=True); UV = unwrap(P, T); say('развёртка'); UV[..., 1] = 1 - UV[..., 1]; key = np.round(np.c_[T.ravel(), UV.reshape(-1, 2) * 8192]).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); vi = T.ravel()[first]; T_ = inv.reshape(-1, 3); uv = UV.reshape(-1, 2)[first]; p, n = P[vi], N[vi]
    t = tang(p); t = t - n * (t * n).sum(-1, keepdims=True); t = unit(t); I, B = raster(UV, S); m = I >= 0; tri = T_[I[m]]; w = B[m][..., None]; at = lambda a: (a[tri] * w).sum(1); q, ni, ti = at(p), unit(at(n)), at(t); L = len(q); od = np.lexsort(np.floor(q / .07).astype(int).T); back = np.argsort(od); q, ni, ti = q[od], ni[od], ti[od]   # соседние точки рядом: дальние части тела можно не считать
    say('точки')
    def geo(q, ni):
        for _ in range(2): q = q - ni * np.clip(b.dist(q), -.006, .006)[:, None]
        g = grad4(b, q); g = np.where((g * ni).sum(-1, keepdims=True) < .2, ni, g); ao = sum(k * np.clip(b.dist(q + g * d) / d, 0, 1) for d, k in aos); return q, g, ao
    q, g, ao = par(geo, L, q, ni); say('поверхность'); c, h, r, fur = par(lambda q, g: look(q, g, b), L, q, g)
    say('узор'); q, g, ao, c, h, r, fur, ni, ti = [a[back] for a in (q, g, ao, c, h, r, fur, ni, ti)]
    full = lambda a: (lambda z: (z.__setitem__(m, a), z)[1])(np.zeros((S, S) + a.shape[1:], np.float32)); PM, HM = full(q.astype(np.float32)), full(h.astype(np.float32)); 
    def der(ax):   # производная по карте внутри одного куска развёртки
        f, k = np.roll(m, -1, ax), np.roll(m, 1, ax); dp1, dp0 = np.roll(PM, -1, ax) - PM, PM - np.roll(PM, 1, ax); dh1, dh0 = np.roll(HM, -1, ax) - HM, HM - np.roll(HM, 1, ax); f = f & (np.linalg.norm(dp1, axis=-1) < .008); k = k & (np.linalg.norm(dp0, axis=-1) < .008); s = np.maximum(f.astype(int) + k, 1)
        return ((dp1 * f[..., None] + dp0 * k[..., None]) / s[..., None])[m], ((dh1 * f + dh0 * k) / s)[m]
    Pu, hu = der(1); Pv, hv = der(0); D = (np.cross(Pu, Pv) * g).sum(-1); ok = np.abs(D) > 1e-9; G = (hu[:, None] * np.cross(Pv, g) + hv[:, None] * np.cross(g, Pu)) / np.where(ok, D, 1)[:, None] * ok[:, None]; G = G * np.minimum(1, 1.6 / (np.linalg.norm(G, axis=1, keepdims=True) + 1e-9)); nd = unit(g - G)
    bi = np.cross(ni, ti); nx, ny = (nd * unit(ti)).sum(-1), (nd * unit(bi)).sum(-1); k = np.maximum(1, np.hypot(nx, ny) / .95)
    al = dilate(full(np.c_[np.clip(c, 0, 1), fur].astype(np.float32)), m); nm = dilate(full(np.c_[nx / k * .5 + .5, ny / k * .5 + .5, np.sqrt(np.clip(1 - (nx / k) ** 2 - (ny / k) ** 2, 0, 1)) * .5 + .5].astype(np.float32)), m); hn = (h - np.percentile(h, 1)) / (np.ptp(np.percentile(h, [1, 99])) + 1e-6); om = dilate(full(np.c_[ao, r, hn].astype(np.float32)), m)
    nm[~(nm.sum(-1) > 0)] = (.5, .5, 1); png(path + '.png', al[..., :3]); png(path + '_n.png', nm); png(path + '_m.png', om)
    fv = np.zeros(len(p)); np.add.at(fv, tri.ravel(), np.repeat(fur, 3) * w[..., 0].ravel()); cn = np.zeros(len(p)); np.add.at(cn, tri.ravel(), w[..., 0].ravel()); fv = np.where(cn > .01, fv / np.maximum(cn, .01), 0)   # длина меха в вершинах
    same = np.zeros(len(P)); cs = np.zeros(len(P)); np.add.at(same, vi, fv); np.add.at(cs, vi, 1); fv = (same / np.maximum(cs, 1))[vi]; print('   текстура', path.split('/')[-1], 'занято', round(m.mean(), 2), 'точка', round(float(np.median(np.linalg.norm(Pu, axis=1)) * 1000), 2), 'мм', flush=True); return vi, T_, uv, np.c_[t, np.ones(len(t))], fv
def write(path, parts):   # часть: имя, точки, нормали, касательные, цвета, uv, кости, веса, треугольники, формы {имя: (точки, нормали)}
    with open(path, 'wb') as f:
        names = list(parts[0][8]) if len(parts[0]) > 8 else []; f.write(struct.pack('<ii', -2, len(parts))); f.write(struct.pack('<i', len(names))); [f.write(struct.pack('<16s', s.encode())) for s in names]
        for name, p, n, t, c, u, w, tr, *sh in parts:
            i4 = np.argsort(-w, 1)[:, :4]; w4 = np.take_along_axis(w, i4, 1); w4 = w4 / w4.sum(1, keepdims=True); f.write(struct.pack('<8sii', name.encode(), len(p), len(tr)))
            for a, ty in ((p, '<f4'), (n, '<f4'), (t, '<f4'), (c, '<f4'), (u, '<f4'), (i4, '<i4'), (w4, '<f4'), (tr, '<i4')): f.write(np.ascontiguousarray(a).astype(ty).tobytes())
            S_ = sh[0] if sh else {}
            for s in names: a, b = S_.get(s, (p, n)); f.write(np.ascontiguousarray(a).astype('<f4').tobytes()); f.write(np.ascontiguousarray(b).astype('<f4').tobytes())
# материалы: (точки, нормали, цвет, направление роста) -> цвет, высота, шероховатость
def ov(c, col, m): return c + ((hexc(col) if isinstance(col, str) else col) - c) * np.clip(m, 0, 1)[:, None]
def m_fur(p, n, c, flow, cell=.0034, long=6):
    s = lic(p, n, flow, cell, long); k = lic(p, n, flow, cell * 3.2, 6, 5.); return c * (.91 + .10 * s + .06 * k)[:, None], .0005 * s + .0012 * k, .84 - .06 * s
def m_wool(p, n, c, f=36.):
    d, v, r, g = cells(p, f); a = np.sin(d * 13 + r * 6) * .5 + .5; h = np.clip(1 - d * 1.05, 0, 1); return c * (.72 + .34 * h + .10 * a)[:, None], .010 * h + .0016 * a, .88 - .1 * a
def m_scale(p, n, c, flow, f=24.):
    fl = unit(flow(p)); d, v, r, g = cells(p, f, .55); s = np.clip(.5 + (v * fl).sum(-1) * .85, 0, 1); e = ss(.0, .16, g); return c * (.74 + .24 * s * e + .14 * r + .04 * e)[:, None] + (.05 * ss(.75, 1., s) * e)[:, None], .0026 * s * e + .0008 * e, .46 - .14 * s * e + .2 * (1 - e)
def m_down(p, n, c, flow):   # пух птицы: мягкие размытые пряди, без клеток
    s = lic(p, n, flow, .0045, 5); k = lic(p, n, flow, .016, 5, 5.); return c * (.90 + .06 * s + .10 * k)[:, None], .0004 * s + .0022 * k, .86
def m_skin(p, n, c): q = fbm(p, 45, 3); d, v, r, g = cells(p, 210); return c * (.90 + .16 * q)[:, None] * (1 - .05 * ss(.3, .0, d))[:, None], .0006 * q - .0005 * ss(.4, .1, d), .52 + .14 * q
def m_knit(u, v, p, c, w=.0125, hh=.0105):   # косички
    a = (u / w) % 1 - .5; b = v / hh + np.abs(a) * 1.15; q = np.sin((b % 1) * np.pi) ** .8; r = np.clip(1 - (np.abs(np.abs(a) - .25) / .25) ** 2.4, 0, 1); h = q * r; z = val(p, 520); return c * (.58 + .42 * h + .12 * z)[:, None], .0030 * h, .92 - .06 * z
def m_cloth(u, v, p, c, w=.0050): a, b = np.sin(u / w * T2), np.sin(v / w * T2); z = val(p, 600); fold = fbm(p, 14, 3); return c * (.86 + .05 * a * b + .10 * z + .10 * fold)[:, None], .00035 * a * b + .0050 * fold, .86
def m_denim(u, v, p, c): t = np.sin((u + v * 1.0) / .0056 * T2) * .5 + .5; z = val(p, 480); f = fbm(p, 11, 3, 4.); return c * (.70 + .22 * t + .16 * z + .24 * f)[:, None] + (.05 * ss(.55, .8, f))[:, None], .0007 * t + .0045 * f, .90
def m_plastic(p, c, r=.24): z = fbm(p, 30, 3); return c * (.95 + .08 * z)[:, None], .0004 * z, r + .10 * (z - .5)
def m_horn(p, c, ax): t = (p * ax).sum(-1); q = np.sin(t * 330 + 3 * val(p, 30)) * .5 + .5; z = fbm(p * (1, .3, 1), 90, 3); return c * (.72 + .18 * q + .20 * z)[:, None], .0011 * q + .0006 * z, .42
def stitch(d, along, w=.0016, l=.011): m = ss(w, w * .4, np.abs(d)) * ss(.62, .54, np.abs(((along / l) % 1) - .5) * 2); return m   # строчка: маска ниток

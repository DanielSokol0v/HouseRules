# blender -b --factory-startup -P tact_map.py -- ПАПКА карта [лучей] : вид карты «ТАКТИКИ» по чертежу tact_<карта>.npz и art/tact/<карта>.json -> tm_<карта>_<клетка>.bin
import sys, os, json; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); A_ = sys.argv[sys.argv.index('--') + 1:]; OUT, NAME = A_[0], A_[1]; SPP = int(A_[2]) if len(A_) > 2 else 64
import numpy as np, bpy; from kit import Kit, write; from numpy import pi, cos, sin
bpy.ops.wm.read_factory_settings(use_empty=True); MAT = json.load(open(HERE + '/mats.json', encoding='utf8')); SC = {k: v['scale'] for k, v in MAT.items()}
J = json.load(open(f'{HERE}/../art/tact/{NAME}.json', encoding='utf8')); Z = np.load(f'{HERE}/tact_{NAME}.npz'); Y, C, R, T, FM, WM = (Z[k] for k in 'YCRTFW'); G = .25; BX, BZ = J['box'][:2]; NX, NZ = Y.shape; OP = ~np.isnan(Y); CE = ~np.isnan(C); g = np.random.default_rng(sum(map(ord, NAME)))
import tact_look as L; L.G_ = g; S = L.STYLE[NAME]; K = Kit(SC); L.K = K; L.S = S; L.J = J
cell = lambda x, z: 'far' if not (BX - 3 < x < J['box'][2] + 3 and BZ - 3 < z < J['box'][3] + 3) else f'{int(np.clip((x - BX) // 17, 0, 3))}{int(np.clip((z - BZ) // 17, 0, 3))}'
B = {}   # (клетка, материал) -> плоские четырёхугольники
def quad(mat, a, b, c, d): B.setdefault((cell((a[0] + c[0]) / 2, (a[2] + c[2]) / 2), mat), []).append((a, b, c, d))
def grid(mat, o, u, v, st=.5):   # большая плита, нарезанная под свет; лицо к u x v
    o, u, v = (np.array(q, float) for q in (o, u, v)); n, m = max(1, round(np.linalg.norm(u) / st)), max(1, round(np.linalg.norm(v) / st))
    for i in range(n):
        for j in range(m): p = o + u * i / n + v * j / m; quad(mat, tuple(p), tuple(p + u / n), tuple(p + u / n + v / m), tuple(p + v / m))
def hy(i, j, a, b):   # высота пола клетки в углу
    r = R[i, j]
    if r < 0: return float(Y[i, j])
    q = J['ramps'][r]; ax = q['ax'] == 'x'; lo, hi = (q['r'][0], q['r'][2]) if ax else (q['r'][1], q['r'][3]); p = BX + (i + a) * G if ax else BZ + (j + b) * G; return q['ya'] + (q['yb'] - q['ya']) * min(1, max(0, (p - lo) / (hi - lo)))
fm = lambda i, j: S['floor'].get(str(FM[i, j]), S['floor']['']); wm = lambda i, j: S['wall'].get(str(WM[i, j]), S['wall'][''])
# ---------- пол и потолок
done = np.zeros_like(OP)
for i in range(NX):
    for j in range(NZ):
        if not OP[i, j] or done[i, j]: continue
        if R[i, j] >= 0 and J['ramps'][R[i, j]]['stairs']: continue
        s = 2 if i % 2 == 0 and j % 2 == 0 and i + 1 < NX and j + 1 < NZ and OP[i:i + 2, j:j + 2].all() and (R[i:i + 2, j:j + 2] == R[i, j]).all() and (R[i, j] >= 0 or (Y[i:i + 2, j:j + 2] == Y[i, j]).all()) and (FM[i:i + 2, j:j + 2] == FM[i, j]).all() else 1
        done[i:i + s, j:j + s] = True; x, z = BX + i * G, BZ + j * G; w = s * G; e = s - 1; quad(fm(i, j), (x, hy(i, j, 0, 0), z), (x, hy(i, j + e, 0, 1), z + w), (x + w, hy(i + e, j + e, 1, 1), z + w), (x + w, hy(i + e, j, 1, 0), z))
for q in J['ramps']:   # ступени
    if q['layer'] or not q['stairs']: continue
    x0, z0, x1, z1 = q['r']; ax = q['ax'] == 'x'; Ln = (x1 - x0) if ax else (z1 - z0); up = q['yb'] - q['ya']; n = max(2, round(abs(up) / .15)); m = S['floor'].get('stairs', S['floor']['']); lo = min(q['ya'], q['yb'])
    for k in range(n):
        y = q['ya'] + up * (k + .5) / n; a, b = k / n * Ln, (k + 1) / n * Ln; c = ((x0 + (a + b) / 2, (lo - .05 + y) / 2, (z0 + z1) / 2) if ax else ((x0 + x1) / 2, (lo - .05 + y) / 2, z0 + (a + b) / 2)); d = b - a + .03; W = (z1 - z0) if ax else (x1 - x0)
        for t in range(max(1, round(W / .7))): nn = max(1, round(W / .7)); of = (t + .5) / nn * W - W / 2; K.box(cell(c[0], c[2]), m, (c[0], c[1], c[2] + of) if ax else (c[0] + of, c[1], c[2]), (d, y - lo + .05, W / nn - .006) if ax else (W / nn - .006, y - lo + .05, d), .018)
def rects(M):
    M = M.copy(); o = []
    for i in range(M.shape[0]):
        j = 0
        while j < M.shape[1]:
            if not M[i, j]: j += 1; continue
            e = j
            while e < M.shape[1] and M[i, e]: e += 1
            k = i + 1
            while k < M.shape[0] and M[k, j:e].all(): k += 1
            M[i:k, j:e] = False; o.append((i, j, k, e)); j = e
    return o
CR = []
for y in np.unique(C[CE]):
    for w_ in {str(v) for v in WM[CE & (C == y)]}:
        for i, j, k, e in rects(CE & (C == y) & (WM == w_)): r = (BX + i * G, BZ + j * G, BX + k * G, BZ + e * G); CR.append((r, float(y), w_)); grid(S['ceil'].get(w_, S['ceil']['']), (r[0], y, r[1]), (r[2] - r[0], 0, 0), (0, 0, r[3] - r[1]))
# ---------- стены: собрать кромки клеток в прямые куски
E = {}
def edge(ax, line, sg, k, ya, yb, y1, mat, kind): E.setdefault((ax, line, sg, round(y1, 3), mat, kind), {})[k] = (ya, yb)
for i in range(NX):
    for j in range(NZ):
        if not OP[i, j]: continue
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = i + di, j + dj
            if not (0 <= a < NX and 0 <= b < NZ): continue
            ax = 'x' if di else 'z'; line = (i + (di > 0)) if di else (j + (dj > 0)); sg = -(di + dj); k = j if di else i; cs = ((di > 0, 0), (di > 0, 1)) if di else ((0, dj > 0), (1, dj > 0)); ya, yb = (hy(i, j, *q) for q in cs)
            if not OP[a, b]: edge(ax, line, sg, k, ya, yb, C[i, j] if CE[i, j] else T[a, b], wm(i, j), 'in' if CE[i, j] else 'wall')
            else:
                cs = ((di < 0, 0), (di < 0, 1)) if di else ((0, dj < 0), (1, dj < 0)); na, nb = (hy(a, b, *q) for q in cs)
                if max(na - ya, nb - yb) > .03: edge(ax, line, sg, k, ya, yb, max(na, nb), S['curb'], f'r{na:.2f}')
                if CE[a, b] and not CE[i, j]: edge(ax, line, sg, k, C[a, b], C[a, b], max(T[a, b], C[a, b] + .5), wm(i, j), 'over')
                elif CE[a, b] and CE[i, j] and C[a, b] < C[i, j] - .02: edge(ax, line, sg, k, C[a, b], C[a, b], C[i, j], wm(i, j), 'step')
RUN = []; HUE = S.get('hues')
for (ax, line, sg, y1, mat, kind), D in E.items():
    if HUE and mat == HUE[0]: mat = HUE[int(line * 7 + sg * 3 + (ax == 'x') * 5) % len(HUE)]   # у каждой стены своя краска
    ks = sorted(D); st = 0
    for q in range(1, len(ks) + 1):
        if q == len(ks) or ks[q] != ks[q - 1] + 1 or abs(D[ks[q]][0] - D[ks[q - 1]][1]) > .02 or (kind[0] != 'r' and abs((D[ks[q]][1] - D[ks[q]][0]) - (D[ks[st]][1] - D[ks[st]][0])) > .02):
            a, b = ks[st], ks[q - 1] + 1; RUN.append(dict(ax=ax, p=line * G + (BX if ax == 'x' else BZ), s=sg, a=a * G + (BZ if ax == 'x' else BX), b=b * G + (BZ if ax == 'x' else BX), y0=D[a][0], y0b=D[b - 1][1], y1=y1, mat=mat, kind=kind)); st = q
for r in RUN:   # полотно стены
    n = max(1, round((r['b'] - r['a']) / .5)); y1 = r['y1']; hi = max(r['y0'], r['y0b']); lo = min(r['y0'], r['y0b'])
    if y1 - lo < .01: continue
    rows = [None] + list(np.linspace(hi, y1, max(1, round((y1 - hi) / .55)) + 1)) if hi - lo > .02 and y1 - hi > .02 else [None] + list(np.linspace(hi, y1, max(1, round((y1 - lo) / .55)) + 1)[1:]); P = lambda t, y: (r['p'], y, t) if r['ax'] == 'x' else (t, y, r['p'])
    for i in range(n):
        ta, tb = (r['a'] + (r['b'] - r['a']) * q / n for q in (i, i + 1)); ba, bb = (r['y0'] + (r['y0b'] - r['y0']) * q / n for q in (i, i + 1))
        for u, v in zip(rows, rows[1:]):
            va, ua, ub = v, (ba if u is None else u), (bb if u is None else u); top_a = top_b = va
            if kind := (r['kind'][0] == 'r'): top_a = top_b = va
            q = (P(ta, ua), P(tb, ub), P(tb, top_b), P(ta, top_a)); f = (r['s'] > 0) == (r['ax'] == 'z'); quad(r['mat'], *(q if f else q[::-1]))
    r['len'] = r['b'] - r['a']; r['open'] = r['kind'] == 'wall'
# ---------- крыши
RF = ~OP | CE
for h in np.unique(T[RF]):
    for i, j, k, e in rects(RF & (T == h)): r = (BX + i * G, BZ + j * G, BX + k * G, BZ + e * G); grid(S['roof'], (r[0], h, r[1]), (0, 0, r[3] - r[1]), (r[2] - r[0], 0, 0), 1.5)
UP = {}
for i in range(NX):
    for j in range(NZ):
        if not RF[i, j]: continue
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = i + di, j + dj
            if 0 <= a < NX and 0 <= b < NZ and RF[a, b] and T[a, b] > T[i, j] + .01: UP.setdefault(('x' if di else 'z', (i + (di > 0)) if di else (j + (dj > 0)), -(di + dj), float(T[i, j]), float(T[a, b])), []).append(j if di else i)
for (ax, line, sg, y0, y1), ks in UP.items():
    ks = sorted(ks); st = 0
    for q in range(1, len(ks) + 1):
        if q == len(ks) or ks[q] != ks[q - 1] + 1:
            p = line * G + (BX if ax == 'x' else BZ); a, b = (v * G + (BZ if ax == 'x' else BX) for v in (ks[st], ks[q - 1] + 1)); st = q; f = (sg > 0) == (ax == 'z'); o, u = ((p, y0, a), (0, 0, b - a)) if ax == 'x' else ((a, y0, p), (b - a, 0, 0)); (grid(S['wall'][''], o, u, (0, y1 - y0, 0), 1.2) if f else grid(S['wall'][''], (o[0] + u[0], y0, o[2] + u[2]), (-u[0], 0, -u[2]), (0, y1 - y0, 0), 1.2))
BLK = [((BX + i * G, BZ + j * G, BX + k * G, BZ + e * G), float(h)) for h in np.unique(T[RF]) for i, j, k, e in rects(RF & (T == h))]
for (c, m), Q in B.items(): V = np.array(Q).reshape(-1, 3); K.at(); K.put(c, m, V, np.arange(len(V)).reshape(-1, 4), False, ref='keep')
# ---------- всё рукотворное
L.cell = cell; L.dress(RUN, CR, BLK, dict(Y=Y, C=C, T=T, OP=OP, CE=CE, G=G, BX=BX, BZ=BZ))
miss = {m for gr in K.g.values() for t in gr for m in (t[0] if isinstance(t[0], list) else [t[0]])} - set(SC)
if miss: print('НЕТ МАТЕРИАЛОВ', miss)
obs = [K.mesh(k) for k in sorted(K.g)]; print('ЧАСТЕЙ', len(obs), 'граней', sum(len(o.data.polygons) for o in obs))
# ---------- свет: небо, солнце, лампы -> цвет вершин; прямое солнце вычитается, его считает игра
hx = lambda h: np.array([(lambda v: v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4)(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)])
for m in bpy.data.materials:
    d = MAT[m.name]; m.use_nodes = True; bs = m.node_tree.nodes['Principled BSDF']; bs.inputs['Base Color'].default_value = (*np.clip(hx(d.get('avg') or d.get('color', '888888')) * 1.15, 0, .85), 1); bs.inputs['Roughness'].default_value = 1.; bs.inputs['Specular IOR Level'].default_value = 0.
    if d.get('kind') in ('glow', 'flame', 'fire', 'lamp'): bs.inputs['Emission Color'].default_value = (*hx(d.get('color', 'ffc070')), 1); bs.inputs['Emission Strength'].default_value = min(4., d.get('emit', 2.))
Sc = bpy.context.scene; Sc.render.engine = 'CYCLES'; cy = Sc.cycles; cy.samples = SPP; cy.max_bounces = 6; cy.diffuse_bounces = 6; cy.sample_clamp_indirect = 4.
try: P_ = bpy.context.preferences.addons['cycles'].preferences; P_.compute_device_type = 'OPTIX'; P_.get_devices(); [setattr(d, 'use', True) for d in P_.devices]; cy.device = 'GPU'
except Exception as e: print('без видеокарты', e)
W = bpy.data.worlds.new('w'); Sc.world = W; W.use_nodes = True; nt = W.node_tree; bg = nt.nodes['Background']; gr = nt.nodes.new('ShaderNodeValToRGB'); tc = nt.nodes.new('ShaderNodeTexCoord'); sp = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Generated'], sp.inputs[0]); nt.links.new(sp.outputs['Z'], gr.inputs[0]); nt.links.new(gr.outputs[0], bg.inputs[0]); a = S['air']; gr.color_ramp.elements[0].color = (*hx(a['low']), 1); gr.color_ramp.elements[1].color = (*hx(a['top']), 1); gr.color_ramp.elements[1].position = .6; bg.inputs[1].default_value = a['sky']
sun = None
if a['sun'][2] > 0: ld = bpy.data.lights.new('sun', 'SUN'); ld.energy = a['sun'][2] * pi; ld.angle = .02; ld.color = hx(a['sun'][1]); sun = bpy.data.objects.new('sun', ld); Sc.collection.objects.link(sun); from mathutils import Vector; v = a['sun'][0]; sun.rotation_euler = Vector((v[0], -v[2], v[1])).to_track_quat('Z', 'Y').to_euler()
lamps = []
for x, y, z, e in J['lamps'] + L.LIGHTS: ld = bpy.data.lights.new('l', 'POINT'); ld.energy = 330 * e; ld.shadow_soft_size = .12; ld.color = hx(a['lamp']); o = bpy.data.objects.new('l', ld); o.location = (x, -z, y - .28); Sc.collection.objects.link(o); lamps.append(o)
def twin(o):   # двойник для просчёта: углы граней отступают от стыков, иначе утопленные концы досок чёрные
    me = o.data; n = len(me.loops); vi = np.empty(n, int); me.loops.foreach_get('vertex_index', vi); co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', co); p = co.reshape(-1, 3)[vi]; m = len(me.polygons); lt = np.empty(m, int); me.polygons.foreach_get('loop_total', lt); ls = np.empty(m, int); me.polygons.foreach_get('loop_start', ls); fn = np.empty(m * 3); me.polygons.foreach_get('normal', fn); mi = np.empty(m, int); me.polygons.foreach_get('material_index', mi); f = np.repeat(np.arange(m), lt)
    c = np.stack([np.bincount(f, p[:, k], m) for k in range(3)], 1) / lt[:, None]; d = c[f] - p; l = np.linalg.norm(d, axis=1, keepdims=True) + 1e-9; q = p + d * np.minimum(.42, .11 / l) + fn.reshape(-1, 3)[f] * .004; b = bpy.data.meshes.new('t'); b.from_pydata(q.tolist(), [], [list(range(s, s + t)) for s, t in zip(ls, lt)]); [b.materials.append(x) for x in me.materials]; b.polygons.foreach_set('material_index', mi); b.color_attributes.new('dark', 'FLOAT_COLOR', 'CORNER'); t = bpy.data.objects.new('t' + o.name, b); Sc.collection.objects.link(t); return t
def bake():
    for o in obs: ca = o.data.color_attributes; ca.active_color = ca['dark']
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.bake(type='DIFFUSE', pass_filter=PF, target='VERTEX_COLORS'); o_ = []
    for o in obs: q = np.empty(len(o.data.loops) * 4); o.data.color_attributes['dark'].data.foreach_get('color', q); o_.append(q.reshape(-1, 4)[:, :3])
    return o_
for o in obs: o.data.color_attributes.new('dark', 'FLOAT_COLOR', 'CORNER')
REAL = obs; obs = [twin(o) for o in REAL]; PF = {'DIRECT', 'INDIRECT'}; full = bake()
if sun: bg.inputs[1].default_value = 0; [setattr(o, 'hide_render', True) for o in lamps]; [setattr(m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'], 'default_value', 0) for m in bpy.data.materials]; PF = {'DIRECT'}; cy.samples = max(16, SPP // 3); only = bake(); full = [np.clip(f - s, 0, None) for f, s in zip(full, only)]
obs = REAL; full = [f * .78 + (f @ np.array([.3, .59, .11]))[:, None] * .22 for f in full]; P_, N_, Q_ = [], [], []
for o, f in zip(obs, full): me = o.data; n = len(me.loops); vi = np.empty(n, int); me.loops.foreach_get('vertex_index', vi); co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', co); nn = np.empty(n * 3); me.corner_normals.foreach_get('vector', nn); P_.append(co.reshape(-1, 3)[vi]); N_.append(nn.reshape(-1, 3))
key = np.c_[np.round(np.concatenate(P_) * 50), np.round(np.concatenate(N_) * 3)].astype(int); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel(); F = np.concatenate(full); n = inv.max() + 1; cnt = np.bincount(inv, minlength=n); M = np.stack([np.bincount(inv, F[:, c], n) / cnt for c in range(3)], 1)[inv]; o0 = 0; print('СВЕТ средний', M.mean(0).round(3), 'предел', np.percentile(M, 99).round(2))
for o, f in zip(obs, full): q = np.ones((len(f), 4)); q[:, :3] = np.clip(M[o0:o0 + len(f)], 0, 8); o0 += len(f); o.data.color_attributes['dark'].data.foreach_set('color', q.ravel()); write(f'{OUT}/tm_{NAME}_{o.name}.bin', [o], light=('warm', 'dark'))
json.dump(L.INFO, open(f'{HERE}/../art/tact/{NAME}_look.json', 'w', encoding='utf8'), separators=(',', ':'))
print('ГОТОВО', NAME)

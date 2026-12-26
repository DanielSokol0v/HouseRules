# blender -b --factory-startup -P scary.py -- F:/FunHouse/art_src : страшный облик клоуна (horror.bin, bones_horror.json). Лепка та же, что у зверей, плюс вырезы: глазницы, пасть
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); src = open(HERE + '/animals.py', encoding='utf8').read(); exec(src[:src.index("bone = [dict(")])
VX = .0078
BONES = [('hips', None, (0, .30, 0)), ('spine', 'hips', (0, .36, 0)), ('neck', 'spine', (0, .60, 0)), ('head', 'neck', (0, .90, -.01)), ('jaw', 'head', (0, 1.0, .0)), ('hat', 'head', (-.06, 1.27, 0)), ('hairL', 'head', (.17, 1.12, .03)), ('hairR', 'head', (-.17, 1.12, .03)),
 ('armL', 'spine', (.15, .58, 0)), ('foreL', 'armL', (.40, .50, .02)), ('handL', 'foreL', (.60, .34, -.08)), ('armR', 'spine', (-.15, .58, 0)), ('foreR', 'armR', (-.40, .50, .02)), ('handR', 'foreR', (-.60, .34, -.08)), ('tail1', 'hips', (0, .18, .02)), ('tail2', 'tail1', (0, .0, .06))]
BI = {b[0]: i for i, b in enumerate(BONES)}; GLOSS += ['e6d9a8', '14090c', '8a0d14', '5e0710', '9c1420']; rng = np.random.default_rng(7)
class Evil(Body):
    def __init__(s): super().__init__(); s.CUT = {}
    def cut(s, f, color, k): s.CUT[len(s.P)] = 1; s.P.append((f, hexc(color), 'head', k)); s.K.append((0., .5)); return s
    def dist(s, p):
        d = None
        for i, (f, _, _, k) in enumerate(s.P):
            e = f(p)
            if d is None: d = e
            elif i in s.CUT: h = np.clip(.5 - .5 * (d + e) / k, 0, 1); d = d * (1 - h) - e * h + k * h * (1 - h)
            else: h = np.clip(.5 + .5 * (e - d) / k, 0, 1); d = d * h + e * (1 - h) - k * h * (1 - h)
        return d
    def paint(s, p):
        D = np.stack([f(p) for f, *_ in s.P], -1); cut = sorted(s.CUT); U = D.copy(); U[:, cut] = 9.; m = U.min(-1, keepdims=True); wc = np.exp(-(U - m) / .0035); wb = np.exp(-(U - m) / .014)
        C = np.stack([np.broadcast_to(c(p) if callable(c) else c, p.shape) for _, c, _, _ in s.P], -2); col = (C * wc[..., None]).sum(-2) / wc.sum(-1, keepdims=True); first = U.argmin(-1)
        for i in cut: t = np.clip((.020 - np.abs(D[:, i])) / .012, 0, 1) * (first < i); col = col * (1 - t[:, None]) + s.P[i][1] * t[:, None]
        W = np.zeros((len(p), len(BONES)))
        for i, (_, _, b, _) in enumerate(s.P): W[:, BI[b]] += wb[:, i]
        return np.clip(col, 0, 1), W / W.sum(1, keepdims=True), (np.array(s.K)[None] * wc[..., None]).sum(1) / wc.sum(1, keepdims=True)
def wob(p, f, o=0.): return np.sin(p[..., 0] * f + 2.1 * np.sin(p[..., 1] * f * .63 + o) + o) * np.sin(p[..., 1] * f * 1.1 + 1.7 * np.sin(p[..., 2] * f * .8 + o)) 
def skin(p):   # облезлый грим: трещины, грязь по краям, потёки из глаз, размазанная помада
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; ax = np.abs(x); c = np.broadcast_to(hexc('d9d3c2'), p.shape).copy(); g = np.clip(.5 + .5 * wob(p, 23., 1.) + .35 * wob(p, 51., 3.), 0, 1); mix = lambda c, h, t: c + (hexc(h) - c) * np.clip(t, 0, 1)[..., None]
    c = mix(c, '8d8672', (g - .40) * .8); front = z < -.05
    c = mix(c, '120a10', (1 - np.sqrt(((ax - .080) / .074) ** 2 + ((y - 1.100) / .088) ** 2)) * 5 * front); c = mix(c, '120a10', (.013 - np.abs(ax - .082 - .008 * np.sin(y * 60))) * 160 * front * (y < 1.09) * (y > .965 + .03 * np.sin(x * 400)))
    e = np.sqrt((x / .150) ** 2 + ((y - .965) / .155) ** 2); return mix(c, '7d0c14', (1.02 + .06 * wob(p, 60., 2.) - e) * 9 * front)
def suit(p): t = np.clip(np.cos(np.arctan2(p[..., 0], -p[..., 2]) * 7 + p[..., 1] * 3) * 8, -1, 1) * .5 + .5; c = hexc('241430') + (hexc('5c1a1c') - hexc('241430')) * t[..., None]; return c * (.75 + .25 * wob(p, 40.)[..., None])
def rag(p): t = np.clip((.22 - p[..., 1]) / .30, 0, 1)[..., None]; return suit(p) * (1 - t) + hexc('c22030') * t
def make_evil():
    b = Evil(); b.cloth = (); face, bone_, dark, red = skin, 'b9ad92', '14090c', '8a0d14'; sk0 = (0, 1.08, -.04)
    b.ell(sk0, (.182, .225, .195), face, 'head', .03).ell((.118, 1.040, -.150), (.056, .030, .050), face, 'head', .035, both=True).cap((.028, 1.135, -.222), (.112, 1.172, -.178), .020, .018, face, 'head', .025, True).cap((0, 1.17, -.225), (0, 1.06, -.232), .016, .020, face, 'head', .03)
    b.cap((0, .90, .02), (0, .74, .035), .058, .044, face, 'neck', .04).cap((0, .74, .035), (0, .58, 0), .044, .060, face, 'neck', .03)
    for a in (-.5, .5): b.cap((a * .07, .88, -.03), (a * .11, .60, -.045), .012, .010, face, 'neck', .015)   # жилы
    b.cut(lambda p: np.minimum(ell(p, (.080, 1.098, -.215), (.050, .058, .075), .25), ell(p, (-.080, 1.098, -.215), (.050, .058, .075), -.25)), '050106', .014).cut(lambda p: ell(p, (0, .955, -.175), (.128, .128, .150)), '2a0408', .012).cut(lambda p: np.minimum(ell(p, (.182, .985, -.085), (.030, .060, .055)), ell(p, (-.182, .985, -.085), (.030, .060, .055))), '6b5f50', .03)
    b.ell((0, .945, .025), (.112, .120, .085), '1c0307', 'head', .02)   # глотка, чтобы голова не просвечивала
    b.ell((0, 1.052, -.252), (.032, .030, .030), red, 'head', .004)
    # нижняя челюсть на своей кости
    b.cap((.148, 1.00, -.035), (.112, .845, -.120), .030, .032, face, 'jaw', .02, True).cap((.112, .845, -.120), (.040, .775, -.215), .032, .034, face, 'jaw', .02, True).cap((-.045, .772, -.215), (.045, .772, -.215), .034, .034, face, 'jaw', .02).ell((0, .815, -.120), (.105, .024, .105), '3a060a', 'jaw', .02)
    for s in (1, -1):
        for x, z in ((.128, -.120), (.118, -.150)): b.cap((s * x, 1.055, z), (s * x * .98, .965, z - .008), .009, .005, '9c1420', 'head', .008).cap((s * x * .98, .970, z - .008), (s * x * .92, .870, z - .012), .005, .009, '9c1420', 'jaw', .006)
    zs = lambda x, y, k=1.: -.04 - .195 * np.sqrt(max(.02, 1 - (x / .182) ** 2 - ((y - 1.08) / .225) ** 2)) * k
    for row, n, q in ((0, 13, 1.), (1, 10, .72)):
        for i, a in enumerate(np.linspace(-1.25, 1.25, n)):
            x, y = .116 * np.sin(a) * (1 - .12 * row), .955 + .118 * np.cos(a); z = zs(x, y) + .022 + .035 * row; l = (.085 if i % 3 else .115) * q * rng.uniform(.8, 1.15) * (.55 + .45 * np.cos(a)); b.cap((x, y + .012, z), (x * .90 + rng.uniform(-.006, .006), y - l, z + .006), .0135 * q, .0022, 'e6d9a8', 'head', .004)
        for i, a in enumerate(np.linspace(-1.2, 1.2, n - 1)):
            t = 1 - np.cos(a); x, y, z = .098 * np.sin(a) * (1 - .12 * row), .792 + .075 * t, -.222 + .115 * t + .032 * row; l = (.075 if i % 2 else .100) * q * rng.uniform(.8, 1.15) * (.6 + .4 * np.cos(a)); b.cap((x, y - .008, z), (x * 1.02 + rng.uniform(-.006, .006), y + l, z - .004), .0130 * q, .0022, 'e6d9a8', 'jaw', .004)
    T_ = [(0, .835, -.08), (.01, .850, -.18), (.025, .800, -.285), (.030, .690, -.315), (.012, .600, -.285)]   # длинный язык
    for i in range(4): b.cap(T_[i], T_[i + 1], .034 - .006 * i, .028 - .006 * i, '9c1420', 'jaw', .010)
    b.cap(T_[4], (.032, .565, -.300), .009, .003, '9c1420', 'jaw', .004).cap(T_[4], (-.012, .560, -.292), .009, .003, '9c1420', 'jaw', .004)
    # колпак, сальные пряди
    hat = lambda p: suit(p) * 1.25; b.cap((-.05, 1.255, -.01), (-.13, 1.42, .02), .098, .056, hat, 'hat', .010).cap((-.13, 1.42, .02), (-.27, 1.46, .02), .056, .030, hat, 'hat', .02).cap((-.27, 1.46, .02), (-.35, 1.37, .01), .030, .014, hat, 'hat', .015).ell((-.355, 1.345, .01), (.030, .034, .030), '8f8a80', 'hat', .006)
    for i in range(11):
        a = -.5 + i * .23; x, z = .165 * np.cos(a), -.03 + .17 * np.sin(a); y = 1.15 + .05 * np.sin(i * 2.3); L1 = rng.uniform(.8, 1.2); m = (x * 1.42, y + .015, z * 1.3 + .02); e = (x * (1.62 + .2 * np.sin(i)), y - .20 * L1, z * 1.45 + .02)
        for s, n in ((1, 'hairL'), (-1, 'hairR')): b.cap((s * x * .92, y, z), (s * m[0], *m[1:]), .034, .026, 'a83a12', n, .014).cap((s * m[0], *m[1:]), (s * e[0], *e[1:]), .026, .004, '6e1f0c', n, .014)
    # тело: рваный костюм, рёбра наружу
    b.ell((0, .505, 0), (.150, .115, .100), suit, 'spine', .03).cap((0, .42, .01), (0, .27, .01), .078, .088, suit, 'hips', .05).cap((0, .27, .01), (0, .12, .03), .100, .085, rag, 'hips', .04)
    for y in (.425, .465, .505, .545): b.cap((.018, y - .012, -.098), (.080, y, -.092), .011, .012, bone_, 'spine', .010, True).cap((.080, y, -.092), (.135, y + .018, -.035), .012, .009, bone_, 'spine', .010, True)
    b.cap((0, .57, -.092), (0, .41, -.098), .013, .010, bone_, 'spine', .010)
    for i in range(16):
        a = i / 16 * 6.283; r = .20 + .035 * (i % 2); y = .625 + .02 * (i % 3); b.cap((np.cos(a) * .065, .600, np.sin(a) * .060), (np.cos(a) * r, y, np.sin(a) * r * .85), .030, .004, '9a938a' if i % 2 else '6b1218', 'spine', .014)
    for i in range(9):
        a = i / 9 * 6.283; q = rng.uniform(.75, 1.25); b.cap((np.cos(a) * .070, .16, .03 + np.sin(a) * .06), (np.cos(a) * .115, -.02, .05 + np.sin(a) * .10), .042, .026, rag, 'tail1', .02).cap((np.cos(a) * .115, -.02, .05 + np.sin(a) * .10), (np.cos(a) * .12 + .03, -.02 - .19 * q, .11 + np.sin(a) * .10), .026, .003, rag, 'tail2', .02)
    # руки сплошные от плеча до когтей
    b.ell((.150, .585, 0), (.056, .050, .050), suit, 'armL', .03, both=True).cap((.15, .58, 0), (.40, .50, .02), .040, .032, suit, 'armL', .02, True).ell((.402, .500, .022), (.036, .036, .036), face, 'foreL', .02, both=True).cap((.40, .50, .02), (.60, .34, -.08), .027, .020, face, 'foreL', .02, True)
    for i in range(6): a = i * 1.05; b.cap((.375, .508, .02), (.445, .468 + .050 * np.sin(a), .010 + .055 * np.cos(a)), .022, .003, suit, 'foreL', .010, True)
    b.ell((.632, .298, -.105), (.046, .054, .030), face, 'handL', .02, rot=.6, both=True)
    for i, o in enumerate((-.036, -.012, .013, .038)):
        l = (.9, 1.08, 1.05, .85)[i]; k = np.array((.655 + o * .75, .270 + o * .55, -.118)); j = k + np.array((.050 + o * .9, -.082, -.030)) * l; e = j + np.array((.006 + o * .5, -.082, -.052)) * l; t = e + np.array((-.022, -.080, -.018)) * l
        b.cap(k, j, .0160, .0135, face, 'handL', .010, True).ell(tuple(j), (.0165, .0165, .0165), face, 'handL', .008, both=True).cap(j, e, .0130, .0110, face, 'handL', .008, True).cap(e, t, .0115, .0020, dark, 'handL', .004, True)
    k = np.array((.610, .285, -.125)); j = k + np.array((-.050, -.040, -.050)); t = j + np.array((-.012, -.085, -.020)); b.cap(k, j, .017, .013, face, 'handL', .010, True).cap(j, t, .012, .002, dark, 'handL', .004, True)
    return b
b = make_evil(); lo, hi = np.array((-.86, -.28, -.40)), np.array((.86, 1.56, .36)); S = np.ceil((hi - lo) / VX).astype(int)
import concurrent.futures as cf
def slab(i): G = np.stack(np.meshgrid(lo[0] + np.arange(i, min(i + 14, S[0])) * VX, *[lo[q] + np.arange(S[q]) * VX for q in (1, 2)], indexing='ij'), -1).astype(np.float32); return b.dist(G).astype(np.float32)
with cf.ThreadPoolExecutor(10) as ex: D = np.concatenate(list(ex.map(slab, range(0, S[0], 14))), 0)
g = vdb.FloatGrid(1.); g.copyFromArray(np.ascontiguousarray(D)); P, T3, Q = g.convertToPolygons(isovalue=0., adaptivity=0.); P = lo + P * VX; T = np.concatenate([T3, Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]).astype(int)
me = bpy.data.meshes.new('h'); me.from_pydata(P.tolist(), [], T.tolist()); o = bpy.data.objects.new('h', me); bpy.context.scene.collection.objects.link(o); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, 42000 / len(T)); o2 = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); P = np.empty(len(o2.vertices) * 3); o2.vertices.foreach_get('co', P); P = P.reshape(-1, 3); T = np.empty(len(o2.polygons) * 3, int); o2.polygons.foreach_get('vertices', T); T = T.reshape(-1, 3)
for _ in range(2): N = grad(b, P, .002); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9; P = P - N * np.clip(b.dist(P), -.006, .006)[:, None]
f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); T = T[:, ::-1] if (f * N[T[:, 0]]).sum() > 0 else T
C, W, KM = b.paint(P); ao = np.clip(b.dist(P + N * .02) / .02, 0, 1) * .35 + np.clip(b.dist(P + N * .05) / .05, 0, 1) * .35 + np.clip(b.dist(P + N * .12) / .12, 0, 1) * .3; out = [('body', P, N, np.c_[C, .15 + .85 * ao], KM, W, T)]
for s, name in ((1, 'eyeL'), (-1, 'eyeR')):   # маленькие горящие глаза в глубине глазниц
    V, U, F_ = [], [], []; n, k = 14, 10
    for i in range(k + 1):
        for j in range(n): t, a = np.pi * i / k, 2 * np.pi * j / n; V.append((np.sin(t) * np.cos(a), np.sin(t) * np.sin(a), -np.cos(t))); U.append((.5 + .5 * np.sin(t) * np.cos(a), .5 - .5 * np.sin(t) * np.sin(a)) if i <= k / 2 else (0, 0))
    for i in range(k):
        for j in range(n): q, r = i * n + j, i * n + (j + 1) % n; F_ += [(q, q + n, r + n), (q, r + n, r)]
    V = np.array(V); F_ = np.array(F_); pp = V * .024 + np.array((s * .080, 1.098, -.170)); fn = np.cross(pp[F_[:, 1]] - pp[F_[:, 0]], pp[F_[:, 2]] - pp[F_[:, 0]]); F_ = F_[:, ::-1] if (fn * V[F_[:, 0]]).sum() > 0 else F_; w = np.zeros((len(V), 16)); w[:, BI['head']] = 1; out.append((name, pp, V, np.ones((len(V), 4)), np.array(U), w, F_))
with open(f'{OUT}/horror.bin', 'wb') as f:
    f.write(struct.pack('<i', len(out)))
    for name, p, nn, c, u, w, t in out:
        i4 = np.argsort(-w, 1)[:, :4]; w4 = np.take_along_axis(w, i4, 1); w4 /= w4.sum(1, keepdims=True); f.write(struct.pack('<8sii', name.encode(), len(p), len(t)))
        for a, ty in ((p, '<f4'), (nn, '<f4'), (c, '<f4'), (u, '<f4'), (i4, '<i4'), (w4, '<f4'), (t, '<i4')): f.write(np.ascontiguousarray(a).astype(ty).tobytes())
json.dump([dict(name=a, parent=q, at=c) for a, q, c in BONES], open(HERE + '/../art/bones_horror.json', 'w')); print('УЖАС', len(P), len(T))

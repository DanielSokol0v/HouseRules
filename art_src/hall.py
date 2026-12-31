# blender -b --factory-startup -P hall.py -- ПАПКА [размер карты света] [проб] : холл дома, свет в двух настроениях (warm уютный, dark страшный)
import sys, os, json, time; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); A = sys.argv[sys.argv.index('--') + 1:]
import numpy as np, bpy; from kit import Kit, write, write_col
OUT = os.path.abspath(A[0]).replace(chr(92), "/"); SZ = int(A[1]) if len(A) > 1 else 1024; SPP = int(A[2]) if len(A) > 2 else 16; HERE = os.path.dirname(os.path.abspath(__file__)); MATS = json.load(open(HERE + '/mats.json')); T0 = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True); K = Kit({k: v['scale'] for k, v in MATS.items()}); R, P = 'room', 'props'; pi = np.pi; W, BK, FR, H, G = 12., -19.5, 14., 10., 4.2; CZ, LZ = (BK + FR) / 2, FR - BK; INFO = dict(doors=[], flames=[], fires=[]); LIGHTS = []
rgb = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def ring(c, r, t, n=20, ax='z', a0=0, a1=2 * pi): return [(c[0] + r * np.cos(a), c[1] + r * np.sin(a), c[2]) if ax == 'z' else (c[0] + r * np.cos(a), c[1], c[2] + r * np.sin(a)) for a in np.linspace(a0, a1, n)]
def carpet(a, b, w, up=.012):   # дорожка от a к b (точки центра), ширина w
    a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); s = np.array([w / 2, 0, 0]); u = np.array([0, up, 0]); K.quad(R, 'carpet', a - s + u, a + s + u, b + s + u, b - s + u, [(0, 0), (1, 0), (1, L / w), (0, L / w)])
# пол, потолок, стены
K.quad(R, 'marble', (-W, 0, BK), (W, 0, BK), (W, 0, FR), (-W, 0, FR)); K.solid((0, -.5, CZ + 1), (W * 2 + 4, 1, LZ + 2)); K.quad(R, 'ceil', (-W, H, BK), (W, H, BK), (W, H, FR), (-W, H, FR)); K.solid((0, H + .5, CZ), (W * 2 + 4, 1, LZ + 4))
for x in (-W, W): K.quad(R, 'wallpaper', (x, 0, BK), (x, 0, FR), (x, G, FR), (x, G, BK)); K.quad(R, 'wallpaper2', (x, G, BK), (x, G, FR), (x, H, FR), (x, H, BK)); K.solid((x * (1 + .5 / W), H / 2, CZ), (1, H, LZ + 2))
AX, AW, AH = -6.5, 1.05, 2.72   # лестница в подвал: ось проёма, полуширина, высота
[K.quad(R, 'wallpaper', (a, c, BK), (b, c, BK), (b, G, BK), (a, G, BK)) for a, b, c in ((-W, AX - AW, 0), (AX - AW, AX + AW, AH), (AX + AW, W, 0))]; K.quad(R, 'wallpaper2', (-W, G, BK), (W, G, BK), (W, H, BK), (-W, H, BK))
[K.solid(((a + b) / 2, (c + H) / 2, BK - .5), (b - a, H - c, 1)) for a, b, c in ((-W - 1, AX - AW, 0), (AX - AW, AX + AW, AH), (AX + AW, W + 1, 0))]
DW, DH = 1.75, 4.1   # проём входа
for s in (-1, 1): K.quad(R, 'wallpaper', (s * DW, 0, FR), (s * W, 0, FR), (s * W, G, FR), (s * DW, G, FR)); K.solid((s * (W + DW) / 2, H / 2, FR + .5), (W - DW, H, 1))
K.quad(R, 'wallpaper2', (-W, G, FR), (W, G, FR), (W, H, FR), (-W, H, FR)); K.solid((0, H / 2 + DH / 2, FR + .5), (DW * 2, H - DH, 1)); K.quad(R, 'wallpaper', (-DW, DH, FR), (DW, DH, FR), (DW, G, FR), (-DW, G, FR))
# панели, плинтус, пояс, карниз
def wainscot(a, b, side, axis):   # вдоль стены; side куда смотрит
    n = max(1, round((b - a) / 1.25)); st = (b - a) / n; wall = side[1]
    def bx(c, w, y0, y1, d, m='wood', bv=.02):
        z = (d, y1 - y0, w) if axis == 'z' else (w, y1 - y0, d); q = wall + side[0] * d / 2; K.box(R, m, (q, (y0 + y1) / 2, c) if axis == 'z' else (c, (y0 + y1) / 2, q), z, bv)
    bx((a + b) / 2, b - a, 0, .22, .10); bx((a + b) / 2, b - a, 1.28, 1.40, .11); bx((a + b) / 2, b - a, .22, 1.28, .03)
    for i in range(n): bx(a + st * (i + .5), st - .22, .36, 1.14, .07, bv=.035)
DZ = (-13., -7.5, -2., 3.5); QX = 9.9
for s in (-1, 1):
    e = [BK] + [v for z in DZ for v in (z - 1.15, z + 1.15)] + [FR]
    for a, b in zip(e[::2], e[1::2]): wainscot(a, b, (-s, s * W), 'z')
    for a, b in ((-W, -8.07), (-4.93, 0)) if s < 0 else ((0, 5.35), (7.65, QX - 1.15), (QX + 1.15, W)): wainscot(a, b, (1, BK), 'x')
    wainscot(*((-W, -DW - .35) if s < 0 else (DW + .35, W)), (-1, FR), 'x')
    K.box(R, 'wood', (s * (W - .10), G - .06, 10.), (.2, .30, 8.), .04).box(R, 'wood', (s * (W - .16), H - .2, CZ), (.32, .4, LZ), .08).box(R, 'gold', (s * (W - .05), H - .48, CZ), (.10, .08, LZ), .02)
for z, s in ((BK, 1), (FR, -1)): K.box(R, 'wood', (0, H - .2, z + s * .16), (W * 2, .4, .32), .08).box(R, 'gold', (0, H - .48, z + s * .05), (W * 2, .08, .10), .02)
K.box(R, 'wood', (0, G + .02, FR - .1), (W * 2, .30, .2), .04)
for x in (-9.6, -6.4, -3.2, 0, 3.2, 6.4, 9.6): K.box(R, 'wood', (x, H - .14, CZ), (.30, .28, LZ), .05)
for z in (-14.8, -10., -4.7, 0, 4.7, 9.3): K.box(R, 'wood', (0, H - .12, z), (W * 2, .24, .30), .05)
CH = (2., -9.); [K.lathe(R, 'gold', (0, H - .32, z), [(0, 0), (.5, 0), (.85, .05), (1.1, .14), (1.2, .3), (0, .31)], 28) for z in CH]
# лестница и галерея
Z0, Z1, N = -8.5, -16.1, 21; dz = (Z1 - Z0) / N; hy = G / N; cw = 2.6
for i in range(N):
    y0, y1, za, zb = i * hy, (i + 1) * hy, Z0 + i * dz, Z0 + (i + 1) * dz; K.box(R, 'floorwood', (0, y1 - .03, (za + zb) / 2 + .02), (6.1, .06, abs(dz) + .05), .015).quad(R, 'wood', (-3, y0, za), (3, y0, za), (3, y1, za), (-3, y1, za))
    v = i * (hy + abs(dz)) / cw; k = cw / 2; K.quad(R, 'carpet', (-k, y0, za + .052), (k, y0, za + .052), (k, y1 + .008, za + .052), (-k, y1 + .008, za + .052), [(0, v), (1, v), (1, v + hy / cw), (0, v + hy / cw)]).quad(R, 'carpet', (-k, y1 + .008, za + .052), (k, y1 + .008, za + .052), (k, y1 + .008, zb + .052), (-k, y1 + .008, zb + .052), [(0, v + hy / cw), (1, v + hy / cw), (1, v + (hy + abs(dz)) / cw), (0, v + (hy + abs(dz)) / cw)])
for s in (-1, 1): K.quad(R, 'wood', (s * 3, 0, Z0), (s * 3, 0, Z1), (s * 3, G, Z1), (s * 3, 0, Z0), ref=(s * 9, 0, -7)); K.solid((s * 3.12, 1.0, 0), (0, 0, 0)) if 0 else None
K.quad(R, 'wood', (-3, 0, Z1), (3, 0, Z1), (3, G, Z1), (-3, G, Z1), ref=(0, 0, BK))
for s in (-1, 1): V = np.array([(s * 3.0, 0, Z0), (s * 3.0, 0, Z1), (s * 3.0, G, Z1), (s * 3.0, G + 1, Z1), (s * 3.0, 1., Z0)]); K.col.append((V, [(0, 1, 3, 4)]))
K.col.append((np.array([(-3, 0, Z0 + .35), (3, 0, Z0 + .35), (3, G, Z1), (-3, G, Z1)], float), [(0, 1, 2, 3)]))
carpet((0, 0, FR - .4), (0, 0, Z0 + .05), cw); t = .30
for x0, x1, z0, z1 in ((-W, -7, Z1, 6.), (7, W, Z1, 6.), (-W, W, BK, Z1)):
    c = ((x0 + x1) / 2, G - t / 2, (z0 + z1) / 2); K.quad(R, 'floorwood', (x0, G, z0), (x1, G, z0), (x1, G, z1), (x0, G, z1)).quad(R, 'ceil', (x0, G - t, z0), (x1, G - t, z0), (x1, G - t, z1), (x0, G - t, z1), ref=((x0 + x1) / 2, 0, (z0 + z1) / 2)).solid(c, (x1 - x0, t, z1 - z0))
for s in (-1, 1):
    K.box(R, 'wood', (s * 7, G - .17, (Z1 + 6) / 2), (.16, .42, 6 - Z1 + .1), .04).box(R, 'gold', (s * 6.91, G - .17, (Z1 + 6) / 2), (.04, .07, 6 - Z1), .01).box(R, 'wood', (s * (W + 7) / 2, G - .17, 6), (W - 6.9, .42, .16), .04).box(R, 'wood', (s * 5, G - .17, Z1), (4, .42, .16), .04)
    a = s * (W + 7) / 2; carpet((a, G, 5.6), (a, G, Z1 - 1.7), 1.5)
K.quad(R, 'carpet', (-W + .2, G + .010, Z1 - 2.45), (W - .2, G + .010, Z1 - 2.45), (W - .2, G + .010, Z1 - .95), (-W + .2, G + .010, Z1 - .95), [(0, 0), (0, 15.6), (1, 15.6), (1, 0)])
BAL = [(.0, .0), (.050, .0), (.050, .06), (.026, .10), (.048, .26), (.052, .34), (.024, .52), (.030, .66), (.046, .74), (.046, .80)]
def rail(a, b, ends=(1, 1)):
    a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.hypot(d[0], d[2]); n = max(2, round(L / .36)); yaw = np.arctan2(d[0], d[2]); pt = np.arctan2(-d[1], L)
    for i in range(1, n): K.lathe(P, 'woodlight', a + d * i / n, BAL, 6)
    c = (a + b) / 2; K.at(c + [0, .86, 0], yaw, pt).box(P, 'wood', (0, 0, 0), (.15, .11, np.linalg.norm(d) + .1), .035).solid((0, -.35, 0), (.12, 1.1, np.linalg.norm(d))).at()
    for p, e in ((a, ends[0]), (b, ends[1])):
        if e: K.box(P, 'wood', p + [0, .52, 0], (.24, 1.04, .24), .03).box(P, 'wood', p + [0, 1.07, 0], (.31, .08, .31), .03).ball(P, 'gold', p + [0, 1.23, 0], .13, 12)
for s in (-1, 1):
    rail((s * 7, G, 6), (s * 7, G, -2.3), (1, 1)); rail((s * 7, G, -2.3), (s * 7, G, Z1), (0, 1)); rail((s * 7, G, 6), (s * (W - .05), G, 6), (0, 0)); rail((s * 7, G, Z1), (s * 3, G, Z1), (0, 1)); rail((s * 3, .1, Z0 - .15), (s * 3, G, Z1), (1, 0))
COLM = [(0, 0), (.34, 0), (.34, .16), (.27, .22), (.30, .32), (.23, .42), (.20, 1.2), (.215, 2.0), (.19, 3.2), (.27, 3.42), (.24, 3.5), (.36, 3.72), (.36, 3.82), (0, 3.82)]
for s in (-1, 1):
    for z in (-12.9, -7.6, -2.3, 2.0, 5.95): K.lathe(P, 'marblew', (s * 7, 0, z), COLM, 20).lathe(P, 'gold', (s * 7, 0, z), [(.31, .20), (.335, .24), (.335, .30), (.31, .34)], 14).lathe(P, 'gold', (s * 7, 0, z), [(.24, 3.36), (.29, 3.42), (.24, 3.48)], 14).solid((s * 7, 2, z), (.42, 4, .42))
# двери игр
def star(n, r0, r1, c=(0, 0), a0=pi / 2): return [(c[0] + (r0 if i % 2 == 0 else r1) * np.cos(a0 + i * pi / n), c[1] + (r0 if i % 2 == 0 else r1) * np.sin(a0 + i * pi / n)) for i in range(n * 2)]
circ = lambda r, n=24, c=(0, 0), sy=1.: [(c[0] + r * np.cos(a), c[1] + r * sy * np.sin(a)) for a in np.arange(n) / n * 2 * pi]
def emblem(k):   # значок над дверью, локально: центр (0, 0), лицо в +Z
    e, g = P, 'gold'
    if k == 'hide': K.slab(e, 'cream', circ(.30, 24, sy=.58), .04, .12, .03).ball(e, 'd_hide', (0, 0, .11), (.13, .13, .06)).ball(e, 'dark', (0, 0, .155), (.065, .065, .035)); [K.tube(e, g, [(.31 * np.cos(a), .20 * np.sin(a), .08), (.40 * np.cos(a), .32 * np.sin(a), .08)], .018, 6) for a in np.linspace(.5, pi - .5, 5)]
    if k == 'king': K.slab(e, g, [(-.30, -.20), (.30, -.20), (.36, .20), (.17, .02), (0, .30), (-.17, .02), (-.36, .20)], .04, .14, .03); [K.ball(e, 'red', (x, y, .10), .05, 10) for x, y in ((-.36, .23), (0, .33), (.36, .23))]; [K.ball(e, 'teal', (x, -.12, .14), .035, 8) for x in (-.17, 0, .17)]
    if k == 'shoot': K.tube(e, 'red', ring((0, 0, .09), .27, 0, 25), .035, 8); [K.box(e, g, (x, y, .09), (a, b, .05), .015) for x, y, a, b in ((.27, 0, .22, .05), (-.27, 0, .22, .05), (0, .27, .05, .22), (0, -.27, .05, .22))]; K.ball(e, 'red', (0, 0, .09), .055, 10)
    if k == 'race': K.tube(e, 'dark', ring((0, 0, .09), .27, 0, 25), .07, 8).ball(e, g, (0, 0, .10), (.09, .09, .05)); [K.tube(e, 'steel', [(0, 0, .09), (.25 * np.cos(a), .25 * np.sin(a), .09)], .026, 6) for a in np.arange(5) / 5 * 2 * pi + pi / 2]
    if k == 'logic': K.ball(e, 'cream', (0, .07, .10), (.21, .23, .11)).slab(e, g, [(-.10, -.32), (.10, -.32), (.12, -.14), (-.12, -.14)], .04, .15, .02); [K.tube(e, g, [(.27 * np.cos(a), .07 + .27 * np.sin(a), .08), (.37 * np.cos(a), .07 + .37 * np.sin(a), .08)], .018, 6) for a in np.linspace(-.2, pi + .2, 7)]
    if k == 'last': K.lathe(e, 'red', (0, .06, .08), [(.02, .27), (.17, .23), (.28, .12), (.32, 0)], 16, squash=.35); [K.tube(e, 'cream', [(x, .06, .10), (x * .2, -.22, .10)], .010, 5) for x in (-.30, -.12, .12, .30)]; K.box(e, 'woodlight', (0, -.28, .10), (.15, .13, .08), .015)
    if k == 'winter': [K.tube(e, 'cream', [(0, 0, .10), (.32 * np.cos(a), .32 * np.sin(a), .10)], .028, 6).tube(e, 'cream', [(.19 * np.cos(a) + .11 * np.cos(a + q), .19 * np.sin(a) + .11 * np.sin(a + q), .10), (.19 * np.cos(a), .19 * np.sin(a), .10)], .020, 6) for a in np.arange(6) * pi / 3 + pi / 6 for q in (-.9, .9)]; K.ball(e, 'teal', (0, 0, .12), .06, 10)
    if k == 'casino': [K.box(e, 'cred', (x, y, .11), (.27, .27, .13), .035) for x, y in ((-.15, -.05), (.16, .10))]; [K.ball(e, 'cream', (x, y, .18), (.028, .028, .012), 8) for x, y in ((-.22, -.12), (-.08, .02), (-.22, .02), (-.08, -.12), (-.15, -.05), (.09, .03), (.16, .10), (.23, .17))]
    if k == 'quiz': K.tube(e, g, [(-.17, .13, .09), (-.12, .25, .09), (.02, .30, .09), (.15, .22, .09), (.14, .09, .09), (.02, .0, .09), (0, -.12, .09)], .050, 8).ball(e, 'red', (0, -.26, .09), .068, 10)
    if k == 'wild': K.tube(e, 'woodlight', [(-.20, -.30, .09), (.14, .24, .09)], .030, 7).slab(e, 'steel', [(.02, .16), (.20, .30), (.36, .20), (.34, -.04), (.20, .02), (.12, .06)], .05, .13, .025).slab(e, 'leaf', star(7, .12, .07, (-.20, .16)), .05, .10, .02)
    if k == 'horror': K.ball(e, 'cream', (0, .06, .09), (.24, .22, .13)).box(e, 'cream', (0, -.17, .09), (.24, .16, .16), .04); [K.ball(e, 'dark', (x, .04, .185), (.065, .075, .04), 10) for x in (-.095, .095)]; K.slab(e, 'dark', [(-.03, -.08), (.03, -.08), (0, 0)], .19, .215); [K.box(e, 'dark', (x, -.20, .17), (.014, .10, .02), .004) for x in (-.06, 0, .06)]
    if k == 'secret': K.tube(e, g, [(-.15, .14, .09), (-.13, .24, .09), (0, .31, .09), (.13, .24, .09), (.14, .12, .09), (.03, .01, .09), (0, -.10, .09)], .046, 8).ball(e, g, (0, -.24, .09), .06, 10)
def arch(w, h, n=10): r = w / 2; return [(-r, 0)] + [(r * np.cos(a), h - r * .55 + r * .55 * np.sin(a)) for a in np.linspace(pi, 0, n)] + [(r, 0)]
def door(k, pos, yaw, big=1., glow='ffffff'):
    K.at(pos, yaw, scale=big); w, h = 1.35, 2.35; o = arch(w + .50, h + .26, 12); i = arch(w, h, 12)
    for a, b, c, d in zip(o[:-1], o[1:], i[:-1], i[1:]): K.put(P, 'wood', [(*a, 0), (*b, 0), (*d, 0), (*c, 0), (*a, .22), (*b, .22), (*d, .22), (*c, .22)], [[4, 5, 6, 7], [0, 1, 5, 4], [3, 2, 6, 7]])
    D = f'dl_{k}'; K.slab(P, 'dark', i, .0, .012).slab(D, f'd_{k}', i, .03, .10); [K.box(D, f'd_{k}', (x, y, .10), (.46, hh, .08), .035) for x in (-.30, .30) for y, hh in ((.52, .70), (1.35, .72))]; K.slab(P, 'gold', circ(.40), .10, .24, .04) if 0 else None
    for y in (.95, 1.80): K.box(D, 'iron', (0, y, .115), (w, .07, .04), .012)
    K.ball(D, 'gold', (.52, 1.06, .20), .065, 12).lathe(D, 'gold', (.52, 1.06, .12), [(.03, 0), (.03, .02)], 8); K.slab(P, 'wood', circ(.50, 28, (0, 3.02)), 0, .10, .04).slab(P, 'cream' if k != 'horror' else 'dark', circ(.42, 28, (0, 3.02)), .10, .12)
    K.at(np.array(pos) + K.M @ np.array([0, 3.02, .09]) * big, yaw, scale=big * .92); emblem(k); K.at(pos, yaw, scale=big); K.box(P, 'gold', (0, 2.56, .26), (1.55, .36, .05), .02).box(P, 'cream', (0, 2.56, .28), (1.46, .28, .05), .015); K.box(P, 'coir', (0, .015, .50), (1.4, .03, .62), .01)
    f = K.M @ np.array([0, 0, 1.]); INFO['doors'].append(dict(id=k, pos=list(map(float, pos)), yaw=float(yaw), big=big, color=glow)); LIGHTS.append(('door', np.array(pos) + f * 1.0 * big + [0, 3.0 * big, 0], glow, 1.)); K.at()
for s, L in ((-1, (('hide', '8a6bff'), ('king', 'ffd23a'), ('shoot', 'ff4a3a'), ('winter', '9ad8ff'))), (1, (('race', '3ab4ff'), ('logic', '4fe08a'), ('last', 'ff9a3a'), ('casino', 'ff3a6a')))):
    for (k, g), z in zip(L, DZ[::-1]): door(k, (s * W, 0, z), -s * pi / 2, 1., g)
def flame(p, k=1.): K.lathe(P, 'flame', p, [(.0, 0), (.030 * k, .035 * k), (.036 * k, .07 * k), (.018 * k, .13 * k), (0, .19 * k)], 8); INFO['flames'].append([float(v) for v in np.array(K.M @ (np.array(p) * K.S) + K.T)] + [k])
# спуск в подвал: арка из грубого камня, распахнутая решётка, череп на замковом камне
o, i = arch(AW * 2 + .56, AH + .30, 14), arch(AW * 2 - .10, AH - .06, 14)
for j, (a, b, c, d) in enumerate(zip(o[:-1], o[1:], i[:-1], i[1:])): K.at((AX, 0, BK)).put(P, 'stone' if j % 2 else 'bstone', [(*a, -.35), (*b, -.35), (*d, -.35), (*c, -.35), (*a, .30), (*b, .30), (*d, .30), (*c, .30)], [[4, 5, 6, 7], [0, 1, 5, 4], [3, 2, 6, 7]])
K.box(P, 'stone', (0, AH + .20, .28), (.52, .62, .22), .05).at((AX, AH + .16, BK + .40), 0, scale=.95); emblem('horror'); K.at()
for s in (-1, 1):
    K.at((AX + s * (AW + .02), 0, BK + .34), -s * .28); w = s * .98
    for x in np.linspace(.04, .96, 6): K.tube(P, 'iron', [(s * x, .06, 0), (s * x, 2.45, 0)], .021, 7).lathe(P, 'iron', (s * x, 2.45, 0), [(.022, 0), (.045, .05), (0, .20)], 7)
    for y in (.16, 1.25, 2.30): K.box(P, 'iron', (w / 2, y, 0), (.98, .07, .045), .012)
    for x in np.linspace(.13, .87, 5): K.tube(P, 'iron', [(s * x + .055 * np.cos(t), 1.42 + .055 * np.sin(t), 0) for t in np.linspace(0, 2 * pi, 11)], .010, 5)
    K.solid((w / 2, 1.2, 0), (1.0, 2.4, .10)).at()
    K.at((AX + s * 1.68, 0, BK), 0); K.tube(P, 'iron', [(0, 2.35, .06), (0, 2.22, .30)], .028, 6).lathe(P, 'iron', (0, 2.12, .30), [(.03, 0), (.10, .06), (.13, .20), (.11, .21), (0, .17)], 10); flame((0, 2.30, .30), 2.2); LIGHTS.append(('sconce', K.T + [0, 2.6, .55], 0, 1.)); K.at()
for y in (-.19, 0, .19): K.at((AX, 3.72 + y, BK + 1.0), 0, 0, .008 * np.sin(y * 40)).box(P, 'cream', (0, 0, 0), (2.7 - abs(y) * .3, .178, .05), .014).at()   # доска на цепях, буквы рисует игра
for q in (-1, 1): K.box(P, 'iron', (AX + q * 1.06, 3.72, BK + 1.032), (.07, .60, .02), .006).tube(P, 'iron', [(AX + q * 1.06, 3.98, BK + 1.0), (AX + q * 1.06, G, BK + 1.0)], .018, 6)
LIGHTS.append(('sconce', np.array([AX, 3.5, BK + 2.0]), 0, 1.)); INFO['down'] = [AX, 0., BK]; LIGHTS.append(('door', np.array([AX, 2.2, BK - .8]), 'ff2030', 2.5)); door('secret', (6.5, 0, BK), 0, 1., 'ff6ad0'); door('quiz', (QX, 0, BK), 0, 1., 'ffb02a'); door('wild', (0, G, BK), 0, 1.25, '8ae03a')
# входной портал (створки отдельно)
for s in (-1, 1): K.box(P, 'wood', (s * (DW + .17), 2.05, FR - .06), (.36, 4.1, .40), .05).box(P, 'gold', (s * (DW + .17), .35, FR - .26), (.40, .12, .06), .02).box(P, 'gold', (s * (DW + .17), 3.4, FR - .26), (.40, .12, .06), .02)
K.box(P, 'wood', (0, DH + .16, FR - .06), (4.4, .40, .46), .06).slab(P, 'gold', [(-.5, 4.42), (.5, 4.42), (.34, 4.85), (0, 5.15), (-.34, 4.85)], FR - .1, FR - .30, .04).ball(P, 'red', (0, 4.70, FR - .30), (.13, .13, .07))
Lf = Kit({k: v['scale'] for k, v in MATS.items()}); L1 = 'leaf'   # створка: петля в x=0, ширина DW
Lf.box(L1, 'wood', (DW / 2, DH / 2, 0), (DW - .02, DH - .02, .14), .03)
for y, h in ((.72, 1.0), (2.05, 1.2), (3.35, .95)):
    for z in (-.08, .08): Lf.box(L1, 'woodlight', (DW / 2, y, z), (DW - .42, h, .07), .05)
for z in (-1, 1): Lf.tube(L1, 'gold', [(DW - .20 + .09 * np.cos(a), 1.55 + .13 * np.sin(a), z * .16) for a in np.linspace(0, 2 * pi, 15)], .024, 7).ball(L1, 'gold', (DW - .20, 1.70, z * .13), .055, 10)
for y in (.35, 1.40, 2.72, 3.75): Lf.box(L1, 'iron', (.45, y, 0), (.80, .09, .19), .02)
# окна: стекло светится, свет луны рядом
def window(pos, yaw, w, h):
    K.at(pos, yaw); a = arch(w, h, 12); K.slab(P, 'window', a, 0, .03); o = arch(w + .34, h + .20, 12)
    for p, q, c, d in zip(o[:-1], o[1:], a[:-1], a[1:]): K.put(P, 'wood', [(*p, 0), (*q, 0), (*d, 0), (*c, 0), (*p, .16), (*q, .16), (*d, .16), (*c, .16)], [[4, 5, 6, 7], [0, 1, 5, 4], [3, 2, 6, 7]])
    K.box(P, 'wood', (0, h / 2, .06), (.07, h, .08), .015); [K.box(P, 'wood', (0, h * q, .06), (w, .06, .08), .015) for q in (.3, .6)]; K.box(P, 'wood', (0, -.08, .14), (w + .5, .14, .34), .03)
    for s in (-1, 1): K.lathe(P, 'red', (s * (w / 2 + .20), -.55, .18), [(.05, 0), (.17, .05), (.12, .7), (.07, 1.05), (.15, 1.6), (.20, h + .62), (.05, h + .66)], 9, squash=.6)
    K.tube(P, 'gold', [(-w / 2 - .55, h + .16, .20), (w / 2 + .55, h + .16, .20)], .035, 7); LIGHTS.append(('window', np.array(pos) + K.M @ np.array([0, h / 2, .45]), yaw, (w, h))); K.at()
for s in (-1, 1):
    for z in (-13.6, -8.2, -2.9, 2.4): window((s * W, 5.75, z), -s * pi / 2, 1.5, 2.9)
    window((s * W, 5.2, 10), -s * pi / 2, 1.9, 3.6); window((s * 5.6, 1.75, FR), pi, 1.5, 2.1)
window((0, 5.7, FR), pi, 3.2, 3.4)
# бра и люстра
def sconce(pos, yaw):
    K.at(pos, yaw).slab(P, 'gold', circ(.15, 16, sy=1.35), 0, .05, .02)
    for s in (-1, 1): K.tube(P, 'gold', [(0, -.05, .04), (s * .07, -.14, .16), (s * .18, -.08, .22), (s * .20, .03, .22)], .020, 6).lathe(P, 'gold', (s * .20, .03, .22), [(.02, 0), (.07, .03), (.06, .05), (0, .05)], 9).lathe(P, 'wax', (s * .20, .08, .22), [(.032, 0), (.032, .17), (0, .175)], 8); flame((s * .20, .26, .22), 1.1)
    LIGHTS.append(('sconce', np.array(pos) + K.M @ np.array([0, .38, .34]), 0, 1.)); K.at()
for s in (-1, 1):
    for z in (-16.6, -10.25, -4.75, .75, 7.4, 12.6): sconce((s * W, 2.25, z), -s * pi / 2)
    for z in (-10.9, -5.55, -.25, 5.2): sconce((s * W, 6.3, z), -s * pi / 2)
    sconce((s * 3.0, 6.4, BK), 0); sconce((s * 2.75, 2.35, FR), pi)
    K.at((s * 3, 1.13, Z0 - .15)); K.lathe(P, 'gold', (0, .18, 0), [(.03, 0), (.04, .35), (.10, .40), (.10, .43), (0, .43)], 10).lathe(P, 'wax', (0, .61, 0), [(.05, 0), (.05, .20), (0, .205)], 9); flame((0, .82, 0), 1.7); LIGHTS.append(('sconce', K.T + [0, 1.1, 0], 0, 1.)); K.at()
for cz in CH:
    K.at((0, 0, cz)); K.tube(P, 'iron', [(0, 9.7, 0), (0, 7.4, 0)], .035, 6).lathe(P, 'gold', (0, 5.9, 0), [(0, 0), (.06, .02), (.10, .06), (.06, .12), (.14, .18), (.24, .30), (.29, .40), (.27, .50), (.16, .62), (.10, .72), (.07, .85), (.07, 1.1), (.15, 1.22), (.18, 1.3), (.13, 1.40), (.05, 1.5), (0, 1.55)], 28)
    for r, y, n, k in ((1.75, 6.25, 12, 1.5), (1.0, 7.0, 8, 1.3)):
        K.tube(P, 'gold', ring((0, y, 0), r, 0, 37, 'y'), .045, 8)
        for a in np.arange(n) / n * 2 * pi:
            c, s = np.cos(a), np.sin(a); K.tube(P, 'gold', [(c * .15, y - .05, s * .15), (c * r * .5, y - .28, s * r * .5), (c * r, y, s * r), (c * r, y + .12, s * r)], .028, 6).lathe(P, 'gold', (c * r, y + .12, s * r), [(.03, 0), (.11, .04), (.10, .07), (0, .07)], 9).lathe(P, 'wax', (c * r, y + .19, s * r), [(.045, 0), (.045, .24), (0, .245)], 8); flame((c * r, y + .44, s * r), k); K.ball(P, 'crystal', (c * r, y - .16, s * r), (.045, .09, .045), 8)
    K.at(); LIGHTS.append(('chand', np.array([0, 5.5, cz]), 0, 1.)); LIGHTS.append(('chand', np.array([0, 7.9, cz]), 0, .5))
# камин, диваны, книжный шкаф, часы, рояль, доспехи, цветы, картины, чемоданы
def canvas(k, x, y, z, w, h):   # картина k с общего листа 4 на 2, лишнее по короткой стороне срезается
    m = max(w, h); u, v = .5 * w / m * .96, .5 * h / m * .96; c = ((k % 4) + .5, (1 - k // 4) + .5); K.put(P, 'canvas', [(x - w / 2, y - h / 2, z), (x + w / 2, y - h / 2, z), (x + w / 2, y + h / 2, z), (x - w / 2, y + h / 2, z)], [[0, 1, 2, 3]], False, [((c[0] + a * u) / 4, (c[1] + b * v) / 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], K.M @ np.array([x, y, z + 5.]) + K.T)
def book(w, h, y, k):   # обложка: корешок закруглён, по краям картон
    a = np.linspace(-1, 1, 7); X = np.r_[-1, a, 1] * w / 2; Z = np.r_[-.11, .108 + .018 * np.sqrt(np.clip(1 - a * a, 0, 1)), -.11]; U = np.r_[.02, .5 + a * .46, .98]; n = len(X); V = [(x, yy, z) for yy in (y, y + h) for x, z in zip(X, Z)]; K.put(P, 'books', V, [[i, i + 1, n + i + 1, n + i] for i in range(n - 1)], True, [((k + u) / 16, v) for v in (.02, .98) for u in U])
K.at((-W, 0, 10), pi / 2); [K.box(P, 'stone', (s * 1.15, .85, .32), (.5, 1.7, .64), .06, True) for s in (-1, 1)]; K.box(P, 'stone', (0, 1.55, .32), (1.9, .34, .60), .05).box(P, 'wood', (0, 1.84, .40), (3.1, .20, .86), .05, True).box(P, 'dark', (0, .75, .06), (1.85, 1.5, .10), .01).box(P, 'stone', (0, .05, .75), (2.9, .10, 1.0), .03).solid((0, .8, .3), (2, 1.6, .5)); [K.tube(P, 'bark', [(-.5, .16 + .12 * i, .34 + .06 * (i % 2)), (.5, .20 + .10 * i, .30 + .08 * (i % 3))], .075, 8) for i in range(3)]
INFO['fires'].append([-W + .5, .7, 10.]); LIGHTS.append(('fire', np.array([-W + 1.05, .75, 10.]), pi / 2, 1.)); K.box(P, 'gold', (0, 3.05, .06), (1.7, 1.7, .10), .05).box(P, 'dark', (0, 3.05, .10), (1.42, 1.42, .06), .01); canvas(0, 0, 3.05, .134, 1.42, 1.42); [K.lathe(P, 'gold', (s * 1.2, 1.94, .42), [(.10, 0), (.05, .06), (.13, .22), (.09, .36), (.11, .42), (0, .42)], 12) for s in (-1, 1)]
def sofa(pos, yaw, w, m='green'):
    K.at(pos, yaw).box(P, m, (0, .28, 0), (w, .30, .85), .09, True).box(P, m, (0, .66, -.36), (w, .75, .26), .12, True).box(P, 'sofa', (0, .46, .06), (w - .5, .14, .68), .06); [K.box(P, m, (s * (w / 2 - .06), .46, .02), (.26, .52, .86), .12, True) for s in (-1, 1)]; [K.lathe(P, 'gold', (x, 0, z), [(.03, 0), (.05, .14)], 8) for x in (-w / 2 + .1, w / 2 - .1) for z in (-.36, .34)]; K.at()
sofa((-7.2, 0, 12.2), pi, 2.2); sofa((-7.2, 0, 7.8), 0, 2.2); sofa((-5.6, 0, 10), -pi / 2, 1.15, 'red'); K.lathe(P, 'woodlight', (-8.2, 0, 10), [(.32, 0), (.28, .05), (.07, .12), (.08, .40), (.62, .46), (.62, .53), (0, .53)], 20).solid((-8.2, .27, 10), (.9, .54, .9)); K.quad(R, 'rug', (-10.4, .014, 7.0), (-5.0, .014, 7.0), (-5.0, .014, 13.0), (-10.4, .014, 13.0), [(0, 0), (1, 0), (1, 1), (0, 1)])
K.at((-8.2, .53, 10)); K.lathe(P, 'cream', (.15, 0, .1), [(.04, 0), (.13, .02), (.15, .16), (.10, .24), (.03, .26), (0, .29)], 12); [K.lathe(P, 'cream', (np.cos(a) * .36, 0, np.sin(a) * .36), [(.03, 0), (.06, .09), (.055, .09)], 10) for a in (.6, 2.2, 4.0, 5.2)]; K.at((W, 0, 10), -pi / 2)
K.box(P, 'wood', (0, 1.7, .24), (3.0, 3.4, .48), .04, True); [K.box(P, 'dark', (0, .62 + i * .64, .42), (2.7, .54, .16), .01) for i in range(4)]; g = np.random.default_rng(4); K.box(P, 'wood', (0, 3.46, .27), (3.2, .16, .60), .04)
for i in range(4):
    x = -1.28
    while x < 1.22:
        w = g.uniform(.07, .14); h = g.uniform(.34, .49); K.at(np.array([W, 0, 10]) + [-.46, 0, x + w / 2], -pi / 2, 0, g.normal(0, .035)).box(P, 'page', (0, .36 + i * .64 + h / 2, -.012), (w * .88, h - .02, .21), .004); book(w * .92, h, .36 + i * .64, g.integers(16)); x += w + (g.random() < .12) * .15
K.at((W, 0, 12.9 - .3 - 5.9), -pi / 2)
K.at((W - .32, 0, 13.3), -pi / 2); K.box(P, 'wood', (0, .35, 0), (.80, .70, .52), .05, True).box(P, 'wood', (0, 1.35, 0), (.56, 1.4, .42), .04, True).box(P, 'wood', (0, 2.38, 0), (.78, .76, .50), .06).slab(P, 'wood', [(-.42, 2.74), (.42, 2.74), (0, 3.10)], -.22, .24, .03).slab(P, 'cream', circ(.28, 24, (0, 2.38)), .24, .27).tube(P, 'gold', ring((0, 2.38, .27), .29, 0, 25), .025, 6).box(P, 'dark', (0, 2.46, .285), (.025, .20, .02), .004).box(P, 'dark', (.07, 2.36, .285), (.16, .025, .02), .004).box(P, 'dark', (0, 1.35, .20), (.38, 1.15, .04), .01).tube(P, 'gold', [(0, 1.85, .23), (.05, 1.15, .23)], .012, 5).ball(P, 'gold', (.05, 1.08, .24), (.09, .09, .03)).at()
def armor(pos, yaw):   # доспехи
    K.at(pos, yaw).lathe(P, 'stone', (0, 0, 0), [(.42, 0), (.42, .14), (.36, .18), (0, .18)], 12).solid((0, .8, 0), (.6, 1.6, .5)); [K.lathe(P, 'steel', (s * .13, .18, 0), [(.12, 0), (.09, .10), (.075, .20), (.10, .26), (.115, .30), (.085, .36), (.11, .55)], 16).ball(P, 'steel', (s * .13, .22, .09), (.09, .07, .16)).ball(P, 'steel', (s * .32, 1.08, 0), (.145, .11, .14), 18).ball(P, 'steel', (s * .30, .64, .18), (.07, .065, .07), 14).tube(P, 'steel', [(s * .33, 1.04, 0), (s * .38, .82, .05), (s * .30, .66, .18)], [.07, .065, .07], 8) for s in (-1, 1)]
    K.lathe(P, 'steel', (0, .70, 0), [(.24, -.06), (.21, .0), (.165, .10), (.17, .13), (.25, .27), (.275, .34), (.25, .45), (.10, .52), (.10, .60)], 22).ball(P, 'steel', (0, 1.42, 0), (.20, .24, .21), 24).box(P, 'steel', (0, 1.50, .195), (.05, .26, .07), .02).box(P, 'gold', (0, 1.27, .0), (.30, .035, .32), .015).box(P, 'dark', (0, 1.43, .19), (.26, .045, .06), .01).tube(P, 'red', [(0, 1.62, -.02), (0, 1.86, -.06), (0, 1.86, -.24), (0, 1.60, -.36)], [.03, .08, .09, .03], 9).tube(P, 'woodlight', [(.30, .18, .22), (.30, 2.05, .22)], .024, 7).slab(P, 'steel', [(.30, 2.42), (.38, 2.10), (.30, 2.0), (.22, 2.10)], .20, .24).at()
armor((-4.0, 0, -8.1), .25); armor((4.0, 0, -8.1), -.25); armor((-2.9, 0, 13.3), 2.9); armor((2.9, 0, 13.3), -2.9)
def plant(p, k=1.):
    K.at(p, g.uniform(0, 6), scale=k).lathe(P, 'pot', (0, 0, 0), [(.20, 0), (.26, .28), (.31, .40), (.31, .46), (.25, .46), (.24, .40), (0, .40)], 12).solid((0, .4, 0), (.45, .8, .45))
    K.lathe(P, 'bark', (0, .40, 0), [(0, 0), (.24, .0), (.23, .015), (0, .03)], 12)
    for i in range(15):   # широкие листья с прожилками: стебель, изгиб, сложены по жилке, видны с двух сторон
        a = i * 2.4; hh = .55 + .13 * (i % 5); L = .42 + .05 * (i % 4); wd = .115 + .015 * (i % 3); d = np.array([np.cos(a), 0, np.sin(a)]); sd = np.array([-np.sin(a), 0, np.cos(a)]); b0 = np.array([0, .42, 0]) + d * .05; b1 = b0 + d * .10 + (0, hh * .62, 0); K.tube(P, 'pine', [b0, (b0 + b1) / 2 + d * .01, b1], [.012, .010, .007], 5); V, U = [], []
        for q in range(8): t = q / 7; c = b1 + d * L * t + np.array((0, .34 * L * np.sin(t * 2.2) - .75 * L * t * t, 0)); w_ = wd * np.sin(np.pi * min(1, .06 + t * .94)) ** .75 * (1 - .25 * t) + .002; V += [c - sd * w_ + (0, w_ * .35, 0), c, c + sd * w_ + (0, w_ * .35, 0)]; U += [(.5 - .48 * w_ / wd, t), (.5, t), (.5 + .48 * w_ / wd, t)]
        F_ = [[q * 3 + j, q * 3 + j + 1, q * 3 + j + 4, q * 3 + j + 3] for q in range(7) for j in (0, 1)]; V = np.array(V); up = np.array([0, .004, 0]); K.put(P, 'leaf', np.r_[V, V - up], F_ + [[24 + i_ for i_ in f[::-1]] for f in F_] + [[q * 3 + s_, q * 3 + 3 + s_, 24 + q * 3 + 3 + s_, 24 + q * 3 + s_][::(1 if s_ else -1)] for q in range(7) for s_ in (0, 2)], True, U + U)
    K.at()
for p in ((-11.2, 0, -18.4), (-11.2, 0, 6.4), (11.2, 0, 7.2), (11.3, G, 5.3), (-11.3, G, 5.3), (4.2, 0, -18.7), (-4.2, 0, -18.7)): plant(p, 1.1)
def picture(p, yaw, w, h, roll, k):
    K.at(p, yaw, 0, roll).box(P, 'gold', (0, 0, .05), (w + .24, h + .24, .10), .045).box(P, 'gold', (0, 0, .085), (w + .10, h + .10, .08), .03).box(P, 'dark', (0, 0, .10), (w, h, .06), .008); canvas(k, 0, 0, .134, w, h); [K.ball(P, 'gold', (sx * (w / 2 + .10), sy * (h / 2 + .10), .10), (.07, .07, .04), 8) for sx in (-1, 1) for sy in (-1, 1)]; K.at()
for i, s in enumerate((-1, 1)): picture((s * 5.3, 6.9, BK), 0, 1.45, 1.6, .03 * s, 1 + i); picture((s * 8.4, 6.8, BK), 0, 1.15, 1.35, -.05, 3 + i); picture((s * 6.4, 6.9, FR), pi, 1.6, 1.6, .04 * s, 5 + i)
K.at((5.6, 0, 11.4), pi + .35); K.box(P, 'dark', (0, .62, -.2), (1.7, 1.1, .5), .06, True).box(P, 'dark', (0, .70, .18), (1.7, .16, .40), .04).box(P, 'cream', (0, .785, .20), (1.5, .03, .26), .008); [K.box(P, 'dark', (-.66 + i * .107, .81, .14), (.05, .035, .15), .008) for i in range(13) if i % 7 not in (2, 6)]; [K.box(P, 'dark', (s * .78, .32, .28), (.10, .64, .10), .02) for s in (-1, 1)]; K.box(P, 'red', (0, .42, .85), (.85, .12, .38), .05).solid((0, .25, .85), (.85, .5, .38)); [K.box(P, 'wood', (x, .18, .85 + z), (.06, .36, .06), .01) for x in (-.35, .35) for z in (-.13, .13)]; K.at()
for i, (x, z, a, m, s) in enumerate(((2.9, 11.0, .3, 'teal', (.75, .52, .26)), (3.35, 11.55, 1.2, 'red', (.65, .48, .24)), (2.95, 11.02, .5, 'woodlight', (.62, .30, .24)))): y = s[1] / 2 + (.52 if i == 2 else 0) + .02; K.at((x, y, z), a).box(P, m, (0, 0, 0), s, .05, i < 2).tube(P, 'gold', [(-.10, s[1] / 2, 0), (-.08, s[1] / 2 + .07, 0), (.08, s[1] / 2 + .07, 0), (.10, s[1] / 2, 0)], .014, 5); [K.box(P, 'gold', (q * s[0] * .33, 0, 0), (.05, s[1] + .02, s[2] + .02), .008) for q in (-1, 1)]; K.at()
INFO['windows'] = [[*map(float, p), float(a), *map(float, b)] for k, p, a, b in LIGHTS if k == 'window']
# сборка и расчёт света
dls = [K.mesh(q) for q in sorted(K.g) if q[:3] == 'dl_']; room, props = K.mesh(R), K.mesh(P); leaf = Lf.mesh(L1); write_col(OUT + '/hall_col.bin', K); json.dump(INFO, open(HERE + '/../art/hall.json', 'w')); print('СЦЕНА', round(time.time() - T0, 1), 'с')
if SZ:
    S = bpy.context.scene; S.render.engine = 'CYCLES'; C = S.cycles; C.samples = SPP; C.use_denoising = False; C.max_bounces = 5; C.caustics_reflective = C.caustics_refractive = False; C.sample_clamp_indirect = 4; pr = bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type = 'OPTIX'; pr.get_devices(); [setattr(d, 'use', d.type == 'OPTIX') for d in pr.devices]; C.device = 'GPU'
    leaf.hide_render = True; room.data.uv_layers.new(name='LM'); room.data.uv_layers.active = room.data.uv_layers['LM']; bpy.context.view_layer.objects.active = room; room.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.0015, area_weight=0, correct_aspect=False); bpy.ops.object.mode_set(mode='OBJECT'); print('РАЗВЁРТКА', round(time.time() - T0, 1), 'с')
    img = bpy.data.images.new('lm', SZ, SZ, float_buffer=True); img.colorspace_settings.name = 'Non-Color'
    for m in bpy.data.materials:
        m.use_nodes = True; n = m.node_tree; n.nodes.clear(); b = n.nodes.new('ShaderNodeBsdfDiffuse'); o = n.nodes.new('ShaderNodeOutputMaterial'); n.links.new(b.outputs[0], o.inputs[0]); d = MATS[m.name]; b.inputs[0].default_value = (*rgb(d['avg']), 1); t = n.nodes.new('ShaderNodeTexImage'); t.image = img; n.nodes.active = t
    for l in ('warm', 'dark'): [q.data.color_attributes.new(l, 'FLOAT_COLOR', 'CORNER') for q in [props] + dls]
    B = lambda p: (p[0], -p[2], p[1]); Lo = []
    def lamp(p, col, w, r=.12): l = bpy.data.lights.new('l', 'POINT'); l.energy = w; l.color = col; l.shadow_soft_size = r; q = bpy.data.objects.new('l', l); q.location = B(p); S.collection.objects.link(q); Lo.append(q)
    def area(p, yaw, wh, col, w, down=.55): l = bpy.data.lights.new('a', 'AREA'); l.shape = 'RECTANGLE'; l.size, l.size_y = wh; l.energy = w; l.color = col; q = bpy.data.objects.new('a', l); q.location = B(p); d = np.array([np.sin(yaw), -down, np.cos(yaw)]); from mathutils import Vector; q.rotation_euler = Vector(B(d)).to_track_quat('-Z', 'Y').to_euler(); S.collection.objects.link(q); Lo.append(q)
    wd = bpy.data.worlds.new('w'); S.world = wd; wd.use_nodes = True
    for mood in ('warm', 'dark'):
        [bpy.data.objects.remove(q) for q in Lo]; Lo.clear(); wm = mood == 'warm'; wd.node_tree.nodes['Background'].inputs[0].default_value = (0, 0, 0, 1)
        for k, p, a, b in LIGHTS:
            if k == 'chand': lamp(p, (1, .66, .34) if wm else (.35, 1., .75), (1500 if wm else 90) * b, .5)
            if k == 'sconce': lamp(p, (1, .56, .24) if wm else (.18, 1., .72), 75 if wm else 30)
            if k == 'fire': area(p, a, (1.5, .9), (1, .40, .12) if wm else (.3, 1., .35), 260 if wm else 150, .1)
            if k == 'window': area(p, a, b, (.30, .45, 1.) if wm else (.28, .34, 1.), 60 if wm else 150)
            if k == 'door': lamp(p, rgb(a), (6 if wm else 90) * b, .2)
        bpy.ops.object.select_all(action='DESELECT'); room.select_set(True); bpy.context.view_layer.objects.active = room; C.samples = SPP; bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'}, margin=6, target='IMAGE_TEXTURES')
        img.filepath_raw = f'{OUT}/lm_{mood}_raw.exr'; img.file_format = 'OPEN_EXR'; img.save(); room.select_set(False); [(q.select_set(True), setattr(q.data.color_attributes, 'active_color', q.data.color_attributes[mood])) for q in [props] + dls]; bpy.context.view_layer.objects.active = props; C.samples = SPP * 2; bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'}, target='VERTEX_COLORS'); print('СВЕТ', mood, round(time.time() - T0, 1), 'с')
    # шумоподавление готовой карты
    S.use_nodes = True; nt = S.node_tree
    for mood in ('warm', 'dark'):
        nt.nodes.clear(); i = nt.nodes.new('CompositorNodeImage'); i.image = bpy.data.images.load(f'{OUT}/lm_{mood}_raw.exr'); i.image.colorspace_settings.name = 'Non-Color'; d = nt.nodes.new('CompositorNodeDenoise'); c = nt.nodes.new('CompositorNodeComposite'); nt.links.new(i.outputs[0], d.inputs[0]); nt.links.new(d.outputs[0], c.inputs[0]); S.render.resolution_x = S.render.resolution_y = SZ; S.render.resolution_percentage = 100; S.view_settings.view_transform = 'Raw'; S.render.image_settings.file_format = 'OPEN_EXR'; S.render.image_settings.color_depth = '16'; S.render.filepath = f'{OUT}/lm_{mood}.exr'
        cam = bpy.data.objects.get('c') or bpy.data.objects.new('c', bpy.data.cameras.new('c')); S.collection.objects.link(cam) if not cam.users_collection else None; S.camera = cam; bpy.ops.render.render(write_still=True)
    write(OUT + '/hall_room.bin', [room], True); write(OUT + '/hall_props.bin', [props], light=('warm', 'dark')); write(OUT + '/hall_doors.bin', dls, light=('warm', 'dark')); write(OUT + '/leaf.bin', [leaf]); print('ВСЕГО', round(time.time() - T0, 1), 'с')

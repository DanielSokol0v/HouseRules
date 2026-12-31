# blender -b --factory-startup -P wild_map.py -- ПАПКА ЛУЧЕЙ карта : арена «Дикой потасовки» -> w<карта>_<клетка>.bin, w<карта>_col.bin, art/wild/<карта>.json
import sys, os, json; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); A_ = sys.argv[sys.argv.index('--') + 1:]; OUT = A_[0]; SPP = int(A_[1]); MAP = A_[2]
import numpy as np, bpy; from numpy import pi, cos, sin; from kit import Kit; import tact_look as L, vlight
bpy.ops.wm.read_factory_settings(use_empty=True); MAT = json.load(open(HERE + '/mats.json', encoding='utf8')); SC = {k: v['scale'] for k, v in MAT.items()}
g = np.random.default_rng(dict(factory=5, ship=6, ice=7, manor=8, fair=9, village=21, fort=22, pier=23, roofs=24, peak=25, liner=31, studio=41)[MAP]); K = Kit(SC); cell = lambda x, z: f'{int(np.clip((x + 60) // 20, 0, 5))}{int(np.clip((z + 60) // 20, 0, 5))}'
L.G_ = g; L.K = K; L.cell = cell; L.J = {}; L.S = L.STYLE['factory']; At = L.At; rnd = L.rnd; pick = L.pick
INFO = dict(spawn=[], item=[], hill=[], goal=[], bank=[], mov=[], tile=[], lamps=[], fire=[], vent=[], spring=[], belt=[], gun=[], zip=[], ledge=[]); r3 = lambda v: [round(float(q), 3) for q in v]; T_ = lambda n: np.linspace(0, 2 * pi, n + 1)
def hard(c, z, yaw=0.): tilt((c[0], c[1], c[2]), z, yaw)
def hardr(a, c, z): p = a.w(c); hard(p, z, a.yaw)
def tilt(c, z, yaw=0., pitch=0., roll=0.): was = K.M, K.T, K.S; K.at(c, yaw, pitch, roll); K.solid((0, 0, 0), z); K.M, K.T, K.S = was
def fl(x0, x1, z0, z1, y, top, side, th=.5, tile_=1.25, seam=.012, trim=None):   # пол плитами, твёрдый, с бортом
    nx, nz = max(1, round((x1 - x0) / tile_)), max(1, round((z1 - z0) / tile_)); dx, dz = (x1 - x0) / nx, (z1 - z0) / nz
    for i in range(nx):
        for j in range(nz): x, z = x0 + (i + .5) * dx, z0 + (j + .5) * dz; At((x, y, z), 0)().box(top if isinstance(top, str) else pick(*top), (0, -.05, 0), (dx - seam, .10, dz - seam), .012)
    xc, zc = (x0 + x1) / 2, (z0 + z1) / 2; At((xc, y, zc), 0)().box(side, (0, -.10 - (th - .1) / 2, 0), (x1 - x0 + .02, th - .1, z1 - z0 + .02), .03); hard((xc, y - th / 2, zc), (x1 - x0, th, z1 - z0))
    if trim:
        for a, w in ((At((xc, y, z1), 0), x1 - x0), (At((xc, y, z0), pi), x1 - x0), (At((x1, y, zc), pi / 2), z1 - z0), (At((x0, y, zc), -pi / 2), z1 - z0)): a().box(trim, (0, -.09, .045), (w + .14, .20, .10), .02)
def steps(x, z, y0, y1, w, yaw, m, n=None, run=.34, side=None):   # лестница вверх вдоль +Z своих осей; твёрдое наклонной плитой
    h = y1 - y0; n = n or round(h / .22); a = At((x, y0, z), yaw); a(); L_ = n * run
    for i in range(n): a.box(m, (0, (i + 1) * h / n / 2, (i + .5) * run), (w, (i + 1) * h / n, run - .006), .012)
    if side: [a.slab(side, [(0, -.1), (L_, h - .1), (L_, h + .25), (0, .28)], s * w / 2 - .05, s * w / 2 + .05, .01) if 0 else a.tube(side, [(s * w / 2, .32, .05), (s * w / 2, h + .32, L_)], .07, 8) for s in (-1, 1)]
    an = np.arctan2(h, L_); le = np.hypot(h, L_); p = a.w((0, h / 2 - .10, L_ / 2)); tilt(p, (w, .24, le), yaw, -an, 0)
def mov(k, m, p, yaw=0., size=(2.4, .16, 2.4), **q): INFO['mov'].append(dict(k=k, m=m, p=r3(p), yaw=round(yaw, 4), size=r3(size), **q))
def tile(x, y, z, m='grate', yaw=0., s=2.): INFO['tile'].append([*r3((x, y, z)), round(yaw, 3), m, s])
def lamp(p, e=1.): INFO['lamps'].append([*r3(p), e])
def fire(p, e=1.): INFO['fire'].append([*r3(p), e])
def spots(y, *P): INFO['spawn'] += [r3((x, y, z)) for x, z in P]
def items(y, *P): INFO['item'] += [r3((x, y, z)) for x, z in P]
def gear(c, r, yaw=0., m='rusty', t=.35):
    a = At(c, yaw); a(); n = max(10, round(r * 9)); P_ = [((r if (i // 2) % 2 else r * .86) * cos(u), (r if (i // 2) % 2 else r * .86) * sin(u)) for i, u in enumerate(T_(n * 2)[:-1])]; a.slab(m, P_, 0, t, .03).slab('cast', [(r * .62 * cos(u), r * .62 * sin(u)) for u in T_(24)[:-1]], t, t + .05); [a.tube(m, [(0, 0, t + .08), (r * .72 * cos(u), r * .72 * sin(u), t + .08)], .07 * r, 7) for u in T_(5)[:-1]]; a.ball('brass', (0, 0, t + .08), r * .16, 12)
def lattice(a, h, w, m='f_cor', st=1.8):
    n = round(h / st); a(); [a.tube(m, [(x * w / 2, -.4, z * w / 2), (x * w / 2 * .8, h, z * w / 2 * .8)], .07, 7) for x in (-1, 1) for z in (-1, 1)]
    for i in range(n):
        y0, y1 = h * i / n, h * (i + 1) / n; k0, k1 = (w / 2 * (1 - .2 * y / h) for y in (y0, y1)); [a.tube(m, [(-k0, y0, s * k0), (k1, y1, s * k1)], .035, 5).tube(m, [(s * k0, y0, k0), (s * k1, y1, -k1)], .035, 5).tube(m, [(-k1, y1, s * k1), (k1, y1, s * k1)], .035, 5).tube(m, [(s * k1, y1, -k1), (s * k1, y1, k1)], .035, 5) for s in (-1, 1)]
def legs(x0, x1, z0, z1, y, m='cast', d=-13., r=.22, br=True):   # опоры вниз, раскосы
    for x in (x0, x1):
        for z in (z0, z1): At((x, 0, z), 0)().tube(m, [(0, d, 0), (0, y - .4, 0)], r, 10)
    if br:
        for q in np.arange(y - 1, d, -4.): [At((x, 0, 0), 0)().tube(m, [(0, q, z0), (0, q - 4, z1)], r * .4, 6).tube(m, [(0, q, z1), (0, q - 4, z0)], r * .4, 6) for x in (x0, x1)]; [At((0, 0, z), 0)().tube(m, [(x0, q, 0), (x1, q - 4, 0)], r * .4, 6) for z in (z0, z1)]
def arch_win(a, w, h, fr='cast', lit=('w_lit', 'pane2', 'pane2'), nx=4, ny=5):   # большое окно, низ в нуле
    a(); [a.box(pick(*lit), (-w / 2 + (i + .5) * w / nx, (j + .5) * h / ny, .02), (w / nx - .05, h / ny - .05, .03), .0) for i in range(nx) for j in range(ny)]; [a.box(fr, (-w / 2 + i * w / nx, h / 2, .05), (.06, h, .07), .008) for i in range(nx + 1)]; [a.box(fr, (0, j * h / ny, .05), (w, .06, .07), .008) for j in range(ny + 1)]
def noise(x, z, s, f):
    r = np.random.default_rng(s); y = 0.
    for i in range(4): P = r.uniform(0, 6.28, 4); y = y + (sin(x * f + P[0]) * cos(z * f * 1.13 + P[1]) + sin((x + z) * f * .7 + P[2]) * .6) * .5 ** i; f *= 2.1
    return y
def ground(H, m_top, m_side, x0, x1, z0, z1, n=70, up=.75, col=False):   # рельеф H(x,z), None пусто
    X, Z = np.linspace(x0, x1, n), np.linspace(z0, z1, round(n * (z1 - z0) / (x1 - x0))); gx, gz = np.meshgrid(X, Z, indexing='ij'); Y = H(gx, gz); B = {}; id_ = lambda i, j: i * len(Z) + j; V = np.stack([gx, Y, gz], -1).reshape(-1, 3)
    for i in range(len(X) - 1):
        for j in range(len(Z) - 1):
            f = [id_(i, j), id_(i, j + 1), id_(i + 1, j + 1), id_(i + 1, j)]; q = V[f]
            if np.isnan(q).any(): continue
            n_ = np.cross(q[1] - q[0], q[2] - q[0]); u = abs(n_[1]) / (np.linalg.norm(n_) + 1e-9); c = q.mean(0); B.setdefault((cell(c[0], c[2]), m_top if u > up else m_side), []).append(f)
    for (c, m), F in B.items(): u, inv = np.unique(np.array(F).ravel(), return_inverse=True); K.at(); K.put(c, m, V[u], inv.reshape(-1, 4).tolist(), True, ref='keep'); col and K.col.append((V[u], [tuple(f) for f in inv.reshape(-1, 4).tolist()]))
def pine(p, s=1.):
    a = At(p, rnd(0, 6)); a(sc=s); a.tube('bark', [(0, -.4, 0), (0, 2.6, 0)], [.16, .04], 8)
    for i in range(5): r = 1.05 - i * .19; y = .55 + i * .50; a.lathe('pinec', (0, y, 0), [(r, 0), (r * .55, .32), (.05, .74)], 11).lathe('m4top', (0, y + .05, 0), [(r * .93, .0), (r * .62, .30), (.05, .75)], 11)
def crystal(p, h, n=5, m='m4ice'):
    for i in range(n): a = At(p, rnd(0, 6)); a((rnd(-.4, .4) * h * .4, -.2, rnd(-.4, .4) * h * .4), 0, rnd(-.45, .45), rnd(-.45, .45)); k = h * rnd(.5, 1.); a.lathe(m, (0, 0, 0), [(k * .13, 0), (k * .17, k * .55), (k * .02, k)], 6, False)
def rail(p, q, m='brass', h=.62, st=.9, post=None, col=True):   # перила: перелезть можно
    p, q = np.array(p, float), np.array(q, float); l = np.linalg.norm(q - p); n = max(1, round(l / st)); a = At((0, 0, 0), 0); a(); [a.tube(post or m, [tuple(p + (q - p) * i / n), tuple(p + (q - p) * i / n + [0, h, 0])], .045, 7).ball(m, tuple(p + (q - p) * i / n + [0, h + .03, 0]), .06, 8) for i in range(n + 1)]
    for i in range(n): c = cell(*(p + (q - p) * (i + .5) / n)[[0, 2]]); [K.tube(c, m, [tuple(p + (q - p) * i / n + [0, y, 0]), tuple(p + (q - p) * (i + 1) / n + [0, y, 0])], r, 7) for y, r in ((h, .05), (h * .5, .03))]
    if col: d = q - p; hard((p + q) / 2 + [0, h / 2, 0], (l, h, .10), float(np.arctan2(-d[2], d[0])))
# ================= карты
def factory():
    C_ = ('f_conc', 'f_conc', 'f_concd'); fl(-6, 6, -5, 5, 0, C_, 'f_concd', .6, 2., trim='f_haz'); legs(-5, 5, -4, 4, 0)
    for s in (-1, 1):
        fl(s * 13 - 3, s * 13 + 3, -6, 6, 0, C_, 'f_concd', .6, 2., trim='f_haz'); legs(s * 13 - 2.4, s * 13 + 2.4, -5, 5, 0); fl(s * 13 - 3, s * 13 + 3, -10, -6, 2.6, ('f_cor',), 'cast', .3, 1.0, trim='f_haz'); legs(s * 13 - 2.6, s * 13 + 2.6, -9.6, -6.4, 2.6)
        steps(s * 13.0, -2.6, 0, 2.6, 1.7, pi, 'cast', 12, .285, 'f_haz')
        for z, v in ((-1.6, 1), (1.6, -1)):   # конвейеры-мосты
            INFO['belt'].append([*r3((s * 8, 0, z)), 4.0, 2.0, round(2.4 * v * s, 2)]); a = At((s * 8, 0, z), 0); a(); a.box('cast', (0, -.30, 0), (4.1, .34, 1.7), .02); [a.box('f_haz', (0, -.05, q * 1.02), (4.1, .20, .12), .02) for q in (-1, 1)]; [a.tube('steel', [(x, -.14, -.95), (x, -.14, .95)], .07, 9) for x in np.arange(-1.9, 2., .38)]; hardr(a, (0, -.25, 0), (4.0, .5, 2.2)); a.tube('cast', [(-1.6, -.4, 0), (0, -2.2, 0), (1.6, -.4, 0)], .08, 7)
        L.toolcab(At((s * 15.4, 0, 4.8), -s * pi / 2)(), 1., 1.1, .5); hard((s * 15.4, .55, 4.8), (.5, 1.1, 1.)); L.drum(At((s * 15.3, 0, 3.2), 0)(), .6, .9, .6); hard((s * 15.3, .45, 3.2), (.55, .9, .55)); L.press(At((s * 14.8, 0, -4.6), -s * pi / 2)(), 1.6, 2.2, 1.4); hard((s * 14.8, 1.1, -4.6), (1.4, 2.2, 1.6)); lamp((s * 13, 4.2, 1.), 1.1); lamp((s * 13, 5.6, -8), .8)
        INFO['goal'].append([*r3((s * 15.1, 0, .6)), round(s * pi / 2, 4)]); INFO['bank'].append(r3((s * 12.4, 0, 4.4))); mov('lift', 'plat', (s * 8.4, 1.3, -7.2), 0, amp=1.36, per=9., wait=.2, ph=0. if s > 0 else 4.5); INFO['vent'] += [dict(k='steam', p=r3((s * 11.2, 0, -5.2)), v=11., on=1.3, off=4.2, ph=1.0 + s), dict(k='steam', p=r3((s * 4.6, 0, 4.2)), v=11., on=1.3, off=5.0, ph=2.5 * s)]
        At((s * 11.2, 0, -5.2), 0)().lathe('cast', (0, .0, 0), [(.55, 0), (.55, .03), (.40, .045), (.38, .01)], 20); At((s * 4.6, 0, 4.2), 0)().lathe('cast', (0, .0, 0), [(.55, 0), (.55, .03), (.40, .045), (.38, .01)], 20)
    fl(-6, 6, -11, -8.6, 2.6, ('f_cor',), 'cast', .3, 1.2, trim='f_haz'); legs(-5.6, 5.6, -10.6, -9, 2.6); rail((-6, 2.6, -11), (6, 2.6, -11), 'f_haz', .7)
    [tile(x, 0, z) for x in (-5, -3, -1, 1, 3, 5) for z in (6.1, 8.1)]; fl(-6, 6, 9.2, 11.4, 0, C_, 'f_concd', .5, 2., trim='f_haz'); legs(-5, 5, 9.6, 11, 0)
    a = At((0, 0, -4.0), 0); L.gears(a(), 2.4, 1.5, .8); hardr(a, (0, .7, 0), (2.3, 1.4, .7)); L.conveyor(At((0, 0, 10.7), 0)(), 3.2, .9, .9); hard((0, .45, 10.7), (3.2, .9, .9))
    At((0, 0, 0), 0)().tube('cast', [(0, 4.9, 0), (0, 11, 0)], .09, 8).ball('cast', (0, 4.9, 0), .2, 10); mov('pend', 'hook', (0, 4.95, 0), 0, (1.1, 1.1, 1.1), l=3.9, amp=.80, per=4.6, hit=1); mov('spin', 'boom', (0, .62, 0), 0, (5.2, .3, .3), rate=.55) if 0 else None; lamp((0, 6.5, -9.6), .9); lamp((0, 5.5, 8), 1.); lamp((-5, 6, 0), 1.); lamp((5, 6, 0), 1.)
    spots(.1, *[(5 * cos(t), 3.6 * sin(t)) for t in T_(4)[:-1] + .78], (-12, 2), (-12, -2), (12, 2), (12, -2), (-3, 10), (3, 10), (-13.5, 0), (13.5, 0)); items(.8, (-2.5, 0), (2.5, 0), (0, 2.5), (-13, 3.4), (13, 3.4), (-4, 10.2), (4, 10.2)); items(3.4, (-3, -9.8), (3, -9.8), (-13, -8), (13, -8)); INFO['hill'] = [r3((0, 0, .8)), r3((-13, 2.6, -8)), r3((13, 2.6, -8)), r3((0, 0, 10.0))]
    # цех вокруг: стены, котлы, печи, расплав
    At((0, -8.6, 0), 0)().box('glow' if 'glow' in SC else 'fireb', (0, 0, 0), (52, .3, 44), 0.)
    for i in range(7):
        x = -24 + i * 8; a = At((x, 0, -21), 0); a().box('f_brk', (0, 4, -.5), (8.02, 26, 1.), 0.); a.box('f_concd', (-4, 4, .1), (.9, 26, .5), .04); arch_win(At((x, 4.4, -20.45), 0), 4.6, 6.6); a = At((x, 0, 23), pi); a().box('f_brk', (0, 4, -.5), (8.02, 26, 1.), 0.); arch_win(At((x, 5., 22.45), pi), 4.6, 6.)
    for s in (-1, 1):
        for i in range(5): z = -16 + i * 8.8; a = At((s * 28, 0, z), -s * pi / 2); a().box('f_brk', (0, 4, -.5), (8.82, 26, 1.), 0.); a.box('f_concd', (-4.4, 4, .1), (.9, 26, .5), .04); arch_win(At((s * 27.45, 4.6, z), -s * pi / 2), 4.6, 6.4)
        L.furnace(At((s * 22, -8.5, -15), 0)(), 7, 15, 7); fire((s * 22, -4.2, -11.4), 2.); L.boiler(At((s * 21.6, -2.2, 13), 0)(), 7, 4., 4.); At((s * 21.6, -8.5, 13), 0)().box('f_concd', (0, 3, 0), (7.6, 6.2, 4.6), .06)
        [L.pipe(At((0, 0, 0), 0)(), [(s * (24.5 - k), -8, -19.6), (s * (24.5 - k), 9 + k, -19.6), (s * 8, 9 + k, -19.6), (s * 8, -8, -19.6)], .30 - .06 * k, pick('copper', 'rusty')) for k in range(3)]; gear((s * 11, 5.5, -20.2), 3.0); gear((s * 15.6, 8.2, -20.3), 2.2, 0, 'copper'); lattice(At((s * 19.5, -8, 2), 0), 21, 2.4)
    gear((0, 6.4, -20.2), 4.0, 0, 'rusty', .5)
    for z in np.arange(-18, 22, 6.6): a = At((0, 13.6, z), 0)(); a.box('cast', (0, 0, 0), (56, .34, .3), .02).box('cast', (0, 2.0, 0), (56, .24, .24), .02); [a.tube('cast', [(x, 0, 0), (x + 2, 2, 0), (x + 4, 0, 0)], .07, 6) for x in np.arange(-28, 27, 4.)]
    At((0, 16.6, 0), 0)().box('f_cor', (0, 0, 0), (57, .3, 46), 0.); [L.lamp_shade(At((x, 9.8, z), 0)(), 3.6) for x in (-13, 0, 13) for z in (-7, 1, 8.6)]
    a = At((0, -8.4, 17), 0)(); [L.pallets(At((x, -8.4, 18), 0)(), 2.4, 2, 2) for x in (-8, 8)] if 0 else None; At((0, 11.0, 0), pi / 2)().box('f_haz', (0, .3, 0), (44, .7, .5), .04); [a.ball('fire', (rnd(-22, 22), .0, rnd(-34, 0)), (rnd(.5, 1.4), .12, rnd(.5, 1.4)), 10) for _ in range(40)] if 'fire' in SC else None
    return dict(low=-6.4, air=dict(sun=['ffe0b8', 0.9], dir=[.35, .8, .45], sky=['3a3a44', '8a6a50', 'c05a20'], fog=['7a5038', .008], exp=1.15, amb=['b08a74', .55]), bake=L.AIR('8a8488', 'ffa860', 1.9, ([.35, .8, .45], 'ffe0b8', .0), 'ffcf98'), name='СТАРАЯ ФАБРИКА', bits='spark')
def ship():
    Wd = 5.2; X = np.linspace(-17, 19, 25); hw = lambda x: Wd * (np.clip(1 - max(0, (x - 6) / 13.) ** 2.2, .02, 1) if x > 6 else 1 - .12 * np.clip((-x - 6) / 11, 0, 1))
    def dck(x0, x1, y, m=('woodlight', 'wood', 'woodlight')):   # палуба из досок по обводу корпуса
        n = 21
        for i in range(n):
            z0, z1 = -Wd + i * 2 * Wd / n, -Wd + (i + 1) * 2 * Wd / n; zm = max(abs(z0), abs(z1)); xs = [x for x in np.linspace(x0, x1, 61) if hw(x) >= zm - .12]
            if len(xs) < 3: continue
            a0, a1 = xs[0], xs[-1]; ns = max(1, round((a1 - a0) / 4.5)); [At(((a0 + (k + .5) * (a1 - a0) / ns), y, (z0 + z1) / 2), 0)().box(pick(*m), (0, -.05, 0), ((a1 - a0) / ns - .02, .10, z1 - z0 - .02), .008) for k in range(ns)]
        for x in np.arange(x0 + .5, x1, 1.): w = hw(x); w > .3 and hard((x, y - .2, 0), (1.02, .4, 2 * w))
    HX, HZ = (-2., 2.), (-2., 2.)   # люк посреди палубы: решётки проваливаются
    n = 21
    for i in range(n):
        z0, z1 = -Wd + i * 2 * Wd / n, -Wd + (i + 1) * 2 * Wd / n; zc = (z0 + z1) / 2
        for a0, a1 in (((-9, -2), (2, 9)) if abs(zc) < 2.0 else ((-9, -3), (-3, 3), (3, 9))): xe = min(a1, max([x for x in np.linspace(a0, a1, 31) if hw(x) >= max(abs(z0), abs(z1)) - .12] or [a0])); xe > a0 + .2 and At(((a0 + xe) / 2, 0, zc), 0)().box(pick('woodlight', 'wood', 'woodlight'), (0, -.05, 0), (xe - a0 - .02, .10, z1 - z0 - .02), .008)
    for x in np.arange(-8.5, 9, 1.):
        w = hw(x)
        if abs(x) < 2: [hard((x, -.2, s * (2 + w) / 2), (1.02, .4, w - 2)) for s in (-1, 1)]
        else: hard((x, -.2, 0), (1.02, .4, 2 * w))
    [tile(x, 0, z, 'tilew') for x in (-1, 1) for z in (-1, 1)]; dck(-17, -9, 2.2); dck(9, 18.4, 1.7)
    for x, y0, y1, s in ((-9, 0, 2.2, -1), (9, 0, 1.7, 1)):   # переборки, лестницы
        w = hw(x); a = At((x, 0, 0), s * -pi / 2)(); [a.box(pick('beam', 'wood'), (-w + (i + .5) * w / 10, y1 / 2 - .05, 0), (w / 10 - .02, y1 - .1, .12), .01) for i in range(20)]; hard((x + s * .1, y1 / 2, 0), (.2, y1, 2 * w)); [steps(x - s * (2.9 if y1 > 2 else 2.4), q * 3.7, 0, y1, 1.5, s * pi / 2, 'beam', 10 if y1 > 2 else 8, .29 if y1 > 2 else .30, 'woodlight') for q in (-1, 1)]; L.door(At((x - s * .08, 0, 0), -s * pi / 2)(), 1.1, 1.65); a = At((x, y1, 0), 0)(); [a.box('bonegold', (0, -.08, z), (.18, .20, 1.0), .02) for z in np.arange(-w + .5, w, 1.02)]
    # корпус: обводы
    prof = [(1.0, .0), (1.06, -.7), (1.02, -1.8), (.86, -3.2), (.55, -4.6), (.06, -5.4)]; dy = lambda x: 2.9 if x < -9 else 2.3 if x > 9 else .55
    for s in (-1, 1):
        V = []; nx = len(X)
        for f, y in [(1.0, None)] + prof: V += [(x, dy(x) if y is None else y + (.35 * ((x - 4) / 14) ** 2), s * max(.05, hw(x) + .14) * f) for x in X]
        F = [[r_ * nx + i, r_ * nx + i + 1, (r_ + 1) * nx + i + 1, (r_ + 1) * nx + i][::-s] for r_ in range(len(prof)) for i in range(nx - 1)]
        for r_ in range(len(prof)):
            for i in range(nx - 1): f = F[r_ * (nx - 1) + i]; c = cell(X[i], 0); K.at(); K.put(c, 'beam' if r_ in (0, 2, 4) else 'travd' if r_ != 1 else 'n_red', [V[q] for q in f], [[0, 1, 2, 3]], False, ref='keep'); (K.put(c, 'wood', [V[q] for q in f], [[3, 2, 1, 0]], False, ref='keep') if r_ == 0 else None)
        P_ = [(x, dy(x), s * (hw(x) + .14)) for x in X]
        for i in range(nx - 1):
            p, q = np.array(P_[i]), np.array(P_[i + 1]); y = min(p[1], q[1]); d = q - p; c = cell(X[i], 0)
            if abs(p[1] - q[1]) < .1: K.tube(c, 'bonegold', [tuple(p), tuple(q)], .09, 8); l = np.hypot(d[0], d[2]); b0 = y - .55; hard(((p + q) / 2)[[0, 1, 2]] * [1, 0, 1] + [0, y - .28, 0], (l, .56, .14), float(np.arctan2(-d[2], d[0]))) if X[i] < 17 else None
            else: K.tube(c, 'bonegold', [tuple(p), (p[0], q[1], p[2]) if q[1] > p[1] else tuple([q[0], p[1], q[2]]), tuple(q)], .09, 8)
        for x in (-5.6, 0., 5.0): a = At((x, 0, s * 4.1), 0 if s > 0 else pi); L.cannon(a(), .8, .8, 1.5); hardr(a, (0, .35, 0), (.75, .7, 1.3)); INFO['gun'].append([*r3(a.w((0, .5, -.2))), round(a.yaw, 4)]) if x != 0. else None
        [At((x, -.9, s * (hw(x) + .20)), 0)().box('dark', (0, 0, 0), (.8, .7, .1), .02).box('bonegold', (0, .42, s * .03), (1., .10, .12), .02) for x in (-7.6, -5.6, -2.6, 0, 2.6, 5.0)]
    a = At((-17.1, 0, 0), -pi / 2)(); a.box('beam', (0, -.6, 0), (9.4, 6.4, .3), .05); [a.box('w_lit', (x, .3, .17), (1.3, 1.5, .06), 0.).box('bonegold', (x, .3, .20), (.07, 1.6, .06), .01).box('bonegold', (x, .3, .20), (1.5, .07, .06), .01).box('bonegold', (x, 1.15, .20), (1.6, .14, .14), .03) for x in (-3, -1, 1, 3)]; L.face(At((-17.3, -1.6, 0), -pi / 2)(), 'bonegold', (0, 0), .8, .1)
    [L.lantern(At((-16.7, 3.1, z), -pi / 2)(), 'bonegold') for z in (-4, 4)]; [lamp((-16.4, 3.6, z), .7) for z in (-4, 4)]; hard((-17, 2.6, 0), (.3, .8, 9.2)); rail((-9, 2.2, -2.4), (-9, 2.2, 2.4), 'bonegold', .6, 1.0, 'woodlight'); a = At((-13.4, 2.2, 0), pi / 2)(); a.box('beam', (0, .45, 0), (.3, .9, .3), .03); L.wheel(a, (0, 1.0, .28), .62, 'woodlight', 'x' if 0 else 'z', 8, 'bonegold') ; hard((-13.4, .45 + 2.2, 0), (.4, .9, .4))
    for x, h, y0 in ((-5.2, 13, 0), (5.4, 15, 0), (12.4, 10, 1.7)):   # мачты, реи, паруса, ванты
        a = At((x, y0, 0), pi / 2)(); a.tube('beam', [(0, -.4, 0), (0, h * .5, 0), (0, h, 0)], [.34, .27, .14], 14); hard((x, y0 + 3, 0), (.56, 6, .56)); [a.lathe('bonegold', (0, y, 0), [(.36, 0), (.38, .03), (.38, .12), (.36, .15)], 16) for y in (.3, 2.6)]; a.lathe('bonegold', (0, h, 0), [(.16, 0), (.2, .06), (.1, .2), (0, .24)], 12)
        for f, w in ((.44, 4.6), (.72, 3.4)):
            y = h * f; a.tube('beam', [(-w, y, .3), (0, y + .05, .3), (w, y, .3)], [.07, .12, .07], 9); hh = h * .22 + .4; R = [[(w * .92 * u * (1 - .08 * v), y - .12 - hh * v + .18 * v * v * (1 - u * u), .36 + 1.0 * sin(pi * min(1, v * .85 + .1)) * (1 - u * u * .7)) for u in np.linspace(-1, 1, 11)] for v in np.linspace(0, 1, 7)]; a.cloth(pick('sail', 'sail', 'sailr'), R, k=.02)
        a.cloth('n_red', [[(0, h - .1 - .7 * v * (1 - u * .4), .16 + 1.7 * u) for u in np.linspace(0, 1, 6)] for v in np.linspace(0, 1, 3)], k=.16)
        for s in (-1, 1): Q = [(x + dx, dy(x) - .1, s * (hw(x) + .14)) for dx in (-1., 0, 1.)]; top = (x, y0 + h * .70, s * .12); b = At((0, 0, 0), 0)(); [K.tube(cell(x, 0), 'coir', [q, top], .028, 5) for q in Q]; [K.tube(cell(x, 0), 'coir', [tuple(np.array(q) * (1 - f) + np.array(top) * f) for q in Q], .018, 5) for f in np.arange(.08, .9, .07)]
    a = At((5.4, 5.0, 0), 0)(); a.lathe('woodlight', (0, -.1, 0), [(0, 0), (1.35, 0), (1.45, .10), (0, .10)], 24, False); a.lathe('beam', (0, 0, 0), [(1.42, 0), (1.52, .55), (1.46, .55), (1.36, .02)], 24); hard((5.4, 4.9, 0), (2.4, .2, 2.4)); hard((5.4, 4.9, 0), (2.4, .2, 2.4), .78)   # воронье гнездо
    INFO['ledge'].append([*r3((5.4, 0, -.62)), 5.2, 0.]); a = At((5.4, 0, -.42), pi)(); [a.tube('coir', [(s * .26, 0, .2), (s * .26, 5.5, .2)], .035, 6) for s in (-1, 1)]; [a.tube('woodlight', [(-.28, y, .2), (.28, y, .2)], .03, 7) for y in np.arange(.3, 5.4, .36)]
    # шлюпка рядом и мостки
    a = At((1.5, -.5, 12.2), 0); n = 13; Xb = np.linspace(-5.6, 5.6, n); hb = lambda x: 1.9 * (1 - abs(x / 6.) ** 3); V = [(x, y, s * hb(x) * f) for s in (-1, 1) for f, y in ((1, .75), (1.02, .1), (.8, -.8), (.1, -1.4)) for x in Xb]; a(); F = [[(o * 4 + r_) * n + i, (o * 4 + r_) * n + i + 1, (o * 4 + r_ + 1) * n + i + 1, (o * 4 + r_ + 1) * n + i][::(1 if o == 0 else -1)] for o in (0, 1) for r_ in range(3) for i in range(n - 1)]; K.put(a.g, 'n_blue', V, F, False, ref='keep'); K.put(a.g, 'wood', V, [f[::-1] for f in F], False, ref='keep')
    [a.box(pick('woodlight', 'wood'), (0, .05, -1.6 + i * .29), (10.2 - 2.4 * abs(-1.6 + i * .29) ** 1.2, .10, .275), .01) for i in range(12)]; hard((1.5, -.55, 12.2), (9.0, .3, 3.0)); hard((1.5, -.55, 12.2), (10.4, .3, 1.8)); [a.box('beam', (x, .42, 0), (.4, .07, 3.4), .01) for x in (-3.6, 3.6)]; [K.tube(a.g, 'bonegold', [(1.5 + x_, .27, 12.2 + s * hb(x_)) for x_ in Xb], .07, 7) if 0 else a.tube('bonegold', [(x_, .77, s * hb(x_)) for x_ in Xb], .07, 7) for s in (-1, 1)]
    [tile(x, .02, z, 'tilew') for x in (-1.5, 4.5) for z in (6.5, 8.5)]; [At((x, -.35, 9.9), 0)().box('beam', (0, .22, 0), (2., .10, 1.0), .01) or hard((x, -.2, 9.9), (2., .2, 1.)) for x in (-1.5, 4.5)] if 0 else None; [fl(x - 1, x + 1, 9.5, 10.9, -.18, ('wood',), 'beam', .2, .7) for x in (-1.5, 4.5)]
    INFO['zip'] += [[*r3((5.4, 6.8, .8)), *r3((2.4, 1.7, 12.2))], [*r3((-9.4, 4.6, 3.2)), *r3((-2.2, 1.7, 12.2))]]; At((-9.4, 2.2, 3.2), 0)().tube('beam', [(0, 0, 0), (0, 2.5, 0)], .10, 9); hard((-9.4, 3.2, 3.2), (.2, 2., .2)); [a.tube('beam', [(x, 0, 0), (x, 2.4, 0)], .09, 9) for x in (.9, -3.7)]
    mov('spin', 'mast', (-5.2, 1.05, 0), 0, (5.2, .30, .30), rate=.0, sway=1.1, per=7., hit=1, off=0.); [L.barrel(At((x, y, z), 0)(), .7, .95, .7) or hard((x, y + .47, z), (.6, .95, .6)) for x, y, z in ((8.2, 0, -3.4), (7.6, 0, 3.6), (-15.6, 2.2, 3.2))]; L.crate(At((-7.6, 0, -1.2), .2)(), .9, .9, .9); hard((-7.6, .45, -1.2), (.9, .9, .9), .2); L.crate(At((13.8, 1.7, 1.2), .3)(), .9, .8, .9); hard((13.8, 2.1, 1.2), (.9, .8, .9), .3)
    lamp((0, 3.4, 0), .6); lamp((-9.3, 3.2, 0), .6); lamp((9.4, 3.0, 0), .6)
    INFO['goal'] = [[-8.1, 0, 0, round(-pi / 2, 4)], [8.1, 0, 0, round(pi / 2, 4)]]; INFO['bank'] = [r3((-12., 2.2, -2.6)), r3((11., 1.7, -2.4))]; spots(.1, (-4, 3), (-4, -3), (4, 3), (4, -3), (0, 3.4), (0, -3.4), (-7, 1.4), (7, -1.4)); spots(2.3, (-12, 2), (-12, -1)); spots(1.8, (11, 1.6), (11, -.4)); items(.8, (-3.4, 0), (3.6, 0), (0, 3.2), (0, -3.2)); items(.4, (0, 12.2), (4, 12.2)); items(3., (-14, -2.6), (12, 2.6)); INFO['hill'] = [r3((-12., 2.2, 0)), r3((11.4, 1.7, 0)), r3((1.5, -.38, 12.2)), r3((3.6, 0, -2.6))]
    def isle(cx, cz, r, h): ground(lambda x, z: np.where(np.hypot(x - cx, z - cz) < r, -5.5 + h * np.clip(1 - np.hypot(x - cx, z - cz) / r, 0, 1) ** .7 * (1 + .25 * noise(x, z, 3, .25)), np.nan), 'grass', 'm5rock', cx - r, cx + r, cz - r, cz + r, 26, .72)
    isle(-44, -40, 15, 13); isle(48, -36, 12, 8); isle(30, 52, 13, 10)
    for x, z, s in ((-30, 42, 1.), (44, 8, .8)):   # чужие корабли вдали
        a = At((x, -4.6, z), rnd(0, 3)); a(sc=s); a.slab('beam', [(-7, 3), (8, 3.6), (6, 0), (-6, -.4)], -1.6, 1.6, .5); [a.tube('beam', [(q, 2, 0), (q, 11, 0)], .16, 7).cloth('sail', [[(q + 1.1 * sin(pi * v), 10 - 6 * v, u * 2.6) for u in np.linspace(-1, 1, 5)] for v in np.linspace(0, 1, 5)], k=.01) for q in (-3, 2.6)]
    return dict(low=-4.6, sea=-4.4, rock=1, air=dict(sun=['ffc890', 2.6], dir=[-.55, .42, -.62], sky=['2a68b8', 'ffd2a0', '2a6a88'], fog=['d8c0ac', .0045], exp=1.05, amb=['a8b8d0', .8]), bake=L.AIR('6a9ce0', 'f0d0b0', 1.25, ([-.55, .42, -.62], 'ffc890', 2.6), 'ffc070'), name='ПИРАТСКИЙ КОРАБЛЬ', bits='spray')
def ice():
    R = 8.2
    for i in range(-3, 4):   # озеро из плит: каждая трескается
        for j in range(-3, 4):
            x, z = i * 2.02, j * 2.02
            if np.hypot(x, z) < 7.0: tile(x, 0, z, 'icep', 0)
    def shelf(t0, t1, r0, r1, y, top='m4top', side='m4rock', jag=.35, seed=0):   # скальная полка дугой
        n = max(5, round((t1 - t0) * r1 / 1.1)); q = np.random.default_rng(seed + 50); T = np.linspace(t0, t1, n + 1); ri = r0 + q.uniform(-jag, jag, n + 1) * .5; ro = r1 + q.uniform(-jag, jag, n + 1); K.at()
        for k in range(n):
            a, b = T[k], T[k + 1]; P = [(ri[k] * cos(a), ri[k] * sin(a)), (ri[k + 1] * cos(b), ri[k + 1] * sin(b)), (ro[k + 1] * cos(b), ro[k + 1] * sin(b)), (ro[k] * cos(a), ro[k] * sin(a))]; c = cell(*np.mean(P, 0)); K.put(c, top, [(p[0], y, p[1]) for p in P], [[0, 1, 2, 3]], True, ref=(np.mean([p[0] for p in P]), y - 5, np.mean([p[1] for p in P]), 1)); m = (a + b) / 2; rm = (r0 + r1) / 2; hard((rm * cos(m), y - 2., rm * sin(m)), (r1 - r0 + .3, 4., (b - a) * r1 + .12), -m)
            for A, B in ((0, 1), (1, 2), (2, 3), (3, 0)):
                if A in (1, 3) and 0 < k < n - 1: continue
                p, w = P[A], P[B]; o = np.mean(P, 0); f = lambda v, d, y_: (o[0] + (v[0] - o[0]) * d, y_, o[1] + (v[1] - o[1]) * d); lv = [(1., y), (1.07, y - .25), (.98, y - 1.1), (1.05, y - 2.3), (.9, y - 6)]; V = [f(v, d, h) for d, h in lv for v in (p, w)]; K.put(c, side, V[2:], [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(3)], False, ref=(o[0], y - 2, o[1], 1)); K.put(c, top, V[:4], [[0, 1, 3, 2]], True, ref=(o[0], y - 2, o[1], 1))
    shelf(-pi * .97, -pi * .03, 8.4, 12.6, .35, seed=1); shelf(.05 * pi, .42 * pi, 8.4, 11.8, .35, seed=2); shelf(.58 * pi, .95 * pi, 8.4, 11.8, .35, seed=3); shelf(-pi * .80, -pi * .20, 11.8, 16.5, 2.5, seed=4)
    for s in (-1, 1): a = -pi / 2 + s * 1.02; steps(10.3 * cos(a), 10.3 * sin(a) + .0, .35, 2.5, 2.0, pi if s else pi, 'm4ice', 7, .36)
    for s in (-1, 1): INFO['goal'].append([*r3((s * 10.8, .35, -1.6 if 0 else -2.2)), round(s * pi / 2, 4)]); INFO['bank'].append(r3((s * 9.2, .35, 5.0)))
    for t, h in ((-.5, 3.6), (-2.64, 3.4), (.55, 2.8), (2.6, 3.0)): x, z = 11.4 * cos(t), 11.4 * sin(t); a = At((x, .35, z), t)(); [a.lathe('m4ice', (rnd(-.25, .25), -.1, rnd(-.25, .25)), [(rnd(.32, .5), 0), (rnd(.28, .4), h * .5 * q), (.04, h * q)], 6, False) for q in (1., .7, .5)]; hard((x, 1.4, z), (.8, 2.4, .8))
    a = At((0, 2.5, -13.9), 0)()   # замёрзшая башенка с колоколом
    [a.tube('m4ice', [(x, -.2, z), (x * .86, 3.4, z * .86)], .16, 7) for x in (-1.5, 1.5) for z in (-1.3, 1.3)]; [hard((x * .95, 4., -13.9 + z * .95), (.35, 3., .35)) for x in (-1.5, 1.5) for z in (-1.3, 1.3)]; a.lathe('m4top', (0, 3.3, 0), [(2.5, 0), (2.3, .25), (.9, 1.7), (0, 2.6)], 8, False).lathe('dwood', (0, 3.2, 0), [(2.4, 0), (2.4, .12), (0, .12)], 8, False); a.lathe('bonegold', (0, 2.35, 0), [(.34, 0), (.30, .08), (.20, .45), (0, .56)], 16); L.lantern(At((-1.4, 4.3, -12.5), 0)(), 'cast'); lamp((0, 4.4, -13.6), .9)
    for k, (r, w) in enumerate(((10.6, .17),)): [mov('orbit', 'berg', (0, -.30, 14.6 - 1.2), 0, (3.0, .5, 3.0), r=3.4, per=16., ph=q * 8.) for q in (0, 1)]
    fl_y = .35; [fire((x, .95, z), .8) or L.brazier(At((x, .35, z), 0)(), .7, .9, .7) or hard((x, .8, z), (.55, .9, .55)) or lamp((x, 1.7, z), .9) for x, z in ((-8.4, -7.2), (8.4, -7.2), (8.9, 6.9), (-8.9, 6.9))]
    INFO['vent'].append(dict(k='gust', p=r3((0, 1, 0)), r=17., v=6.5, on=2.6, off=9., ph=0., dir=[1, 0, .25])); INFO['slide'] = [r3((x, 6.5, -20.)) for x in (-7, -2.4, 2.4, 7)]
    spots(.5, *[(9.8 * cos(t), 9.8 * sin(t)) for t in (.5, .9, 2.2, 2.6, -.2, -.6, -1.1, -2., -2.5, -2.9)]); spots(2.7, (-2.6, -12.8), (2.6, -12.8)); items(1.1, *[(9.9 * cos(t), 9.9 * sin(t)) for t in (.7, 2.4, -.4, -2.74, -1.57)]); items(.8, (0, 0), (-3, 2), (3, -2)); items(3.2, (-5, -12.8), (5, -12.8)); INFO['hill'] = [r3((0, 0, 0)), r3((0, 2.5, -13.4)), r3((-9.4, .35, 4.)), r3((9.4, .35, 4.))]
    def H(x, z):   # склоны вокруг: сзади гора, спереди вид в долину
        r = np.hypot(x, z); t = np.arctan2(z, x); back = np.clip(-sin(t) * 1.2 + .35, 0, 1); y = -3.4 + (r - 17.5) * (.32 + 1.0 * back) + noise(x, z, 4, .16) * (1.2 + 2.2 * back); y = np.where(r < 17.2, -4.4, y); lane = (z < -15) & (abs(x) < 10); y = np.where(lane, np.where(z < -16.5, 2.2 + (-z - 16.5) * .95, 2.2), y); return np.where(r > 58, np.nan, np.where((r > 24) & (back < .1), -3.4 - (r - 24) * .55 + noise(x, z, 4, .16) * 2, y))
    ground(H, 'm4top', 'm4rock', -58, 58, -58, 58, 150, .60)
    for _ in range(46):
        t = rnd(0, 6.28); r = rnd(20, 44); x, z = r * cos(t), r * sin(t); y = float(H(np.array([x]), np.array([z]))[0])
        if abs(x) < 11 and z < 0 or np.isnan(y): continue
        pine((x, y - .2, z), rnd(1.0, 2.1))
    [crystal((r * cos(t), -.4, r * sin(t)), rnd(1.4, 2.8), 6) for r, t in ((13.6, .25), (13.4, 2.9), (17, -.42), (17, -2.7), (14, 1.0), (14.2, 2.15))]
    for x, z, h, r in ((-46, -48, 40, 22), (-14, -56, 52, 24), (30, -54, 44, 24), (54, -30, 34, 18), (-58, -10, 30, 17)):   # пики
        a = At((x, -6, z), rnd(0, 6)); a(); n = 11; q = [(r, 0), (r * .72, h * .28), (r * .46, h * .55), (r * .2, h * .82), (0, h)]; V = [(a_ * (1 + .16 * sin(j * 2.3 + i)) * cos(u), b * (1 + .05 * sin(j * 3 + i)), a_ * (1 + .16 * sin(j * 2.3 + i)) * sin(u)) for i, (a_, b) in enumerate(q) for j, u in enumerate(T_(n)[:-1])]; [K.put(a.g, 'm4rock' if i < 2 else 'm4top', V, [[i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n] for j in range(n)], False, ref=(x, -4, z, 1)) for i in range(4)]
    return dict(low=-3.0, water=-1.7, ice=1, air=dict(sun=['fff0dc', 2.2], dir=[.5, .55, .55], sky=['3f7cc8', 'dcecfa', 'a8c4dc'], fog=['d0e2f4', .0070], exp=.98, amb=['a8c0e4', .85]), bake=L.AIR('7ab0ee', 'dceaf8', 1.35, ([.5, .55, .55], 'fff0dc', 2.2), 'ffb060'), name='ЛЕДЯНОЕ ОЗЕРО', bits='snow')
def manor():
    F_ = ('marble', 'marblew'); y1 = 3.0
    def chk(x0, x1, z0, z1, y): [At((x, y, z), 0)().box(F_[(int(round(x)) + int(round(z))) % 2], (0, -.05, 0), (.99, .1, .99), .006) for x in np.arange(x0 + .5, x1) for z in np.arange(z0 + .5, z1)]; At(((x0 + x1) / 2, y, (z0 + z1) / 2), 0)().box('stoned', (0, -.4, 0), (x1 - x0, .6, z1 - z0), .04); hard(((x0 + x1) / 2, y - .35, (z0 + z1) / 2), (x1 - x0, .7, z1 - z0))
    chk(-13, -4, -7, 7, 0); chk(4, 13, -7, 7, 0); chk(-4, 4, -7, -4, 0); chk(-4, 4, 4, 7, 0); [tile(x, 0, z, 'tilew') for x in (-3, -1, 1, 3) for z in (-3, -1, 1, 3)]
    fl(-13, 13, -11, -7, y1, ('floorwood',), 'dwood', .4, 2., trim='bonegold'); [fl(s * 11.5 - 1.5, s * 11.5 + 1.5, -7, 3, y1, ('floorwood',), 'dwood', .4, 2., trim='bonegold') for s in (-1, 1)]   # балкон подковой
    [L.pillar(At((x, 0, z), 0)(), .7, y1 - .35, .7, 'marblew') or hard((x, 1.3, z), (.6, 2.6, .6)) for x, z in ((-10.2, -6.6), (10.2, -6.6), (-5, -6.6), (5, -6.6), (-10.2, 2.6), (10.2, 2.6))]; [rail(p, q, 'bonegold', .66, .7, 'marblew') for p, q in (((-9.8, y1, -7.1), (-7.5, y1, -7.1)), ((9.8, y1, -7.1), (7.5, y1, -7.1)), ((-2.2, y1, -7.1), (2.2, y1, -7.1)), ((-10.1, y1, -3.5), (-10.1, y1, 2.8)), ((10.1, y1, -3.5), (10.1, y1, 2.8)))]
    # под балконом: стена с потайным ходом за шкафами
    for x0, x1 in ((-13, -9), (-7, 7), (9, 13)): n = round((x1 - x0) / 1.); [At((x0 + (i + .5), 0, -7.3), 0)().box('wallpaper', (0, 1.7, 0), (.99, 1.9, .3), 0.).box('dwood', (0, .4, .02), (.98, .8, .34), .02).box('bonegold', (0, .82, .19), (.98, .06, .04), .01) for i in range(n)]; hard(((x0 + x1) / 2, 1.3, -7.3), (x1 - x0, 2.6, .3))
    chk(-13, 13, -11, -7.5, 0); [mov('door', 'shelfd', (s * 9 if s < 0 else 7, 0, -7.25), 0, (2., 2.6, .42), per=11., ph=0. if s < 0 else 5.5, open=1.9) for s in (-1, 1)]; [L.torch(At((x, .3, -10.95), 0)(), 1.4) for x in (-6, 0, 6)]; [fire((x, 1.95, -10.7), .5) for x in (-6, 0, 6)]; [lamp((x, 2.1, -10.2), .5) for x in (-6, 0, 6)]
    for i in range(13): x = -12 + i * 2; a = At((x, 0, -11.2), 0)(); a.box('stoned', (0, 1.3, 0), (1.99, 3.4, .4), .02).box('wallpaper', (0, y1 + 2.6, 0), (1.99, 5.2 if i % 5 else 4.2, .36), 0.).box('dwood', (0, y1 + .45, .04), (1.98, .9, .4), .02).box('bonegold', (0, y1 + .92, .23), (1.98, .07, .05), .01)
    hard((0, 4, -11.2), (26, 9, .4)); [arch_win(At((x, y1 + 1.3, -11.0), 0), 1.5, 3.0, 'bonegold', ('w_night', 'pane2', 'w_lit'), 3, 5) for x in (-10, -5, 5, 10)]
    a = At((0, y1 + 1.2, -10.98), 0)(); a.box('bonegold', (0, 1.4, .04), (2.6, 3., .10), .04).box('w_wine', (0, 1.4, .10), (2.3, 2.7, .04), .01); L.face(At((0, y1 + 2.7, -10.84), 0)(), 'bonegold', (0, 0), .8, .02)
    for s in (-1, 1):   # боковые стены рваные: за ними ночь
        for i in range(6): h = (7.4, 6.2, 7.0, 4.4, 5.2, 2.2)[i] + rnd(-.3, .3); a = At((s * 13.2, 0, -10 + i * 2.2), -s * pi / 2)(); a.box('wallpaper', (0, h / 2 - .3, 0), (2.19, h + .6, .36), 0.).box('dwood', (0, .45, .03), (2.18, .9, .40), .02); a((0, h, 0), 0, 0, rnd(-.12, .12)).box('brick', (0, .05, 0), (2.0, .5, .40), .03); hard((s * 13.2, h / 2, -10 + i * 2.2), (.36, h, 2.2)); a()
        steps(s * 5.6, -4.6 + 0, 0, 0, 0, 0, 'dwood') if 0 else None; mov('stair', 'stairs', (s * 4.4, 0, -5.6), 0 if s > 0 else pi, (3.2, 2.4, 1.8), per=14., ph=0. if s > 0 else 7.) if 0 else None
        L.throne(At((s * 11.9, 0, 5.6), -s * pi / 2)(), 1.2, 1.9, 1.) if s < 0 else L.altar(At((12, 0, 5.6), -pi / 2)(), 1.8, 1.0, .8); hard((s * 12, .6, 5.6), (.9, 1.2, 1.4)); L.cage if 0 else None; fire((s * 6.4, 1.15, 6.4), .6); L.brazier(At((s * 6.4, 0, 6.4), 0)(), .7, 1.0, .7); hard((s * 6.4, .5, 6.4), (.5, 1., .5)); lamp((s * 6.4, 1.9, 6.4), .9); lamp((s * 11.6, 5.2, -9), .8); lamp((s * 8, 4.2, 0), .8)
        INFO['goal'].append([*r3((s * 11.9, 0, 0)), round(s * pi / 2, 4)]); INFO['bank'].append(r3((s * 10.6, 0, 5.4)))
    [mov('stair', 'stairs', (s * 6.4, .6, -4.6), 0 if s > 0 else pi, (3.4, .2, 1.8), up=2.4, per=16., ph=0. if s > 0 else 8.) for s in (-1, 1)]; [fl(s * 5.9 - .6, s * 5.9 + .6, -5.6, -3.6, .6, ('dwood',), 'dwood', .6, 1.2) for s in (-1, 1)]; [steps(s * 5.9, -2.9, 0, .6, 1.2, pi, 'dwood', 2, .34) for s in (-1, 1)]
    L.fountain if 0 else None; [mov('chand', 'chand', (x, 7.6, z), 0, (1.8, 1.4, 1.8)) for x, z in ((-8, 1.6), (0, 0), (8, 1.6))]; At((0, 7.75, 0), 0)(); [At((0, 7.8, z), 0)().box('dwood', (0, 0, 0), (26.6, .34, .34), .04) for z in (-6, 0, 1.6)]; [At((x, 7.8, -3), 0)().box('dwood', (0, .1, 0), (.3, .3, 15), .04) for x in (-13, -8, 0, 8, 13)]; [At((x, 0, z), 0)().tube('dwood', [(0, 0, 0), (0, 7.8, 0)], .17, 10) or hard((x, 4, z), (.3, 8, .3)) for x in (-13, 13) for z in (4.4,)]
    [At((x, 0, 7), 0)().box('stoned', (0, .12, 0), (1.6, .26 + rnd(0, .3), .5), .06) for x in np.arange(-12, 13, 2.) if g.random() < .6]; [chairs for chairs in ()]; rug = At((-8.4, .003, 0), 0)(); [r_.lathe('carpet', (0, 0, 0), [(0, .012), (2.3, .012), (2.4, 0)], 40).lathe('bonegold', (0, .001, 0), [(2.05, .013), (2.15, .013)], 40) for r_ in (rug, At((8.4, .003, 0), 0)())]
    spots(.1, (-6, 1), (6, 1), (-6, -2), (6, -2), (-9, 3), (9, 3), (-3, 5.4), (3, 5.4), (0, -5.4), (-11, -2)); spots(y1 + .1, (-6, -9), (6, -9)); items(.8, (-6, 0), (6, 0), (0, 5.4), (-9, -4), (9, -4)); items(y1 + .7, (-3, -9), (3, -9), (-11.5, 1), (11.5, 1)); items(.6, (0, -9.2)); INFO['hill'] = [r3((0, 0, 0)), r3((0, y1, -9.)), r3((-8.4, 0, 1.6)), r3((8.4, 0, 1.6))]
    ground(lambda x, z: np.where((np.hypot(x, z * 1.2) > 17) & (np.hypot(x, z) < 55), -6 - 2 * noise(x, z, 6, .12) - np.hypot(x, z) * .05, np.nan), 'm5top', 'm5rock', -56, 56, -56, 56, 60, .8)
    for _ in range(26): t = rnd(-pi, pi); r = rnd(20, 42); L.tree(r * cos(t), r * sin(t), -7.5, rnd(1.4, 2.6)) if abs(sin(t)) > -1 else None
    for x, z in ((-24, -30), (22, -34), (34, 6), (-34, 10)): L.tower(x, z, 3., 15, 'bstone', 'qroofp', 12, -8)
    a = At((0, 0, 0), 0)(); [K.put(cell(x, z), 'm5rock', [(x + 5 * cos(t) * f, y, z + 5 * sin(t) * f) for f, y in ((1, -.6), (.9, -3), (.5, -8), (.2, -13)) for t in T_(10)[:-1]], [[i * 10 + j, (i + 1) * 10 + j, (i + 1) * 10 + (j + 1) % 10, i * 10 + (j + 1) % 10] for i in range(3) for j in range(10)], False, ref=(x, -4, z, 1)) for x in (-9, 9) for z in (-7, 1)]
    return dict(low=-6., mist=-7.5, air=dict(sun=['a8b8ff', 1.1], dir=[.45, .6, .62], sky=['141a3a', '4a4a80', '20243c'], fog=['5a5484', .010], exp=1.30, amb=['8078b0', .75]), bake=L.AIR('3a4478', '5a4a78', .85, ([.45, .6, .62], 'a8b8ff', 1.1), 'ffb060'), name='ЗАБРОШЕННЫЙ ОСОБНЯК', bits='moth')
def fair():
    n = 24
    def round_(x, z, r, y, m1='n_red', m2='n_cream', th=.7, rim='bonegold', seg=24):   # круглый помост дольками
        a = At((x, y, z), 0)(); K.at((x, y, z), 0, -pi / 2, 0); [K.slab(a.g, (m1, m2)[i % 2], [(0, 0), (r * cos(u), r * sin(u)), (r * cos(u + pi / seg), r * sin(u + pi / seg)), (r * cos(u + 2 * pi / seg), r * sin(u + 2 * pi / seg))], -.12, 0, 0.) for i, u in enumerate(T_(seg)[:-1])]; a(); a.lathe('n_viol', (0, -th, 0), [(r * .9, 0), (r + .02, .15), (r + .02, th - .12)], seg * 2); a.tube(rim, [(r * cos(u), -.04, r * sin(u)) for u in T_(seg * 2)], .09, 8); a.lathe('n_viol', (0, -8, 0), [(r * .35, 0), (r * .30, 5), (r * .9, 8 - th)], 18); [a.ball(pick('bulb', 'neon', 'bulb'), ((r + .05) * cos(u), -.3, (r + .05) * sin(u)), .07, 7) for u in T_(int(r * 5))[:-1]]; [hard((x, y - th / 2, z), (2 * r * cos(pi / 12), th, 2 * r * sin(pi / 12)), -k * pi / 6) for k in range(6)]
    round_(0, 0, 0.01, -50) if 0 else None; mov('spin', 'disc', (0, 0, 0), 0, (6.4, .4, 6.4), rate=.55, round=1)
    fl(-7.4, 7.4, 3.6, 8.4, 0, ('floorwood',), 'n_viol', .7, 1.85, trim='bonegold'); legs(-6.6, 6.6, 4.4, 7.6, 0, 'n_viol', -14, .2); fl(-7.4, 7.4, -8.4, -3.6, 0, ('floorwood',), 'n_viol', .7, 1.85, trim='bonegold'); legs(-6.6, 6.6, -7.6, -4.4, 0, 'n_viol', -14, .2)
    for s in (-1, 1):
        round_(s * 11.4, 0, 3.8, .5, 'n_blue' if s < 0 else 'n_teal'); [fl(s * 7.4 - .01 if s > 0 else -9.6, 9.6 if s > 0 else -7.39, z - .9, z + .9, .12, ('n_red', 'n_cream'), 'n_viol', .4, .55) for z in (-4.6, 4.6)]; [tile(s * 5.0 if 0 else s * 5.4, 0, z, 'plat2') for z in (-2.6 + 0, 0, 2.6)] if 0 else [tile(s * 5.6, 0, z, 'tilew') for z in (-2.6, 0, 2.6)]
        L.carousel(At((s * 11.4, .5, 0), 0)(), 3.2, 3.6, 3.2) if 0 else None; a = At((s * 11.4, .5, 0), 0)(); a.lathe('n_red', (0, 0, 0), [(.7, 0), (.62, .2), (.30, .35), (.26, 3.2)], 16).lathe('n_cream', (0, 3.2, 0), [(2.6, 0), (2.7, .06), (1.3, .9), (.2, 1.6), (0, 1.8)], 16, False).ball('bonegold', (0, 5.1, 0), .2, 12); [a.ball('bulb', (2.62 * cos(u), 3.2, 2.62 * sin(u)), .07, 7) for u in T_(18)[:-1]]; hard((s * 11.4, 2., 0), (.9, 3.2, .9)); lamp((s * 11.4, 3.2, 1.2), .9)
        INFO['goal'].append([*r3((s * 13.7, .5, 0)), round(s * pi / 2, 4)]); INFO['bank'].append(r3((s * 10.4, .5, 2.4)))
        INFO['spring'] += [r3((s * 6.2, 0, 7.2)), r3((s * 6.2, 0, -5.))]; mov('bop', 'bopper', (s * 3.4, 0, 6.2), 0, (1.1, 2.2, 1.1), ph=s * 1.); mov('glove', 'glove', (s * 2.6, .75, -8.3), pi, (.6, .55, .7), per=5., ph=1.2 * s, reach=2.0)
        At((s * 2.6, 0, -8.6), 0)().box('n_viol', (0, .7, 0), (1.0, 1.5, .4), .04).ball('bulb', (0, 1.52, 0), .09, 8); hard((s * 2.6, .75, -8.6), (1., 1.5, .4))
    fl(-5.2, 5.2, -13, -8.4, 1.5, ('w_curt', 'w_curt'), 'n_red', 1.6, 1.3, trim='bonegold'); legs(-4.6, 4.6, -12.4, -9, 1.5, 'n_viol', -14, .2); [steps(x, -7.0 + 0, 0, 1.5, 1.6, pi, 'floorwood', 6, .30) for x in (-4.2, 4.2)]   # сцена
    a = At((0, 1.5, -13), 0)(); [a.cloth('w_curt', [[(s * (1.0 + 4.2 * u), 4.6 - 4.5 * v, .14 * sin(u * 26)) for u in np.linspace(0, 1, 22)] for v in np.linspace(0, 1, 5)], k=.015) for s in (-1, 1)]; a.box('bonegold', (0, 4.7, 0), (11, .4, .3), .06); [a.tube('bonegold', [(s * 5.4, -1, 0), (s * 5.4, 4.9, 0)], .16, 10).ball('bonegold', (s * 5.4, 5.1, 0), .28, 12) for s in (-1, 1)]; [a.cloth('n_red' if i % 2 else 'bonegold', [[(-5 + i * 1.0 + .5 * u + .5, 4.5 - .9 * v * (1 - u * u), .25) for u in np.linspace(-1, 1, 5)] for v in (0, .5, 1)], k=.03) for i in range(10)]; hard((0, 3.6, -13.1), (11, 4.6, .2)); L.face(At((0, 6.9, -12.8), 0)(), 'neon' if 'neon' in SC else 'bonegold', (0, 0), 1.0, .02); [lamp((x, 5.2, -11.4), .9) for x in (-3.4, 3.4)]
    mov('wheel', 'gond', (0, 4.3, 12.2), 0, (2.4, .16, 2.4), r=4.0, per=30., n=6); a = At((0, 4.3, 12.2), 0)()   # колесо обозрения
    [K.tube(cell(0, 13), 'n_red', [(x, -13, 12.2 + dz), (x, 4.3, 12.2)], .2, 9) for x in (-2.2, 2.2) for dz in (-3.4, 3.4)]
    round_(0, 14.2, 0.01, -60) if 0 else None; [L.stand(At((x, 0, 8.0 - .8), pi)(), 1.5, 2.1, 1.) or hard((x, 1., 7.2), (1.4, 2., .9)) for x in ()]; [L.candy(At((x, 0, z), 0)(), 1.2, 2.0, .8) or hard((x, .7, z), (.3, 1.4, .3)) for x, z in ((-7.0, 8.0), (7.0, 8.0), (-7.0, -8.), (7., -8.))]; [L.jack(At((x, 1.5, -12.2), 0)(), .9, 1.4, .9) or hard((x, 2., -12.2), (.8, 1., .8)) for x in (-4.4, 4.4)]
    lamp((0, 4.5, 6), .9); lamp((0, 4.2, 0), .8); lamp((-6, 3.6, -6), .7); lamp((6, 3.6, -6), .7); P = [(-7.4, 0, 8.4), (7.4, 0, 8.4), (-7.4, 0, -8.4 + .2), (7.4, 0, -8.4 + .2)]; b = At((0, 0, 0), 0)(); [K.tube(cell(p[0], p[2]), 'n_cream', [p, (p[0], 4.6, p[2])], .08, 8) or hard((p[0], 2.3, p[2]), (.2, 4.6, .2)) for p in P]; [L.garland((p[0], 4.5, p[2]), (q[0], 4.5, q[2]), 1.0, L.bulb, .45) for p, q in ((P[0], P[1]), (P[2], P[3]), (P[0], P[3]), (P[1], P[2]))]
    spots(.1, (-5, 5), (5, 5), (-1.5, 5), (1.5, 5), (-5, -5), (5, -5), (-1.5, -5), (1.5, -5)); spots(.6, (-11.4, 2.4), (11.4, 2.4), (-11.4, -2.4), (11.4, -2.4)); items(.8, (0, 5.4), (0, -5.4), (-4, 6), (4, 6)); items(1.3, (-13, 0 + 1.6), (13, 1.6)); items(2.3, (-2.4, -10.6), (2.4, -10.6), (0, -10.6)); INFO['hill'] = [r3((0, .02, 0)), r3((0, 1.5, -10.4)), r3((-11.4, .5, -2.3)), r3((11.4, .5, -2.3))]
    # ярмарка кругом
    ground(lambda x, z: np.where((np.hypot(x, z) > 21) & (np.hypot(x, z) < 56), -8 + .4 * noise(x, z, 2, .1), np.nan), 'grass' if 0 else 'ground', 'ground', -56, 56, -56, 56, 44, .5)
    for i, t in enumerate(np.linspace(0, 2 * pi, 15)[:-1]):
        x, z = 32 * cos(t), 32 * sin(t); h = rnd(6, 10); r = rnd(4, 6); a = At((x, -8, z), -t - pi / 2)(); c1, c2 = pick(('n_red', 'n_cream'), ('n_blue', 'n_cream'), ('n_viol', 'bonegold'), ('n_teal', 'n_cream')); m = 16
        for k in range(m): u, v = k / m * 2 * pi, (k + 1) / m * 2 * pi; K.put(a.g, (c1, c2)[k % 2], [(r * cos(u), 0, r * sin(u)), (r * cos(v), 0, r * sin(v)), (r * 1.06 * cos(v), h * .5, r * 1.06 * sin(v)), (r * 1.06 * cos(u), h * .5, r * 1.06 * sin(u)), (r * .35 * cos(v), h * .85, r * .35 * sin(v)), (r * .35 * cos(u), h * .85, r * .35 * sin(u)), (0, h * 1.15, 0)], [[3, 2, 1, 0], [5, 4, 2, 3], [6, 4, 5]], False, ref=(x, -8 + h * .3, z, 1))
        a.tube('bonegold', [(0, h * 1.1, 0), (0, h * 1.4, 0)], .1, 7).cloth('n_red', [[(1.8 * u, h * 1.4 - .8 * v * (1 - .6 * u), 0) for u in np.linspace(0, 1, 5)] for v in (0, .5, 1)], k=.2); [a.ball('bulb', (r * 1.08 * cos(u), h * .5, r * 1.08 * sin(u)), .16, 7) for u in T_(12)[:-1]]
    a = At((-40, 9, -34), .8)(); [a.tube(m, [(15 * f * cos(u), 15 * f * sin(u), z) for u in T_(40)], .22, 7) for f, m in ((1, 'n_red'), (.6, 'n_cream')) for z in (-1, 1)]; [a.tube('n_cream', [(0, 0, z), (15 * cos(u), 15 * sin(u), z)], .12, 6) for u in T_(12)[:-1] for z in (-1, 1)]; [a.box(pick('n_blue', 'n_viol', 'n_teal', 'n_red'), (15 * cos(u), 15 * sin(u) - 1.2, 0), (2., 1.6, 1.8), .2).ball('neon', (15 * cos(u), 15 * sin(u), 1.2), .3, 8) for u in T_(12)[:-1]]
    return dict(low=-6., mist=-7.6, air=dict(sun=['ffb0d0', .9], dir=[-.5, .5, .6], sky=['1c1848', 'e0709a', '5a3068'], fog=['a05a90', .0085], exp=1.22, amb=['a080c0', .8]), bake=L.AIR('4a4088', 'e080a8', 1.0, ([-.5, .5, .6], 'ffb0d0', .9), 'ffc878'), name='БЕЗУМНЫЙ КАРНАВАЛ', bits='confetti')
WINTER = {}; exec(open(HERE + '/winter_maps.py', encoding='utf8').read()); exec(open(HERE + '/casino_maps.py', encoding='utf8').read()); exec(open(HERE + '/studio_map.py', encoding='utf8').read()); Z = dict(factory=factory, ship=ship, ice=ice, manor=manor, fair=fair, liner=liner, studio=studio, **WINTER)[MAP](); bk = Z.pop('bake'); INFO.update(Z); os.makedirs(f'{HERE}/../art/wild', exist_ok=True)
json.dump(INFO, open(f'{HERE}/../art/wild/{MAP}.json', 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':')); open(f'{HERE}/../art/wild/{MAP}_hard.json', 'w').write(json.dumps([[round(float(q), 3) for q in (*v.mean(0), *(v[1] - v[0]), *(v[2] - v[0]), *(v[4] - v[0]))] for v, f in K.col], separators=(',', ':')))
vlight.light(K, MAT, SC, bk, [*INFO['lamps'], *[[q[0], q[1] + .5, q[2], q[3]] for q in INFO['fire']]], SPP, OUT, 'w' + MAP); print('ГОТОВО', MAP)

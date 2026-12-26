# blender -b --factory-startup -P props.py -- ПАПКА [имена] : вещи вдоль гоночных трасс
import sys, os, json; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); A_ = sys.argv[sys.argv.index('--') + 1:]; OUT = A_[0]
import numpy as np, bpy; from kit import Kit, write, bake
HERE = os.path.dirname(os.path.abspath(__file__)); bpy.ops.wm.read_factory_settings(use_empty=True); SC = {k: v['scale'] for k, v in json.load(open(HERE + '/mats.json', encoding='utf8')).items()}; pi = np.pi; sin, cos = np.sin, np.cos; L = {}
def prop(f): L[f.__name__] = f; return f
class Kit(Kit):   # большие круглые вещи без видимых граней
    def lathe(s, g, m, c, prof, n=16, *a, **k): R = max(p[0] for p in prof); return super().lathe(g, m, c, prof, max(n, 32) if R > 1.4 and n >= 12 and k.get('smooth', True) else n, *a, **k)
circ = lambda r, n=20, c=(0, 0), sy=1.: [(c[0] + r * cos(a), c[1] + r * sy * sin(a)) for a in np.arange(n) / n * 2 * pi]
arch = lambda w, h, n=12: [(-w / 2, 0)] + [(w / 2 * cos(a), h - w / 2 + w / 2 * sin(a)) for a in np.linspace(pi, 0, n)] + [(w / 2, 0)]
def ring(c, r, ax='z', n=25): return [(c[0] + r * cos(a), c[1] + r * sin(a), c[2]) if ax == 'z' else (c[0] + r * cos(a), c[1], c[2] + r * sin(a)) for a in np.linspace(0, 2 * pi, n)]
def rock(K, m, c, r, seed, n=12, flat=.7):
    g = np.random.default_rng(seed); k = 7; t = np.linspace(.05, pi - .05, k); V = [(c[0] + r * sin(i) * cos(j) * g.uniform(.82, 1.15), c[1] - r * flat * cos(i) * g.uniform(.9, 1.1), c[2] + r * sin(i) * sin(j) * g.uniform(.82, 1.15)) for i in t for j in np.arange(n) / n * 2 * pi]; K.put('p', m, V, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(k - 1) for j in range(n)] + [list(range(n)), list(range((k - 1) * n, k * n))], False)
def lantern(K, x, y, z, s=1., m='gwarm'): K.lathe('p', 'iron', (x, y, z), [(.03 * s, .52 * s), (.16 * s, .42 * s), (.17 * s, .38 * s), (.02 * s, .38 * s)], 8).lathe('p', m, (x, y, z), [(.09 * s, .02 * s), (.13 * s, .20 * s), (.12 * s, .37 * s), (0, .38 * s)], 8).lathe('p', 'iron', (x, y, z), [(0, -.05 * s), (.13 * s, -.03 * s), (.14 * s, .03 * s), (0, .03 * s)], 8); [K.tube('p', 'iron', [(x + .15 * s * cos(a), y, z + .15 * s * sin(a)), (x + .16 * s * cos(a), y + .40 * s, z + .16 * s * sin(a))], .012 * s, 4, False) for a in np.arange(4) * pi / 2]
# старт: арка с флажками для всех трасс, ширина 1 = полная, растягивается
@prop
def start(K):
    for s in (-1, 1):
        K.box('p', 'stone', (s * 9.2, .5, 0), (1.5, 1.0, 1.5), .1).lathe('p', 'coffin', (s * 9.2, 1.0, 0), [(.42, 0), (.50, .15), (.36, .3), (.34, 4.6), (.50, 4.9), (.55, 5.1), (0, 5.1)], 12); [K.tube('p', 'gold', [(s * 9.2 + .39 * cos(a + h * 1.4), 1.3 + h, .39 * sin(a + h * 1.4)) for h in np.linspace(0, 4.2, 12)], .06, 6) for a in (0, pi)]; lantern(K, s * 9.2, 6.15, 0, 2.2, 'ggreen')
    n = 17; x = np.linspace(-9, 9, n); y = 5.6 + 1.3 * (1 - (x / 9) ** 2)
    K.put('p', 'velvetp', [(a, b + q, z) for z in (-.12, .12) for a, b in zip(x, y) for q in (0, 1.5)], [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(n - 1)] + [[2 * n + 2 * i + 2, 2 * n + 2 * i + 3, 2 * n + 2 * i + 1, 2 * n + 2 * i] for i in range(n - 1)])
    for q in (0, 1.5): K.tube('p', 'gold', [(a, b + q, 0) for a, b in zip(x, y)], .16, 8)
    for i, a in enumerate(np.linspace(-6, 6, 13)):
        b = 6.35 + 1.3 * (1 - (a / 9) ** 2)
        for z in (-.16, .16): K.slab('p', ('ivory', 'black')[i % 2], [(a - .24, b - .24), (a + .24, b - .24), (a + .24, b + .24), (a - .24, b + .24)], z, z * 1.15)
    for i, a in enumerate(np.linspace(-8.2, 8.2, 15)): b = 5.5 + 1.3 * (1 - (a / 9) ** 2); K.slab('p', ('cred', 'cyel', 'cgreen', 'cblue')[i % 4], [(a - .4, b), (a + .4, b), (a, b - .8)], -.03, .03)
@prop
def lamp(K):
    K.lathe('p', 'iron', (0, 0, 0), [(.28, 0), (.28, .12), (.12, .3), (.08, .5), (.07, 3.4), (.12, 3.5), (0, 3.5)], 10).tube('p', 'iron', [(0, 3.4, 0), (0, 4.0, .1), (0, 4.15, .6), (0, 3.9, .95)], .05, 7).tube('p', 'iron', [(0, 3.3, .05), (0, 3.55, .40), (0, 3.75, .32)], .03, 6); lantern(K, 0, 3.25, .95, 1.25)
# --- погост
@prop
def tomb0(K): K.slab('p', 'tombs', arch(1.0, 1.35), -.14, .14, .05).box('p', 'tombs', (0, .08, 0), (1.3, .2, .5), .04).slab('p', 'tombs', [(x * .72, y * .72 + .28) for x, y in arch(1., 1.2)], .13, .16); [K.box('p', 'black', (0, y, .165), (w, .035, .01), .002) for y, w in ((.95, .4), (.82, .5), (.69, .36))]; K.ball('p', 'moss', (-.45, .12, .12), (.22, .10, .2), 8)
@prop
def tomb1(K): K.box('p', 'tombs', (0, .15, 0), (.9, .3, .6), .05).box('p', 'tombs', (0, 1.0, 0), (.24, 1.5, .2), .04).box('p', 'tombs', (0, 1.25, 0), (.95, .24, .2), .04).tube('p', 'tombs', ring((0, 1.25, 0), .32, n=17), .05, 6)
@prop
def tomb2(K): K.box('p', 'tombs', (0, .2, 0), (1.1, .4, 1.1), .06).box('p', 'tombs', (0, .55, 0), (.8, .35, .8), .05).put('p', 'tombs', [(x * .30, .7, z * .30) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] + [(x * .17, 2.7, z * .17) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] + [(0, 3.0, 0)], [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 8], [5, 6, 8], [6, 7, 8], [7, 4, 8], [0, 1, 2, 3]])
@prop
def tomb3(K): K.at((0, 0, 0), 0, 0, .16).slab('p', 'tombs', [(-.45, 0), (.45, 0), (.45, .7), (.2, .85), (.05, .7), (-.15, 1.0), (-.45, .9)], -.13, .13, .04); K.at((.55, .06, .4), .5, pi / 2 - .1).slab('p', 'tombs', [(-.3, 0), (.2, -.05), (.3, .3), (-.1, .4)], -.12, .12, .03); K.at()
@prop
def angel(K):   # плачущий страж на тумбе
    K.box('p', 'tombs', (0, .35, 0), (1.2, .7, 1.2), .07).box('p', 'tombs', (0, .78, 0), (.95, .16, .95), .04).lathe('p', 'tombs', (0, .85, 0), [(.42, 0), (.36, .3), (.24, .9), (.27, 1.2), (.16, 1.42), (0, 1.45)], 14).ball('p', 'tombs', (0, 2.42, .05), (.19, .23, .2), 12).tube('p', 'tombs', [(-.24, 1.95, 0), (-.30, 1.7, .22), (-.05, 1.95, .28)], [.09, .08, .06], 7).tube('p', 'tombs', [(.24, 1.95, 0), (.30, 1.7, .22), (.05, 1.95, .28)], [.09, .08, .06], 7)
    for s in (-1, 1): [K.tube('p', 'tombs', [(s * .10, 2.0 - i * .1, -.18), (s * (.55 + .1 * i), 2.75 - i * .32, -.32), (s * (.75 - .08 * i), 2.0 - i * .30, -.26)], [.09, .10, .03], 6) for i in range(4)]
@prop
def crypt(K):   # склеп-тоннель вдоль Z: проезд шириной 9
    w, h, d = 9.2, 5.6, 9.; a = [(x, y) for x, y in arch(w, h, 14)]
    K.put('p', 'stone', [(x, y, z) for z in (-d, d) for x, y in a], [[i, i + 1, len(a) + i + 1, len(a) + i] for i in range(len(a) - 1)], True, ref=None); o = [(-6.6, 0), (-6.6, 5.2), (-5.4, 6.4), (0, 8.6), (5.4, 6.4), (6.6, 5.2), (6.6, 0)]
    for z, s in ((-d, -1), (d, 1)):
        P = a[::-1]; q = o; n, m = len(a), len(o); V = [(x, y, z) for x, y in a] + [(x, y, z) for x, y in o]; F = []; j = 0
        for i in range(n - 1):
            t = int(round((i + 1) / (n - 1) * (m - 1)))
            F.append([i, i + 1, n + j]) if t == j else F.append([i, i + 1, n + t, n + j]) if t == j + 1 else F.append([i, i + 1, n + t] + [n + k for k in range(t - 1, j - 1, -1)]); j = t
        K.put('p', 'grey', V, F)
        for x in (-5.6, 5.6): K.lathe('p', 'grey', (x, 0, z + s * .5), [(.7, 0), (.7, .3), (.5, .5), (.45, 4.4), (.7, 4.8), (.7, 5.1), (0, 5.1)], 12); lantern(K, x, 5.2, z + s * .5, 1.8, 'ggreen')
        K.slab('p', 'stone', [(-7.0, 5.2), (0, 9.4), (7.0, 5.2), (7.0, 5.7), (0, 9.9), (-7.0, 5.7)], z, z + s * 1.0); K.ball('p', 'bone', (0, 7.4, z + s * .15), (.62, .68, .4), 14); [K.ball('p', 'ggreen', (e * .24, 7.45, z + s * .48), .15, 8) for e in (-1, 1)]
    for s in (-1, 1): K.put('p', 'roof', [(0, 8.7, -d), (s * 7.2, 5.4, -d), (s * 7.2, 5.4, d), (0, 8.7, d), (0, 9.0, -d), (s * 7.2, 5.7, -d), (s * 7.2, 5.7, d), (0, 9.0, d)], [[0, 1, 2, 3], [4, 5, 6, 7], [1, 2, 6, 5]]); K.box('p', 'stone', (s * 6.4, 2.7, 0), (.5, 5.4, 2 * d), .05); [lantern(K, s * 4.0, 3.0, z, 1.2) for z in (-5, 0, 5)]
@prop
def deadtree(K):
    g = np.random.default_rng(3); K.tube('p', 'bark', [(0, -.3, 0), (.1, 1.0, 0), (-.15, 2.4, .1), (.2, 3.8, 0), (.1, 5.0, -.2)], [.45, .32, .26, .18, .08], 9)
    for y, a, l in ((1.8, .4, 1.6), (2.4, 2.6, 2.0), (2.9, 4.4, 1.7), (3.4, 1.2, 1.6), (3.9, 3.4, 1.4), (4.4, 5.6, 1.1)):
        p = np.array((0, y, 0)); d = np.array((cos(a), .45, sin(a))); e = p + d * l; K.tube('p', 'bark', [p, p + d * l * .5 + np.array((0, .15, 0)), e], [.13, .09, .03], 7)
        for q in (-1, 1): b = a + q * .7; m = p + d * l * .6; K.tube('p', 'bark', [m, m + np.array((cos(b), .8, sin(b))) * l * .3, m + np.array((cos(b), 1.0, sin(b))) * l * .45], [.06, .04, .012], 5)
    [K.tube('p', 'bark', [(0, .3, 0), (.5 * cos(a), .05, .5 * sin(a)), (1.0 * cos(a), -.2, 1.0 * sin(a))], [.2, .14, .05], 6) for a in np.arange(5) / 5 * 2 * pi]
@prop
def candles(K): [(K.lathe('p', 'ivory', (x, 0, z), [(r, 0), (r, h), (r * .4, h * .95), (0, h * .95)], 9), K.ball('p', 'gwarm', (x, h + .09, z), (.04, .09, .04), 7)) for x, z, h, r in ((0, 0, .55, .10), (.24, .10, .34, .09), (-.20, .14, .42, .08), (.08, -.24, .25, .10), (-.16, -.18, .18, .09))]
# --- болото
@prop
def mangrove(K):
    K.tube('p', 'bark', [(0, .9, 0), (.2, 2.2, .1), (-.2, 4.2, 0), (.1, 6.0, .2)], [.42, .34, .30, .2], 10)
    for i in range(8): a = i / 8 * 2 * pi + .2; K.tube('p', 'bark', [(0, 1.5, 0), (.8 * cos(a), 1.25, .8 * sin(a)), (1.5 * cos(a), .2, 1.5 * sin(a)), (1.7 * cos(a), -1.2, 1.7 * sin(a))], [.24, .18, .12, .08], 7)
    for i, (y, a, l) in enumerate(((3.6, .3, 2.4), (4.4, 2.5, 2.8), (5.0, 4.4, 2.5), (5.6, 1.4, 2.0), (5.8, 5.4, 1.8))):
        e = np.array((cos(a) * l, y + .9, sin(a) * l)); K.tube('p', 'bark', [(0, y, 0), e * (.5, 1, .5) + np.array((0, -.1, 0)), e], [.16, .11, .05], 7); K.ball('p', 'moss', e + np.array((0, .25, 0)), (1.5, .62, 1.4), 12).ball('p', 'moss', e * (.6, 1, .6) + np.array((0, .5, 0)), (1.2, .55, 1.2), 11)
        for j in range(5): b = a + (j - 2) * .5; q = e + np.array((cos(b) * 1.0, -.1, sin(b) * 1.0)); K.tube('p', 'moss', [q, q - np.array((0, .7 + .3 * (j % 3), 0))], [.05, .015], 5)
@prop
def shroom(K):
    for x, z, s, m in ((0, 0, 1., 'mush'), (.75, .35, .55, 'mush'), (-.55, .5, .42, 'mush')):
        K.lathe('p', 'ivory', (x, -.1, z), [(.20 * s, 0), (.14 * s, .5 * s), (.15 * s, 1.3 * s), (0, 1.35 * s)], 10).lathe('p', m, (x, 1.1 * s, z), [(.70 * s, 0), (.72 * s, .08 * s), (.55 * s, .38 * s), (.28 * s, .56 * s), (0, .60 * s)], 16).lathe('p', 'ggreen', (x, 1.08 * s, z), [(.66 * s, .02 * s), (.2 * s, .06 * s), (0, .06 * s)], 14); [K.ball('p', 'ggreen', (x + s * r * cos(a), 1.1 * s + h * s, z + s * r * sin(a)), (.09 * s, .04 * s, .09 * s), 7) for r, h, a in ((.45, .42, 0), (.50, .38, 2.1), (.42, .45, 4.0), (.12, .58, 1.0))]
@prop
def reeds(K):
    g = np.random.default_rng(2)
    for i in range(12): x, z = g.uniform(-.7, .7, 2); h = g.uniform(1.1, 2.0); l = g.uniform(-.25, .25); K.tube('p', 'stem', [(x, -.4, z), (x + l * .3, h * .6, z), (x + l, h, z + l * .5)], [.022, .018, .006], 4); (K.ball('p', 'wood', (x + l * .85, h * .9, z + l * .4), (.05, .16, .05), 7) if i % 2 else None)
@prop
def lily(K):
    for x, z, r, a in ((0, 0, .75, .3), (1.1, .5, .5, 2.), (-.6, 1.0, .42, 4.)): t = np.linspace(a + .22, a + 2 * pi - .22, 16); V = [(x, .05, z)] + [(x + r * cos(q), .05 + .02, z + r * sin(q)) for q in t]; K.put('p', 'cgreen', V, [[0, i + 1, i] for i in range(1, 16)], ref=(x, 5, z))
    [K.put('p', 'cpink', [(rr * q * sin(a), h * q ** 1.5 + .06, rr * q * cos(a)) if w == 0 else (rr * q * sin(a) + w * wd * cos(a), h * q ** 1.5 + .075, rr * q * cos(a) - w * wd * sin(a)) for q, w, wd in ((.15, 0, 0), (.6, -1, .075), (.6, 1, .075), (.65, 0, 0), (1., 0, 0))], [[0, 1, 3], [0, 3, 2], [1, 4, 3], [3, 4, 2], [3, 1, 0], [2, 3, 0], [3, 4, 1], [2, 4, 3]], True) for m_, rr, h in ((8, .27, .10), (7, .20, .20), (5, .12, .24)) for a in np.arange(m_) / m_ * 2 * np.pi + rr * 9]; K.ball('p', 'gwarm', (0, .17, 0), .05, 8)
@prop
def hut(K):   # избушка на птичьих лапах
    for s in (-1, 1): K.tube('p', 'pumpkin', [(s * 1.0, 3.6, 0), (s * 1.3, 2.2, .5), (s * 1.1, .5, -.1), (s * 1.1, .1, 0)], [.45, .30, .20, .22], 9); [K.tube('p', 'pumpkin', [(s * 1.1, .15, 0), (s * 1.1 + sin(a) * .7, .12, cos(a) * .7), (s * 1.1 + sin(a) * 1.05, .0, cos(a) * 1.05)], [.18, .14, .04], 7) for a in (0, .7, -.7, pi)]
    K.box('p', 'wood', (0, 3.7, 0), (4.6, .4, 4.2), .08); [K.tube('p', 'woodlight', [(-2.35, 4.1 + i * .42, z), (2.35, 4.1 + i * .42, z)], .23, 8, False) for i in range(6) for z in (-1.8, 1.8)]; [K.tube('p', 'woodlight', [(x, 4.1 + i * .42, -2.1), (x, 4.1 + i * .42, 2.1)], .23, 8, False) for i in range(6) for x in (-2.0, 2.0)]
    for s in (-1, 1): K.put('p', 'roof', [(0, 9.0, -2.8), (s * 1.4, 7.6, -2.8), (s * 3.2, 6.0, -2.8), (s * 3.2, 6.0, 2.8), (s * 1.4, 7.6, 2.8), (0, 9.0, 2.8)] + [(0, 9.3, -2.8), (s * 1.4, 7.9, -2.8), (s * 3.3, 6.25, -2.8), (s * 3.3, 6.25, 2.8), (s * 1.4, 7.9, 2.8), (0, 9.3, 2.8)], [[0, 1, 4, 5], [1, 2, 3, 4], [6, 7, 10, 11], [7, 8, 9, 10], [2, 3, 9, 8], [0, 1, 7, 6], [1, 2, 8, 7], [5, 4, 10, 11], [4, 3, 9, 10]])
    [K.slab('p', 'woodlight', [(-2.3, 6.3), (2.3, 6.3), (1.3, 7.6), (0, 8.9), (-1.3, 7.6)], z, z * 1.04) for z in (-2.05, 2.05)]; K.at((0, 4.2, 2.05)).slab('p', 'gwarm', [(x + 1.0, y + .5) for x, y in circ(.45, 14)], 0, .06).slab('p', 'wood', arch(1.0, 1.9), -.02, .10, .03); K.at((0, 7.1, 2.12)).slab('p', 'gwarm', circ(.38, 14), 0, .05); K.at().box('p', 'stone', (1.4, 8.6, -.6), (.6, 2.0, .6), .05); lantern(K, -1.4, 5.0, 2.3, 1.2, 'ggreen')
@prop
def cauldron(K): K.lathe('p', 'black', (0, .25, 0), [(.3, 0), (.75, .25), (.85, .65), (.7, 1.0), (.8, 1.1), (.8, 1.16), (.62, 1.12), (.62, 1.0)], 16).lathe('p', 'ggreen', (0, 1.20, 0), [(.64, 0), (.3, .05), (0, .04)], 14); [K.ball('p', 'ggreen', (x, 1.28, z), r, 9) for x, z, r in ((.2, .1, .15), (-.25, .2, .10), (.05, -.3, .12))]; [K.tube('p', 'bark', [(.9 * cos(a), .1, .9 * sin(a)), (0, .22, 0)], .12, 6, False) for a in np.arange(5) / 5 * 2 * pi]; K.ball('p', 'gwarm', (0, .18, 0), (.45, .16, .45), 9)
@prop
def pole(K): K.tube('p', 'bark', [(0, -2.2, 0), (.05, 1.0, 0), (-.04, 3.0, 0)], [.17, .15, .11], 8).tube('p', 'bark', [(-.04, 2.8, 0), (.0, 3.1, .5), (0, 3.0, .9)], [.08, .06, .04], 6).tube('p', 'coir', [(0, 3.0, .85), (0, 2.75, .85)], .02, 4, False); lantern(K, 0, 2.25, .85, 1.1)
@prop
def stump(K): K.lathe('p', 'bark', (0, -1, 0), [(2.8, 0), (2.2, 1.0), (1.9, 1.8), (1.95, 2.2), (0, 2.2)], 14).lathe('p', 'woodlight', (0, 1.2, 0), [(1.7, 0), (1.7, .04), (0, .04)], 14); [K.tube('p', 'bark', [(1.7 * cos(a), .3, 1.7 * sin(a)), (3.2 * cos(a), -.2, 3.2 * sin(a)), (4.0 * cos(a), -1, 4.0 * sin(a))], [.5, .35, .1], 7) for a in np.arange(6) / 6 * 2 * pi + .3]
# --- кухня великана (метры как у мышонка)
@prop
def mug(K): K.lathe('p', 'cblue', (0, 0, 0), [(3.0, 0), (3.3, .3), (3.3, 7.0), (3.45, 7.3), (3.2, 7.4), (3.0, 7.0), (3.0, 1.0)], 24).lathe('p', 'choc', (0, 6.0, 0), [(3.0, 0), (0, .02)], 20).tube('p', 'cblue', [(3.2, 5.8, 0), (5.0, 6.0, 0), (5.6, 3.8, 0), (4.6, 1.8, 0), (3.2, 1.6, 0)], .5, 10); [K.lathe('p', 'ivory', (0, y, 0), [(3.31, 0), (3.36, .1), (3.36, .5), (3.31, .6)], 24) for y in (1.4, 4.9)]
@prop
def plate(K): K.lathe('p', 'china', (0, 0, 0), [(3.4, 0), (3.6, .1), (6.6, 1.1), (6.8, 1.25), (6.6, 1.3), (4.0, .5), (0, .45)], 32).lathe('p', 'cblue', (0, 1.0, 0), [(6.05, .02), (6.35, .15), (6.30, .22), (6.0, .10)], 32); [K.lathe('p', 'dough', (x, .5 + y, z), [(1.4, 0), (1.55, .25), (1.4, .5), (0, .6)], 16) for x, y, z in ((0, 0, 0), (1.9, 0, 1.4), (-1.6, 0, 1.7), (.4, .6, .8))]; [K.ball('p', 'choc', (x, y, z), (.22, .14, .22), 7) for x, y, z in ((.3, 1.72, .5), (.9, 1.72, 1.1), (.1, 1.72, 1.3), (2.3, 1.12, 1.6), (1.5, 1.12, 1.9), (-1.9, 1.12, 1.5), (-1.3, 1.12, 2.2))]
@prop
def spoon(K): K.ball('p', 'tin', (0, .5, -6), (1.7, .5, 2.5), 18).tube('p', 'tin', [(0, .5, -4), (0, .9, -2), (0, .7, 3), (0, .5, 8)], [.35, .32, .40, .62], 9)
@prop
def fork(K): K.tube('p', 'tin', [(0, .6, -2), (0, .9, 0), (0, .6, 4), (0, .5, 9)], [.4, .32, .4, .6], 9).box('p', 'tin', (0, .55, -3), (2.6, .4, 2.0), .18, smooth=True); [K.tube('p', 'tin', [(x, .55, -3.6), (x, .45, -5.5), (x, .65, -8.0)], [.24, .22, .10], 7) for x in (-1.05, -.35, .35, 1.05)]
@prop
def cheese(K):
    P = [(-4, -3), (4, -3), (0, 5)]; K.at((0, 0, 0), 0, -pi / 2).slab('p', 'cheese', [(x, -z) for x, z in P], 0, 3.4, .12).slab('p', 'cred', [(x * 1.03, -z * 1.03) for x, z in P], 0, .25); K.at(); [K.ball('p', 'pumpkin', (x, y, z), (r, r, r * .4), 10) for x, y, z, r in ((-1.8, 1.6, -3.0, .7), (.9, 2.3, -3.0, .5), (2.3, 1.1, -3.0, .6), (-.4, .9, -3.0, .4))]; [K.ball('p', 'pumpkin', (x, 3.4, z), (r, .1, r), 10) for x, z, r in ((-1.5, -1.6, .6), (.8, -.4, .7), (0, 2.4, .4), (2.0, -2.0, .4))]
@prop
def teapot(K): K.lathe('p', 'china', (0, 0, 0), [(2.4, 0), (2.6, .3), (4.4, 2.0), (4.7, 3.6), (3.9, 5.6), (2.4, 6.6), (2.3, 6.9), (0, 7.0)], 26).lathe('p', 'cred', (0, 6.9, 0), [(2.5, 0), (2.4, .4), (1.2, 1.1), (.4, 1.4), (0, 1.4)], 22).ball('p', 'gold', (0, 8.7, 0), .55, 12).tube('p', 'china', [(4.0, 2.6, 0), (6.2, 3.6, 0), (6.9, 5.8, 0), (8.2, 6.6, 0)], [1.1, .8, .6, .5], 12).tube('p', 'cred', [(-3.6, 5.6, 0), (-6.2, 6.2, 0), (-6.8, 3.8, 0), (-4.4, 2.2, 0)], .45, 10); [K.ball('p', 'cred', (4.62 * cos(a), 3.4, 4.62 * sin(a)), (.55, .55, .55), 9) for a in np.arange(10) / 10 * 2 * pi + .3]
@prop
def bigcandle(K): K.lathe('p', 'gold', (0, 0, 0), [(3.2, 0), (3.4, .3), (2.2, .6), (1.5, 1.2), (1.7, 2.0), (0, 2.0)], 20).lathe('p', 'ivory', (0, 1.8, 0), [(1.3, 0), (1.3, 7.0), (1.1, 7.6), (.4, 7.3), (0, 7.3)], 16).tube('p', 'black', [(0, 9.0, 0), (.1, 10.0, 0)], .12, 6, False).ball('p', 'gwarm', (0, 10.8, 0), (.62, 1.4, .62), 12); [K.tube('p', 'ivory', [(1.25 * cos(a), 9.0, 1.25 * sin(a)), (1.38 * cos(a), 8.0, 1.38 * sin(a)), (1.35 * cos(a), h, 1.35 * sin(a))], [.2, .28, .34], 7) for a, h in ((.3, 5.0), (1.8, 6.2), (3.2, 4.2), (4.7, 6.0))]
@prop
def cupcake(K):
    n = 28; K.put('p', 'cpink', [((r + .14 * (j % 2)) * cos(j / n * 2 * pi), y, (r + .14 * (j % 2)) * sin(j / n * 2 * pi)) for r, y in ((2.2, 0), (3.1, 3.0)) for j in range(n)], [[j, (j + 1) % n, n + (j + 1) % n, n + j] for j in range(n)] + [list(range(n))]); K.lathe('p', 'choc', (0, 2.9, 0), [(3.2, 0), (3.5, .5), (3.2, 1.1), (0, 1.3)], 22)
    K.tube('p', 'ivory', [(r * cos(a), y, r * sin(a)) for a, r, y in zip(np.linspace(0, 6 * pi, 44), np.linspace(2.7, .2, 44), np.linspace(4.2, 7.4, 44))], np.linspace(.85, .5, 44), 9).ball('p', 'cred', (0, 8.4, 0), .8, 14).tube('p', 'stem', [(0, 9.0, 0), (.3, 10.0, .1), (.9, 10.6, .2)], .08, 5)
@prop
def salt(K): K.lathe('p', 'china', (0, 0, 0), [(2.0, 0), (2.1, .3), (1.7, 5.0), (1.8, 5.4), (0, 5.5)], 18).lathe('p', 'tin', (0, 5.4, 0), [(1.9, 0), (1.9, .8), (1.3, 1.8), (0, 2.1)], 18); [K.ball('p', 'black', (.6 * cos(a), 7.35, .6 * sin(a)), .13, 6) for a in np.arange(6) / 6 * 2 * pi]; K.at((0, 2.8, 0)).tube('p', 'cblue', [(.7, 1.0, 1.72), (-.3, 1.2, 1.86), (-.7, .6, 1.85), (.6, -.4, 1.92), (.3, -1.1, 2.0), (-.7, -.9, 1.96)], .16, 6); K.at()
@prop
def jar(K): K.lathe('p', 'cgreen', (0, 0, 0), [(3.2, 0), (3.5, .4), (3.5, 6.6), (2.7, 7.6), (2.7, 8.2), (0, 8.2)], 22).lathe('p', 'cred', (0, 8.0, 0), [(3.1, 0), (3.1, 1.3), (2.9, 1.5), (0, 1.5)], 22).lathe('p', 'ivory', (0, 2.0, 0), [(3.54, 0), (3.56, .02), (3.56, 3.2), (3.54, 3.22)], 22)
@prop
def cookie(K): K.lathe('p', 'dough', (0, 0, 0), [(2.6, 0), (2.9, .3), (2.7, .7), (0, .85)], 18); [K.ball('p', 'choc', (r * cos(a), .78, r * sin(a)), (.33, .2, .33), 7) for r, a in ((1.0, 0), (1.9, .9), (1.7, 2.2), (.6, 3.0), (2.0, 3.8), (1.4, 5.0), (2.1, 5.7))]
@prop
def match(K): K.box('p', 'cred', (0, .9, 0), (8, 1.8, 4.6), .06).box('p', 'woodlight', (3.6, .9, 0), (3.2, 1.5, 4.2), .04).box('p', 'cyel', (0, 1.82, 0), (6.6, .04, 3.4), .01).slab('p', 'black', [(-3.6, .3), (3.6, .3), (3.6, 1.5), (-3.6, 1.5)], 2.29, 2.33); [K.box('p', 'dough', (5.4, 1.3 + .1 * (i % 2), -1.6 + i * .4), (2.0, .22, .22), .02).ball('p', 'cred', (6.5, 1.3 + .1 * (i % 2), -1.6 + i * .4), .24, 7) for i in range(9)]
@prop
def bottle(K): K.lathe('p', 'cgreen', (0, 0, 0), [(3.0, 0), (3.2, .5), (3.2, 10), (2.6, 12), (1.1, 14), (1.0, 18), (1.3, 18.2), (1.3, 19), (0, 19)], 22).lathe('p', 'dough', (0, 19, 0), [(.95, 0), (1.0, 1.6), (0, 1.6)], 12).lathe('p', 'ivory', (0, 3, 0), [(3.23, 0), (3.26, 0.02), (3.26, 5), (3.23, 5.02)], 22)
@prop
def sugar(K): [K.box('p', 'ivory', (x, y + .9, z), (1.8, 1.8, 1.8), .16) for x, y, z in ((0, 0, 0), (1.95, 0, .2), (-.2, 0, 1.95), (.8, 1.8, .7))]
@prop
def pin(K): K.tube('p', 'woodlight', [(-7, 1.9, 0), (7, 1.9, 0)], 1.9, 18, False).tube('p', 'cred', [(-10, 1.9, 0), (-8.6, 1.9, 0), (-7, 1.9, 0)], [.75, .85, .6], 12).tube('p', 'cred', [(7, 1.9, 0), (8.6, 1.9, 0), (10, 1.9, 0)], [.6, .85, .75], 12)
@prop
def leg(K): K.lathe('p', 'wood', (0, 0, 0), [(2.0, 0), (2.4, 1), (1.6, 2.5), (1.9, 6), (2.6, 9), (1.8, 11), (2.2, 16), (3.0, 20), (3.0, 25), (0, 25)], 16)
@prop
def cabinet(K):
    K.box('p', 'teal', (0, 13, 0), (44, 26, 16), .3); K.box('p', 'marblew', (0, 26.6, .6), (46, 1.4, 18), .3)
    for i in range(3): x = -14.4 + i * 14.4; K.box('p', 'teal', (x, 16, 8.2), (12.8, 17, .8), .25).box('p', 'cream', (x, 16, 8.5), (9.6, 13.6, .7), .3).box('p', 'teal', (x, 4.2, 8.2), (12.8, 5.0, .8), .25); K.ball('p', 'gold', (x + 5.4, 16, 9.4), .8, 12).tube('p', 'gold', [(x - 2, 4.4, 8.6), (x - 1.8, 4.2, 9.6), (x + 1.8, 4.2, 9.6), (x + 2, 4.4, 8.6)], .3, 7)
@prop
def window(K):
    K.slab('p', 'cream', [(-17, 0), (17, 0), (17, 40), (-17, 40)], 0, .6).box('p', 'gblue', (0, 20, .7), (28, 34, .3), .05); [K.box('p', 'cream', (x, 20, 1.1), (1.4, 36, .9), .2) for x in (-14.6, 0, 14.6)]; [K.box('p', 'cream', (0, y, 1.1), (30, 1.4, .9), .2) for y in (2.4, 20, 37.6)]; K.box('p', 'woodlight', (0, -.6, 2.2), (38, 1.6, 5), .3)
    K.ball('p', 'gmoon', (6.8, 29, .9), (3.4, 3.4, .3), 24)
    for s in (-1, 1): n = 9; K.put('p', 'velvetr', [(s * (18.5 - (u * 8) * (1 - .75 * np.exp(-((v - .38) * 6) ** 2) * u)), 42 - v * 42, 2.4 + .9 * sin(u * 14)) for v in np.linspace(0, 1, 11) for u in np.linspace(0, 1, n)], [[i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j] for i in range(10) for j in range(n - 1)], True, ref=None)
# --- карнавал
def tentf(K, r, h, h2, n, a='cred', b='ccream'):
    for i in range(n):
        p, q = i / n * 2 * pi, (i + 1) / n * 2 * pi; m = (a, b)[i % 2]; W = lambda t, R, y: (R * cos(t), y, R * sin(t)); K.put('p', m, [W(p, r, 0), W(q, r, 0), W(q, r, h), W(p, r, h)], [[0, 1, 2, 3]], ref=(r * 9 * cos((p + q) / 2), h / 2, r * 9 * sin((p + q) / 2)))
        pr = [(r * 1.10, h), (r * .72, h + h2 * .22), (r * .36, h + h2 * .55), (r * .05, h + h2)]
        for (r0, y0), (r1, y1) in zip(pr[:-1], pr[1:]): K.put('p', m, [W(p, r0, y0), W(q, r0, y0), W(q, r1, y1), W(p, r1, y1)], [[0, 1, 2, 3]], ref=(r * 5 * cos((p + q) / 2), h + h2 * 4, r * 5 * sin((p + q) / 2)))
        c = (p + q) / 2; K.put('p', m, [W(p, r * 1.10, h), W(q, r * 1.10, h), W(c, r * 1.10, h - r * .16)], [[0, 1, 2]], ref=W(c, r * 9, h)); K.ball('p', 'gwarm', W(p, r * 1.11, h + .05), .16 if r > 4 else .10, 7)
    K.tube('p', 'gold', [(0, h + h2 - .3, 0), (0, h + h2 + 1.6, 0)], .07, 6, False).put('p', 'cyel', [(0, h + h2 + 1.6, 0), (1.3, h + h2 + 1.25, .15), (0, h + h2 + .8, 0)], [[0, 1, 2], [2, 1, 0]])
@prop
def tent(K): tentf(K, 3.4, 2.6, 2.6, 12)
@prop
def tentb(K): tentf(K, 3.0, 2.4, 3.0, 10, 'cblue', 'cyel')
@prop
def bigtop(K): tentf(K, 15, 8, 11, 24); K.at((0, 0, 15.1)).slab('p', 'black', arch(6, 6.4), -.4, .1).tube('p', 'gold', [(x, y, .15) for x, y in arch(6.2, 6.6)], .22, 7); K.at()
@prop
def ferris(K):   # колесо отдельно
    for z in (-2.4, 2.4): [K.tube('p', 'cblue', [(s * 7, 0, z), (0, 15, z * .5)], .32, 8, False) for s in (-1, 1)]; K.tube('p', 'cblue', [(-3.4, 7.6, z * .74), (3.4, 7.6, z * .74)], .2, 7, False)
    K.tube('p', 'gold', [(0, 15, -1.8), (0, 15, 1.8)], .5, 10, False).box('p', 'cred', (0, .4, 0), (17, .8, 8), .15)
@prop
def ferrisw(K):
    for z in (-1.1, 1.1):
        K.tube('p', 'cpink', ring((0, 0, z), 12.4, n=41), .2, 7).tube('p', 'cyel', ring((0, 0, z), 8, n=31), .13, 6); [K.tube('p', 'ccream', [(0, 0, z), (12.4 * cos(a), 12.4 * sin(a), z)], .11, 5, False) for a in np.arange(12) / 12 * 2 * pi]; [K.ball('p', ('gwarm', 'gpink', 'gblue')[i % 3], (12.7 * cos(a), 12.7 * sin(a), z * 1.1), .26, 7) for i, a in enumerate(np.arange(36) / 36 * 2 * pi)]
    [K.tube('p', 'gold', [(12.4 * cos(a), 12.4 * sin(a), -1.1), (12.4 * cos(a), 12.4 * sin(a), 1.1)], .1, 5, False) for a in np.arange(12) / 12 * 2 * pi]
@prop
def gondola(K): K.lathe('p', 'cred', (0, -2.0, 0), [(.5, 0), (1.05, .2), (1.15, .9), (1.0, .95), (.95, .3)], 14).lathe('p', 'cyel', (0, -.3, 0), [(1.3, 0), (.7, .4), (0, .6)], 12); [K.tube('p', 'gold', [(.95 * cos(a), -1.1, .95 * sin(a)), (.95 * cos(a), -.2, .95 * sin(a))], .04, 5, False) for a in np.arange(4) * pi / 2]
@prop
def carousel(K):   # вращается целиком
    K.lathe('p', 'cred', (0, 0, 0), [(5.2, 0), (5.4, .2), (5.4, .5), (0, .55)], 24).lathe('p', 'ccream', (0, .5, 0), [(1.1, 0), (1.1, 4.4), (0, 4.4)], 16)
    n = 16
    for i in range(n):
        p, q = i / n * 2 * pi, (i + 1) / n * 2 * pi; W = lambda t, r, y: (r * cos(t), y, r * sin(t)); m = ('cpink', 'ccream')[i % 2]; K.put('p', m, [W(p, 5.7, 4.6), W(q, 5.7, 4.6), W(q, .1, 7.4), W(p, .1, 7.4)], [[0, 1, 2, 3]], ref=W((p + q) / 2, 9, 30)).put('p', 'gold', [W(p, 5.7, 3.9), W(q, 5.7, 3.9), W(q, 5.7, 4.65), W(p, 5.7, 4.65)], [[0, 1, 2, 3]], ref=W((p + q) / 2, 30, 4)); K.ball('p', 'gwarm', W(p, 5.8, 4.3), .15, 7)
        if i % 2 == 0:
            c = W(p, 4.2, 0); y = 1.5 + .5 * (i % 4 == 0); K.tube('p', 'gold', [(c[0], .5, c[2]), (c[0], 4.6, c[2])], .05, 6, False); K.at((c[0], y, c[2]), -p); m = ('ivory', 'cblue', 'cpink', 'cgreen')[i // 2 % 4]; K.ball('p', m, (0, 0, 0), (.24, .28, .55), 12).tube('p', m, [(0, .12, .40), (0, .50, .62), (0, .66, .60)], [.17, .13, .12], 8).ball('p', m, (0, .62, .78), (.11, .12, .24), 9).box('p', 'cred', (0, .26, -.05), (.34, .10, .40), .04); [K.tube('p', m, [(s * .13, -.15, z), (s * .14, -.42, z + .14), (s * .13, -.72, z - .06)], [.08, .06, .05], 6) for s in (-1, 1) for z in (-.32, .32)]; K.tube('p', 'gold', [(0, .1, -.52), (0, -.05, -.75), (0, -.4, -.78)], [.07, .09, .03], 6); K.at()
    K.ball('p', 'gold', (0, 7.6, 0), .4, 10)
@prop
def booth(K):
    K.box('p', 'cred', (0, .6, 0), (3.6, 1.2, 1.8), .06).box('p', 'ccream', (0, 1.25, .1), (3.9, .14, 2.1), .04); [K.box('p', 'ccream', (x, .6, .93), (.36, 1.05, .05), .01) for x in (-1.4, -.7, 0, .7, 1.4)]; [K.tube('p', 'gold', [(x, 1.2, z), (x, 3.1, z)], .06, 6, False) for x in (-1.75, 1.75) for z in (-.8, .8)]
    for i in range(8): x = -2.1 + i * .525; K.put('p', ('cred', 'ccream')[i % 2], [(x, 3.5, -1.0), (x + .525, 3.5, -1.0), (x + .525, 3.0, 1.5), (x, 3.0, 1.5), (x + .26, 2.68, 1.52)], [[0, 1, 2, 3], [3, 2, 1, 0], [3, 2, 4], [4, 2, 3]])
    [K.ball('p', m, (x, 1.48, 0), .18, 9) for x, m in ((-1.2, 'cyel'), (-.7, 'cpink'), (.6, 'cgreen'), (1.2, 'cblue'))]; [K.ball('p', 'gwarm', (x, 3.02, 1.55), .09, 6) for x in np.linspace(-2, 2, 9)]
@prop
def balloons(K): [(K.ball('p', m, (x, y, z), (.42, .50, .42), 14).lathe('p', m, (x, y - .58, z), [(.08, 0), (.03, .09), (0, .09)], 6), K.tube('p', 'ivory', [(x, y - .5, z), (x * .4, y * .5, z * .4), (0, .3, 0)], .012, 4)) for x, y, z, m in ((0, 3.6, 0, 'cred'), (.6, 3.0, .2, 'cyel'), (-.6, 3.1, -.1, 'cblue'), (.2, 2.8, -.6, 'cgreen'), (-.3, 2.6, .5, 'cpink'), (.5, 4.0, -.4, 'cpink'), (-.5, 4.1, .4, 'cyel'))]; K.box('p', 'velvetp', (0, .2, 0), (.6, .4, .6), .05)
@prop
def bulbarch(K):   # арка с лампочками над дорогой
    a = np.linspace(0, pi, 25); K.tube('p', 'cred', [(8.8 * cos(t), 7.6 * sin(t), 0) for t in a], .30, 9); [K.ball('p', ('gwarm', 'gpink', 'gblue', 'ggreen')[i % 4], (8.8 * cos(t), 7.6 * sin(t), s * .36), .20, 7) for i, t in enumerate(np.linspace(.08, pi - .08, 27)) for s in (-1, 1)]; [K.box('p', 'cyel', (s * 8.8, .4, 0), (1.2, .8, 1.2), .1) for s in (-1, 1)]
@prop
def clownhead(K):   # въезд в шатёр: проезд через рот
    a = arch(17.4, 8.2, 16); o = [(-11, 0), (-12.5, 5), (-11.5, 11), (-8, 15.5), (0, 17.5), (8, 15.5), (11.5, 11), (12.5, 5), (11, 0)]; n, m = len(a), len(o)
    for z, s in ((-1.5, -1), (1.5, 1)):
        V = [(x, y, z) for x, y in a] + [(x * (1 if s < 0 else .97), y * .99, z) for x, y in o]; F = []; j = 0
        for i in range(n - 1): t = int(round((i + 1) / (n - 1) * (m - 1))); F.append([i, i + 1] + [n + k for k in range(t, j - 1, -1)]); j = t
        K.put('p', 'ivory', V, F)
    K.put('p', 'cred', [(x, y, z) for z in (-1.5, 1.5) for x, y in a], [[i, i + 1, n + i + 1, n + i] for i in range(n - 1)]).put('p', 'ivory', [(x, y, z) for z in (-1.5, 1.5) for x, y in o], [[i, i + 1, m + i + 1, m + i] for i in range(m - 1)]); [K.tube('p', 'cred', [(x * 1.02, y * 1.02, z) for x, y in a], .75, 10) for z in (-1.7, 1.7)]
    for z, s in ((-1.7, -1), (1.7, 1)):
        K.ball('p', 'gred', (0, 10.1, z + s * .6), (1.5, 1.4, 1.2), 18)
        for e in (-1, 1): K.ball('p', 'black', (e * 4.4, 12.2, z), (1.7, 2.0, .5), 16).ball('p', 'gwarm', (e * 4.4, 12.0, z + s * .4), (.75, .95, .3), 12).tube('p', 'cblue', [(e * 2.6, 14.6, z), (e * 4.6, 15.5, z), (e * 6.6, 14.2, z)], .35, 8).ball('p', 'cpink', (e * 9.4, 8.6, z), (1.3, 1.2, .4), 14)
    for e in (-1, 1): [K.ball('p', ('cgreen', 'velvetp')[e > 0], (e * x, y, 0), r, 14) for x, y, r in ((12.4, 11.5, 3.0), (13.6, 8.0, 2.6), (10.6, 14.8, 2.8))]
    K.lathe('p', 'velvetp', (0, 16.8, 0), [(3.4, 0), (3.5, .4), (2.6, .7), (1.2, 4.0), (.2, 6.4), (0, 6.4)], 18).ball('p', 'cyel', (0, 23.4, 0), .8, 12)
@prop
def popcorn(K): K.box('p', 'cred', (0, .9, 0), (1.3, 1.0, .9), .05).box('p', 'gwarm', (0, 1.9, 0), (1.1, .9, .75), .04).box('p', 'cred', (0, 2.45, 0), (1.4, .2, 1.0), .05).box('p', 'cyel', (0, 2.62, 0), (1.0, .2, .7), .05); [K.box('p', 'gold', (x, 1.9, z), (.07, 1.0, .07), .01) for x in (-.6, .6) for z in (-.4, .4)]; [K.tube('p', 'iron', ring((x, .38, z), .34, n=15), .05, 6).tube('p', 'iron', [(x, .38, z), (x, .38, z - np.sign(z) * .2)], .05, 5, False) for x in (-.4, .4) for z in (-.5, .5)]
@prop
def bulbpole(K): K.lathe('p', 'cyel', (0, 0, 0), [(.3, 0), (.3, .2), (.12, .4), (.11, 4.6), (0, 4.6)], 10); [K.tube('p', 'cred', [(.12 * cos(a + h * 2.2), .5 + h, .12 * sin(a + h * 2.2)) for h in np.linspace(0, 4, 14)], .045, 5) for a in (0, pi)]; K.ball('p', 'gwarm', (0, 5.0, 0), .42, 12); [K.ball('p', ('gpink', 'gblue', 'ggreen')[i], (.5 * cos(a), 4.6, .5 * sin(a)), .2, 8) for i, a in enumerate(np.arange(3) / 3 * 2 * pi)]
# --- лунная дорога
@prop
def island(K):
    g = np.random.default_rng(6); n = 16; pr = [(4.6, .3), (5.0, 0), (4.4, -1.2), (3.2, -2.8), (1.9, -4.6), (.7, -6.4)]; V = [(r * cos(j / n * 2 * pi) * g.uniform(.88, 1.12), y + g.uniform(-.15, .15), r * sin(j / n * 2 * pi) * g.uniform(.88, 1.12)) for r, y in pr for j in range(n)]; K.put('p', 'sky1', V, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(5) for j in range(n)] + [list(range(5 * n, 6 * n))]); K.put('p', 'moss', V[:n] + [(0, .8, 0)], [[j, (j + 1) % n, n] for j in range(n)], True, ref=None)
    K.at((-1.4, .7, -.6)).lathe('p', 'brick', (0, 0, 0), [(1.0, -.3), (.9, 3.4), (1.1, 3.7), (0, 3.7)], 12).lathe('p', 'roof', (0, 3.6, 0), [(1.5, 0), (.6, 1.6), (.1, 3.2), (0, 3.2)], 12); [K.ball('p', 'gwarm', (.92 * cos(a), h, .92 * sin(a)), (.22, .36, .22), 8) for a, h in ((.6, 1.2), (2.0, 2.4), (4.2, 1.8), (5.4, 2.7))]; K.at(); K.tube('p', 'bark', [(1.8, .4, 1.0), (1.9, 1.6, 1.1), (1.7, 2.4, .9)], [.2, .14, .08], 7).ball('p', 'cpink', (1.75, 3.0, 1.0), (1.2, .9, 1.2), 12).ball('p', 'cpink', (2.3, 2.6, 1.5), (.7, .6, .7), 10)
@prop
def crystal(K):
    for x, z, h, r, a, m in ((0, 0, 3.2, .55, 0, 'gviolet'), (.7, .3, 1.9, .36, .3, 'gblue'), (-.6, .4, 2.2, .38, -.28, 'gblue'), (.1, -.7, 1.5, .30, .15, 'gpink')): K.at((x, -.3, z), a * 2, a * .6, -a).lathe('p', m, (0, 0, 0), [(r * .8, 0), (r, h * .3), (r * .8, h * .8), (0, h)], 6, smooth=False)
    K.at(); rock(K, 'sky1', (0, -.1, 0), 1.2, 3, flat=.4)
@prop
def star(K): P = [((.5, 1.1)[i % 2] * sin(i * pi / 5), (.5, 1.1)[i % 2] * cos(i * pi / 5)) for i in range(1, 11)]; n = 10; K.put('p', 'gmoon', [(x, y, 0) for x, y in P] + [(0, 0, .35), (0, 0, -.35)], [[i, (i + 1) % n, n] for i in range(n)] + [[(i + 1) % n, i, n + 1] for i in range(n)])
@prop
def cloud(K): [K.ball('p', 'cloudm', c, r, 16) for c, r in (((0, 0, 0), (3.6, 1.6, 2.4)), ((2.8, -.2, .4), (2.4, 1.2, 1.8)), ((-3.0, -.2, -.3), (2.6, 1.2, 1.9)), ((.9, 1.2, .1), (2.0, 1.3, 1.7)), ((-1.3, .9, .5), (1.8, 1.2, 1.5)), ((4.6, -.5, 0), (1.3, .7, 1.1)))]
@prop
def bigclock(K):
    K.slab('p', 'wood', circ(9, 40), -1.2, .6, .3).slab('p', 'gmoon', circ(7.6, 40), .55, .7).tube('p', 'gold', ring((0, 0, .7), 8.1, n=49), .55, 9); [K.box('p', 'black', (6.6 * sin(a), 6.6 * cos(a), .8), (.5, .5, .2) if i % 3 else (.8, 1.5, .2), .05) if i % 3 == 0 and i % 6 == 0 else K.ball('p', 'black', (6.6 * sin(a), 6.6 * cos(a), .75), (.35, .35, .15), 8) for i, a in enumerate(np.arange(12) / 12 * 2 * pi)]
    K.box('p', 'black', (0, 2.6, .95), (.55, 5.6, .15), .05).box('p', 'black', (1.1, 1.3, 1.0), (.6, .6, .15), .05); K.at((0, 0, .95), 0, 0, -.9).box('p', 'black', (0, 1.9, 0), (.7, 4.0, .15), .05); K.at().ball('p', 'gold', (0, 0, 1.0), .7, 12)
@prop
def gear(K): n = 14; P = []; [P.extend([(3.4 * cos(a + q * .11), 3.4 * sin(a + q * .11)) if abs(q) == 1.4 else (4.2 * cos(a + q * .11), 4.2 * sin(a + q * .11)) for q in (-1.4, -.8, .8, 1.4)]) for a in np.arange(n) / n * 2 * pi]; m = len(P); I = circ(1.5, m); V = [(x, y, z) for z in (-.4, .4) for x, y in P + I]; k = 2 * m; F = [[i, (i + 1) % m, m + (i + 1) % m, m + i] for i in range(m)]; K.put('p', 'gold', V, [f[::-1] for f in F] + [[k + q for q in f] for f in F] + [[i, k + i, k + (i + 1) % m, (i + 1) % m] for i in range(m)] + [[m + i, m + (i + 1) % m, k + m + (i + 1) % m, k + m + i] for i in range(m)])
@prop
def halo(K): K.tube('p', 'gviolet', [(10 * cos(a), 10 * sin(a), 0) for a in np.linspace(0, 2 * pi, 41)], .35, 9); [K.tube('p', 'gold', [(q * cos(a), q * sin(a), z) for a in np.linspace(0, 2 * pi, 41)], .14, 6) for q, z in ((10.7, .5), (10.7, -.5))]; [K.ball('p', 'gmoon', (10.9 * cos(a), 10.9 * sin(a), 0), .5, 9) for a in np.arange(8) / 8 * 2 * pi]
# --- помехи
@prop
def _log(K):   # качается на верёвках, ноль внизу
    K.tube('p', 'bark', [(0, .95, -1.6), (0, .95, 1.6)], .85, 14, False); [K.tube('p', 'woodlight', [(0, .95, s * 1.6), (0, .95, s * 1.63)], .72, 14, False).tube('p', 'coir', [(0, 1.7, s * 1.1), (0, 9.4, s * .5)], .07, 6, False).tube('p', 'coir', ring((0, .95, s * 1.1), .88), .06, 5) for s in (-1, 1)]; [K.ball('p', 'mush', (x, 1.72, z), (.22, .12, .22), 9) for x, z in ((.2, .2), (-.25, -.5))]
@prop
def _tent(K):   # щупальце из досок
    a = np.linspace(0, 1, 14); c = [(.55 * sin(t * 5.) * t, 2.9 * sin(t * 1.9), .6 * t + .3 * sin(t * 4)) for t in a]; K.tube('p', 'velvetp', c, [.52 * (1 - t) ** .7 + .09 for t in a], 12); [K.ball('p', 'cpink', (c[i][0], c[i][1], c[i][2] + .46 * (1 - a[i]) ** .7 + .04), (.15 * (1.15 - a[i]), .15 * (1.15 - a[i]), .07), 8) for i in range(1, 11)]; K.ball('p', 'ggreen', (0, .02, 0), (1.0, .06, 1.0), 14)
@prop
def _fork(K): K.tube('p', 'tin', [(0, 0, 0), (0, .5, 0), (0, .8, 0)], [.18, .16, .2], 8).box('p', 'tin', (0, 1.0, 0), (1.3, .5, .2), .08, smooth=True); [K.tube('p', 'tin', [(x, 1.1, 0), (x, 1.8, .05), (x, 2.7, 0)], [.13, .11, .03], 7) for x in (-.52, -.18, .18, .52)]
@prop
def _jack(K):   # чёртик на пружине, коробка у земли
    K.box('p', 'cred', (0, .30, 0), (1.5, .6, 1.5), .06); [K.box('p', 'cyel', (x * .75, .30, z * .75), (.14, .64, .14), .03) for x in (-1, 1) for z in (-1, 1)]; K.tube('p', 'tin', [(.28 * cos(t), .6 + t * .045, .28 * sin(t)) for t in np.linspace(0, 8 * pi, 60)], .05, 6)
    K.ball('p', 'ivory', (0, 2.15, 0), (.52, .56, .5), 18).ball('p', 'gred', (0, 2.12, .50), .14, 10).lathe('p', 'cblue', (0, 2.5, 0), [(.46, 0), (.40, .1), (.16, .7), (0, .9)], 14).ball('p', 'cyel', (0, 3.4, 0), .14, 9).lathe('p', 'cyel', (0, 1.5, 0), [(.7, 0), (.62, .12), (.3, .2), (0, .2)], 14); [K.ball('p', 'black', (s * .2, 2.3, .42), (.09, .13, .06), 9).ball('p', 'cgreen', (s * .55, 2.25, 0), .24, 10) for s in (-1, 1)]; K.slab('p', 'cred', [(.3 * cos(a), 1.98 + .2 * sin(a)) for a in np.linspace(pi, 2 * pi, 11)], .36, .48, .01)
@prop
def _ball(K):   # полосатый мяч
    n = 24; m = 12
    for j in range(n):
        F = []; V = []; a, b = j / n * 2 * pi, (j + 1) / n * 2 * pi
        for i in range(m + 1): t = i / m * pi; V += [(sin(t) * cos(a), cos(t), sin(t) * sin(a)), (sin(t) * cos(b), cos(t), sin(t) * sin(b))]
        K.put('p', ('cred', 'ivory', 'cblue', 'ivory', 'cyel', 'ivory')[j // 2 % 6], V, [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(m)], True, ref=None)
@prop
def _pend(K): K.tube('p', 'gold', [(0, 1.6, 0), (0, 9.4, 0)], .11, 8, False).at((0, 1.1, 0)).slab('p', 'gold', circ(1.1, 28), -.22, .22, .1).slab('p', 'gmoon', circ(.72, 24), .2, .27).slab('p', 'gmoon', circ(.72, 24), -.27, -.2); K.at()
@prop
def _gate(K): [K.lathe('p', 'coffin', (s * 8.4, -1.5, 0), [(.5, 0), (.42, 2), (.34, 10.8), (.5, 11.2), (0, 11.2)], 12).ball('p', 'gold', (s * 8.4, 10.0, 0), .48, 10) for s in (-1, 1)]; K.tube('p', 'coffin', [(-8.4, 9.5, 0), (0, 10.1, 0), (8.4, 9.5, 0)], .32, 10)
@prop
def tuft(K):   # пучок травы: девять изогнутых листьев
    g = np.random.default_rng(1)
    for i in range(9): a = i * 2.4; h = g.uniform(.28, .55); r = g.uniform(.02, .12); w = .035; x, z = r * cos(a), r * sin(a); dx, dz = cos(a), sin(a); P = [(x - dz * w, 0, z + dx * w), (x + dz * w, 0, z - dx * w), (x + dx * .08 - dz * w * .7, h * .6, z + dz * .08 + dx * w * .7), (x + dx * .08 + dz * w * .7, h * .6, z + dz * .08 - dx * w * .7), (x + dx * .22, h, z + dz * .22)]; K.put('p', 'grass', P, [[0, 1, 3, 2], [2, 3, 4], [1, 0, 2, 3], [3, 2, 4]], True, ref=None)
# --- безумие: вещи сошедшего с ума дома
def eyeb(K, c, r, m='gred'):   # глаз: белок, ободок, радужка, зрачок, блик - колпачки по шару, ничего не режется
    K.ball('p', 'ivory', c, r, 30); K.at(c, 0, pi / 2)
    for i, (m_, t) in enumerate((('eyev', .62), (m, .52), ('black', .22))): q = r * (1.012 + .012 * i); K.lathe('p', m_, (0, 0, 0), [(q * sin(t) * 1.02, q * cos(t) - r * .03)] + [(q * sin(t * k), q * cos(t * k)) for k in (1., .8, .6, .4, .2, .0)], 30)
    K.at().ball('p', 'ivory', (c[0] + r * .20, c[1] + r * .22, c[2] + r * .985), r * .07, 10)
def bend(P, k=.10, w=1.3): return [(x + k * sin(y * w) * y * .5, y) for x, y in P]
@prop
def mdoor(K):   # перекошенная дверь с глазком
    o = bend([(-.95, 0)] + [(-.95 + .02 * i, 2.7 * i / 8) for i in range(1, 9)] + [(.62 * cos(a), 2.72 + .52 * sin(a)) for a in np.linspace(pi * .92, pi * .08, 9)] + [(.80 + .02 * i, 2.7 * i / 8) for i in range(8, 0, -1)] + [(.95, 0)]); c = (0, 1.5); i = [(x * .82 + .01, y * .93) for x, y in o]; K.slab('p', 'wood', o, -.05, .16, .05, True); K.slab('p', 'black', [(x * .99, y * .995) for x, y in i], .10, .165); K.slab('p', 'd_secret', [(x * .955, y * .985 + .02) for x, y in i], .10, .215, .02)
    for y0, y1 in ((.30, 1.05), (1.35, 2.25)):
        for s in (-1, 1): q = bend([(s * .40 - .25, y0), (s * .40 + .25, y0), (s * .38 + .23, y1), (s * .38 - .23, y1)]); K.slab('p', 'wood', q, .20, .235, .015).slab('p', 'd_secret', [(sum(v[0] for v in q) / 4 * .16 + x * .84, sum(v[1] for v in q) / 4 * .16 + y * .84) for x, y in q], .22, .27, .025)
    K.ball('p', 'gold', (.62, 1.22, .30), .075, 14).lathe('p', 'gold', (.62, 1.22, .2), [(.10, 0), (.0, .01)], 10); eyeb(K, (0.03, 2.62, .16), .19); K.tube('p', 'gold', ring((.03, 2.62, .24), .20), .035, 8)
@prop
def frame(K):   # портрет, с которого следит глаз
    w, h = .62, .80; O = [(w * cos(a) * (1.0 + .06 * cos(4 * a)), h * sin(a)) for a in np.arange(36) / 36 * 2 * pi]; K.slab('p', 'gold', [(x * 1.20, y * 1.17) for x, y in O], 0, .07, .03, True); K.tube('p', 'gold', [(x * 1.08, y * 1.07, .09) for x, y in O + O[:1]], .075, 10).tube('p', 'gold', [(x * .97, y * .97, .10) for x, y in O + O[:1]], .030, 7); [K.ball('p', 'gold', (x * 1.16, y * 1.14, .10), .06, 9) for x, y in O[::3]]
    K.slab('p', 'velvetp', [(x * .97, y * .97) for x, y in O], .04, .085); K.ball('p', 'face', (0, -.02, .06), (.36, .44, .10), 26); [eyeb(K, (s * .145, .10, .13), .095) for s in (-1, 1)]; X = np.linspace(-.23, .23, 13); K.tube('p', 'black', [(x, -.20 + 1.6 * x * x, .155 - .5 * x * x) for x in X], .028, 7); [K.box('p', 'tooth', (x, -.20 + 1.6 * x * x, .172 - .5 * x * x), (.035, .045, .02), .006) for x in np.linspace(-.18, .18, 8)]
    K.lathe('p', 'gold', (0, h * 1.17, .06), [(.10, 0), (.13, .06), (.05, .14), (.07, .2), (0, .24)], 12)
@prop
def mclock(K):   # напольные часы, которые гнутся
    P = lambda y: .16 * sin(y * 1.15)
    L_ = lambda w, d, y0, y1, m, n=9: K.put('p', m, [(P(y) + sx * w, y, sz * d) for y in np.linspace(y0, y1, n) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [[i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j] for i in range(n - 1) for j in range(4)] + [[0, 1, 2, 3], [n * 4 - 1, n * 4 - 2, n * 4 - 3, n * 4 - 4]], True)
    L_(.46, .30, 0, .34, 'wood', 3); L_(.36, .24, .34, 2.1, 'dwood'); L_(.48, .30, 2.1, 2.2, 'wood', 3); L_(.42, .27, 2.2, 3.05, 'dwood', 5); L_(.50, .32, 3.05, 3.15, 'wood', 3); x = P(2.62)
    K.at((x, 2.62, .27)).slab('p', 'gold', circ(.38, 30), 0, .05, .02).slab('p', 'ivory', circ(.32, 30), .04, .062); [K.box('p', 'black', (.27 * sin(a), .27 * cos(a), .066), (.02, .05, .01), .003) for a in ()]; [K.ball('p', 'black', (.26 * sin(a), .26 * cos(a), .062), (.018, .018, .008), 7) for a in np.arange(13) / 13 * 2 * pi]; K.tube('p', 'black', [(0, 0, .08), (-.10, .10, .08), (-.06, .20, .08)], [.02, .016, .005], 6).tube('p', 'black', [(0, 0, .085), (.10, -.04, .085), (.15, -.15, .085)], [.02, .014, .005], 6).at()
    K.slab('p', 'black', bend([(-.22, .6), (.22, .6), (.22, 1.9), (-.22, 1.9)], .16, 1.15), .20, .245); x = P(1.0); K.tube('p', 'gold', [(P(1.9), 1.9, .27), (P(1.4) + .06, 1.4, .27), (x + .10, .92, .27)], .016, 6); eyeb(K, (x + .10, .86, .27), .13); K.lathe('p', 'gold', (P(3.15), 3.15, 0), [(.10, 0), (.14, .08), (.04, .2), (0, .3)], 12); [K.ball('p', 'gold', (P(3.15) + s * .42, 3.24, .2), .075, 10) for s in (-1, 1)]
@prop
def sconce(K):   # рука из стены держит свечу
    K.slab('p', 'gold', circ(.22, 22, sy=1.4), 0, .05, .02); K.tube('p', 'gold', [(0, 0, .03), (0, -.10, .22), (0, .0, .40), (0, .12, .42)], [.07, .055, .05, .055], 10).lathe('p', 'gold', (0, .12, .42), [(.05, 0), (.13, .05), (.14, .08), (0, .08)], 16).lathe('p', 'ivory', (0, .19, .42), [(.055, 0), (.055, .32), (.03, .34), (0, .33)], 12).ball('p', 'gwarm', (0, .60, .42), (.045, .10, .045), 10); [K.tube('p', 'gold', [(.05 * cos(a), .05, .42 + .05 * sin(a)), (.12 * cos(a), .16, .42 + .12 * sin(a)), (.10 * cos(a), .26, .42 + .10 * sin(a))], [.022, .02, .01], 6) for a in np.arange(5) / 5 * 2 * pi]
def chandm(K, y0):
    K.lathe('p', 'gold', (0, y0, 0), [(0, -.62), (.07, -.56), (.03, -.46), (.16, -.32), (.24, -.12), (.12, .06), (.07, .3), (.12, .4), (.05, .5), (.03, .9), (0, .9)], 18)
    for a in np.arange(8) / 8 * 2 * pi: c, s = cos(a), sin(a); K.tube('p', 'gold', [(.2 * c, y0 - .15, .2 * s), (.55 * c, y0 - .42, .55 * s), (.95 * c, y0 - .22, .95 * s), (1.02 * c, y0 + .06, 1.02 * s)], [.035, .035, .03, .03], 7).lathe('p', 'gold', (1.02 * c, y0 + .06, 1.02 * s), [(.03, 0), (.10, .05), (0, .055)], 10).lathe('p', 'ivory', (1.02 * c, y0 + .10, 1.02 * s), [(.04, 0), (.04, .24), (0, .25)], 8).ball('p', 'gwarm', (1.02 * c, y0 + .43, 1.02 * s), (.035, .085, .035), 8); K.tube('p', 'crystal', [(c * u, y0 - .12 - .30 * sin(pi * v), s * u) for u, v in zip(np.linspace(.25, .98, 9), np.linspace(0, 1, 9))], .022, 5)
    eyeb(K, (0, y0 - .12, .12), .24)
@prop
def chand(K): chandm(K, 0); K.tube('p', 'gold', [(0, .8, 0), (0, 2.2, 0)], .03, 6, False)
@prop
def eyeball(K): eyeb(K, (0, 0, 0), 1.); [K.tube('p', 'eyev', [(.5 * cos(a), .5 * sin(a), -.8), (.55 * cos(a + .4), .55 * sin(a + .4), -1.5), (.25 * cos(a + 1), .25 * sin(a + 1), -2.4)], [.16, .10, .02], 8) for a in np.arange(5) / 5 * 2 * pi]
@prop
def mchair(K):   # стул с непомерно высокой спинкой
    K.box('p', 'velvetr', (0, .62, 0), (.74, .16, .70), .07, smooth=True).box('p', 'wood', (0, .52, 0), (.78, .08, .74), .03); [K.tube('p', 'wood', [(x * .32, .50, z * .30), (x * .36, .25, z * .34), (x * .33, 0, z * .36)], [.05, .04, .03], 8) for x in (-1, 1) for z in (-1, 1)]; [K.tube('p', 'wood', [(s * .33, .5, -.32), (s * .36 + .05, 1.4, -.38), (s * .30 - .10, 2.3, -.42), (s * .16 + .05, 2.9, -.40)], [.05, .05, .045, .03], 9) for s in (-1, 1)]
    K.slab('p', 'velvetr', [(-.28, .95), (.30, .95), (.36, 1.5), (.18, 2.2), (.12, 2.6), (-.06, 2.6), (-.30, 2.2), (-.26, 1.5)], -.43, -.34, .04, True); eyeb(K, (-.0, 2.0, -.34), .11)
@prop
def books(K): r = np.random.default_rng(2); y = 0; [(lambda h, w, d: (K.at((r.uniform(-.08, .08), y + h / 2, r.uniform(-.06, .06)), r.uniform(-.5, .5)).box('p', m, (0, 0, 0), (w, h, d), .02).box('p', 'page', (.02, 0, 0), (w - .02, h * .72, d - .06), .005).at(), globals().__setitem__('_y', h)))(r.uniform(.10, .18), r.uniform(.6, .8), r.uniform(.45, .55)) or 0 for m in ()]; h = .14; [K.at((.07 * sin(i * 2.1), .07 + i * h, .05 * cos(i * 1.7)), sin(i * 3.3) * .5).box('p', m, (0, 0, 0), (.72, h, .50), .02).box('p', 'page', (.03, 0, 0), (.70, h * .66, .46), .004).at() for i, m in enumerate(('velvetr', 'd_secret', 'coffin', 'velvetp', 'cblue', 'velvetr'))]
@prop
def shard(K):   # обломок дома: кусок пола с обоями
    r = np.random.default_rng(9); P = [(1.5 * cos(a) * r.uniform(.7, 1.1), 1.5 * sin(a) * r.uniform(.7, 1.1)) for a in np.arange(11) / 11 * 2 * pi]; K.at((0, 0, 0), 0, -pi / 2).slab('p', 'floorwood', P, -.12, .10, .03).slab('p', 'plaster', [(x * .86, y * .86) for x, y in P], -.5, -.10).at(); W_ = [(-1.0, .05), (.9, .05), (1.0, 1.2), (.55, 1.7), (.2, 1.45), (-.25, 2.2), (-.7, 1.7), (-1.05, 1.9)]; K.at((0, 0, -.8)).slab('p', 'wallred', W_, -.10, .06, .01).box('p', 'wood', (-.05, .22, .08), (1.9, .34, .06), .02).at()
@prop
def _chand(K): chandm(K, 1.1); K.tube('p', 'gold', [(0, 1.9, 0), (0, 9.4, 0)], .05, 7, False)
@prop
def _eye(K): eyeb(K, (0, 0, 0), 1.1)
@prop
def _arm(K):   # рукав с перчаткой бьёт из пола
    K.lathe('p', 'velvetp', (0, 0, 0), [(.42, 0), (.34, .5), (.36, 1.0), (.30, 1.5), (.44, 1.62), (.40, 1.75), (0, 1.75)], 18).lathe('p', 'gold', (0, 1.52, 0), [(.33, 0), (.36, .05), (.33, .1)], 18).ball('p', 'ivory', (0, 2.15, 0), (.40, .44, .24), 20); [K.tube('p', 'ivory', [(x, 2.35, 0), (x * 1.35, 2.85, .06), (x * 1.5, 3.12 - abs(x) * .3, .22)], [.13, .12, .09], 10).ball('p', 'ivory', (x * 1.5, 3.12 - abs(x) * .3, .22), .095, 10) for x in (-.27, 0., .27)]; K.tube('p', 'ivory', [(-.32, 2.05, 0), (-.62, 2.30, .08), (-.62, 2.58, .16)], [.13, .11, .08], 10).ball('p', 'ivory', (-.62, 2.58, .16), .085, 10); [K.tube('p', 'black', [(x, 1.95, .235), (x, 2.30, .235)], .022, 6) for x in (-.13, 0, .13)]; K.lathe('p', 'floorwood', (0, 0, 0), [(.75, -.02), (.5, .12), (.45, 0)], 9, False)
@prop
def _clock(K):   # маятник-колесо катится навстречу; ноль внизу
    K.at((0, 1.9, 0), pi / 2).slab('p', 'gold', circ(1.9, 40), -.5, .5, .12).slab('p', 'ivory', circ(1.55, 36), .45, .56).slab('p', 'ivory', circ(1.55, 36), -.56, -.45); [K.box('p', 'black', (1.3 * sin(a), 1.3 * cos(a), z), (.12, .30, .05), .02) if i % 3 == 0 else K.ball('p', 'black', (1.3 * sin(a), 1.3 * cos(a), z), (.08, .08, .04), 8) for i, a in enumerate(np.arange(12) / 12 * 2 * pi) for z in (-.57, .57)]; [K.tube('p', 'black', [(0, 0, z), (.5, .5, z)], [.09, .02], 6).tube('p', 'black', [(0, 0, z), (-.3, 1.0, z)], [.08, .02], 6) for z in (-.6, .6)]; K.at()
@prop
def pad(K):   # плита ускорения
    K.box('p', 'iron', (0, .03, 0), (3.8, .06, 6.2), .02)
W = [a for a in A_[1:] if a in L] or list(L)
# что качается на ветру: высота, на сколько метров уводит верхушку
WIND = dict(deadtree=(6, .10), mangrove=(6, .07), reeds=(1.5, .16), tuft=(.5, .10), shroom=(1.5, .05), balloons=(3, .40), pole=(3, .05), lily=(1, .04), hut=(6, .06), bulbpole=(5, .05), cloud=(3, .3), crystal=(3, .0), popcorn=(2, .0))
for n in W:
    K = Kit(SC); h = WIND.get(n); (K.sway(h[1] / .1 / h[0] ** 1.5, (0, 0, 0)) if h and h[1] else None); L[n](K); obs = [K.mesh(k) for k in K.g]; z = max(max(o.dimensions) for o in obs); [bake(o, max(.35, z * .13), 14) for o in obs]; write(f'{OUT}/{"h" if n[0] == "_" else "p_"}{n}.bin', obs, False, ('warm', 'dark'));
    [bpy.data.objects.remove(o) for o in obs]
print('ИМЕНА', ' '.join('p_' + n for n in W))

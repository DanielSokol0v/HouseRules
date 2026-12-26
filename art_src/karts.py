# blender -b --factory-startup -P karts.py -- ПАПКА : машины из старой мебели и предметы гонок. Перёд смотрит в -Z, колёса на земле
import sys, os, json; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); OUT = sys.argv[sys.argv.index('--') + 1]
import numpy as np, bpy; from kit import Kit, write
HERE = os.path.dirname(os.path.abspath(__file__)); bpy.ops.wm.read_factory_settings(use_empty=True); SC = {k: v['scale'] for k, v in json.load(open(HERE + '/mats.json', encoding='utf8')).items()}; pi = np.pi; sin, cos = np.sin, np.cos; g = np.random.default_rng(4)
def one(n, f): K = Kit(SC); f(K); obs = [K.mesh(k) for k in K.g]; write(f'{OUT}/{n}.bin', obs); [bpy.data.objects.remove(o) for o in obs]
def ring(c, r, ax='z', n=21, sy=1.): return [(c[0] + r * cos(a), c[1] + r * sy * sin(a), c[2]) if ax == 'z' else (c[0] + r * cos(a), c[1], c[2] + r * sy * sin(a)) if ax == 'y' else (c[0], c[1] + r * cos(a), c[2] + r * sy * sin(a)) for a in np.linspace(0, 2 * pi, n)]
def shell(K, m, outs, ins=None, lip=None, smooth=False):   # корпус из колец точек снизу вверх; ins: внутренние кольца сверху вниз
    R = outs + (ins or []); n = len(R[0]); V = [p for r in R for p in r]; F = [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(len(R) - 1) for j in range(n)] + [list(range(n)), list(range((len(R) - 1) * n, len(R) * n))]; K.put('k', m, V, F, smooth)
def wheelrim(K, z, y): K.tube('k', 'iron', [(0, y, z), (0, y - .20, z - .16)], .02, 6, False)   # стойка; сам руль отдельно, чтобы крутился
def rim(K, z=0, y=0, r=.16, tilt=.5):
    M = lambda a: (r * cos(a), y + r * sin(a), z); K.tube('k', 'dark', [M(a) for a in np.linspace(0, 2 * pi, 17)], .018, 7).ball('k', 'gold', (0, y, z), .035, 8); [K.tube('k', 'gold', [(0, y, z), M(a)], .010, 5, False) for a in (pi / 2, pi * 7 / 6, -pi / 6)]
def axles(K, y=.24):
    for z in (-.55, .55): K.tube('k', 'iron', [(-.50, y, z), (.50, y, z)], .035, 8, False); [K.box('k', 'iron', (s * .26, y + .07, z), (.10, .14, .12), .02) for s in (-1, 1)]
def coffin(K):
    P = np.array([(-.20, -1.0), (.20, -1.0), (.46, -.38), (.34, .92), (-.34, .92), (-.46, -.38)]); h = lambda k, y, dz=0.: [(x * k, y, z * (k * .5 + .5) + dz) for x, z in P]
    shell(K, 'coffin', [h(.90, .22), h(1., .30), h(1.06, .60)], [h(1.06, .63), h(.95, .63), h(.90, .34)]); K.put('k', 'velvetp', h(.92, .36) + h(.88, .345), [[0, 1, 2, 3, 4, 5], [6, 7, 8, 9, 10, 11]])
    for k, y, r in ((1.07, .60, .022), (1.02, .31, .018)): q = h(k, y); K.tube('k', 'gold', q + q[:2], r, 6, False)
    for (x, z), (x1, z1) in ((P[1], P[2]), (P[2], P[3]), (P[5], P[0]), (P[4], P[5])):   # ручки по бортам
        for t in (.35, .72): a = np.array([x + (x1 - x) * t, z + (z1 - z) * t]) * 1.05; d = np.array([x1 - x, z1 - z]); d /= np.hypot(*d); o = np.sign(a[0]) * .045; K.tube('k', 'gold', [(a[0] + o * .2 - d[0] * .08, .50, a[1] - d[1] * .08), (a[0] + o, .43, a[1] - d[1] * .06), (a[0] + o, .43, a[1] + d[1] * .06), (a[0] + o * .2 + d[0] * .08, .50, a[1] + d[1] * .08)], .012, 6)
    K.at((0, .60, .86), 0, -.30).slab('k', 'coffin', [(-.36, 0), (.36, 0), (.46, .22), (.26, .46), (-.26, .46), (-.46, .22)], -.05, .04, .02).slab('k', 'velvetp', [(-.29, .05), (.29, .05), (.38, .22), (.21, .40), (-.21, .40), (-.38, .22)], -.08, -.04, .02); K.box('k', 'gold', (0, .23, .055), (.05, .32, .02), .008).box('k', 'gold', (0, .29, .055), (.20, .05, .02), .008); [K.ball('k', 'gold', (x, y, -.085), .016, 6) for x in (-.18, 0, .18) for y in (.16, .30)]; K.at()
    K.lathe('k', 'gold', (0, .60, -.80), [(.02, 0), (.07, .02), (.03, .05), (.03, .10), (.10, .13), (.10, .15), (0, .15)], 12).lathe('k', 'gwarm', (0, .75, -.80), [(.07, 0), (.085, .06), (.06, .12), (0, .13)], 10).lathe('k', 'gold', (0, .87, -.80), [(.10, 0), (.05, .05), (.015, .09), (0, .10)], 10); [K.tube('k', 'gold', [(.085 * cos(a), .75, -.80 + .085 * sin(a)), (.085 * cos(a), .88, -.80 + .085 * sin(a))], .007, 4, False) for a in np.arange(4) * pi / 2 + .4]
    for s in (-1, 1): K.tube('k', 'tin', [(s * .24, .36, .80), (s * .30, .40, 1.02), (s * .30, .56, 1.10)], [.05, .05, .065], 10).lathe('k', 'ivory', (s * .30, .55, 1.10), [(.045, 0), (.045, .10), (.03, .12), (0, .12)], 9).ball('k', 'flame', (s * .30, .71, 1.10), (.022, .045, .022), 7)
    wheelrim(K, -.30, .80); axles(K)
def tub(K):
    n = 28; a = np.arange(n) / n * 2 * pi; o = lambda rx, rz, y, lift=0.: [(rx * cos(t), y + lift * max(0, sin(t)) ** 2, rz * sin(t) + .02) for t in a]
    shell(K, 'enam', [o(.26, .62, .24), o(.42, .84, .32), o(.49, .94, .50), o(.52, .98, .66, .16), o(.57, 1.03, .70, .17), o(.57, 1.03, .73, .17)], [o(.52, .98, .74, .17), o(.47, .92, .66, .15), o(.42, .84, .46), o(.30, .66, .38)], smooth=True)
    q = o(.575, 1.035, .715, .17); K.tube('k', 'gold', q + q[:1], .016, 6)
    for x in (-1, 1):
        for z in (-1, 1): K.tube('k', 'gold', [(x * .30, .32, z * .52), (x * .44, .26, z * .62), (x * .42, .14, z * .72)], [.07, .05, .035], 8).ball('k', 'gold', (x * .42, .13, z * .75), (.06, .045, .07), 10)
    K.tube('k', 'tin', [(0, .60, -1.0), (0, .92, -1.02), (0, 1.02, -.92), (0, .94, -.80)], [.035, .035, .035, .042], 10); [K.tube('k', 'tin', [(s * .02, .74, -1.0), (s * .17, .76, -1.0)], .022, 8, False).lathe('k', ('cred', 'cblue')[s > 0], (s * .19, .73, -1.0), [(.03, 0), (.055, .02), (.055, .06), (.02, .08), (0, .08)], 10) for s in (-1, 1)]
    K.tube('k', 'tin', [(.36, .55, .92), (.38, 1.10, 1.06), (.36, 1.58, 1.02), (.18, 1.68, .86), (.06, 1.64, .74)], .026, 9).lathe('k', 'tin', (.04, 1.56, .72), [(.13, 0), (.13, .02), (.05, .07), (.025, .10), (0, .10)], 14)
    for x, y, z, r in ((-.30, .80, -.62, .085), (-.18, .78, -.74, .06), (.30, .79, -.60, .07), (-.40, .80, -.42, .05), (.40, .80, -.40, .055), (.18, .78, -.76, .05), (-.33, .97, .82, .08), (-.20, 1.0, .90, .06)): K.ball('k', 'china', (x, y, z), r, 12)
    K.ball('k', 'cyel', (-.02, .85, -.68), (.085, .07, .11), 12).ball('k', 'cyel', (-.02, .96, -.74), .062, 12).ball('k', 'pumpkin', (-.02, .95, -.81), (.03, .014, .035), 8); [K.ball('k', 'black', (-.02 + s * .03, .98, -.785), .010, 6) for s in (-1, 1)]   # уточка
    [K.tube('k', 'tin', [(s * .20, .40, .88), (s * .24, .42, 1.10), (s * .24, .50, 1.16)], [.05, .05, .065], 10) for s in (-1, 1)]; wheelrim(K, -.32, .88); axles(K)
def chair(K):
    v = 'velvetr'; w = 'wood'; K.box('k', w, (0, .30, .02), (.86, .12, 1.30), .04).box('k', v, (0, .42, .10), (.74, .16, .92), .07, smooth=True)
    K.at((0, .40, .52), 0, -.16); n = 13; t = np.linspace(-1, 1, n); poly = [(-.42, 0), (.42, 0)] + [(x * .44, .40 + .17 * (1 - x * x)) for x in t[::-1]]; K.slab('k', w, poly, .10, .20, .02).slab('k', v, [(x * .92, y * .97 + .01) for x, y in poly], -.05, .11, .05)
    for r_ in range(2): [K.ball('k', 'gold', (x + (r_ % 2) * .11 - .055, .18 + r_ * .17, -.05), (.020, .020, .012), 7) for x in (-.24, -.02, .20)]
    e = [(x * .455, .40 + .185 * (1 - x * x), .09) for x in t]; K.tube('k', 'gold', e, .022, 7).ball('k', 'gold', (0, .61, .09), (.08, .06, .04), 10); [K.ball('k', 'gold', (s * .455, .41, .09), .045, 9) for s in (-1, 1)]; K.at()
    for s in (-1, 1): K.tube('k', v, [(s * .43, .60, .56), (s * .44, .66, .10), (s * .44, .62, -.36)], [.085, .10, .085], 12).box('k', v, (s * .43, .47, .10), (.10, .26, .86), .04).lathe('k', w, (s * .44, .30, -.40), [(.05, 0), (.03, .08), (.055, .16), (.04, .28), (0, .30)], 10); K.ball('k', 'gold', (s * .44, .64, -.45), .06, 10)
    K.box('k', w, (0, .34, -.80), (.60, .10, .40), .04).box('k', v, (0, .42, -.80), (.52, .09, .34), .04, smooth=True); K.slab('k', w, [(-.32, .16), (.32, .16), (.36, .30), (.20, .46), (-.20, .46), (-.36, .30)], -1.04, -.98, .02); [K.lathe('k', 'gold', (s * .20, .34, -1.03), [(.05, 0), (.07, .03), (.05, .06), (0, .06)], 10).ball('k', 'gwarm', (s * .20, .38, -1.06), (.052, .052, .03), 10) for s in (-1, 1)]
    K.tube('k', 'gold', [(-.40, .36, .66), (-.46, 1.0, .74), (-.44, 1.44, .66)], .016, 7).lathe('k', 'ccream', (-.44, 1.36, .66), [(.17, 0), (.09, .20), (.085, .20), (.16, .01)], 14).ball('k', 'gwarm', (-.44, 1.42, .66), .05, 8); [K.ball('k', 'gold', (-.44 + .165 * cos(a), 1.35, .66 + .165 * sin(a)), .013, 5) for a in np.arange(12) / 12 * 2 * pi]
    [K.tube('k', 'tin', [(s * .20, .30, .66), (s * .22, .32, .92), (s * .22, .42, 1.0)], [.045, .045, .06], 10) for s in (-1, 1)]; wheelrim(K, -.34, .84); axles(K)
one('kb_rim', rim)
for n, f in (('coffin', coffin), ('tub', tub), ('chair', chair)): one('kb_' + n, f)
# колёса: ось вдоль X, центр в нуле, внешняя сторона +X
def disk(K, m, r, x0, x1, n=20, bv=.02): K.at((0, 0, 0), pi / 2).slab('k', m, [(r * cos(a), r * sin(a)) for a in np.arange(n) / n * 2 * pi], x0, x1, bv, smooth=False); K.at()
def cart(K):
    R = .29; K.at((0, 0, 0), 0, 0, -pi / 2).lathe('k', 'wood', (0, -.055, 0), [(R - .05, 0), (R, .0), (R, .11), (R - .05, .11), (R - .05, 0)], 20, smooth=False).lathe('k', 'iron', (0, -.045, 0), [(R - .01, 0), (R + .015, 0), (R + .015, .09), (R - .01, .09), (R - .01, 0)], 20).lathe('k', 'gold', (0, -.09, 0), [(.0, 0), (.065, .0), (.075, .05), (.06, .16), (.035, .19), (0, .19)], 12); K.at(); [K.tube('k', 'woodlight', [(0, .05 * cos(a), .05 * sin(a)), (0, (R - .03) * cos(a), (R - .03) * sin(a))], .022, 6, False) for a in np.arange(8) / 8 * 2 * pi]
def pump(K):
    for i in range(10): a = i / 10 * 2 * pi; K.ball('k', 'pumpkin', (0, .135 * cos(a), .135 * sin(a)), (.13, .105 + .035 * abs(cos(a)), .105 + .035 * abs(sin(a))), 12)
    K.ball('k', 'pumpkin', (0, 0, 0), (.115, .14, .14), 12).tube('k', 'stem', [(.09, 0, 0), (.16, .01, 0), (.20, .05, .02)], [.045, .03, .022], 7)
def spool(K):
    K.at((0, 0, 0), 0, 0, -pi / 2).lathe('k', 'woodlight', (0, -.13, 0), [(0, 0), (.255, 0), (.265, .02), (.255, .05), (.17, .07), (.17, .19), (.255, .21), (.265, .24), (.255, .26), (.05, .26), (.04, .24), (0, .24)], 20, smooth=False); [K.lathe('k', 'thread', (0, -.055 + i * .022, 0), [(.16, 0), (.215, .003), (.222, .011), (.215, .019), (.16, .022)], 18) for i in range(5)]; K.at()
for n, f in (('cart', cart), ('pump', pump), ('spool', spool)): one('kw_' + n, f)
# крылья: крепятся над спинкой, ноль в месте крепления
def umb(K):
    n = 8; R = 1.15; K.tube('k', 'wood', [(0, 0, 0), (0, 1.0, 0)], .025, 8, False).ball('k', 'gold', (0, 1.06, 0), (.03, .07, .03), 8)
    for i in range(n):
        a, b = i / n * 2 * pi, (i + 1) / n * 2 * pi; P = []; q = 7
        for r in np.linspace(.0, 1, q):
            for t in np.linspace(0, 1, 5): an = a + (b - a) * t; sag = 1 - .16 * r * sin(pi * t); P.append((R * r * sag * cos(an), 1.0 - .42 * r ** 2.2, R * r * sag * sin(an)))
        F = [[i_ * 5 + j, i_ * 5 + j + 1, (i_ + 1) * 5 + j + 1, (i_ + 1) * 5 + j] for i_ in range(q - 1) for j in range(4)]; m = len(P); K.put('k', ('velvetp', 'cyel')[i % 2], P + [(x, y - .012, z) for x, y, z in P], F + [[m + k for k in f[::-1]] for f in F], True); K.tube('k', 'gold', [(R * r * cos(a), .985 - .42 * r ** 2.2, R * r * sin(a)) for r in np.linspace(0, 1, 6)], .012, 5).ball('k', 'gold', (R * cos(a), .575, R * sin(a)), .028, 6)
def bat(K):
    K.ball('k', 'batc', (0, .62, 0), (.13, .12, .22), 12).ball('k', 'batc', (0, .70, -.22), .13, 12); [K.lathe('k', 'batc', (s * .07, .79, -.22), [(.045, 0), (.02, .07), (0, .11)], 6).ball('k', 'gred', (s * .05, .72, -.33), .022, 7) for s in (-1, 1)]; K.tube('k', 'iron', [(0, 0, 0), (0, .55, 0)], .025, 7, False)
    for s in (-1, 1):
        T = [(s * .10, .66, -.05), (s * .62, .92, -.30), (s * 1.40, .74, -.10)]; E = [(s * 1.40, .74, -.10), (s * 1.12, .60, .36), (s * .72, .60, .46), (s * .34, .58, .40), (s * .08, .60, .20)]; K.tube('k', 'batc', T, [.05, .045, .015], 7); [K.tube('k', 'batc', [T[1], ((T[1][0] + e[0]) / 2, (T[1][1] + e[1]) / 2 + .05, (T[1][2] + e[2]) / 2), e], [.03, .02, .008], 6) for e in E[1:4]]
        A = np.array([T[0], *[T[1]] * 1, *E]); C = np.array(T[1]); V = [C]; F = []
        for a, b in zip(E[:-1], E[1:]):
            a, b = np.array(a), np.array(b); k = len(V); m = (a + b) / 2 * .80 + C * .20; V += [a, m, b]; F += [[0, k, k + 1], [0, k + 1, k + 2]]
        k = len(V); V += [np.array(T[0]), np.array(E[-1])]; F.append([0, k + 1, k]); n = len(V); K.put('k', 'velvetp', V + [v - np.array((0, .012, 0)) for v in V], F + [[n + i for i in f[::-1]] for f in F])
def sheet(K):
    n = 13; P = [];
    for i in range(n):
        for j in range(n): u, v = i / (n - 1) * 2 - 1, j / (n - 1) * 2 - 1; P.append((u * 1.12, .98 + .22 * (1 - u * u) * (1 - .4 * v) - .22 * abs(u) ** 3 + .035 * sin(v * 9 + u * 3), v * .72 + .1 * u * u))
    F = [[i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j] for i in range(n - 1) for j in range(n - 1)]; m = len(P); K.put('k', 'sheet', P + [(x, y - .012, z) for x, y, z in P], F + [[m + k for k in f[::-1]] for f in F], True)
    [K.ball('k', 'black', (s * .22, 1.19, -.42), (.09, .03, .12), 10) for s in (-1, 1)]; K.ball('k', 'black', (0, 1.20, -.12), (.13, .02, .07), 10); [K.tube('k', 'coir', [(0, 0, 0), (x, y, z)], .012, 5, False) for x, y, z in ((1.08, .77, .70), (-1.08, .77, .70), (1.08, .77, -.55), (-1.08, .77, -.55))]
for n, f in (('umb', umb), ('bat', bat), ('sheet', sheet)): one('kg_' + n, f)
# предметы
def skull(K, c=(0, .34, 0), s=1.):
    K.at(c, 0, 0, 0, s).ball('k', 'bone', (0, .06, .03), (.30, .28, .32), 18).ball('k', 'bone', (0, -.12, -.10), (.19, .14, .19), 14).box('k', 'bone', (0, -.25, -.12), (.26, .09, .22), .04); [K.ball('k', 'black', (q * .12, .02, -.225), (.085, .095, .08), 12).ball('k', 'ggreen', (q * .12, .02, -.285), .034, 8) for q in (-1, 1)]; K.ball('k', 'black', (0, -.10, -.27), (.03, .045, .03), 7); [K.box('k', 'ivory', (x, -.19, -.235), (.038, .07, .03), .008) for x in (-.09, -.045, 0, .045, .09)]; K.at()
one('it_skull', skull); one('it_skull3', lambda K: [skull(K, (.40 * sin(a), .30, .40 * cos(a)), .8) for a in np.arange(3) / 3 * 2 * pi])
def bati(K):
    K.ball('k', 'batc', (0, 0, 0), (.17, .16, .20), 14); [K.lathe('k', 'batc', (s * .09, .11, -.05), [(.06, 0), (.03, .10), (0, .16)], 7).ball('k', 'ivory', (s * .065, .04, -.165), (.05, .055, .03), 9).ball('k', 'black', (s * .06, .035, -.192), .022, 7).lathe('k', 'ivory', (s * .035, -.11, -.17), [(0, 0), (.012, .05), (0, .05)], 5) for s in (-1, 1)]
one('it_bat', bati)
def batw(K):   # одно крыло, машет вокруг Z
    T = [(0, 0, 0), (.26, .16, -.05), (.62, .02, .02)]; E = [T[2], (.46, -.10, .16), (.26, -.12, .20), (.06, -.10, .14)]; K.tube('k', 'batc', T, [.03, .025, .01], 6); V = [np.array(T[1])] + [np.array(e) for e in E] + [np.array(T[0])]; n = len(V); F = [[0, i, i + 1] for i in range(1, 4)] + [[0, 4, 5]]; K.put('k', 'velvetp', V + [v - np.array((0, .008, 0)) for v in V], F + [[n + i for i in f[::-1]] for f in F])
one('it_batw', batw)
def candle(K, c=(0, 0, 0), h=.34, r=.075): K.lathe('k', 'ivory', c, [(r, 0), (r, h * .92), (r * .8, h), (r * .3, h * .96), (0, h * .96)], 12); [K.ball('k', 'ivory', (c[0] + r * cos(a), c[1] + h * q, c[2] + r * sin(a)), (.018, .05, .018), 6) for a, q in ((.4, .82), (2.2, .75), (4.3, .8))]; K.tube('k', 'black', [(c[0], c[1] + h * .95, c[2]), (c[0], c[1] + h + .05, c[2])], .008, 5, False).ball('k', 'gwarm', (c[0], c[1] + h + .11, c[2]), (.036, .075, .036), 8)
def candle1(K): K.lathe('k', 'gold', (0, 0, 0), [(.17, 0), (.18, .02), (.10, .04), (.09, .09), (0, .09)], 16).tube('k', 'gold', ring((.22, .06, 0), .06, 'z', 13), .014, 6); candle(K, (0, .07, 0), .36)
def candle3(K):
    K.lathe('k', 'gold', (0, 0, 0), [(.17, 0), (.17, .03), (.05, .07), (.03, .16), (.05, .22), (.03, .30), (0, .30)], 14); [K.tube('k', 'gold', [(0, .20, 0), (s * .16, .16, 0), (s * .24, .26, 0), (s * .24, .32, 0)], .022, 7) for s in (-1, 1)]
    for x, y in ((0, .30), (-.24, .32), (.24, .32)): K.lathe('k', 'gold', (x, y, 0), [(.03, 0), (.075, .02), (.07, .04), (0, .04)], 10); candle(K, (x, y + .03, 0), .22, .045)
one('it_candle', candle1); one('it_candle3', candle3)
def piano(K):
    P = [(-.75, .60), (.75, .60), (.75, -.10), (.55, -.45), (.25, -.60), (-.05, -.95), (-.40, -1.05), (-.75, -.85)]; n = len(P)
    def lay(m, y0, y1, k=1., bv=.02): K.at((0, 0, 0), 0, pi / 2).slab('k', m, [(x * k, z * k) for x, z in P], -y0, -y1, bv); K.at()
    lay('black', .55, .84); lay('gold', .80, .86, .93); K.box('k', 'black', (0, .62, .72), (1.5, .16, .30), .02).box('k', 'ivory', (0, .715, .75), (1.36, .035, .20), .008); [K.box('k', 'black', (-.60 + i * .096, .742, .71), (.045, .03, .12), .006) for i in range(13) if i % 7 not in (2, 6)]
    K.at((-.75, .86, 0), 0, 0, .75); K.put('k', 'black', [(x + .75, y, z) for y in (0, .03) for x, z in P], [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]); K.at(); K.tube('k', 'gold', [(.55, .86, 0), (.30, 1.72, 0)], .015, 5, False)
    for x, z in ((-.62, .48), (.62, .48), (-.35, -.80)): K.lathe('k', 'black', (x, .08, z), [(.04, 0), (.06, .2), (.09, .44), (.10, .48), (0, .48)], 10).ball('k', 'gold', (x, .06, z), .06, 9)
one('it_piano', piano)
def jack(K, r=.30, lit=True):
    for i in range(9): a = i / 9 * 2 * pi; K.ball('k', 'pumpkin', (r * .45 * sin(a), r * .85, r * .45 * cos(a)), (r * .62, r * .82, r * .62), 12)
    K.tube('k', 'stem', [(0, r * 1.55, 0), (.01, r * 1.95, 0), (r * .3, r * 2.15, 0)], [r * .17, r * .12, r * .08], 7); z = -r * 1.02
    for s in (-1, 1): K.slab('k', 'gwarm', [(s * r * .22, r * .95), (s * r * .62, r * .95), (s * r * .42, r * 1.28)], z + .02, z - .01)
    K.slab('k', 'gwarm', [(-r * .6, r * .62), (-r * .38, r * .48), (-r * .25, r * .60), (0, r * .42), (r * .25, r * .60), (r * .38, r * .48), (r * .6, r * .62), (r * .30, r * .28), (0, r * .20), (-r * .30, r * .28)], z + .02, z - .01)
one('it_bomb', lambda K: (jack(K), K.tube('k', 'coir', [(.09, .64, 0), (.16, .72, .02), (.14, .82, .03)], .014, 5).ball('k', 'gwarm', (.14, .85, .03), .035, 7))); one('jack', lambda K: jack(K, .55))
def box_(K):
    b = .46; K.box('k', 'velvetp', (0, 0, 0), (b * 2, b * 2, b * 2), .05); [K.box('k', 'gold', (x * b, y * b, 0), (.10, .10, b * 2.06), .02).box('k', 'gold', (x * b, 0, y * b), (.10, b * 2.06, .10), .02).box('k', 'gold', (0, x * b, y * b), (b * 2.06, .10, .10), .02) for x in (-1, 1) for y in (-1, 1)]
    for yw, pt in ((0, 0), (pi / 2, 0), (pi, 0), (-pi / 2, 0), (0, pi / 2), (0, -pi / 2)): K.at((0, 0, 0), yw, pt).tube('k', 'gwhite', [(-.13, .12, b + .02), (-.09, .22, b + .02), (.05, .24, b + .02), (.13, .14, b + .02), (.09, .02, b + .02), (0, -.03, b + .02), (0, -.12, b + .02)], .035, 7).ball('k', 'gwhite', (0, -.23, b + .02), .045, 8)
    K.at()
one('it_box', box_)
def slime(K): K.ball('k', 'ggreen', (0, .02, 0), (.52, .10, .48), 18); [K.ball('k', 'ggreen', (x, .03, z), (r, r * .5, r), 10) for x, z, r in ((.45, .20, .17), (-.42, .28, .15), (-.35, -.36, .16), (.30, -.42, .13))]; [K.ball('k', 'ivory', (s * .13, .15, -.12), .085, 10).ball('k', 'black', (s * .13, .17, -.19), .038, 8) for s in (-1, 1)]
one('it_slime', slime)
def moon(K):   # полумесяц: толстый в середине, острый на концах
    A = np.linspace(-2.05, 2.05, 23); V = []
    for a in A:
        w = .19 * cos(a / 2.05 * pi / 2) ** .8 + .004; c = np.array((.05 - .30 * cos(a), .45 + .36 * sin(a))); n = np.array((-cos(a), sin(a) * .9))
        for q in np.arange(8) / 8 * 2 * pi: p = c + n * w * cos(q); V.append((p[0], p[1], w * .8 * sin(q)))
    K.put('k', 'gmoon', V, [[i * 8 + j, i * 8 + (j + 1) % 8, (i + 1) * 8 + (j + 1) % 8, (i + 1) * 8 + j] for i in range(22) for j in range(8)], True)
one('it_moon', moon)
def clock(K):
    K.at((0, .42, 0)).slab('k', 'wood', [(.42 * cos(a), .42 * sin(a)) for a in np.arange(24) / 24 * 2 * pi], .10, -.08, .03).slab('k', 'ivory', [(.34 * cos(a), .34 * sin(a)) for a in np.arange(24) / 24 * 2 * pi], -.07, -.10).tube('k', 'gold', ring((0, 0, -.10), .36, 'z', 25), .03, 7); [K.box('k', 'black', (.28 * sin(a), .28 * cos(a), -.105), (.03, .03, .02), .005) for a in np.arange(12) / 12 * 2 * pi]; K.box('k', 'black', (0, .11, -.115), (.035, .24, .012), .004).box('k', 'gred', (.0, .07, -.125), (.05, .16, .012), .004).ball('k', 'gold', (0, 0, -.12), .035, 8); [K.ball('k', 'gold', (s * .22, .44, 0), .12, 12) for s in (-1, 1)]; K.at()
one('it_clock', clock)
def web(K):
    for i in range(8): a = i / 8 * 2 * pi; K.tube('k', 'gwhite', [(0, .42, 0), (.42 * cos(a), .42 + .42 * sin(a), 0)], .010, 4, False); [K.tube('k', 'gwhite', [(r * cos(a), .42 + r * sin(a), 0), (r * .86 * cos(a + pi / 8), .42 + r * .86 * sin(a + pi / 8), 0), (r * cos(a + pi / 4), .42 + r * sin(a + pi / 4), 0)], .008, 4, False) for r in (.13, .25, .37)]
    K.ball('k', 'black', (.10, .34, -.05), (.09, .08, .07), 10).ball('k', 'black', (.10, .25, -.06), .05, 9); [K.ball('k', 'gred', (.10 + s * .02, .245, -.108), .012, 5) for s in (-1, 1)]; [K.tube('k', 'black', [(.10, .32, -.05), (.10 + s * .13, .38 - q * .06, -.10), (.10 + s * .20, .28 - q * .07, -.03)], .010, 4) for s in (-1, 1) for q in range(4)]
one('it_web', web)
def ghost(K):   # призрак-плащ
    n = 20; prof = [(.02, .92), (.16, .88), (.25, .74), (.27, .56), (.28, .36), (.34, .14), (.38, .02)]; V = [(r * (1 + (.10 * sin(j * 2 * pi / n * 6) if i > 4 else 0)) * cos(j / n * 2 * pi), y + (.05 * sin(j * 2 * pi / n * 6) if i == 6 else 0), r * sin(j / n * 2 * pi)) for i, (r, y) in enumerate(prof) for j in range(n)]; K.put('k', 'sheet', V, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(6) for j in range(n)] + [list(range(n)), list(range(6 * n, 7 * n))], True); [K.ball('k', 'black', (s * .09, .66, -.235), (.045, .065, .03), 9) for s in (-1, 1)]; K.ball('k', 'black', (0, .52, -.265), (.05, .06, .02), 9)
one('it_ghost', ghost)
def laugh(K):   # маска смеха
    K.ball('k', 'ivory', (0, .44, .04), (.34, .40, .20), 18).ball('k', 'gred', (0, .42, -.18), .075, 12); [K.ball('k', 'black', (s * .13, .54, -.115), (.06, .05, .05), 10).ball('k', 'cred', (s * .24, .36, -.09), (.055, .045, .05), 9).ball('k', ('cgreen', 'velvetp')[s > 0], (s * .34, .66, .06), .15, 12).ball('k', ('cgreen', 'velvetp')[s > 0], (s * .42, .48, .08), .12, 12) for s in (-1, 1)]
    K.slab('k', 'cred', [(.24 * cos(a), .32 + .15 * sin(a)) for a in np.linspace(pi, 2 * pi, 13)] , -.10, -.185, .01).slab('k', 'ivory', [(.18 * cos(a), .305 + .05 * sin(a)) for a in np.linspace(pi, 2 * pi, 9)], -.12, -.195)
one('it_laugh', laugh)
def wisp(K): K.ball('k', 'gblue', (0, 0, 0), (.13, .14, .13), 12).lathe('k', 'gblue', (0, .07, 0), [(.115, 0), (.07, .12), (.02, .24), (0, .27)], 10); [K.ball('k', 'black', (s * .045, .0, -.12), (.018, .030, .012), 6) for s in (-1, 1)]
one('it_wisp', wisp)

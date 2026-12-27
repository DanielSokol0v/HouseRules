# blender -b --factory-startup -P cellar.py -- ПАПКА [размер] [проб] : мрачный подвал, пять дверей с ужасами и лестница наверх
import sys, os; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); A = sys.argv[sys.argv.index('--') + 1:]
import numpy as np, bpy; from bake import bake, mats; from build import *
bpy.ops.wm.read_factory_settings(use_empty=True); B = Build({k: v['scale'] for k, v in mats(HERE).items()}); K = B.K; W, Z0, Z1, H = 6.5, -11., 8., 4.6
B.floor('bstone', -W, W, Z0, Z1); K.solid((0, -.5, 0), (16, 1, 24)); K.solid((0, H + .5, -2), (16, 1, 20)); [K.solid((s * (W + .5), H / 2, 0), (1, H, 24)) for s in (-1, 1)]; K.solid((0, H / 2, Z0 - .5), (16, H, 1)); [K.solid((q * 4.6, H / 2, Z1 + .5), (6.8, H, 1)) for q in (-1, 1)]; K.solid((0, 4.55, Z1 + .5), (2.6, .5, 1))
# сводчатый потолок на полуарках
n = 15; arc = [(x, 2.6 + (H - 2.6) * np.sqrt(max(0, 1 - (x / W) ** 2))) for x in W * np.sin(np.linspace(-pi / 2, pi / 2, n))]
for (x0, y0), (x1, y1) in zip(arc[:-1], arc[1:]): K.quad(R, 'bstone', (x0, y0, Z0), (x1, y1, Z0), (x1, y1, Z1), (x0, y0, Z1), ref=(0, 1, 0))
for s in (-1, 1): K.quad(R, 'bstone', (s * W, 0, Z0), (s * W, 0, Z1), (s * W, 2.6, Z1), (s * W, 2.6, Z0), ref=(0, 1, 0))
K.put(R, 'bstone', [(-W, 0, Z0), (W, 0, Z0)] + [(x, y, Z0) for x, y in arc[::-1]], [list(range(n + 2))], ref=(0, 1, 0))
top = lambda x: float(np.interp(x, [a[0] for a in arc], [a[1] for a in arc])); SW, SY, TOP, ZT, ZE = 1.15, 1.6, 7.0, 16.4, 16.9   # лестница: полуширина, низ, верх, где кончаются ступени и где стена холла
for q in (-1, 1): K.put(R, 'bstone', [(q * SW, 0, Z1)] + [(q * W, 0, Z1)] + [(x, y, Z1) for x, y in (arc[::-1] if q > 0 else arc) if q * x > SW] + [(q * SW, top(SW), Z1)], [list(range(3 + sum(q * x > SW for x, y in arc)))], ref=(0, 1, 0))
K.quad(R, 'bstone', (-SW, SY + 2.55, Z1), (SW, SY + 2.55, Z1), (SW, top(SW), Z1), (-SW, top(SW), Z1), ref=(0, 1, 0)); K.put(R, 'bstone', [(-SW, top(SW), Z1), (SW, top(SW), Z1)] + [(x, y, Z1) for x, y in arc[::-1] if abs(x) < SW], [list(range(2 + sum(abs(x) < SW for x, y in arc)))], ref=(0, 1, 0))
for z in (-8.6, -3.7, 1.2, 6.0):   # рёбра свода
    for (x0, y0), (x1, y1) in zip(arc[:-1], arc[1:]): K.put(R, 'brick', [(x0, y0 + .02, z - .28), (x1, y1 + .02, z - .28), (x1, y1 + .02, z + .28), (x0, y0 + .02, z + .28), (x0 * .955, y0 - .26, z - .28), (x1 * .955, y1 - .26, z - .28), (x1 * .955, y1 - .26, z + .28), (x0 * .955, y0 - .26, z + .28)], [[4, 5, 6, 7], [0, 1, 5, 4], [3, 2, 6, 7]])
    for s in (-1, 1): K.box(R, 'brick', (s * (W - .15), 1.2, z), (.36, 2.45, .60), .04, True).box(R, 'stone', (s * (W - .18), .14, z), (.50, .28, .74), .04).box(R, 'stone', (s * (W - .18), 2.42, z), (.52, .20, .74), .04)
def arch(w, h, n=10): r = w / 2; return [(-r, 0)] + [(r * np.cos(a), h - r * .8 + r * .8 * np.sin(a)) for a in np.linspace(pi, 0, n)] + [(r, 0)]
K.M0 = lambda yaw: np.array([[np.cos(yaw), 0, np.sin(yaw)], [0, 1, 0], [-np.sin(yaw), 0, np.cos(yaw)]])
def board(t, p, yaw, w=2.6, h=.74, tall=True):   # вывеска: три старые доски на цепях, буквы кровью рисует игра
    g = np.random.default_rng(len(t)); K.at(p, yaw)
    for i in range(3): K.at(np.array(p) + K.M0(yaw) @ np.array([g.normal(0, .02), (i - 1) * h / 3, g.normal(0, .004)]), yaw, 0, g.normal(0, .010)).box(P, 'cream', (0, 0, 0), (w + g.uniform(-.10, .06), h / 3 - .012, .055), .014)
    K.at(p, yaw); [K.box(P, 'iron', (q * w * .40, 0, .034), (.07, h + .05, .02), .006).ball(P, 'iron', (q * w * .40, y, .046), .018, 6) for q in (-1, 1) for y in (-.2, 0, .2)]
    [K.tube(P, 'iron', [(q * w * .40, h / 2 + .02, .03), (q * w * .40, h / 2 + .30, -.10), (q * w * .40, h / 2 + .34, -.34)] if tall else [(q * w * .40, h / 2 + .01, .0), (q * w * .40, h / 2 + (.42 if abs(p[2]) else 0), -.02)], .018, 6) for q in (-1, 1)]; K.at(); f = K.M0(yaw) @ np.array([0, 0, 1.]); B.I['signs'].append(dict(t=t, pos=[float(v) for v in np.array(p) + f * .036], yaw=float(yaw), w=w - .25, h=h, blood=True))
    B.lamp(np.array(p) + f * .8 + [0, .35, 0], 'ffd0a0', 30, 8, .08)
def door(id, pos, yaw, col, shut):   # кованая дверь в каменной арке; закрытые режимы заколочены
    K.at(pos, yaw); o, i = arch(2.0, 2.75, 12), arch(1.35, 2.35, 12)
    for j, (a, b, c, d) in enumerate(zip(o[:-1], o[1:], i[:-1], i[1:])): K.put(P, 'stone' if j % 2 else 'bstone', [(*a, 0), (*b, 0), (*d, 0), (*c, 0), (*a, .30), (*b, .30), (*d, .30), (*c, .30)], [[4, 5, 6, 7], [0, 1, 5, 4], [3, 2, 6, 7]])
    K.slab(P, 'dark', i, 0, .012); D = 'dl_' + id; K.slab(D, 'dwood', i, .04, .13, .01); [K.box(D, 'dark', (x, 1.1, .135), (.018, 2.1, .01), .002) for x in (-.40, -.13, .14, .41)]
    for y in (.42, 1.15, 1.92): K.box(D, 'iron', (0, y, .145), (1.30, .13, .035), .012); [K.ball(D, 'iron', (x, y, .165), .028, 8) for x in np.linspace(-.56, .56, 6)]
    K.box(D, 'dark', (0, 1.55, .14), (.40, .30, .03), .01); [K.tube(D, 'iron', [(x, 1.40, .165), (x, 1.70, .165)], .014, 6) for x in (-.12, -.04, .04, .12)]; K.tube(D, 'iron', [(.44 + .075 * np.cos(t), 1.0 + .09 * np.sin(t), .19) for t in np.linspace(0, 2 * pi, 13)], .016, 6).ball(D, 'iron', (.44, 1.09, .165), .035, 8)
    if shut:
        for y, a, w in ((.75, .22, 1.9), (1.35, -.30, 1.95), (1.85, .12, 1.8)): K.at(np.array(pos) + K.M @ np.array([0, y, .36]), yaw, 0, a).box(P, 'woodlight', (0, 0, 0), (w, .20, .05), .015); [K.ball(P, 'iron', (q * (w / 2 - .12), dy, .03), .018, 6) for q in (-1, 1) for dy in (-.04, .04)]; K.at(pos, yaw)
    B.I['doors'].append(dict(id=id, pos=list(map(float, pos)), yaw=float(yaw), big=1., color=col, shut=shut)); f = np.array(pos) + K.M @ np.array([0, 2.2, .9]); K.at(); B.lamp(f, col, 7 if shut else 30, 12 if shut else 40, .15); board('? ? ?' if shut else NAMES[id], np.array(pos) + K.M0(yaw) @ np.array([0, 3.12 if id == 'decoy' else 2.98, .34 if id == 'decoy' else 1.02]), yaw, tall=id == 'decoy')
OPEN = ('b2', 'b3'); NAMES = dict(decoy='ПОДМЕНА', b2='МАНЬЯК', b3='ПОМЕСТЬЕ')   # какие двери уже не заколочены
door('decoy', (0, 0, Z0), 0, 'ff3040', False); [door(k, (s * W, 0, z), -s * pi / 2, c, k not in OPEN) for k, s, z, c in (('b2', -1, -1.2, '7a50ff'), ('b3', 1, -1.2, '30ff90'), ('b4', -1, -6.2, 'ff9030'), ('b5', 1, -6.2, '50a0ff'))]
# лестница в холл: спускаются ногами
NS = 24; dz, dy = (ZT - Z1) / NS, (TOP - SY) / NS; hgt = lambda z: SY + (TOP - SY) * np.clip((z - Z1) / (ZT - Z1), 0, 1); rg = np.random.default_rng(5)
for i in range(NS): K.box(R, 'stone', (rg.normal(0, .006), SY + dy * (i + .5) - .10, Z1 + dz * (i + .5) + .015), (SW * 2, dy + .20, dz + .03), .022)
K.box(R, 'stone', (0, TOP - .10, (ZT + ZE) / 2), (SW * 2, .20, ZE - ZT), .01); K.col.append((np.array([(-SW, SY, Z1), (SW, SY, Z1), (SW, TOP, ZT), (-SW, TOP, ZT)], float), [(0, 1, 2, 3)])); K.solid((0, TOP - .5, ZE + .3), (2.3, 1, 1.6))
zs = [Z1, 9.4, 10.8, 12.2, 13.6, 15.0, ZT, ZE]; vh = [(-SW, 1.95)] + [(SW * np.sin(t), 1.95 + .62 * np.cos(t)) for t in np.linspace(-pi / 2, pi / 2, 9)][1:-1] + [(SW, 1.95)]
for a, b in zip(zs[:-1], zs[1:]):
    m = (a + b) / 2; ref = (0, hgt(m) + 1.2, m)
    for q in (-1, 1): K.quad(R, 'bstone', (q * SW, hgt(a) - .3, a), (q * SW, hgt(b) - .3, b), (q * SW, hgt(b) + 1.95, b), (q * SW, hgt(a) + 1.95, a), ref=ref)
    for (x0, y0), (x1, y1) in zip(vh[:-1], vh[1:]): K.quad(R, 'brick', (x0, y0 + hgt(a), a), (x1, y1 + hgt(a), a), (x1, y1 + hgt(b), b), (x0, y0 + hgt(b), b), ref=ref)
for (x0, y0), (x1, y1) in zip(vh[:-1], vh[1:]): K.quad(R, 'brick', (x0, y0 + TOP, ZE - .01), (x1, y1 + TOP, ZE - .01), (x1, TOP + 3.3, ZE - .01), (x0, TOP + 3.3, ZE - .01), ref=(0, 9, 40))   # над сводом до арки холла
for q in (-1, 1): K.col.append((np.array([(q * SW, 0, Z1), (q * SW, 4, ZE), (q * SW, 10, ZE), (q * SW, 5, Z1)], float), [(0, 1, 2, 3)]))
K.col.append((np.array([(-SW, SY + 2.6, Z1), (SW, SY + 2.6, Z1), (SW, TOP + 2.6, ZT), (-SW, TOP + 2.6, ZT)], float), [(0, 1, 2, 3)]))
for z in (9.4, 12.2, 15.0):   # кирпичные рёбра свода
    for (x0, y0), (x1, y1) in zip(vh[:-1], vh[1:]):
        y0, y1 = y0 + hgt(z), y1 + hgt(z); c = hgt(z) + 1.6; f = lambda x, y: (x * .90, c + (y - c) * .86); (u0, v0), (u1, v1) = f(x0, y0), f(x1, y1); K.put(R, 'stone', [(x0, y0, z - .16), (x1, y1, z - .16), (x1, y1, z + .16), (x0, y0, z + .16), (u0, v0, z - .16), (u1, v1, z - .16), (u1, v1, z + .16), (u0, v0, z + .16)], [[4, 5, 6, 7], [0, 1, 5, 4], [3, 2, 6, 7]], ref=None)
    for q in (-1, 1): K.box(R, 'stone', (q * (SW - .06), hgt(z) + .85, z), (.13, 2.2, .32), .03)
for q in (-1, 1): K.tube(P, 'iron', [(q * (SW - .13), hgt(z) + .86, z) for z in np.linspace(Z1 + .15, ZT, 9)], .026, 8); [K.tube(P, 'iron', [(q * (SW - .13), hgt(z) + .86, z), (q * (SW - .02), hgt(z) + .78, z)], .016, 6) for z in (8.6, 10.6, 13.0, 15.7)]
for z, q in ((10.1, -1), (12.9, 1), (15.7, -1)): B.sconce((q * (SW - .01), hgt(z) + 1.32, z), -q * pi / 2, 20, 6, 'iron')
for q in (-1, 1): K.box(P, 'stone', (q * (SW + .14), SY + 1.02, Z1 - .10), (.34, 2.04 + 1.2, .34), .05); B.sconce((q * 2.1, 2.55, Z1), pi, 26, 8, 'iron')
B.ramp(-1.45, 1.45, 4.6, 8.0, 1.6, 'z', 1, 9, 'stone'); K.solid((0, .8, 8.4), (2.9, 1.6, .8)); [K.box(R, 'brick', (s * 1.62, .95, 6.3), (.34, 1.9, 3.4), .04, True) for s in (-1, 1)]; [K.box(R, 'stone', (s * 1.62, 1.95, 6.3), (.46, .12, 3.5), .03) for s in (-1, 1)]
for s_ in (-1, 1): K.box(R, 'stone', (s_ * 1.62, 1.0, 4.55), (.52, 2.0, .52), .05).box(R, 'stone', (s_ * 1.62, 2.06, 4.55), (.62, .14, .62), .03); K.at((s_ * 1.62, 2.12, 4.55), pi).ball(P, 'cream', (0, .20, 0), (.17, .17, .18), 16).box(P, 'cream', (0, .07, .05), (.17, .12, .15), .03).ball(P, 'dark', (-.065, .20, .155), (.045, .05, .03), 8).ball(P, 'dark', (.065, .20, .155), (.045, .05, .03), 8).at()
B.lamp((0, 3.6, 7.0), 'ffb060', 26, 10, .1)
# печь с огнём
K.at((-W, 0, 3.6), pi / 2).box(P, 'brick', (0, .75, .45), (1.9, 1.5, .9), .04, True).box(P, 'iron', (0, .78, .92), (1.0, .86, .06), .04).box(P, 'dark', (0, .78, .955), (.80, .62, .02), .01).box(P, 'stone', (0, 1.56, .45), (2.1, .14, 1.05), .03).tube(P, 'iron', [(0, 1.6, .4), (0, 3.0, .4), (0, 3.6, .1)], .17, 14); [K.tube(P, 'iron', [(x, .47, .98), (x, 1.09, .98)], .018, 6) for x in np.linspace(-.32, .32, 6)]; [K.lathe(P, 'fire', (x, .50, .955), [(0, 0), (.07, .05), (.08, .14), (.03, h * .8), (0, h)], 9, squash=.3) for x, h in ((-.24, .34), (-.08, .46), (.10, .40), (.26, .30))]; K.at(); B.I['fires'] = [[-W + 1.0, .8, 3.6]]; B.lamp((-W + 1.35, .85, 3.6), 'ff6a20', 95, 55, .25)
# вещи: бочки, ящики, полки с банками, клетка, цепи, трубы, паровой котёл, кукла в кресле
for p, k in (((-5.7, 0, .75), 1.), ((-5.75, 0, -2.95), 1.1), ((5.75, 0, 2.6), 1.05), ((5.1, 0, 3.1), .9), ((5.8, 0, -8.1), 1.)): B.barrel(p, k)
for p, z, a in (((5.6, 0, 5.4), (.95, .8, .9), .15), ((5.55, .8, 5.45), (.65, .55, .6), .5), ((4.7, 0, 6.4), (.7, .6, .7), -.3), ((-5.6, 0, -9.7), (.95, .85, .9), .1), ((-4.6, 0, -10.1), (.7, .6, .7), .6)): B.crate(p, z, a)
K.at((W, 0, .3 + .9), -pi / 2)
K.at((4.9, 0, -10.2), -.5).lathe(P, 'iron', (0, 0, 0), [(.62, 0), (.62, .07), (0, .07)], 20).lathe(P, 'iron', (0, 2.05, 0), [(.62, 0), (.60, .08), (.10, .38), (.06, .5), (0, .5)], 20).solid((0, 1, 0), (1.2, 2, 1.2)); [K.tube(P, 'iron', [(.58 * np.cos(a), .06, .58 * np.sin(a)), (.58 * np.cos(a), 2.07, .58 * np.sin(a))], .020, 6) for a in np.arange(14) / 14 * 2 * pi]; K.tube(P, 'iron', ring((0, 1.05, 0), .585, 25, 'y'), .025, 6).ball(P, 'cream', (.1, .20, .1), (.15, .14, .16), 14).ball(P, 'dark', (.05, .21, .235), (.035, .04, .03), 8).ball(P, 'dark', (.15, .21, .235), (.035, .04, .03), 8); [K.tube(P, 'cream', [(-.3 + i * .09, .10, -.1 - .05 * i), (-.05 + i * .06, .11, -.25 + .04 * i)], .02, 6) for i in range(4)]; K.at()
for x, z, L_ in ((-2.6, -5.9, 1.5), (2.4, -8.0, 1.9), (3.0, -.9, 1.3), (-3.2, 2.4, 1.1)):   # цепи с крюками
    top = np.interp(x, [a[0] for a in arc], [a[1] for a in arc]); [K.at((x, top - .06 - i * .085, z), i % 2 * pi / 2).tube(P, 'iron', [(.026 * np.cos(t), .055 * np.sin(t), 0) for t in np.linspace(0, 2 * pi, 9)], .009, 4) for i in range(int(L_ / .085))]; K.at((x, top - L_ - .06, z)).tube(P, 'iron', [(0, .06, 0), (0, -.06, 0), (.07, -.13, 0), (.13, -.05, 0)], [.016, .016, .015, .004], 6).at()
for s, y, r in ((1, 2.75, .10), (1, 3.05, .06), (-1, 2.9, .08)):
    x = s * (W - .30 - (y - 2.6) * .55); K.tube(P, 'iron', [(x, y, Z0 + .05), (x, y, Z1 - .05)], r, 10); [K.lathe(P, 'steel', (0, 0, 0), [(r, 0)], 3) if 0 else K.tube(P, 'steel', [(x, y, z - .05), (x, y, z + .05)], r + .025, 12) for z in (-9.6, -4.9, -.1, 4.7)]
K.at((3.2, 0, 7.55), pi).box(P, 'wood', (0, 1.0, .18), (1.9, 2.0, .36), .03, True); [K.box(P, 'dark', (0, .42 + i * .56, .30), (1.74, .46, .16), .01) for i in range(3)]; [K.lathe(P, m, (x, .20 + i * .56, .30), [(0, 0), (.075, 0), (.08, .05), (.08, .22), (.05, .27), (.055, .31), (0, .31)], 12) for i in range(3) for x, m in zip(np.linspace(-.72, .72, 7), np.roll(['green', 'cream', 'pot', 'teal', 'cream', 'red', 'green'], i * 2))]; K.at()
K.at((-3.9, 0, 6.9), pi - .6); K.lathe(P, 'woodlight', (0, 0, 0), [(0, 0)] * 2 + [(.01, .01)], 6) if 0 else None; B.chair(K.T, pi - .7); K.at((-3.9, .42, 6.9), pi - .7).ball(P, 'cream', (0, .16, .0), (.14, .17, .11), 14).ball(P, 'cream', (0, .42, .02), (.15, .15, .14), 16).ball(P, 'dark', (-.055, .44, .15), .026, 8).ball(P, 'dark', (.055, .44, .15), .026, 8).tube(P, 'red', [(-.07, .36, .145), (0, .335, .155), (.07, .36, .145)], .010, 5).lathe(P, 'red', (0, .54, 0), [(.16, 0), (.12, .06), (.03, .24), (0, .26)], 12); [K.tube(P, 'cream', [(s * .12, .24, .02), (s * .2, .10, .1), (s * .15, .02, .2)], .038, 8).tube(P, 'cream', [(s * .07, .05, .06), (s * .08, .03, .24), (s * .08, -.18, .27)], .048, 8) for s in (-1, 1)]; K.at()
for z in (-8.6, -3.7, 1.2):
    for s in (-1, 1): B.sconce((s * (W - .33), 1.85, z), -s * pi / 2, 24, 4, 'iron')
B.hang(0, 2.75, -2.4, 4.4, 42, 'dark', 'ffb878', 8); B.hang(0, 2.85, -8.0, 4.4, 18, 'dark', 'ff7060', 10); B.floor('puddle', -1.9, .5, -5.4, -3.6, .006); B.floor('puddle', 2.0, 3.6, 1.8, 3.4, .006)
OUT = os.path.abspath(A[0]).replace(chr(92), '/'); bake('cellar', K, B.L, B.I, OUT, HERE, int(A[1]), int(A[2]), [q for q in sorted(K.g) if q[:3] == 'dl_'], 2.6)

# manor_kit.py: мебель и мелочи поместья. Все функции: (B, точка, поворот, ...)
import numpy as np
from build import *
arch = lambda w, h, n=12: [(-w / 2, 0)] + [(-w / 2 * np.cos(a), h - w * .32 + w * .32 * np.sin(a)) for a in np.linspace(0, pi, n)] + [(w / 2, 0)]
def window(B, p, yaw, w=1.3, h=1.7, cur='velvetr', moon=70):   # p: середина подоконника
    K = B.K; K.at(p, yaw); a = arch(w, h); K.slab(P, 'window', a, 0, .03); o = arch(w + .30, h + .17)
    for q, r, c, d in zip(o[:-1], o[1:], a[:-1], a[1:]): K.put(P, 'wood', [(*q, 0), (*r, 0), (*d, 0), (*c, 0), (*q, .14), (*r, .14), (*d, .14), (*c, .14)], [[4, 5, 6, 7], [0, 1, 5, 4], [3, 7, 6, 2], [3, 2, 1, 0]])
    K.box(P, 'wood', (0, h / 2, .05), (.06, h, .07), .015).box(P, 'wood', (0, h * .5, .05), (w, .05, .07), .015).box(P, 'wood', (0, -.06, .12), (w + .4, .12, .30), .03); [K.lathe(P, cur, (s * (w / 2 + .20), -.55, .16), [(.05, 0), (.16, .05), (.11, .55), (.07, .85), (.14, 1.3), (.19, h + .60), (.05, h + .64)], 9, squash=.6) for s in (-1, 1)] if cur else None
    if cur: K.tube(P, 'gold', [(-w / 2 - .5, h + .14, .18), (w / 2 + .5, h + .14, .18)], .030, 7)
    q = K.T + K.M @ np.array([0, h * .55, .40]); d = K.M @ np.array([0, -.45, 1.]); K.at(); B.L.append(('area', tuple(q), ('6a80c8', '7f9cff'), moon * .35, moon, (w, h, tuple(d)))); B.I.setdefault('windows', []).append([*map(float, q), float(yaw)])
def canvas(B, k, x, y, z, w, h):
    m = max(w, h); u, v = .5 * w / m * .96, .5 * h / m * .96; c = ((k % 4) + .5, (1 - k // 4) + .5); B.K.put(P, 'canvas', [(x - w / 2, y - h / 2, z), (x + w / 2, y - h / 2, z), (x + w / 2, y + h / 2, z), (x - w / 2, y + h / 2, z)], [[0, 1, 2, 3]], False, [((c[0] + a * u) / 4, (c[1] + b * v) / 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], B.K.M @ np.array([x, y, z + 5.]) + B.K.T)
def book(B, w, h, y, k):
    a = np.linspace(-1, 1, 7); X = np.r_[-1, a, 1] * w / 2; Z = np.r_[-.11, .108 + .018 * np.sqrt(np.clip(1 - a * a, 0, 1)), -.11]; U = np.r_[.02, .5 + a * .46, .98]; n = len(X); V = [(x, yy, z) for yy in (y, y + h) for x, z in zip(X, Z)]; B.K.put(P, 'books', V, [[i, i + 1, n + i + 1, n + i] for i in range(n - 1)], True, [((k + u) / 16, v) for v in (.02, .98) for u in U])
def bookcase(B, p, yaw, w=2.4, rows=5, seed=1, gap=.10, grp=P):
    K = B.K; g = np.random.default_rng(seed); H = .30 + rows * .52; K.at(p, yaw); K.box(P, 'wood', (0, H / 2, .20), (w, H, .40), .03, True).box(P, 'wood', (0, H + .05, .22), (w + .16, .12, .50), .04).box(P, 'wood', (0, .08, .22), (w + .08, .16, .48), .03); M, T = K.M, np.array(p, float)
    for i in range(rows): K.at(p, yaw).box(P, 'dark', (0, .46 + i * .52, .35), (w - .20, .44, .13), .006)
    for i in range(rows):
        x = -w / 2 + .14
        while x < w / 2 - .22:
            bw = g.uniform(.06, .13); h = g.uniform(.28, .40)
            if g.random() < gap: x += g.uniform(.1, .3); continue
            K.at(T + M @ np.array([x + bw / 2, 0, .36]), yaw, 0, g.normal(0, .035)).box(P, 'page', (0, .25 + i * .52 + h / 2, -.012), (bw * .88, h - .02, .20), .004); book(B, bw * .92, h, .25 + i * .52, int(g.integers(16))); x += bw
    K.at()
def sofa(B, p, yaw, w, m='green'):
    K = B.K; K.at(p, yaw).box(P, m, (0, .28, 0), (w, .30, .85), .09, True).box(P, m, (0, .66, -.36), (w, .75, .26), .12, True).box(P, 'sofa', (0, .46, .06), (w - .5, .14, .68), .06); [K.box(P, m, (s * (w / 2 - .06), .46, .02), (.26, .52, .86), .12, True) for s in (-1, 1)]; [K.lathe(P, 'gold', (x, 0, z), [(.03, 0), (.05, .14)], 8) for x in (-w / 2 + .1, w / 2 - .1) for z in (-.36, .34)]; K.at()
def covered(B, p, yaw, w, d, h, back=0.):   # мебель под простынёй, складки до пола
    K = B.K; g = B.g; n = 13; m = 9; V = []; ph = g.uniform(0, 6)
    for j in range(m):
        for i in range(n):
            u, v = i / (n - 1) * 2 - 1, j / (m - 1) * 2 - 1; e = max(abs(u), abs(v)); y = h * (1 - np.clip((e - .72) / .28, 0, 1) ** 1.3) + (back * np.clip((-v - .1) * 1.6, 0, 1) * (1 - np.clip((abs(u) - .72) / .28, 0, 1) ** 1.3) if back else 0) * (1 if e < .99 else 0); f = 1 + (.05 * np.sin(i * 2.3 + ph) + .05 * np.sin(j * 3.1 + ph)) * (e > .85); V.append((u * w / 2 * f * (1.08 if e > .95 else 1), max(y, .015) - .02 * np.cos(u * 5 + v * 4), v * d / 2 * f * (1.08 if e > .95 else 1)))
    K.at(p, yaw).put(P, 'sheet', V, [[j * n + i, (j + 1) * n + i, (j + 1) * n + i + 1, j * n + i + 1] for j in range(m - 1) for i in range(n - 1)], True, None, 'keep').solid((0, h / 2, 0), (w * .9, h, d * .9)).at()
def armor(B, p, yaw):
    K = B.K; K.at(p, yaw).lathe(P, 'stone', (0, 0, 0), [(.42, 0), (.42, .14), (.36, .18), (0, .18)], 12).solid((0, .8, 0), (.6, 1.6, .5)); [K.lathe(P, 'steel', (s * .13, .18, 0), [(.12, 0), (.09, .10), (.075, .20), (.10, .26), (.115, .30), (.085, .36), (.11, .55)], 16).ball(P, 'steel', (s * .13, .22, .09), (.09, .07, .16)).ball(P, 'steel', (s * .32, 1.08, 0), (.145, .11, .14), 18).ball(P, 'steel', (s * .30, .64, .18), (.07, .065, .07), 14).tube(P, 'steel', [(s * .33, 1.04, 0), (s * .38, .82, .05), (s * .30, .66, .18)], [.07, .065, .07], 8) for s in (-1, 1)]
    K.lathe(P, 'steel', (0, .70, 0), [(.24, -.06), (.21, .0), (.165, .10), (.17, .13), (.25, .27), (.275, .34), (.25, .45), (.10, .52), (.10, .60)], 22).ball(P, 'steel', (0, 1.42, 0), (.20, .24, .21), 24).box(P, 'steel', (0, 1.50, .195), (.05, .26, .07), .02).box(P, 'gold', (0, 1.27, .0), (.30, .035, .32), .015).box(P, 'dark', (0, 1.43, .19), (.26, .045, .06), .01).tube(P, 'woodlight', [(.30, .18, .22), (.30, 2.05, .22)], .024, 7).slab(P, 'steel', [(.30, 2.42), (.38, 2.10), (.30, 2.0), (.22, 2.10)], .20, .24).at()
def plant(B, p, k=1., n=15, leaf='leaf', dead=False):
    K = B.K; g = B.g; K.at(p, g.uniform(0, 6), scale=k).lathe(P, 'pot', (0, 0, 0), [(.20, 0), (.26, .28), (.31, .40), (.31, .46), (.25, .46), (.24, .40), (0, .40)], 12).solid((0, .4, 0), (.45, .8, .45)).lathe(P, 'bark', (0, .40, 0), [(0, 0), (.24, .0), (.23, .015), (0, .03)], 12)
    for i in range(n):
        a = i * 2.4; hh = .55 + .13 * (i % 5); L = .42 + .05 * (i % 4); wd = .115 + .015 * (i % 3); d = np.array([np.cos(a), 0, np.sin(a)]); sd = np.array([-np.sin(a), 0, np.cos(a)]); b0 = np.array([0, .42, 0]) + d * .05; b1 = b0 + d * .10 + (0, hh * .62, 0); K.tube(P, 'pine', [b0, (b0 + b1) / 2 + d * .01, b1], [.012, .010, .007], 5); V, U = [], []
        for q in range(8): t = q / 7; c = b1 + d * L * t + np.array((0, .34 * L * np.sin(t * 2.2) - (1.3 if dead else .75) * L * t * t, 0)); w_ = wd * np.sin(np.pi * min(1, .06 + t * .94)) ** .75 * (1 - .25 * t) + .002; V += [c - sd * w_ + (0, w_ * .35, 0), c, c + sd * w_ + (0, w_ * .35, 0)]; U += [(.5 - .48 * w_ / wd, t), (.5, t), (.5 + .48 * w_ / wd, t)]
        F_ = [[q * 3 + j, q * 3 + j + 1, q * 3 + j + 4, q * 3 + j + 3] for q in range(7) for j in (0, 1)]; V = np.array(V); up = np.array([0, .004, 0]); q_ = V * K.S @ K.M.T + K.T
        for x0, x1, z0, z1 in getattr(B, 'lim', []):   # листья упираются в стену, а не проходят сквозь неё
            if x0 < p[0] < x1 and z0 < p[2] < z1: q_[:, 0] = np.clip(q_[:, 0], x0 + .19, x1 - .19); q_[:, 2] = np.clip(q_[:, 2], z0 + .19, z1 - .19); V = (q_ - K.T) @ K.M / K.S; break
        K.put(P, leaf, np.r_[V, V - up], [f[::-1] for f in F_] + [[24 + i_ for i_ in f] for f in F_], True, U + U, 'keep')
    K.at()
def fireplace(B, p, yaw, k=0, fire=True):
    K = B.K; K.at(p, yaw); [K.box(P, 'stone', (s * 1.0, .75, .28), (.42, 1.5, .56), .06, True) for s in (-1, 1)]; K.box(P, 'stone', (0, 1.36, .28), (1.7, .30, .54), .05).box(P, 'wood', (0, 1.60, .34), (2.7, .16, .74), .05, True).box(P, 'dark', (0, .65, .06), (1.6, 1.3, .10), .01).box(P, 'stone', (0, .05, .66), (2.5, .10, .9), .03).solid((0, .7, .25), (2, 1.4, .45)); [K.tube(P, 'bark', [(-.42, .15 + .11 * i, .32 + .06 * (i % 2)), (.42, .18 + .10 * i, .28 + .08 * (i % 3))], .07, 8) for i in range(3)]
    q = K.T + K.M @ np.array([0, .60, .40]); r = K.T + K.M @ np.array([0, .65, .95]); [K.lathe(P, 'gold', (s * 1.0, 1.68, .38), [(.09, 0), (.04, .05), (.11, .20), (.08, .32), (.10, .37), (0, .37)], 12) for s in (-1, 1)]
    for x in np.arange(7) * .09 - .27: K.tube(P, 'iron', [(x * 2.4, .10, .52), (x * 2.4, .42, .52)], .012, 5)
    K.tube(P, 'iron', [(-.70, .42, .52), (.70, .42, .52)], .016, 5); K.at(); B.picture(tuple(np.array(p) + R3_(yaw) @ np.array([0, 2.35 + 0, .02])), yaw, 1.05, 1.05, .03, k)
    if fire: B.I.setdefault('fires', []).append([float(v) for v in q]); B.lamp(tuple(r), 'ff8a3a', 90, 70, .25)
from kit import R3 as R3_
def gclock(B, p, yaw):   # напольные часы
    K = B.K; K.at(p, yaw).box(P, 'wood', (0, .30, .24), (.72, .60, .46), .05, True).box(P, 'wood', (0, 1.15, .24), (.50, 1.2, .38), .04, True).box(P, 'wood', (0, 2.02, .24), (.70, .66, .44), .06).slab(P, 'wood', [(-.38, 2.33), (.38, 2.33), (0, 2.62)], .04, .46, .03).slab(P, 'cream', circ(.25, 24, (0, 2.02)), .46, .485).tube(P, 'gold', ring((0, 2.02, .485), .26, 25), .022, 6).box(P, 'dark', (0, 2.09, .50), (.022, .17, .015), .004).box(P, 'dark', (.06, 2.0, .50), (.13, .022, .015), .004).box(P, 'dark', (0, 1.15, .42), (.32, .98, .03), .01).tube(P, 'gold', [(0, 1.55, .45), (.05, .98, .45)], .011, 5).ball(P, 'gold', (.05, .92, .46), (.08, .08, .025)).at()
def piano(B, p, yaw):
    K = B.K; K.at(p, yaw).box(P, 'dark', (0, .62, .25), (1.7, 1.24, .48), .06, True).box(P, 'dark', (0, .70, .62), (1.7, .14, .38), .04, True).box(P, 'ivory', (0, .780, .64), (1.5, .025, .27), .006).box(P, 'wood', (0, 1.27, .27), (1.8, .06, .58), .02); [K.box(P, 'black', (-.70 + i * .0745, .802, .59), (.034, .03, .15), .006) for i in range(20) if i % 7 not in (2, 6)]; [K.box(P, 'dark', (-.72 + i * .107, .7935, .64), (.004, .002, .27), .0005) for i in range(15)]
    [K.lathe(P, 'dark', (s * .78, 0, .72), [(.05, 0), (.03, .1), (.055, .3), (.04, .5), (.06, .63)], 10) for s in (-1, 1)]; K.box(P, 'wood', (0, 1.02, .52), (.72, .34, .03), .01).box(P, 'red', (0, .38, 1.15), (.8, .10, .36), .04).solid((0, .22, 1.15), (.8, .45, .36)); [K.box(P, 'wood', (x, .17, 1.15 + z), (.05, .34, .05), .01) for x in (-.33, .33) for z in (-.12, .12)]; [K.lathe(P, 'gold', (s * .70, 1.30, .28), [(.09, 0), (.03, .04), (.03, .20), (.07, .24), (0, .24)], 10).lathe(P, 'wax', (s * .70, 1.54, .28), [(.028, 0), (.028, .12), (0, .125)], 8) for s in (-1, 1)]; B.flame((-.70, 1.67, .28), 1.1); q = K.T + K.M @ np.array([-.7, 1.95, .5]); K.at(); B.lamp(tuple(q), 'ffa050', 26, 20, .08, 'ff9a50')
def bed(B, p, yaw, w=1.7, l=2.3, m='velvetr', post=True, h=2.3):
    K = B.K; K.at(p, yaw).box(P, 'wood', (0, .24, l / 2), (w, .30, l), .04).box(P, 'cream', (0, .46, l / 2), (w - .08, .22, l - .08), .08).box(P, m, (0, .52, l * .62), (w + .06, .22, l * .74), .09).box(P, 'wood', (0, .75, .05), (w + .1, 1.25, .10), .04).box(P, 'wood', (0, .42, l), (w + .1, .62, .09), .04).solid((0, .35, l / 2), (w, .7, l)); [K.box(P, 'sheet', (s * w * .23, .64, .36), (w * .40, .17, .38), .07) for s in (-1, 1)]
    if post:
        [K.lathe(P, 'wood', (s * w / 2, 0, z), [(.06, 0), (.045, .3), (.06, .7), (.035, 1.2), (.05, h - .1), (.07, h), (0, h + .08)], 10) for s in (-1, 1) for z in (.05, l)]; [K.box(P, 'wood', (0, h, z), (w, .07, .07), .02) for z in (.05, l)]; [K.box(P, 'wood', (s * w / 2, h, l / 2), (.07, .07, l), .02) for s in (-1, 1)]
        V = [(x * w / 2, h + .02 - .12 * (1 - abs(x)) * np.sin(z * pi) , .05 + z * (l - .05)) for z in np.linspace(0, 1, 7) for x in np.linspace(-1, 1, 9)]; F = [[r * 9 + i, r * 9 + i + 1, r * 9 + i + 10, r * 9 + i + 9] for r in range(6) for i in range(8)]; K.put(P, m, V + [(a, b - .015, c) for a, b, c in V], [f[::-1] for f in F] + [[63 + q for q in f] for f in F], True, None, 'keep')
        for s in (-1, 1): K.lathe(P, m, (s * w / 2, .12, .16), [(.03, 0), (.15, .04), (.08, .9), (.13, 1.5), (.16, h - .15), (.02, h - .12)], 9, squash=.8)
    K.at()
def wardrobe(B, p, yaw, w=1.2, m='wood', kind='wardrobe'):   # шкаф, в котором прячутся: щель между створками
    K = B.K; K.at(p, yaw).box(P, m, (0, .95, .06), (w, 1.9, .06), .02).box(P, m, (0, .05, .36), (w, .10, .66), .02).box(P, m, (0, 1.92, .36), (w + .12, .12, .78), .05).solid((0, .97, .36), (w, 1.95, .70)); [K.box(P, m, (s * w / 2, .95, .36), (.06, 1.9, .66), .02).box(P, m, (s * w * .245, .97, .69), (w * .455, 1.74, .05), .015).box(P, 'woodlight', (s * w * .245, 1.38, .72), (w * .32, .66, .03), .02).box(P, 'woodlight', (s * w * .245, .52, .72), (w * .32, .62, .03), .02).ball(P, 'gold', (s * .07, .96, .75), .032, 9) for s in (-1, 1)]; K.box(P, 'dark', (0, .95, .40), (w - .1, 1.75, .02), .004)
    K.slab(P, m, [(-w * .4, 1.98), (w * .4, 1.98), (w * .2, 2.14), (0, 2.22), (-w * .2, 2.14)], .62, .72, .03).at(); B.I.setdefault('hides', []).append(dict(p=[float(v) for v in p], yaw=float(yaw), kind=kind))
def mirror(B, p, yaw, w=.8, h=1.5, live=True):   # p: центр зеркала
    K = B.K; K.at(p, yaw).slab(P, 'gold', [(x * 1.16, y * 1.10) for x, y in circ(w / 2, 32, sy=h / w)], 0, .07, .03).tube(P, 'brass', [(a * 1.03, b * 1.02, .075) for a, b in circ(w / 2, 32, sy=h / w) + [(w / 2, 0)]], .025, 6); K.slab(P, 'mirror', circ(w / 2, 32, sy=h / w), .07, .078); [K.ball(P, 'gold', (s * w * .22, h / 2 + .06 + .04 * (s == 0), .05), (.09, .11, .05), 9) for s in (-1, 0, 1)]; K.at(); B.I.setdefault('mirrors', []).append(dict(p=[float(v) for v in p], yaw=float(yaw), w=w, h=h)) if live else None
def candelabra(B, p, k=1., d=16, w=22):
    K = B.K; K.at(p, .4, scale=k).lathe(P, 'gold', (0, 0, 0), [(.10, 0), (.09, .02), (.02, .06), (.03, .16), (.018, .30), (0, .31)], 12)
    for x in (-.14, 0, .14): K.tube(P, 'gold', [(0, .20, 0), (x * .7, .19, 0), (x, .30 if x else .34, 0)], .012, 5).lathe(P, 'wax', (x, .30 if x else .34, 0), [(.018, 0), (.018, .13), (0, .135)], 7); B.flame((x, .44 if x else .48, 0), .85)
    K.at(); B.lamp((p[0], p[1] + .72 * k, p[2]), 'ffa050', w, d * 2.8, .07, 'ff9448')
def rug(B, x0, x1, z0, z1, y=0.): B.K.quad(R, 'rug', (x0, y + .014, z0), (x1, y + .014, z0), (x1, y + .014, z1), (x0, y + .014, z1), [(0, 0), (1, 0), (1, 1), (0, 1)])
def chandelier(B, x, y, z, top, r=1.1, n=8, w=260, d=0):
    K = B.K; K.at((x, y, z)); K.tube(P, 'iron', [(0, top - y, 0), (0, .9, 0)], .025, 6).lathe(P, 'gold', (0, 0, 0), [(0, 0), (.08, .06), (.05, .12), (.16, .26), (.18, .36), (.08, .55), (.05, .8), (.10, .95), (0, 1.0)], 20).tube(P, 'gold', ring((0, .25, 0), r, 33, 'y'), .035, 7)
    for a in np.arange(n) / n * 2 * pi: c, s = np.cos(a), np.sin(a); K.tube(P, 'gold', [(c * .12, .25, s * .12), (c * r * .5, .05, s * r * .5), (c * r, .25, s * r)], .02, 5).lathe(P, 'gold', (c * r, .27, s * r), [(.03, 0), (.08, .04), (0, .05)], 8).lathe(P, 'wax', (c * r, .31, s * r), [(.03, 0), (.03, .16), (0, .165)], 7).ball(P, 'crystal', (c * r, .12, s * r), (.035, .07, .035), 8).ball(P, 'crystal', (c * r * .5, -.02, s * r * .5), (.03, .06, .03), 7).ball(P, 'lamp', (c * r, .52, s * r), (.03, .055, .03), 7)
    K.at(); B.lamp((x, y - .15, z), 'ffb870', w, d, .5, '40508a')
def table(B, p, z, yaw=0., cloth=None):
    K = B.K; w, h, d = z; K.at(p, yaw).box(P, 'wood', (0, h - .03, 0), (w, .07, d), .025).solid((0, h / 2, 0), z); [K.lathe(P, 'wood', (sx * (w / 2 - .10), 0, sz * (d / 2 - .10)), [(.05, 0), (.03, .08), (.055, .25), (.035, h * .6), (.06, h - .06)], 10) for sx in (-1, 1) for sz in (-1, 1)]; K.box(P, cloth, (0, h + .008, 0), (w * .98, .012, d * .42), .004) if cloth else None; K.at()
def dish(B, p, k=0): K = B.K; K.lathe(P, 'china', p, [(0, 0), (.06, .005), (.115, .022), (.115, .028), (.06, .012), (0, .012)], 16); K.lathe(P, 'gold', (p[0] + .19, p[1], p[2] - .10), [(.035, 0), (.008, .01), (.008, .07), (.035, .11), (.04, .16), (.035, .16), (.03, .11), (0, .08)], 10) if k else None
def papers(B, p, n=4, r=.3):
    for i in range(n): B.K.at((p[0] + B.g.uniform(-r, r), p[1] + .006 + i * .003, p[2] + B.g.uniform(-r, r)), B.g.uniform(0, 6)).box(P, 'page', (0, 0, 0), (.17, .003, .23), .001)
    B.K.at()
def bookpile(B, p, n=4, yaw=0.):
    y = 0.
    for i in range(n): h = B.g.uniform(.035, .07); B.K.at((p[0], p[1] + y + h / 2, p[2]), yaw + B.g.uniform(-.5, .5)).box(P, ('velvetr', 'green', 'blue', 'petrol', 'wood')[int(B.g.integers(5))], (0, 0, 0), (.22, h, .30), .008).box(P, 'page', (.006, 0, .006), (.215, h * .72, .295), .003); y += h
    B.K.at()
def cobweb(B, p, sx, sz, k=.8):   # паутина в углу под потолком: p угол, sx/sz куда внутрь комнаты
    K = B.K; o = np.array(p, float); A = [np.array(q, float) for q in ((sx, 0, 0), (sx * .75, -.25, sz * .25), (sx * .5, -.40, sz * .5), (sx * .25, -.25, sz * .75), (0, 0, sz))]
    for a in A: K.tube(P, 'sheet', [o, o + a * k], .0035, 3, False)
    for t in (.3, .55, .8, .97): [K.tube(P, 'sheet', [o + A[i] * k * t, o + (A[i] + A[i + 1]) / 2 * k * t * .93 - (0, .02, 0), o + A[i + 1] * k * t], .0028, 3, False) for i in range(4)]
def stairs(B, x0, x1, z0, z1, ya, yb, ax, sg, n, m='floorwood', carpet=None, side='wood'):   # ступени от ya к yb, sg куда подъём; ноги идут по гладкому скату
    K = B.K; hh = (yb - ya) / n; base = ya - .385
    for i in range(n):
        y = ya + hh * (i + 1); L = (z1 - z0 if ax == 'z' else x1 - x0) / n; c = (z0 if ax == 'z' else x0) + L * ((i if sg > 0 else n - 1 - i) + .5)
        if ax == 'z': K.box(P, side, ((x0 + x1) / 2, (base + y - .06) / 2, c), (x1 - x0, y - .06 - base, L), .005).box(P, m, ((x0 + x1) / 2, y - .03, c + sg * -.02), (x1 - x0 + .04, .06, L + .05), .02); K.box(P, carpet, ((x0 + x1) / 2, y + .004, c), ((x1 - x0) * .62, .012, L + .03), .004).box(P, carpet, ((x0 + x1) / 2, y - hh / 2, c - sg * (L / 2 + .012)), ((x1 - x0) * .62, hh, .012), .003) if carpet else None
        else: K.box(P, side, (c, (base + y - .06) / 2, (z0 + z1) / 2), (L, y - .06 - base, z1 - z0), .005).box(P, m, (c + sg * -.02, y - .03, (z0 + z1) / 2), (L + .05, .06, z1 - z0 + .04), .02)
    q = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]; hi = (lambda x, z: (z == z1) == (sg > 0)) if ax == 'z' else (lambda x, z: (x == x1) == (sg > 0)); T = [(x, yb if hi(x, z) else ya, z) for x, z in q]; Bt = [(x, base, z) for x, z in q]; K.col.append((np.array(T + Bt, float), [(0, 1, 2, 3), (4, 5, 1, 0), (5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3)]))
def railing(B, a, b, h=.85, n=None, m='wood'):   # перила с балясинами между двумя точками
    K = B.K; a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm((b - a)[[0, 2]]); n = n or max(2, int(L / .24)); up = np.array([0, h, 0]); K.tube(P, m, [a + up, b + up], .05, 8, False)
    for i in range(n + 1): q = a + (b - a) * i / n; K.lathe(P, m, tuple(q), [(.035, 0), (.02, .06), (.045, .25), (.022, .45), (.035, h - .10), (.03, h)] if i % n else [(.085, 0), (.085, .2), (.06, .25), (.06, h), (.10, h + .05), (.07, h + .16), (0, h + .20)], 9)
    c = (a + b) / 2; K.at((c[0], 0, c[2]), np.arctan2((b - a)[0], (b - a)[2])).solid((0, (a[1] + b[1]) / 2 + h / 2, 0), (.10, h + abs(b[1] - a[1]), L)).at()
def stove(B, p, yaw):
    K = B.K; K.at(p, yaw).box(P, 'iron', (0, .42, .32), (1.4, .84, .62), .04, True).box(P, 'iron', (0, .87, .33), (1.5, .07, .70), .02).box(P, 'iron', (0, 1.25, .06), (1.4, .75, .06), .02); [K.box(P, 'dark', (x, .45, .64), (.48, .42, .03), .03).tube(P, 'brass', [(x - .16, .62, .68), (x + .16, .62, .68)], .014, 6).lathe(P, 'dark', (x, .905, .33), [(.17, 0), (.17, .012), (0, .012)], 18) for x in (-.35, .35)]; K.lathe(P, 'copper', (-.35, .92, .33), [(0, 0), (.16, .0), (.19, .10), (.18, .22), (.19, .24), (.16, .24), (.15, .05), (0, .05)], 18).tube(P, 'iron', [(0, .9, .12), (0, 3.6, .12)], .10, 12, False).lathe(P, 'copper', (.35, .92, .33), [(0, 0), (.15, 0), (.17, .10), (.11, .18), (.03, .20), (.03, .24), (0, .25)], 16).tube(P, 'copper', [(.50, 1.0, .33), (.62, 1.06, .33), (.66, 1.14, .33)], .018, 6).at()
def counter(B, p, yaw, w, sink=False):
    K = B.K; K.at(p, yaw).box(P, 'petrol', (0, .40, .30), (w, .80, .56), .02, True).box(P, 'woodlight', (0, .83, .31), (w + .05, .07, .64), .02); n = max(1, round(w / .55)); [K.box(P, 'petrol', (-w / 2 + w / n * (i + .5), .42, .59), (w / n - .08, .62, .03), .02).ball(P, 'brass', (-w / 2 + w / n * (i + .5) + .14, .60, .62), .022, 8) for i in range(n)]
    if sink: K.box(P, 'china', (0, .84, .33), (.66, .10, .48), .04).box(P, 'dark', (0, .89, .33), (.52, .012, .36), .004).tube(P, 'brass', [(0, .86, .08), (0, 1.12, .08), (0, 1.15, .22), (0, 1.08, .27)], .02, 7); [K.lathe(P, 'brass', (s * .13, .87, .09), [(.03, 0), (.02, .06), (.04, .08), (0, .09)], 8) for s in (-1, 1)]
    K.at()
def jars(B, p, yaw, w, n):   # полка с банками
    K = B.K; K.at(p, yaw).box(P, 'wood', (0, 0, .14), (w, .05, .28), .012); [K.box(P, 'wood', (s * w * .4, -.10, .10), (.05, .18, .18), .01) for s in (-1, 1)]; C = ('glass', 'pot', 'china', 'copper', 'cream', 'green'); [K.lathe(P, C[int(B.g.integers(6))], (-w / 2 + w / n * (i + .5), .025, .14), [(0, 0), (.06, 0), (.065, .02), (.065, k := B.g.uniform(.10, .20)), (.04, k + .03), (.045, k + .055), (0, k + .055)], 10) for i in range(n)]; K.at()
def tub(B, p, yaw):
    K = B.K; K.at(p, yaw); n = 28; prof = [(.62, .02), (.80, .16), (.92, .40), (1.0, .62), (1.05, .64), (1.05, .60 + .06), (.96, .62), (.86, .40), (.70, .20), (.0, .18)]; V = [(r * .85 * np.cos(a), y + .12, r * .42 * np.sin(a)) for r, y in prof for a in np.arange(n) / n * 2 * pi]; K.put(P, 'china', V, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(len(prof) - 1) for j in range(n)] + [list(range(n))], True).solid((0, .38, 0), (1.75, .76, .85)); [K.ball(P, 'brass', (x * .55, .07, z * .25), (.07, .09, .07), 9) for x in (-1, 1) for z in (-1, 1)]; K.lathe(P, 'petrol', (0, .44, 0), [(0, 0), (.33, 0)], 24, squash=1.).at() if 0 else K.at()
def basin(B, p, yaw):
    K = B.K; K.at(p, yaw).lathe(P, 'china', (0, 0, .30), [(.16, 0), (.09, .08), (.08, .55), (.20, .68), (.30, .78), (.31, .82), (.26, .82), (.18, .74), (0, .72)], 20).solid((0, .4, .3), (.5, .8, .5)).tube(P, 'brass', [(0, .80, .06), (0, .98, .08), (0, .98, .22)], .018, 7).at()
def crib(B, p, yaw):
    K = B.K; K.at(p, yaw); [K.box(P, 'ivory', (0, y, s * .32), (1.1, .05, .05), .015) for y in (.30, .78) for s in (-1, 1)]; [K.tube(P, 'ivory', [(-.5 + i * .125, .30, s * .32), (-.5 + i * .125, .78, s * .32)], .013, 5, False) for i in range(9) for s in (-1, 1)]; [K.box(P, 'ivory', (s * .55, .50, 0), (.05, 1.0, .68), .03) for s in (-1, 1)]; K.box(P, 'cream', (0, .38, 0), (1.05, .13, .60), .05).box(P, 'cblue', (.16, .43, 0), (.7, .09, .58), .04).box(P, 'sheet', (-.36, .47, 0), (.26, .10, .40), .04).solid((0, .45, 0), (1.15, .9, .7)); [K.tube(P, 'wood', [(s * .55, .10, -.42), (s * .55, .02, 0), (s * .55, .10, .42)], .03, 6) for s in (-1, 1)]; K.at()
def horse(B, p, yaw):   # лошадь-качалка
    K = B.K; K.at(p, yaw); [K.tube(P, 'red', [(s * .16, .12, -.55), (s * .16, .03, 0), (s * .16, .12, .55)], .028, 7) for s in (-1, 1)]; [K.tube(P, 'ivory', [(s * .10, .44, z), (s * .15, .08, z * 1.5)], [.055, .035], 8) for s in (-1, 1) for z in (-.20, .20)]; K.ball(P, 'ivory', (0, .52, 0), (.15, .16, .34), 18).tube(P, 'ivory', [(0, .58, .22), (0, .78, .34), (0, .90, .40)], [.12, .09, .085], 12).ball(P, 'ivory', (0, .90, .50), (.075, .085, .15), 14).ball(P, 'black', (.066, .94, .50), .016, 7).ball(P, 'black', (-.066, .94, .50), .016, 7).box(P, 'red', (0, .67, -.02), (.26, .06, .26), .025).tube(P, 'gold', [(-.14, .84, .48), (.14, .84, .48)], .014, 6).tube(P, 'wood', [(0, .98, .36), (0, .90, .24), (0, .74, .18)], [.03, .05, .03], 7).tube(P, 'wood', [(0, .58, -.32), (0, .50, -.44), (0, .30, -.46)], [.03, .05, .015], 7).solid((0, .4, 0), (.35, .8, .9)); [K.ball(P, 'ivory', (s * .05, 1.0, .43), (.02, .05, .02), 7) for s in (-1, 1)]; K.at()
def dollhouse(B, p, yaw):
    K = B.K; K.at(p, yaw).box(P, 'roseh', (0, .40, 0), (.95, .80, .5), .015, True).slab(P, 'velvetr', [(-.56, .80), (.56, .80), (0, 1.22)], -.30, .30, .02); [K.box(P, 'gwarm' if (x, y) == (.27, .56) else 'dark', (x, y, .252), (.18, .22, .012), .003).box(P, 'ivory', (x, y, .262), (.02, .22, .01), .002).box(P, 'ivory', (x, y, .262), (.18, .02, .01), .002) for x in (-.27, .27) for y in (.22, .56)]; K.box(P, 'wood', (0, .17, .256), (.17, .34, .02), .005).ball(P, 'gold', (.05, .17, .27), .012, 6).at()
def blocks(B, p, n=7):
    C = ('cred', 'cblue', 'cyel', 'cgreen', 'cpurp', 'vanor'); [B.K.at((p[0] + B.g.uniform(-.4, .4), p[1] + .065, p[2] + B.g.uniform(-.4, .4)), B.g.uniform(0, 6)).box(P, C[i % 6], (0, 0, 0), .13 * np.ones(3), .015).box(P, 'ivory', (0, 0, 0), (.09, .09, .134), .004) for i in range(n)]; B.K.at()
def doll(B, p, yaw, m='cpink'):
    K = B.K; K.at(p, yaw).lathe(P, m, (0, 0, 0), [(.12, 0), (.07, .16), (.05, .22), (0, .23)], 12).ball(P, 'ivory', (0, .29, 0), (.065, .07, .06), 12).ball(P, 'wood', (0, .32, -.02), (.075, .065, .065), 12); [K.ball(P, 'black', (s * .024, .295, .055), .010, 6).tube(P, 'ivory', [(s * .05, .19, 0), (s * .11, .10, .04)], .017, 6) for s in (-1, 1)]; K.at()
def rack(B, p, yaw, rows=3, w=1.8):   # винная полка
    K = B.K; K.at(p, yaw).solid((0, .8, .22), (w, 1.6, .44)); [K.box(P, 'wood', (s * w / 2, .8, .22), (.07, 1.6, .44), .02) for s in (-1, 1)]
    for r in range(rows + 1): K.box(P, 'wood', (0, .10 + r * .48, .22), (w, .05, .42), .01)
    for r in range(rows):
        for i in range(int(w / .16) - 1):
            if B.g.random() < .72: x = -w / 2 + .16 + i * .16; K.tube(P, ('petrol', 'green', 'dark')[int(B.g.integers(3))], [(x, .20 + r * .48, .04), (x, .20 + r * .48, .30), (x, .20 + r * .48, .36), (x, .20 + r * .48, .46)], [.055, .055, .022, .022], 9, False)
    K.at()
def easel(B, p, yaw, k):
    K = B.K; K.at(p, yaw); [K.tube(P, 'woodlight', [(s * .38, 0, .12), (s * .08, 1.6, -.05)], .022, 6, False) for s in (-1, 1)]; K.tube(P, 'woodlight', [(0, 0, -.5), (0, 1.45, -.06)], .022, 6, False).box(P, 'woodlight', (0, .62, .10), (.8, .05, .10), .01).solid((0, .7, 0), (.7, 1.4, .5)).box(P, 'cream', (0, 1.02, .07), (.72, .78, .04), .008); canvas(B, k, 0, 1.02, .092, .68, .74); K.at()

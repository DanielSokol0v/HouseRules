# build.py: стены с проёмами, полы, свет и мебель, общие для подвала и театра
import numpy as np
from kit import Kit
pi = np.pi; R, P = 'room', 'props'
circ = lambda r, n=24, c=(0, 0), sy=1.: [(c[0] + r * np.cos(a), c[1] + r * sy * np.sin(a)) for a in np.arange(n) / n * 2 * pi]
def ring(c, r, n=25, ax='z'): return [(c[0] + r * np.cos(a), c[1] + r * np.sin(a), c[2]) if ax == 'z' else (c[0] + r * np.cos(a), c[1], c[2] + r * np.sin(a)) if ax == 'y' else (c[0], c[1] + r * np.cos(a), c[2] + r * np.sin(a)) for a in np.linspace(0, 2 * pi, n)]
class Build:
    def __init__(s, sc): s.K = Kit(sc); s.L = []; s.I = dict(flames=[], signs=[], stations={}, gates=[], doors=[], lamps=[]); s.g = np.random.default_rng(7)
    def floor(s, m, x0, x1, z0, z1, y=0., up=True): s.K.quad(R, m, (x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1), ref=((x0 + x1) / 2, y + (5 if up else -5), (z0 + z1) / 2)); return s
    def strip(s, a, b, w, y=.012, m='carpet'):   # дорожка
        a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.hypot(*d); n = np.array([-d[1], d[0]]) / L * w / 2; q = [a - n, a + n, b + n, b - n]; s.K.quad(R, m, *[(p[0], y, p[1]) for p in q], [(0, 0), (1, 0), (1, L / w), (0, L / w)], ref=(a[0], 9, a[1])); return s
    def wall(s, ax, c, a, b, h, ma, mb, holes=(), t=.24, y0=0., trim='wood'):   # ax 'x': стена вдоль X при z=c; ma смотрит в минус, mb в плюс; дырки (от, до, верх)
        K = s.K; pt = lambda u, y, o: (u, y, c + o) if ax == 'x' else (c + o, y, u); rows = []; e = a
        for h0, h1, hh, *lo in sorted(holes):
            rows.append((e, h0, y0, h)); rows.append((h0, h1, hh, h)); e = h1
            if lo: rows.append((h0, h1, y0, lo[0]))
        rows.append((e, b, y0, h))
        for u0, u1, y_, y1 in rows:
            if u1 - u0 < .01 or y1 - y_ < .01: continue
            for sg, m in ((-1, ma), (1, mb)):
                if m: K.quad(R, m, pt(u0, y_, sg * t / 2), pt(u1, y_, sg * t / 2), pt(u1, y1, sg * t / 2), pt(u0, y1, sg * t / 2), ref=pt((u0 + u1) / 2, (y_ + y1) / 2, sg * 9))
            q = pt((u0 + u1) / 2, (y_ + y1) / 2, 0); K.solid(q, (u1 - u0, y1 - y_, t) if ax == 'x' else (t, y1 - y_, u1 - u0))
        if trim:
            for h0, h1, hh, *lo in holes:   # наличник
                f = lambda u, y, du, dy: K.box(R, trim, pt(u, y, 0), (du, dy, t + .10) if ax == 'x' else (t + .10, dy, du), .025)
                b0 = lo[0] if lo else y0; [f(q, (b0 + hh) / 2, .16, hh - b0) for q in (h0 + .04, h1 - .04)]; f((h0 + h1) / 2, hh + .02, h1 - h0 + .2, .18)
            if y0 == 0:   # плинтус и карниз
                e = a
                for h0, h1 in [q[:2] for q in sorted(holes) if len(q) < 4] + [(b, b)]:
                    if h0 - e > .05: K.box(R, trim, pt((e + h0) / 2, .10, 0), (h0 - e, .20, t + .06) if ax == 'x' else (t + .06, .20, h0 - e), .02).box(R, trim, pt((e + h0) / 2, 1.12, 0), (h0 - e, .08, t + .05) if ax == 'x' else (t + .05, .08, h0 - e), .02)
                    e = h1
                K.box(R, trim, pt((a + b) / 2, h - .08, 0), (b - a, .16, t + .10) if ax == 'x' else (t + .10, .16, b - a), .04)
        return s
    def ramp(s, x0, x1, z0, z1, h, ax, sg, n=4, m='floorwood'):   # ступеньки с пологим скатом для ног; sg: куда подъём
        K = s.K
        for i in range(n):
            if ax == 'z': d = (z1 - z0) / n; c = (z0 + d * (i + .5)) if sg > 0 else (z1 - d * (i + .5)); K.box(R, m, ((x0 + x1) / 2, h * (i + 1) / n / 2, c), (x1 - x0, h * (i + 1) / n, abs(d)), .02)
            else: d = (x1 - x0) / n; c = (x0 + d * (i + .5)) if sg > 0 else (x1 - d * (i + .5)); K.box(R, m, (c, h * (i + 1) / n / 2, (z0 + z1) / 2), (abs(d), h * (i + 1) / n, z1 - z0), .02)
        q = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]; hi = (lambda x, z: (z == z1) == (sg > 0)) if ax == 'z' else (lambda x, z: (x == x1) == (sg > 0)); K.col.append((np.array([(x, h if hi(x, z) else 0., z) for x, z in q], float), [(0, 1, 2, 3)])); return s
    def lamp(s, p, col='ffb060', w=60., d=0., r=.10, dc=None): s.L.append(('point', p, (col, dc or col), w, d, r)); s.I['lamps'].append([*map(float, p), float(w)]); return s
    def flame(s, p, k=1.): s.K.lathe(P, 'flame', p, [(0, 0), (.030 * k, .035 * k), (.036 * k, .07 * k), (.018 * k, .13 * k), (0, .19 * k)], 8); s.I['flames'].append([float(v) for v in s.K.M @ (np.array(p) * s.K.S) + s.K.T] + [k])
    def sconce(s, p, yaw, w=45., d=2., m='gold'):
        K = s.K; K.at(p, yaw).slab(P, m, circ(.13, 14, sy=1.35), 0, .05, .02).tube(P, m, [(0, -.05, .04), (0, -.14, .14), (0, -.02, .20)], .022, 6).lathe(P, m, (0, -.02, .20), [(.02, 0), (.08, .03), (.07, .05), (0, .05)], 10).lathe(P, 'wax', (0, .03, .20), [(.034, 0), (.034, .15), (0, .155)], 8); s.flame((0, .19, .20), 1.2); q = K.T + K.M @ np.array([0, .32, .34]); K.at(); s.lamp(q, 'ffa050', w, d, .10, '40ffb0')
    def hang(s, x, y, z, h, w=90., m='green', col='ffcf90', d=0.):   # лампа с абажуром на проводе
        K = s.K; K.tube(P, 'dark', [(x, h, z), (x, y + .22, z)], .012, 5).lathe(P, m, (x, y, z), [(.30, 0), (.27, .04), (.10, .20), (.05, .24), (0, .24)], 18).lathe(P, 'cream', (x, y - .003, z), [(0, .16), (.10, .15), (.285, .01)], 18).ball(P, 'lamp', (x, y + .03, z), .075, 12); s.lamp((x, y - .12, z), col, w, d, .10)
    def crate(s, p, z, yaw=0., m='woodlight'):
        K = s.K; h = np.array(z) / 2; K.at(p, yaw).box(P, m, (0, h[1], 0), z, .02, True); [K.box(P, 'wood', (sx * (h[0] - .03), h[1], sz * h[2]), (.08, z[1], .03), .01).box(P, 'wood', (sx * h[0], h[1], sz * (h[2] - .03)), (.03, z[1], .08), .01) for sx in (-1, 1) for sz in (-1, 1)]; [K.box(P, 'wood', (0, y, sz * h[2]), (z[0], .07, .03), .01) for y in (.05, z[1] - .05) for sz in (-1, 1)]; K.at(); return s
    def barrel(s, p, k=1.):
        K = s.K; K.at(p, s.g.uniform(0, 6), scale=k).lathe(P, 'wood', (0, 0, 0), [(0, 0), (.27, 0), (.34, .25), (.355, .42), (.34, .60), (.27, .85), (.25, .85), (.25, .80), (0, .80)], 18).solid((0, .42, 0), (.6, .85, .6)); [K.lathe(P, 'iron', (0, y, 0), [(r, 0), (r + .012, .01), (r + .012, .06), (r, .07)], 18) for y, r in ((.10, .305), (.66, .322))]; K.at(); return s
    def table(s, p, z, yaw=0., m='woodlight', leg='wood'):
        K = s.K; w, h, d = z; K.at(p, yaw).box(P, m, (0, h - .03, 0), (w, .06, d), .02).solid((0, h / 2, 0), z); [K.box(P, leg, (sx * (w / 2 - .06), (h - .06) / 2, sz * (d / 2 - .06)), (.07, h - .06, .07), .015) for sx in (-1, 1) for sz in (-1, 1)]; K.box(P, leg, (0, h - .12, 0), (w - .12, .12, d - .12), .01).at(); return s
    def chair(s, p, yaw, m='red'):
        K = s.K; K.at(p, yaw).box(P, m, (0, .38, 0), (.42, .08, .40), .03).box(P, 'wood', (0, .32, 0), (.40, .06, .38), .01).box(P, m, (0, .68, -.18), (.36, .34, .05), .02).solid((0, .35, 0), (.4, .7, .4)); [K.box(P, 'wood', (sx * .17, .16 if z > 0 else .43, z), (.05, .32 if z > 0 else .86, .05), .01) for sx in (-1, 1) for z in (.16, -.18)]; K.at(); return s
    def beams(s, x0, x1, z0, z1, h, ax, n, m='wood', z=.26):   # балки под потолком
        for i in range(n):
            u = (i + .5) / n
            if ax == 'x': s.K.box(R, m, ((x0 + x1) / 2, h - z / 2, z0 + (z1 - z0) * u), (x1 - x0, z, .20), .03)
            else: s.K.box(R, m, (x0 + (x1 - x0) * u, h - z / 2, (z0 + z1) / 2), (.20, z, z1 - z0), .03)
        return s
    def panels(s, ax, c, a, b, side, holes=(), h=1.10, m='wood'):   # деревянные панели понизу; side: в какую сторону смотрят
        e = a
        for h0, h1 in sorted([(q[0] - .06, q[1] + .06) for q in holes]) + [(b, b)]:
            L = h0 - e
            if L > .3:
                n = max(1, round(L / 1.1)); w = L / n; bx = lambda u, y, du, dy, d, bv: s.K.box(R, m, (u, y, c + side * d / 2) if ax == 'x' else (c + side * d / 2, y, u), (du, dy, d) if ax == 'x' else (d, dy, du), bv); bx(e + L / 2, h / 2, L, h, .036, .005)
                for i in range(n): bx(e + w * (i + .5), h * .54, w - .20, h * .62, .06, .025)
            e = h1
        return s
    def picture(s, p, yaw, w, h, roll, k):   # портрет с общего листа 4 на 2
        K = s.K; K.at(p, yaw, 0, roll).box(P, 'gold', (0, 0, .05), (w + .22, h + .22, .09), .04).box(P, 'dark', (0, 0, .09), (w, h, .05), .008)
        c, r = k % 4, 1 - k // 4; a = w / h; du, dv = (.25 * min(1, a), .5 * min(1, 1 / a)); u0, v0 = c * .25 + (.25 - du) / 2, r * .5 + (.5 - dv) / 2
        K.quad(P, 'canvas', (-w / 2, -h / 2, .118), (w / 2, -h / 2, .118), (w / 2, h / 2, .118), (-w / 2, h / 2, .118), [(u0, v0), (u0 + du, v0), (u0 + du, v0 + dv), (u0, v0 + dv)], ref=tuple(K.M @ np.array([0, 0, 9.]) + K.T)).at(); return s
    def drape(s, p, yaw, w, h, m='seat', side=1):   # подхваченная портьера
        K = s.K; K.at(p, yaw); t = np.linspace(0, 1, 15); Y = np.linspace(0, 1, 8); V = []
        for y in Y: k = .40 + .60 * abs(y - .33) ** .8 / .67 ** .8; V += [(side * w * (1 - k * u), h * y, .07 + .045 * np.sin(u * 22) * k) for u in t]
        K.put(P, m, V, [[r_ * 15 + i, r_ * 15 + i + 1, r_ * 15 + i + 16, r_ * 15 + i + 15] for r_ in range(7) for i in range(14)], True); K.put(P, m, [(v[0], v[1], v[2] - .02) for v in V], [[r_ * 15 + i + 15, r_ * 15 + i + 16, r_ * 15 + i + 1, r_ * 15 + i] for r_ in range(7) for i in range(14)], True); K.tube(P, 'gold', [(side * w, h * .34, .02), (side * w * .8, h * .325, .14), (side * w * .58, h * .34, .06)], .03, 6).at(); return s
    def bust(s, p, yaw, m='cream'):   # манекен на стойке
        K = s.K; K.at(p, yaw).lathe(P, m, (0, .55, 0), [(.03, 0), (.17, .05), (.13, .24), (.19, .46), (.15, .58), (.05, .64), (.05, .72), (0, .73)], 16).ball(P, m, (0, 1.40, 0), (.115, .14, .125), 14).lathe(P, 'wood', (0, 0, 0), [(0, 0), (.22, 0), (.22, .03), (.03, .06), (.03, .56)], 12).solid((0, .7, 0), (.4, 1.5, .4)).at(); return s
    def trunk(s, p, z, yaw=0., m='teal'):   # чемодан
        K = s.K; w, h, d = z; K.at(p, yaw).box(P, m, (0, h / 2 + .01, 0), z, .05, True).tube(P, 'gold', [(-.10, h, 0), (-.08, h + .07, 0), (.08, h + .07, 0), (.10, h, 0)], .014, 5); [K.box(P, 'gold', (q * w * .33, h / 2 + .01, 0), (.05, h + .02, d + .02), .008) for q in (-1, 1)]; K.at(); return s
    def rope(s, x, y, z, h, bag=True):   # верёвка с мешком под потолком сцены
        K = s.K; K.tube(P, 'coir', [(x, h, z), (x, y + .35, z)], .016, 5)
        if bag: K.lathe(P, 'coir', (x, y, z), [(0, 0), (.13, .03), (.17, .16), (.12, .30), (.04, .36), (.06, .42), (0, .43)], 12)
        return s
    def column(s, x, z, h, m='marblew'): s.K.lathe(P, m, (x, 0, z), [(0, 0), (.36, 0), (.36, .12), (.28, .22), (.24, .30), (.215, h - .5), (.24, h - .42), (.34, h - .22), (.36, h - .1), (.36, h)], 22).lathe(P, 'gold', (x, .22, z), [(.27, 0), (.31, .03), (.27, .07)], 22).lathe(P, 'gold', (x, h - .52, z), [(.225, 0), (.27, .03), (.225, .07)], 22).solid((x, h / 2, z), (.5, h, .5)); return s
    def station(s, id, p, yaw, room=''): s.I['stations'][id] = dict(pos=[float(v) for v in p], yaw=float(yaw), room=room); return s
    def sign(s, t, p, yaw, w=1.5):
        s.K.at(p, yaw).box(P, 'gold', (0, 0, .02), (w + .08, .36, .05), .02).box(P, 'cream', (0, 0, .045), (w, .28, .03), .012).at(); s.I['signs'].append(dict(t=t, pos=[float(v) for v in p], yaw=float(yaw), w=w)); return s

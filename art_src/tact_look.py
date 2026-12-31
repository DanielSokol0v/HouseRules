# tact_look.py: пять обликов карт «ТАКТИКИ» и их вещи. Зовёт tact_map.py. Место на стене: x вдоль, y вверх, z от стены
import numpy as np; from numpy import pi, cos, sin
K = S = G_ = J = cell = None; LIGHTS = []; INFO = dict(garl=[], fire=[], spin=[])
def pick(*a): return a[int(G_.integers(len(a)))]
rnd = lambda a, b: float(G_.uniform(a, b))
class At:   # кусок в осях вещи или стены
    def __init__(s, p, yaw): s.p = np.array(p, float); s.yaw = yaw; c, n = cos(yaw), sin(yaw); s.M = np.array([[c, 0, n], [0, 1, 0], [-n, 0, c]]); s.g = cell(p[0], p[2])
    def w(s, q): return s.M @ np.array(q, float) + s.p
    def __call__(s, q=(0, 0, 0), yaw=0., pitch=0., roll=0., sc=1.): K.at(s.w(q), s.yaw + yaw, pitch, roll, sc); return s
    def box(s, m, c, z, bv=.012): K.box(s.g, m, c, z, bv); return s
    def tube(s, m, P, r, n=7, sm=True): K.tube(s.g, m, P, r, n, sm); return s
    def lathe(s, m, c, pr, n=14, sm=True, **k): K.lathe(s.g, m, c, pr, n, sm, **k); return s
    def ball(s, m, c, r, n=10): K.ball(s.g, m, c, r, n); return s
    def slab(s, m, P, a, b, bv=0.): K.slab(s.g, m, P, a, b, bv); return s
    def cloth(s, m, P, ph=0., piv=None, k=.10):   # полотно, ряды точек сверху вниз
        n = len(P[0]); V = [q for r in P for q in r]; F = [[i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j] for i in range(len(P) - 1) for j in range(n - 1)]; w = K.M @ np.array(piv if piv is not None else np.mean(P[0], 0)) + K.T; K.sway(k, tuple(w), ph); K.put(s.g, m, V, F, True, ref='keep'); K.put(s.g, m, V, [f[::-1] for f in F], True, ref='keep'); K.sway(); return s
def on(r, u, y=0., z=0.):   # место на стене
    t = r['a'] + u; f = (u / max(.01, r['len'])); y0 = r['y0'] + (r['y0b'] - r['y0']) * f; p = (r['p'] + r['s'] * z, y0 + y, t) if r['ax'] == 'x' else (t, y0 + y, r['p'] + r['s'] * z); return At(p, (pi / 2 if r['s'] > 0 else -pi / 2) if r['ax'] == 'x' else (0 if r['s'] > 0 else pi))
arc = lambda w, h, y0=0., n=9: [(-w / 2, y0), (w / 2, y0), (w / 2, y0 + h - w / 2)] + [(w / 2 * cos(t), y0 + h - w / 2 + w / 2 * sin(t)) for t in np.linspace(0, pi, n)[1:-1]] + [(-w / 2, y0 + h - w / 2)]
def face(a, m, c, r, z=0.):   # лицо Хохотуна: два глаза и ухмылка
    x, y = c; [a.slab(m, [(x + s * r * .38 + r * .15 * cos(t), y + r * .28 + r * .24 * sin(t)) for t in np.linspace(0, 2 * pi, 12)[:-1]], z, z + .012) for s in (-1, 1)]; P = [(x + r * .78 * cos(t), y + r * .10 + r * .74 * sin(t)) for t in np.linspace(pi, 2 * pi, 13)] + [(x + r * .66 * cos(t), y + r * .10 + r * .34 * sin(t)) for t in np.linspace(2 * pi, pi, 13)]; a.slab(m, P, z, z + .012)
def letter(a, ch, h, m, z=.0):   # А или Б
    t = h * .17; bar = lambda p, q: a.slab(m, (lambda d: [tuple(np.array(p) - d), tuple(np.array(q) - d), tuple(np.array(q) + d), tuple(np.array(p) + d)])((lambda v: np.array([-v[1], v[0]]) / np.linalg.norm(v) * t / 2)(np.array(q, float) - p)), z, z + .012)
    if ch == 'A': [bar((s * h * .36, 0), (0, h)) for s in (-1, 1)]; bar((-h * .22, h * .32), (h * .22, h * .32))
    else: bar((-h * .28, 0), (-h * .28, h)); bar((-h * .30, h - t / 2), (h * .30, h - t / 2)); bar((-h * .30, h * .55), (h * .16, h * .55)); bar((-h * .30, t / 2), (h * .16, t / 2)); bar((h * .23, h * .10), (h * .23, h * .48))
# ---------- на стене
def window(a, w=.8, h=1.1, frame='beam', pane='pane2', grid=(2, 3), sill=None, arch=False, shut=None, d=.07):
    if arch: a.slab(pane, arc(w, h), 0, .015); P = arc(w + .10, h + .06, -.03); a.tube(frame, [(x, y, d * .5) for x, y in P[2:]] + [(-w / 2 - .05, -.03, d * .5)], .05, 6, False)
    else: a.box(pane, (0, h / 2, .005), (w, h, .02), .0); [a.box(frame, (s * (w / 2 + .03), h / 2, d / 2), (.08, h + .14, d)) for s in (-1, 1)]; a.box(frame, (0, h + .03, d / 2), (w + .14, .08, d))
    [a.box(frame, (-w / 2 + w * i / grid[0], h * (.44 if arch else .5), .025), (.03, h * (.86 if arch else 1), .03), .004) for i in range(1, grid[0])]; [a.box(frame, (0, h * i / grid[1], .025), (w, .03, .03), .004) for i in range(1, grid[1])]; a.box(sill or frame, (0, -.05, d * .8), (w + .26, .07, d * 1.6))
    if shut:
        for s in (-1, 1):
            q = a.w((s * (w / 2 + .05), 0, .05)); b = At(q, a.yaw - s * rnd(.15, .5)); b(); [b.box(shut, (s * (w * .06 + w * .15 * i), h / 2, .0), (w * .14, h, .03), .006) for i in range(3)]; [b.box(shut, (s * w * .22, h * f, .025), (w * .44, .07, .025), .005) for f in (.2, .8)]; a()
def door(a, w=1., h=1.75, m='beam', fr='travd', arch=False, iron='cast'):
    n = 5; (a.slab(m, arc(w, h), 0, .05) if arch else [a.box(m, (-w / 2 + w * (i + .5) / n, h / 2, .03), (w / n - .008, h, .05), .008) for i in range(n)]); [a.box(iron, (0, h * f, .064), (w * .94, .07, .02), .005) for f in (.22, .72)]; [a.ball(iron, (x, h * f, .078), .018, 7) for f in (.22, .72) for x in np.linspace(-w * .42, w * .42, 6)]; a.tube('brass', [(w * .32 + .05 * cos(t), h * .46 + .05 * sin(t), .09) for t in np.linspace(0, 2 * pi, 11)], .010, 6)
    if arch: a.tube(fr, [(x, y, .05) for x, y in arc(w + .16, h + .08)[2:]] + [(-w / 2 - .08, 0, .05)], .085, 6, False)
    else: [a.box(fr, (s * (w / 2 + .08), h / 2 + .04, .06), (.15, h + .08, .12), .018) for s in (-1, 1)]; a.box(fr, (0, h + .10, .07), (w + .42, .18, .16), .02)
def awning(a, w, m1, m2, y=0., dp=1.0, fall=.42):   # полосатый навес: не ниже роста
    n = max(4, round(w / .32)); [a.cloth(m1 if i % 2 else m2, [[(-w / 2 + w * (i + e) / n, y - fall * u - .05 * sin(u * pi) - (.10 if u == 1 and .2 < e < .8 else 0), .03 + dp * u) for e in (0, .5, 1)] for u in (0, .33, .66, 1)], i * .3, (0, y, 0), .03) for i in range(n)]
    [a.tube('beam', [(s * w * .48, y - fall - .02, dp), (s * w * .48, y - fall - .45, .02)], .022, 6).tube('beam', [(s * w * .48, y - fall, dp), (s * w * .48, y - .02, .02)], .018, 6) for s in (-1, 1)]; a.tube('beam', [(-w * .5, y - fall, dp), (w * .5, y - fall, dp)], .022, 6)
def banner(a, w, h, m, trim='brass', sign=None, sm='brass', y=0., tail=True):   # знамя на палке, y верх
    Z_ = .20   # дальше балок и пилястр: они выступают до .16
    a.tube(trim, [(-w * .62, y, Z_), (w * .62, y, Z_)], .020, 7); [a.ball(trim, (s * w * .62, y, Z_), .034, 8).tube(trim, [(s * w * .5, y, .0), (s * w * .5, y, Z_)], .012, 6) for s in (-1, 1)]
    ph = rnd(0, 6); a.cloth(m, [[(e * w / 2, y - h * u - (.16 * h * (1 - abs(e)) * (u == 1) if tail else 0), Z_ + .025 * sin(e * 5 + u * 3)) for e in np.linspace(-1, 1, 7)] for u in np.linspace(0, 1, 7)], ph, (0, y, Z_), .05); [a.tube(trim, [(s * w / 2, y - h * u, Z_ + .025 * sin(s * 5 + u * 3)) for u in np.linspace(0, 1, 7)], .012, 5) for s in (-1, 1)]
    K.sway(.05, tuple(a.w((0, y, Z_))), ph)   # знак качается вместе с тканью
    if sign == 'face': face(a, sm, (0, y - h * .48), w * .42, Z_ + .035)
    elif sign: q = At(a.w((0, y - h * .5 - w * .31, 0)), a.yaw)(); letter(q, sign, w * .62, sm, Z_ + .035)
    K.sway()
def lantern(a, m='cast', pane='w_lit', arm=.34, y=0.):   # фонарь на кронштейне
    a.tube(m, [(0, y, .0), (0, y + .10, arm * .5), (0, y + .06, arm)], .018, 6).tube(m, [(0, y + .06, arm), (0, y - .08, arm)], .008, 5); a.lathe(m, (0, y - .42, arm), [(0, 0), (.07, .01), (.08, .035), (.062, .04)], 6, False).lathe(pane, (0, y - .38, arm), [(.058, 0), (.072, .17)], 6, False).lathe(m, (0, y - .21, arm), [(.088, 0), (.078, .02), (.03, .09), (.012, .13), (0, .13)], 6, False); [a.tube(m, [(.062 * cos(t), y - .38, arm + .062 * sin(t)), (.076 * cos(t), y - .21, arm + .076 * sin(t))], .006, 4) for t in np.arange(6) / 6 * 2 * pi]; a.box(m, (0, y, .01), (.10, .20, .02))
def torch(a, y=1.9):
    a.box('cast', (0, y - .1, .015), (.10, .26, .03)).tube('cast', [(0, y - .16, .02), (0, y - .12, .16), (0, y, .20)], .018, 6).lathe('cast', (0, y, .20), [(.03, 0), (.065, .05), (.075, .13), (.06, .13), (.03, .06)], 9); a.ball('torch', (0, y + .12, .20), (.045, .03, .045), 8); INFO['fire'].append([round(float(v), 2) for v in a.w((0, y + .13, .20))] + [.55]); LIGHTS.append([*a.w((0, y + .55, .42)), .30])
def pipe(a, P, r, m='rusty', flange=True):
    a.tube(m, P, r, 9)
    if flange:
        for p, q in zip(P, P[1:]):
            d = np.subtract(q, p); l = np.linalg.norm(d); d = d / l
            for t in np.arange(.4, l, 1.6): c = np.add(p, d * t); a.tube('cast', [tuple(c - d * .025), tuple(c + d * .025)], r * 1.4, 9)
def poster(a, w, h, bg, fg, y=0., tilt=0.): b = At(a.w((0, y, .004)), a.yaw); K.at(b.p, b.yaw, 0, tilt); b.box(bg, (0, 0, .004), (w, h, .008), .002); face(b, fg, (0, h * .06), w * .36, .008); b.box(fg, (0, -h * .38, .010), (w * .7, h * .07, .004), .001).box(fg, (0, h * .43, .010), (w * .8, h * .04, .004), .001)
def coping(r, m, w=.30, h=.14, out=.06, y=0.):   # шапка по верху стены
    n = max(1, round(r['len'] / 1.4)); L_ = r['len'] / n
    for i in range(n): a = on(r, (i + .5) * L_); a.p[1] = r['y1'] + y; a(); a.box(m, (0, h / 2, out - w / 2), (L_ + .004, h, w), .02)
def band(r, m, y, h, d, st=1.3):   # пояс вдоль стены
    n = max(1, round(r['len'] / st)); L_ = r['len'] / n
    if y == 0 and r['kind'] in ('in', 'wall'): y, h = -.04, h + .04   # фаска плинтуса уходит под пол, иначе в щель светит небо
    for i in range(n): a = on(r, (i + .5) * L_, y)(); a.box(m, (0, h / 2, d / 2), (L_ - .006, h, d), .01)
def slots(r, w, pad=.5):   # ровные места вдоль стены
    n = int((r['len'] - pad * 2 + .01) // w); return [r['len'] / 2 + (i - (n - 1) / 2) * w for i in range(n)]
def top_free(r, y): return r['y1'] - max(r['y0'], r['y0b']) - y
def garland(p, q, sag, items, step=.42, wire='cast', r=.008):   # верёвка через улицу с подвесками
    p, q = np.array(p, float), np.array(q, float); n = 13; P = [p + (q - p) * t - np.array([0, sag * 4 * t * (1 - t), 0]) for t in np.linspace(0, 1, n)]; c = (p + q) / 2; a = At(c, float(np.arctan2(-(q - p)[2], (q - p)[0]))); K.at(); K.tube(a.g, wire, P, r, 5); l = np.linalg.norm(q - p); k = max(2, int(l / step))
    for i in range(1, k): t = i / k; w = p + (q - p) * t - np.array([0, sag * 4 * t * (1 - t), 0]); b = At(w, a.yaw); b.g = a.g; b(); items(b, i)
def flag(cols, w=.26, h=.30, tri=True): return lambda b, i: b.cloth(cols[i % len(cols)], [[(e * w / 2 * (1 - u * (.96 if tri else 0)), -h * u, .02 * sin(u * 3 + i)) for e in (-1, 0, 1)] for u in (0, .33, .66, 1)], i * .7, (0, 0, 0), .35)
def bulb(b, i): b.lathe('cast', (0, -.05, 0), [(.012, .0), (.014, .05), (0, .05)], 7).ball('bulb', (0, -.075, 0), (.024, .030, .024), 8)
# ---------- вещи: w h d в осях вещи, y=0 пол
def crate(a, w, h, d, m='woodlight', fr='beam', brace=True):
    t = .055 * min(1.2, max(w, h)); n = max(3, round(h / .22))
    for s in (-1, 1):
        [a.box(m, (0, (i + .5) * h / n, s * (d / 2 - .022)), (w - .02, h / n - .008, .03), .005).box(m, (s * (w / 2 - .022), (i + .5) * h / n, 0), (.03, h / n - .008, d - .02), .005) for i in range(n)]
        for q in (-1, 1): a.box(fr, (s * (w / 2 - t * .5), h / 2, q * (d / 2 - t * .5)), (t * 1.2, h, t * 1.2), .008)
        for y in (t * .55, h - t * .55): a.box(fr, (0, y, s * (d / 2 - .012)), (w - t * 2, t * 1.1, .05), .006).box(fr, (s * (w / 2 - .012), y, 0), (.05, t * 1.1, d - t * 2), .006)
        if brace: l = np.hypot(w - 2 * t, h - 2 * t); f = np.arctan2(h - 2 * t, w - 2 * t); K.at(a.w((0, h / 2, s * (d / 2 - .010))), a.yaw, 0, f * s); a.box(fr, (0, 0, 0), (l, t, .035), .005); K.at(a.w((s * (w / 2 - .010), h / 2, 0)), a.yaw + pi / 2, 0, f * s); a.box(fr, (0, 0, 0), (np.hypot(d - 2 * t, h - 2 * t), t, .035), .005); a()
    n = max(3, round(w / .24)); [a.box(m, (-w / 2 + (i + .5) * w / n, h - .02, 0), (w / n - .008, .035, d - .02), .006) for i in range(n)]
def barrel(a, w, h, d, m='beam', hoop='cast'):
    r = w / 2; n = 14; pr = [(r * .82, 0), (r * .93, h * .2), (r, h * .5), (r * .93, h * .8), (r * .82, h)]; [K.at(a.w((0, 0, 0)), a.yaw + 0) and a.lathe(m, (0, 0, 0), pr, n)]; a.lathe('dwood', (0, h - .05, 0), [(0, 0), (r * .80, 0), (r * .80, .012), (0, .012)], n); [a.tube(hoop, [(r * k * 1.01 * cos(t), h * y, r * k * 1.01 * sin(t)) for t in np.linspace(0, 2 * pi, 17)], .016, 6) for y, k in ((.10, .885), (.30, .965), (.70, .965), (.90, .885))]
def drum(a, w, h, d):
    r = w / 2; m = pick('f_corr', 'n_blue', 'f_haz', 'f_corg'); m = {'f_corr': 'rusty', 'n_blue': 'teal', 'f_haz': 'f_haz', 'f_corg': 'green'}[m]; a.lathe(m, (0, 0, 0), [(0, 0), (r * .97, 0), (r, .02), (r * .97, .04), (r * .97, h * .33), (r * 1.02, h * .35), (r * .97, h * .37), (r * .97, h * .66), (r * 1.02, h * .68), (r * .97, h * .70), (r * .97, h - .04), (r, h - .02), (r * .95, h), (r * .92, h - .03), (0, h - .03)], 20).lathe('cast', (r * .5, h - .03, 0), [(.04, 0), (.04, .025), (0, .025)], 8)
def sacks(a, w, h, d, m='sackc'):
    k = 0
    for y, n in ((0, 4), (h / 3, 3), (h * 2 / 3, 4 if h > .7 else 3)):
        for i in range(n): b = At(a.w(((i - (n - 1) / 2) * w / 4, y + h / 6, rnd(-.03, .03))), a.yaw + rnd(-.12, .12)); b.g = a.g; b(); b.ball(m, (0, 0, 0), (w / 7.2, h / 5.2, d * .46), 12); k += 1
    a()
def wheel(a, c, r, m='beam', ax='x', n=8, tire='cast'):
    P = [(r * cos(t), r * sin(t)) for t in np.linspace(0, 2 * pi, 21)]; f = (lambda u, v, o=0.: (c[0] + o, c[1] + v, c[2] + u)) if ax == 'x' else (lambda u, v, o=0.: (c[0] + u, c[1] + v, c[2] + o)); a.tube(m, [f(*(np.array(p) * .90)) for p in P], .045 * r / .4, 6).tube(tire, [f(*p) for p in P], .020, 6); [a.tube(m, [f(0, 0), f(r * .88 * cos(t), r * .88 * sin(t))], .020 * r / .4, 5) for t in np.arange(n) / n * 2 * pi]; a.tube(m, [f(0, 0, -.09), f(0, 0, .09)], .06 * r / .4, 8, False)
def cart(a, w, h, d, load='sackc'):
    sw = w < d
    if sw: a = At(a.p, a.yaw + pi / 2); a(); w, d = d, w
    y = h * .44; n = 5; [a.box('woodlight', (0, y, (-.5 + (i + .5) / n) * d * .78), (w * .86, .05, d * .78 / n - .008), .008) for i in range(n)]
    for s in (-1, 1): [a.box('wood', (0, y + .12 + .16 * i, s * d * .39), (w * .86, .13, .035), .008) for i in range(2)]; [a.box('beam', (x * w * .42, y + .18, s * d * .41), (.06, .46, .05), .008) for x in (-1, 0, 1)]; wheel(a, (w * .12, h * .36, s * d * .47), h * .36, ax='z'); a.tube('beam', [(-w * .40, y, s * d * .26), (-w * .62, y - .10, s * d * .20), (-w * .5 - .30, .06, s * d * .2)], .03, 6)
    a.box('wood', (w * .42, y + .18, 0), (.035, .34, d * .76), .008); a.tube('cast', [(w * .12, h * .36, -d * .5), (w * .12, h * .36, d * .5)], .025, 6)
    for i in range(7): a.ball(load, (rnd(-w * .32, w * .32), y + .13 + rnd(0, .12), rnd(-d * .2, d * .2)), (rnd(.15, .24), rnd(.12, .17), rnd(.14, .2)), 9)
def stall(a, w, h, d, c1='sailr', c2='sail', goods=('pumpkin', 'pot', 'red')):
    if d > w: a = At(a.p, a.yaw + pi / 2); a(); w, d = d, w
    [a.box('woodlight', (0, (i + .5) * h * .17 + .02, d * .47), (w, h * .17 - .01, .04), .006) for i in range(5)]; a.box('wood', (0, h * .92, 0), (w + .06, .06, d + .08), .012); [a.box('beam', (s * (w / 2 - .04), 1.1, q * (d / 2 - .04)), (.07, 2.2, .07), .01) for s in (-1, 1) for q in (-1, 1)]
    n = round(w / .3); [a.cloth(c1 if i % 2 else c2, [[(-w * .56 + w * 1.12 * (i + e) / n, 2.34 - .16 * abs(u) ** 1.6 - (.12 if abs(u) == 1 and .2 < e < .8 else 0), u * d * .85) for e in (0, .5, 1)] for u in (-1, -.6, 0, .6, 1)], i * .4, (0, 2.3, 0), .015) for i in range(n)]
    for i in range(int(w / .42)):
        x = -w / 2 + .3 + i * .42; m = goods[i % len(goods)]; a.lathe('coir', (x, h * .95, .05), [(0, 0), (.13, 0), (.17, .10), (.155, .10), (.12, .02), (0, .02)], 12); [a.ball(m, (x + .07 * cos(t) * (t > 0), h * .95 + .09 + .05 * (t == 0), .05 + .07 * sin(t) * (t > 0)), .058, 8) for t in (0, 1.2, 2.5, 3.7, 5)]
def well(a, w, h, d, m='travd', water='pane2'):
    r = w / 2; n = 12
    for k in range(3):
        for i in range(n): t = (i + .5 * (k % 2)) / n * 2 * pi; K.at(a.w((r * .88 * cos(t), h * (k + .5) / 3, r * .88 * sin(t))), a.yaw - t + pi / 2); a.box(m, (0, 0, 0), (2 * pi * r * .88 / n + .02, h / 3 - .01, r * .24), .025)
    a(); a.lathe(water, (0, h * .5, 0), [(0, 0), (r * .8, 0), (r * .8, .01), (0, .01)], 16); [a.box('beam', (s * r * .9, 1.15, 0), (.09, 2.3 - .1, .09), .012) for s in (-1, 1)]; a.tube('beam', [(-r * .95, 1.7, 0), (r * .95, 1.7, 0)], .05, 8).tube('sackc', [(0, 1.7, .05), (0, 1.0, .05)], .012, 5).lathe('wood', (0, .82, .05), [(.07, 0), (.095, .2), (.085, .2), (.06, .02), (0, .02)], 10); [a.box('rooft' if S['id'] == 'plague' else 'woodlight', (0, 2.32, s * .26), (w * 1.15, .05, .62), .01) for s in ()]
    for s in (-1, 1): K.at(a.w((0, 2.28, s * .28)), a.yaw, s * .55); a.box('beam', (0, 0, 0), (w * 1.2, .05, .72), .01)
    a()
def tomb(a, w, h, d): a.slab('stoned', arc(w, h, 0), -d * .35, d * .35, .03); a.box('stoned', (0, .06, 0), (w * 1.2, .14, d), .03); a.box('basalt', (0, h * .62, d * .36), (w * .12, h * .42, .02), .004).box('basalt', (0, h * .70, d * .36), (w * .36, .08, .02), .004); [a.ball('moss', (rnd(-w * .4, w * .4), .13, d * .4), (rnd(.05, .12), .04, .06), 7) for _ in range(3)]
def coffin(a, w, h, d):
    P = [(-w / 2, -d * .28), (-w * .18, -d / 2), (w / 2, -d * .30), (w / 2, d * .30), (-w * .18, d / 2), (-w / 2, d * .28)]
    for y0, y1, k, m in ((.10, h * .72, .96, 'wood'), (h * .72, h * .80, 1.04, 'beam'), (h * .80, h * .95, .90, 'wood')):
        V = [(x * k, y, z * k) for y in (y0, y1) for x, z in P]; n = 6; K.put(a.g, m, V, [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [list(range(n)), list(range(n, 2 * n))])
    a.box('brass', (-w * .06, h * .96, 0), (w * .5, .02, .06), .005).box('brass', (-w * .16, h * .96, 0), (.06, .02, d * .42), .005); [a.box('beam', (x * w * .3, .05, 0), (.10, .10, d * .8), .01) for x in (-1, 1)]
def fountain(a, w, h, d, m='stoned'):
    r = w / 2; a.lathe(m, (0, 0, 0), [(r, 0), (r, .12), (r * .92, .16), (r * .90, .52), (r * .98, .58), (r * .98, .68), (r * .80, .68), (r * .78, .30), (0, .30)], 8, False).lathe('puddle', (0, .52, 0), [(0, 0), (r * .79, 0), (r * .79, .005), (0, .005)], 20).lathe(m, (0, .3, 0), [(.34, 0), (.30, .12), (.20, .22), (.17, .9), (.24, 1.0), (.62, 1.12), (.74, 1.24), (.70, 1.24), (.20, 1.14), (.14, 1.3), (.12, 1.7), (0, 1.7)], 12)
    a.ball(m, (0, 2.16, 0), (.24, .26, .24), 14); K.at(a.w((0, 2.14, 0)), a.yaw); face(a, 'basalt', (0, 0), .20, .215); K.at(a.w((0, 2.14, 0)), a.yaw + pi); face(a, 'basalt', (0, 0), .20, .215); a(); [a.lathe(m, (.17 * s, 2.36, 0), [(.07, 0), (.05, .10), (0, .24)], 8) for s in (-1, 1)]
def still(a, w, h, d):   # перегонный куб лекаря
    a.box('stoned', (0, .22, 0), (w * .8, .44, d * .8), .05).lathe('copper', (0, .44, 0), [(.42, 0), (.56, .10), (.58, .34), (.48, .62), (.24, .78), (.16, .82), (.15, 1.0), (.22, 1.08), (.16, 1.22), (0, 1.26)], 20); a.tube('copper', [(0, 1.66, 0), (.25, 1.74, 0), (.62, 1.4, .1), (.74, .8, .2)], [.07, .06, .05, .04], 9).lathe('beam', (.66, 0, .28), [(.18, 0), (.22, .35), (.20, .7), (.17, .7), (.18, .1), (0, .1)], 12); [a.tube('brass', [(.585 * k * cos(t), y, .585 * k * sin(t)) for t in np.linspace(0, 2 * pi, 21)], .016, 6) for y, k in ((.62, .98), (.80, 1.0))]; a.ball('pglow', (0, .24, d * .41), (.16, .10, .03), 10); [a.lathe('pglow', (-.62, .44 + .0, -.3 + .2 * i), [(.05, 0), (.06, .08), (.02, .15), (.02, .2), (0, .2)], 9) for i in range(3)]; LIGHTS.append([*a.w((0, .6, d * .7)), .25])
def herbs(a, w, h, d):
    if d > w: a = At(a.p, a.yaw + pi / 2); a(); w, d = d, w
    a.box('wood', (0, h * .92, 0), (w, .07, d), .012).box('wood', (0, h * .35, 0), (w * .94, .05, d * .8), .012); [a.box('beam', (s * (w / 2 - .06), h * .45, q * (d / 2 - .06)), (.09, h * .9, .09), .012) for s in (-1, 1) for q in (-1, 1)]; cs = ['green', 'copper', 'cred', 'teal', 'pglow', 'cream']
    for i in range(int(w / .2)):
        for y in (h * .955, h * .375): x = -w / 2 + .14 + i * .2; m = pick(*cs); q = rnd(.8, 1.2); a.lathe(m, (x, y, rnd(-d * .25, d * .25)), [(.045 * q, 0), (.055 * q, .07 * q), (.022, .13 * q), (.020, .17 * q), (0, .17 * q)], 9)
    [a.box('wood', (s * w * .46, h + .5, -d * .4), (.06, 1., .06), .01) for s in (-1, 1)]; a.tube('beam', [(-w * .48, h + .95, -d * .4), (w * .48, h + .95, -d * .4)], .02, 6); [a.ball(pick('leafd', 'leafy', 'moss', 'straw'), (-w * .4 + i * w * .13, h + .74, -d * .4), (.05, .16, .05), 7) for i in range(7)]
def altar(a, w, h, d): a.box('stoned', (0, .08, 0), (w, .16, d), .03).box('stonew', (0, h * .45, 0), (w * .82, h * .72, d * .74), .03).box('stoned', (0, h * .90, 0), (w * .96, h * .16, d * .96), .03); a.cloth('w_wine', [[(x, h * .985 - max(0, u) * .5, d * (.0 if u < 0 else .49)) for x in np.linspace(-w * .22, w * .22, 5)] for u in (-1, 0, .33, .66, 1)], 0, (0, h, 0), .0); [a.lathe('wax', (x, h * .98, -.1), [(.035, 0), (.035, q), (0, q)], 9).ball('bulb', (x, h * .98 + q + .03, -.1), (.012, .03, .012), 7) for x, q in ((-.8, .2), (-.68, .13), (.7, .24), (.82, .15))]; a.lathe('gold', (0, h * .98, -.15), [(.10, 0), (.03, .05), (.03, .16), (.10, .24), (.12, .36), (.10, .36), (0, .2)], 12); LIGHTS.append([*a.w((0, h + .6, .2)), .25])
def statue(a, w, h, d, m='basalt'):   # страж-шут с мечом
    a.box('bstone', (0, .15, 0), (w, .30, d), .04).box('bstone', (0, .45, 0), (w * .8, .34, d * .8), .04); y = .6; [a.box(m, (s * .13, y + .30, 0), (.18, .60, .22), .05) for s in (-1, 1)]; a.lathe(m, (0, y + .55, 0), [(.26, 0), (.24, .18), (.33, .50), (.30, .66), (.12, .76), (0, .76)], 12, squash=.72); [a.ball(m, (s * .34, y + 1.12, 0), (.14, .12, .14), 10).tube(m, [(s * .36, y + 1.08, 0), (s * .34, y + .86, .16), (s * .06, y + .84, .30)], [.08, .07, .06], 8) for s in (-1, 1)]; a.ball(m, (0, y + 1.50, .02), (.22, .24, .22), 14); face(a, 'cred', (0, y + 1.48), .18, .215); [a.tube(m, [(s * .10, y + 1.68, 0), (s * .28, y + 1.84, 0), (s * .40, y + 1.64, 0)], [.10, .07, .03], 8).ball('brass', (s * .41, y + 1.60, 0), .05, 8) for s in (-1, 1)]; a.box('steel', (0, y + .42, .32), (.09, .96, .03), .01).box('brass', (0, y + .92, .32), (.34, .05, .06), .01).tube('dleatd', [(0, y + .92, .32), (0, y + 1.10, .32)], .025, 7)
def pillar(a, w, h, d, m='bstone'): r = w / 2; a.box(m, (0, .14, 0), (w, .28, d), .03).box(m, (0, h - .14, 0), (w, .28, d), .03); [a.lathe(m, (0, .28 + (h - .56) * i / 6, 0), [(r * .74, 0), (r * .76, .02), (r * .76, (h - .56) / 6 - .02), (r * .74, (h - .56) / 6)], 14) for i in range(6)]; [a.tube('cast', [(r * .8 * cos(t), y, r * .8 * sin(t)) for t in np.linspace(0, 2 * pi, 19)], .03, 6) for y in (.5, h - .5)]
def cannon(a, w, h, d, m='cast'):
    [a.box('beam', (s * w * .22, h * .42, -.05), (.10, h * .34, d * .66), .02) for s in (-1, 1)]; a.box('beam', (0, h * .34, -d * .28), (w * .42, .12, .16), .02); [wheel(a, (s * w * .40, h * .40, .12), h * .40, ax='x', n=10) for s in (-1, 1)]; a.tube('cast', [(-w * .44, h * .40, .12), (w * .44, h * .40, .12)], .035, 7); p = np.array([0, h * .62, 0]); D = np.array([0, .16, 1.]); D /= np.linalg.norm(D); q = lambda t: tuple(p + D * t); a.tube(m, [q(-d * .30), q(-d * .24), q(0), q(d * .20), q(d * .40), q(d * .44), q(d * .48)], [.15, .20, .18, .15, .125, .16, .15], 14).tube('soot', [q(d * .475), q(d * .485)], .09, 12, False).ball(m, q(-d * .34), .07, 9); [a.tube('brass', [q(t - .02), q(t + .02)], r, 14, False) for t, r in ((-.3, .205), (.25, .175), (.7, .15))]
def shot(a, w, h, d): r = w / 6.2; [a.ball('cast', (x * r * 2, r + y * r * 1.62, z * r * 2), r, 10) for y in range(3) for x in np.arange(3 - y) - (2 - y) / 2 for z in np.arange(3 - y) - (2 - y) / 2]; a.box('beam', (0, .03, 0), (w, .06, d), .01)
def brazier(a, w, h, d): r = w / 2; a.lathe('cast', (0, h * .62, 0), [(0, 0), (r * .5, .02), (r * .9, h * .22), (r, h * .36), (r * .9, h * .36), (r * .7, h * .24), (0, h * .24)], 14); [a.tube('cast', [(r * .5 * cos(t), h * .68, r * .5 * sin(t)), (r * .3 * cos(t), h * .35, r * .3 * sin(t)), (r * .85 * cos(t), 0, r * .85 * sin(t))], .025, 6) for t in np.arange(3) / 3 * 2 * pi]; [a.ball('torch' if i % 2 else 'soot', (rnd(-r * .5, r * .5), h * .92, rnd(-r * .5, r * .5)), rnd(.06, .1), 7) for i in range(8)]; INFO['fire'].append([round(float(v), 2) for v in a.w((0, h * .95, 0))] + [1.]); LIGHTS.append([*a.w((0, h + .7, 0)), .7])
def siege(a, w, h, d):   # щит на колёсах
    [a.box('woodlight', (-w / 2 + (i + .5) * w / 9, h * .56, d * .32 - .10), (w / 9 - .01, h * .88, .09), .012) for i in range(9)]; [a.box('cast', (0, h * y, d * .32 - .04), (w * .98, .09, .03), .006) for y in (.3, .82)]; [a.box('beam', (s * w * .4, h * .22, -.1), (.12, .14, d * .86), .02).tube('beam', [(s * w * .4, h * .9, d * .18), (s * w * .4, h * .25, -d * .42)], .05, 7) for s in (-1, 1)]; [wheel(a, (s * w * .47, .30, z), .30, ax='x') for s in (-1, 1) for z in (-d * .30, d * .22)]; face(a, 'cred', (0, h * .54), .34, d * .32 - .05); a.box('beam', (0, h * .2, -d * .05), (w * .7, .10, d * .7), .02); crate(At(a.w((-.3, h * .25, -.2)), a.yaw)(), .6, .5, .6); a()
def rackw(a, w, h, d):
    if d > w: a = At(a.p, a.yaw + pi / 2); a(); w, d = d, w
    [a.box('beam', (0, y, 0), (w, .09, .12), .015) for y in (h * .35, h * .85)]; [a.box('beam', (s * (w / 2 - .05), h / 2, 0), (.11, h, .14), .015).box('beam', (s * (w / 2 - .05), .05, 0), (.13, .10, d), .015) for s in (-1, 1)]
    for i in range(int(w / .26)):
        x = -w / 2 + .24 + i * .26; q = i % 3
        if q == 0: a.tube('wood', [(x, .08, .12), (x, h * 1.12, .05)], .022, 6).lathe('steel', (x, h * 1.12, .05), [(.02, 0), (.055, .06), (0, .3)], 4, False)
        elif q == 1: a.box('steel', (x, h * .50, .09), (.07, h * .72, .02), .006).box('brass', (x, h * .88, .09), (.22, .05, .05), .01).tube('dleatd', [(x, h * .88, .09), (x, h * 1.02, .09)], .02, 6)
        else: a.tube('wood', [(x, .08, .12), (x, h * 1.05, .06)], .022, 6).slab('steel', [(x, h * .80), (x + .17, h * .72), (x + .19, h * .98), (x, h * .92)], .05, .08, .01)
def throne(a, w, h, d): a.box('bstone', (0, .10, 0), (w, .20, d), .03).box('c_blk', (0, .38, .05), (w * .62, .40, d * .6), .03).box('w_wine', (0, .61, .08), (w * .5, .10, d * .5), .04).box('c_blk', (0, 1.1, -d * .28), (w * .62, 1.5, .18), .04).box('w_wine', (0, 1.1, -d * .28 + .10), (w * .42, 1.0, .05), .03); [a.box('c_blk', (s * w * .34, .62, .05), (.16, .60, d * .6), .03).ball('gold', (s * w * .34, .96, d * .34), .085, 10).lathe('c_blk', (s * w * .27, 1.84, -d * .28), [(.09, 0), (.07, .1), (0, .5)], 6, False) for s in (-1, 1)]; a.ball('gold', (0, 1.98, -d * .26), (.24, .22, .10), 14); face(a, 'dark', (0, 1.96), .18, -d * .26 + .095); LIGHTS.append([*a.w((0, 2.2, .8)), .35])
def merlon(a, w, h, d): a.box('bstone', (0, h / 2, 0), (w, h, d), .04).box('bstone', (0, h + .04, 0), (w + .1, .12, d + .1), .03)
def conveyor(a, w, h, d):
    n = round(d / .8); [a.box('f_haz' if i % 6 == 0 else 'cast', (s * (w / 2 - .06), h * .80, -d / 2 + (i + .5) * d / n), (.12, .22, d / n - .004), .01) for i in range(n) for s in (-1, 1)]; [a.box('cast', (s * (w / 2 - .1), h * .36, z), (.09, h * .72, .09), .01) for s in (-1, 1) for z in np.linspace(-d / 2 + .2, d / 2 - .2, max(2, round(d / 1.9)))]
    m = round(d / .34); [a.box('rubber', (0, h * .90, -d / 2 + (i + .5) * d / m), (w - .26, .05, d / m - .012), .012) for i in range(m)]; [a.tube('steel', [(-w / 2 + .1, h * .82, z), (w / 2 - .1, h * .82, z)], .07, 9) for z in (-d / 2 + .06, d / 2 - .06)]
    for i in range(int(d / 1.5)): b = At(a.w((rnd(-.2, .2), h * .925, -d / 2 + .8 + i * 1.5)), a.yaw + rnd(-.4, .4)); b(); toy(b, i)
    a()
def toy(b, i):   # что собирали на фабрике: шутов в коробочке
    if i % 2 == 0: crate(b, .42, .34, .42, 'n_red' if i % 4 else 'n_teal', 'n_cream', False)
    else: b.lathe('n_cream', (0, 0, 0), [(.16, 0), (.18, .1), (.10, .28), (0, .28)], 12).ball('cream', (0, .36, 0), .13, 12).lathe('cred', (0, .45, 0), [(.12, 0), (.06, .12), (0, .26)], 10); face(b, 'dark', (0, .35), .10, .125)
def press(a, w, h, d): a.box('cast', (0, .14, 0), (w, .28, d), .03).box('f_corg', (0, h - .28, 0), (w, .56, d * .9), .05); [a.tube('steel', [(s * w * .38, .28, q * d * .34), (s * w * .38, h - .5, q * d * .34)], .075, 10) for s in (-1, 1) for q in (-1, 1)]; a.box('steel', (0, .42, 0), (w * .62, .28, d * .62), .03).box('steel', (0, h - .82, 0), (w * .62, .22, d * .62), .03).tube('steel', [(0, h - .75, 0), (0, h - .5, 0)], .13, 12); n = 7; [a.slab('f_haz' if i % 2 else 'dark', [(-w / 2 + i * w / n, h - .56), (-w / 2 + (i + 1) * w / n, h - .56), (-w / 2 + (i + 1) * w / n, h - .44), (-w / 2 + i * w / n, h - .44)], d * .45, d * .455) for i in range(n)]; a.lathe('brass', (w * .28, h - .26, d * .45), [(.10, 0), (.10, .0)], 6) if 0 else None; K.at(a.w((w * .28, h - .2, d * .45)), a.yaw, pi / 2); a.lathe('brass', (0, 0, 0), [(.12, 0), (.12, .04), (.10, .05), (0, .05)], 16).lathe('cream', (0, .045, 0), [(.095, 0), (.095, .008), (0, .008)], 16); a()
def toolcab(a, w, h, d):
    if d > w: a = At(a.p, a.yaw + pi / 2); a(); w, d = d, w
    a.box('red', (0, h / 2, 0), (w, h, d), .025); n = 6; [[a.box('cred', (0, .12 + (i + .5) * (h - .2) / n, s * d / 2), (w * .92, (h - .2) / n - .03, .025), .008).tube('steel', [(-w * .25, .12 + (i + .5) * (h - .2) / n, s * (d / 2 + .035)), (w * .25, .12 + (i + .5) * (h - .2) / n, s * (d / 2 + .035))], .012, 6) for i in range(n)] for s in (-1, 1)]
def lorry(a, w, h, d):   # фургон фабрики игрушек, спущенный
    for s in (-1, 1):
        for z in (-d * .30, d * .32): a.tube('rubber', [(s * w * .5 - s * .22, .30, z), (s * w * .5, .30, z)], .30, 16, False).tube('tin', [(s * w * .5 - s * .02, .30, z), (s * w * .5 + s * .012, .30, z)], .16, 12, False)
    a.box('cast', (0, .40, 0), (w * .8, .16, d * .96), .02).box('n_cream', (0, h * .66, -d * .16), (w * .96, h * .66, d * .62), .05); a.slab('teal', [(0, 0), (0, 0)], 0, 0) if 0 else None
    a.box('teal', (0, h * .52, d * .34), (w * .92, h * .50, d * .26), .08).box('teal', (0, h * .86, d * .30), (w * .84, h * .30, d * .18), .07).box('pane2', (0, h * .86, d * .395), (w * .74, h * .20, .02), .008); [a.ball('cream', (s * w * .32, h * .46, d * .47), (.12, .12, .04), 12).box('pane2', (s * w * .425, h * .86, d * .30), (.02, h * .20, d * .12), .006) for s in (-1, 1)]; a.box('tin', (0, h * .28, d * .48), (w * .9, .12, .08), .02)
    for s in (-1, 1): K.at(a.w((s * w * .483, h * .68, -d * .16)), a.yaw + s * pi / 2); face(a, 'cred', (0, 0), .44, .0)
    a()
def pallets(a, w, h, d):
    n = round(h / .16)
    for k in range(n): y = k * h / n; [a.box('woodlight', (0, y + h / n - .018, (i - 2.5) * d / 6), (w, .03, d / 6 - .03), .005) for i in range(6)]; [a.box('beam', (x * w * .43, y + .055, 0), (.09, h / n - .045, d), .006) for x in (-1, 0, 1)]
def spool(a, w, h, d): r = w / 2; a.lathe('woodlight', (0, 0, 0), [(0, 0), (r, 0), (r, .09), (r * .4, .09)], 20).lathe('rubber', (0, .09, 0), [(r * .72 + .016 * (i % 2), i * (h - .18) / 15) for i in range(16)], 20).lathe('woodlight', (0, h - .09, 0), [(r * .4, 0), (r, 0), (r, .09), (0, .09)], 20).lathe('cast', (0, h, 0), [(.12, 0), (.12, .02), (.05, .02), (0, .0)], 10); [a.box('beam', (0, h + .012, 0), (w * .8, .03, .10), .005)]
def shelf(a, w, h, d):
    if d > w: a = At(a.p, a.yaw + pi / 2); a(); w, d = d, w
    n = 3; [a.box('rusty', (x * (w / 2 - .04), h / 2, q * (d / 2 - .04)), (.07, h, .07), .006) for x in (-1, 0, 1) for q in (-1, 1)]
    for i in range(n):
        y = .10 + i * h * .40; a.box('f_corr' if 0 else 'cast', (0, y, 0), (w, .05, d), .006); x = -w / 2 + .3
        while x < w / 2 - .3: q = rnd(.34, .55); b = At(a.w((x + q / 2 - .1, y + .025, rnd(-.12, .12))), a.yaw + rnd(-.1, .1)); b(); (crate(b, q, q * rnd(.7, 1.1), q, pick('woodlight', 'n_red', 'n_teal', 'n_cream'), 'beam', False) if G_.random() < .75 else toy(b, 1)); x += q + .12
    a()
def furnace(a, w, h, d): r = w / 2; a.lathe('f_brk', (0, 0, 0), [(r * .98, 0), (r, .1), (r * .96, h * .6), (r * .72, h * .82), (r * .4, h * .9), (r * .4, h * 1.0)], 18).lathe('cast', (0, h * .98, 0), [(r * .42, 0), (r * .42, 1.9), (r * .48, 1.9), (r * .48, 2.1), (r * .3, 2.1)], 14); [a.tube('cast', [(r * k * cos(t), y, r * k * sin(t)) for t in np.linspace(0, 2 * pi, 25)], .05, 7) for y, k in ((.25, 1.0), (h * .35, .99), (h * .6, .975))]; a.slab('cast', arc(1.0, .95, .18), r * .80, r * 1.0, .04).slab('torch', arc(.72, .66, .28), r * .98, r * 1.005); [a.box('cast', (x, .56, r * 1.01), (.05, .62, .04), .01) for x in (-.22, 0, .22)]; LIGHTS.append([*a.w((0, .8, r + .8)), .8]); INFO['fire'].append([round(float(v), 2) for v in a.w((0, .45, r * .92))] + [.8])
def ladle(a, w, h, d): r = w / 2; a.lathe('cast', (0, .25, 0), [(0, 0), (r * .7, 0), (r * .82, .1), (r * .9, h - .35), (r * .98, h - .30), (r * .98, h - .22), (r * .8, h - .22), (r * .75, h - .4), (0, h - .4)], 16).lathe('torch', (0, h - .20, 0), [(0, 0), (r * .78, 0), (r * .78, .01), (0, .01)], 16); [a.box('cast', (s * r * .9, .55, 0), (.12, 1.1, .3), .02).tube('cast', [(s * r * .8, h * .7, 0), (s * r * 1.05, h * .7, 0)], .08, 9) for s in (-1, 1)]; a.tube('cast', [(-r * .95, h * .8, 0), (-r * .8, h + .45, 0), (0, h + .75, 0), (r * .8, h + .45, 0), (r * .95, h * .8, 0)], .04, 7); LIGHTS.append([*a.w((0, h + .6, 0)), .55])
def boiler(a, w, h, d): r = d * .47; y = r + .16; X = np.linspace(-w / 2 + .12, w / 2 - .12, 7); a.tube('f_corr' if 0 else 'rusty', [(x, y, 0) for x in X], r * .97, 20, False); [a.tube('cast', [(x - .05, y, 0), (x + .05, y, 0)], r * 1.01, 20, False) for x in X]; [a.ball('cast', (s * (w / 2 - .12), y, 0), (.16, r * .92, r * .92), 16) for s in (-1, 1)]; [a.box('f_brk', (x, .12, 0), (.30, .24, d * .9), .02) for x in (-w * .32, w * .32)]; [a.ball('brass', (x, y + r * sin(t), r * cos(t) * 1.02), .022, 6) for x in X for t in np.linspace(-.6, 1.2, 6)]; a.lathe('cast', (0, y + r * .9, 0), [(.26, 0), (.26, .2), (.32, .2), (.32, .28), (0, .30)], 14); K.at(a.w((w * .2, y + .2, r * .97)), a.yaw, pi / 2); a.lathe('brass', (0, 0, 0), [(.15, 0), (.15, .06), (.12, .07), (0, .07)], 16).lathe('cream', (0, .065, 0), [(.12, 0), (.12, .01), (0, .01)], 16); a(); face(a, 'cream', (-w * .18, y), .30, r * .985)
def gears(a, w, h, d):
    for x, y, r, z in ((-.35, .55, .55, .0), (.45, .42, .40, .16), (.35, .85, .26, -.2)): n = round(r * 26); P = [(x + (r if (i // 2) % 2 else r * .84) * cos(t), y + (r if (i // 2) % 2 else r * .84) * sin(t)) for i, t in enumerate(np.arange(n * 2) / (n * 2) * 2 * pi)]; a.slab(pick('rusty', 'cast', 'steel'), P, z - .08, z + .08, .015); a.tube('brass', [(x, y, z - .13), (x, y, z + .13)], r * .22, 10, False)
    a.box('beam', (0, .05, 0), (w, .10, d * .8), .015)
def wagon(a, w, h, d):
    a.box('cast', (0, .52, 0), (w * .86, .16, d), .02); [a.tube('cast', [(s * w * .36, .28, z), (s * w * .36 + s * .10, .28, z)], .28, 18, False).tube('steel', [(s * w * .36 - s * .03, .28, z), (s * w * .36, .28, z)], .32, 18, False) for s in (-1, 1) for z in (-d * .32, d * .32)]
    for s in (-1, 1): n = 12; [a.box('f_corr' if 0 else 'n_teal', (s * w * .47, .62 + (h - .62) / 2, -d / 2 + (i + .5) * d / n), (.05, h - .62, d / n - .01), .01) for i in range(n)]; [a.box('cast', (s * w * .5, .62 + (h - .62) / 2, z), (.05, h - .60, .09), .01) for z in np.linspace(-d * .47, d * .47, 5)]; m = 7; [a.box('n_teal', (-w * .47 + (i + .5) * w * .94 / m, .62 + (h - .62) / 2, s * d * .49), (w * .94 / m - .01, h - .62, .05), .01) for i in range(m)]; [a.tube('cast', [(q * w * .32, .5, s * d * .5), (q * w * .32, .5, s * d * .56)], .09, 10) for q in (-1, 1)]
    [a.ball('soot', (rnd(-w * .32, w * .32), h - .12, -d * .42 + i * d * .06), (rnd(.2, .34), .16, rnd(.18, .3)), 7) for i in range(15)]
def gift(a, w, h, d): m, q = pick(('n_red', 'n_cream'), ('n_blue', 'n_cream'), ('n_viol', 'bonegold'), ('n_teal', 'n_cream'), ('n_pink', 'n_red')); crate(a, w, h, d, m, q, h < .9); (lambda f: [face(At(a.w((0, h * .5, 0)), a.yaw + t)(), 'bonegold' if q == 'bonegold' else 'cream', (0, 0), min(w, h) * .30, d / 2 + .004) for t in (0, pi)])(0) if h > 1.1 else None; a()
def stand(a, w, h, d, m='n_red'):   # киоск с попкорном
    [a.box(m if i % 2 else 'n_cream', (-w / 2 + (i + .5) * w / 8, .45, 0), (w / 8 - .004, .9, d * .9), .01) for i in range(8)]; a.box('bonegold', (0, .93, 0), (w, .07, d), .015); [a.box('bonegold', (s * (w / 2 - .05), 1.4, q * (d / 2 - .06)), (.05, .9, .05), .008) for s in (-1, 1) for q in (-1, 1)]; a.box('bulb', (0, 1.1, 0), (w * .8, .28, d * .7), .06) if 0 else [a.ball('cream', (rnd(-w * .38, w * .38), 1.0 + rnd(0, .24), rnd(-d * .32, d * .32)), rnd(.05, .09), 7) for _ in range(46)]
    n = 10; [a.cloth(m if i % 2 else 'n_cream', [[(w * .62 * (1 - .9 * u) * (2 * (i + e) / n - 1), 1.84 + .42 * u ** .8, z * d * .62 * (1 - .9 * u)) for e in (0, 1)] for u in (1, .5, 0)], 0, None, 0.) for i in range(n) for z in (-1, 1)]; [a.cloth(m if i % 2 else 'n_cream', [[(z * w * .62 * (1 - .9 * u), 1.84 + .42 * u ** .8, d * .62 * (1 - .9 * u) * (2 * (i + e) / n - 1)) for e in (0, 1)] for u in (1, .5, 0)], 0, None, 0.) for i in range(n) for z in (-1, 1)]; a.ball('bulb', (0, 2.32, 0), .07, 9); wheel(a, (-w * .5, .32, d * .3), .30, 'bonegold', 'x', 8, 'bonegold')
def bench(a, w, h, d): [a.box('n_red' if i < 3 else 'n_cream', (0, h * .55 if i < 3 else h * (.72 + .2 * (i - 3)), (i - 1) * d * .28 if i < 3 else -d * .42), (w, .05, d * .24) if i < 3 else (w, h * .16, .05), .01) for i in range(5)]; [a.tube('cast', [(x * w * .42, 0, d * .38), (x * w * .42, h * .52, d * .30), (x * w * .42, h * .52, -d * .36), (x * w * .42, h * 1.0, -d * .46)], .028, 6).tube('cast', [(x * w * .42, 0, -d * .42), (x * w * .42, h * .5, -d * .34)], .028, 6) for x in (-1, 1)]
def ticket(a, w, h, d): [a.box('n_viol' if i % 2 else 'n_cream', (-w / 2 + (i + .5) * w / 9, h * .24, 0), (w / 9 - .004, h * .48, d), .01) for i in range(9)]; a.box('bonegold', (0, h * .49, .05), (w * 1.06, .06, d * 1.1), .015).box('dark', (0, h * .68, -.05), (w * .8, h * .34, d * .7), .02); [a.box('n_viol', (s * w * .46, h * .72, 0), (w * .08, h * .46, d), .01) for s in (-1, 1)]; a.box('n_viol', (0, h * .94, 0), (w, h * .12, d), .03); face(a, 'bulb', (0, h * .69), .24, d * .31); [a.ball('bulb', (x, h * 1.02, d * .5), .035, 7) for x in np.linspace(-w * .46, w * .46, 9)]; LIGHTS.append([*a.w((0, h * .7, d)), .25])
def jack(a, w, h, d):   # шут из коробки, пружина и открытая крышка
    s = w * .82; crate(a, s, .62, s, 'n_red', 'bonegold', False); [K.at(a.w((0, .3, 0)), a.yaw + t) and face(a, 'bonegold', (0, 0), .17, s / 2 + .002) for t in np.arange(4) * pi / 2] if 0 else [(K.at(a.w((0, .3, 0)), a.yaw + t), face(a, 'cream', (0, 0), .17, s / 2 + .004)) for t in np.arange(4) * pi / 2]; a(); a.tube('steel', [(.13 * cos(t), .60 + t * .012, .13 * sin(t)) for t in np.linspace(0, 8 * pi, 57)], .014, 5); y = 1.02; a.ball('cream', (0, y, 0), .19, 14).ball('cred', (0, y, .19), .045, 8); face(a, 'dark', (0, y), .15, .175); [a.tube('n_viol' if q < 0 else 'n_teal', [(q * .06, y + .13, 0), (q * .22, y + .30, 0), (q * .34, y + .12, 0)], [.10, .07, .02], 8).ball('gold', (q * .35, y + .09, 0), .035, 7) for q in (-1, 1)]; a.lathe('n_cream', (0, y - .22, 0), [(.05, .05), (.24, .0), (.10, .07)], 14)
def tent1(a, w, h, d): stall(a, w, h, d, pick('n_red', 'n_blue', 'n_viol'), 'n_cream', ('cred', 'bonegold', 'cream'))
def candy(a, w, h, d):   # леденцы-великаны
    a.box('n_pink', (0, .25, 0), (w, .5, d), .04).box('n_cream', (0, .52, 0), (w * 1.05, .07, d * 1.03), .02)
    for i, z in enumerate((-d * .32, 0, d * .32)): y = h - .35 - .12 * (i % 2); a.tube('cream', [(0, .5, z), (0, y, z)], .03, 7); K.at(a.w((0, y, z)), a.yaw + pi / 2); R = .27; [a.slab('cred' if q % 2 else 'cream', [(0, 0)] + [(R * cos(t), R * sin(t)) for t in np.linspace(q, q + 1, 4) * pi / 5], -.04, .04, .008) for q in range(10)]; a()
def puppet(a, w, h, d):   # сундук с куклами и ширма
    crate(a, w * .6, h * .5, d * .9, 'n_viol', 'bonegold', False); [(lambda x, m: a.ball('cream', (x, h * .5 + .34, 0), .13, 12).lathe(m, (x, h * .5 + .02, 0), [(.15, 0), (.12, .12), (.05, .24), (0, .24)], 10).lathe(m, (x, h * .5 + .43, 0), [(.12, 0), (.05, .13), (0, .24)], 9))(x, m) for x, m in ((-.42, 'n_red'), (0, 'n_blue'), (.42, 'n_teal'))]; [(K.at(a.w((x, h * .5 + .33, 0)), a.yaw), face(a, 'dark', (0, 0), .10, .125)) for x in (-.42, 0, .42)]; a(); [a.box('bonegold', (s * w * .47, h * .5, 0), (.09, h, .09), .012).ball('gold', (s * w * .47, h + .05, 0), .07, 9) for s in (-1, 1)]
def drumbig(a, w, h, d): r = w / 2; a.lathe('n_red', (0, .04, 0), [(0, 0), (r * .94, 0), (r * .94, h - .08), (0, h - .08)], 20).lathe('cream', (0, h - .045, 0), [(0, 0), (r * .95, 0), (r * .95, .02), (0, .03)], 20); [a.tube('bonegold', [(r * .97 * cos(t), y, r * .97 * sin(t)) for t in np.linspace(0, 2 * pi, 25)], .045, 7) for y in (.06, h - .06)]; n = 10; [a.tube('cream', [(r * .96 * cos(t), .1, r * .96 * sin(t)), (r * .96 * cos(t + q * pi / n), h - .1, r * .96 * sin(t + q * pi / n))], .014, 5) for t in np.arange(n) / n * 2 * pi for q in (-1, 1)]
def ringbox(a, w, h, d): r = w / 2; n = 12; [K.at(a.w((0, 0, 0)), a.yaw) and None for _ in ()]; [a.lathe('n_red' if i % 2 else 'n_cream', (0, 0, 0), [(r, 0), (r * .86, h)], 2, False, arc=0.) if 0 else a.slab('n_red', [(0, 0)], 0, 0) if 0 else None for i in ()]; a.lathe('n_blue', (0, 0, 0), [(r, 0), (r * .84, h * .92), (0, h * .92)], 18).lathe('bonegold', (0, h * .90, 0), [(r * .90, 0), (r * .90, h * .1), (0, h * .1)], 18); [(K.at(a.w((0, 0, 0)), a.yaw + t), a.slab('bonegold', [(.13 * (1 if i % 2 else .45) * sin(i * pi / 5), h * .48 + .13 * (1 if i % 2 else .45) * cos(i * pi / 5)) for i in range(10)], r * .88, r * .97)) for t in np.arange(8) / 8 * 2 * pi]; a()
def cage(a, w, h, d): a.box('n_red', (0, .22, 0), (w, .22, d), .02).box('n_red', (0, h - .10, 0), (w, .20, d), .03); [wheel(a, (s * w * .46, .2, z * d * .32), .2, 'bonegold', 'x', 6, 'bonegold') for s in (-1, 1) for z in (-1, 1)]; [a.tube('cast', [(x, .3, s * d * .46), (x, h - .18, s * d * .46)], .022, 6) for s in (-1, 1) for x in np.linspace(-w * .46, w * .46, round(w / .17))]; [a.tube('cast', [(s * w * .46, .3, z), (s * w * .46, h - .18, z)], .022, 6) for s in (-1, 1) for z in np.linspace(-d * .46, d * .46, round(d / .17))]; a.box('straw', (0, .36, 0), (w * .8, .08, d * .8), .03); a.ball('dark', (0, .62, 0), (.34, .30, .34), 12); [a.ball('neon', (s * .10, .72, .30), .035, 7).ball('neon', (s * .10, .72, -.30), .035, 7) for s in (-1, 1)]
def cannon2(a, w, h, d): cannon(a, w, h, d, 'n_red'); a.ball('bonegold', (0, h * .62, -d * .36), .10, 10)
def carousel(a, w, h, d):   # неподвижная часть: помост и купол; кони крутятся в игре
    r = w / 2; a.lathe('n_cream', (0, 0, 0), [(r * 1.0, 0), (r * 1.0, .10), (r * .96, .16), (0, .16)], 28).lathe('n_red', (0, .02, 0), [(r * 1.012, 0), (r * 1.012, .06)], 28).lathe('bonegold', (0, .16, 0), [(.62, 0), (.60, .3), (.46, .42), (.46, 2.0), (.62, 2.2), (.7, 2.5)], 16)
    n = 16; [a.cloth('n_red' if i % 2 else 'n_cream', [[(r * 1.12 * (1 - u) * cos(t), 2.5 + 1.15 * u ** .85, r * 1.12 * (1 - u) * sin(t)) for t in (np.linspace(i, i + 1, 4) / n * 2 * pi)[::-1]] for u in (.97, .7, .4, 0)], 0, None, 0.) for i in range(n)]; [a.cloth('n_blue' if i % 2 else 'n_cream', [[(r * 1.12 * cos(t), 2.5 - q * (.34 if abs(e - .5) < .4 else .20), r * 1.12 * sin(t)) for e, t in (lambda T_: list(zip(np.linspace(0, 1, 5), T_)))(np.linspace(i, i + 1, 5) / n * 2 * pi)] for q in (0, .5, 1)], 0, None, 0.) for i in range(n)]; [a.ball('bulb', (r * 1.13 * cos(t), 2.52, r * 1.13 * sin(t)), .045, 7) for t in np.arange(32) / 32 * 2 * pi]; a.ball('bonegold', (0, 3.75, 0), .16, 12).lathe('n_red', (0, 3.85, 0), [(.03, 0), (.02, .5), (0, .5)], 6); [(K.at(a.w((0, 1.4, 0)), a.yaw + t), face(a, 'n_red', (0, 0), .3, .455)) for t in np.arange(4) * pi / 2]; a(); INFO['spin'].append(dict(k='horses', p=[round(float(v), 2) for v in a.p], r=round(r * .74, 2))); [LIGHTS.append([*a.w((r * .8 * cos(t), 2.4, r * .8 * sin(t))), .35]) for t in np.arange(4) * pi / 2]
def bigtop(a, w, h, d): gift(a, w, h, d)
def counter(a, w, h, d): n = round(w / .4); [a.box('wood', (-w / 2 + (i + .5) * w / n, h * .45, 0), (w / n - .008, h * .9, d * .8), .012) for i in range(n)]; [a.box('beam', (-w / 2 + (i + .5) * w / 8, h * .95, 0), (w / 8 - .004, .08, d * 1.1), .015) for i in range(8)]; [a.box('dleat', (x, h + .005, .04), (.5, .012, .3), .004) for x in np.linspace(-w * .4, w * .4, 5)]
def rack(a, w, h, d):
    s = 1 if a.p[0] < 0 else -1; a = At(a.p, a.yaw + s * pi / 2); a(); w, d = d, w; a.box('wood', (0, h / 2, -d * .3), (w, h, .06), .015); [a.box('beam', (x * w * .49, h / 2, 0), (.09, h + .1, d), .015) for x in (-1, 0, 1)]; [a.box('beam', (0, h * y, -.02), (w, .06, d * .7), .012) for y in (.12, .52, .98)]
    INFO.setdefault('racks', []).append([*[round(float(v), 3) for v in a.p], round(float(a.yaw), 3), w, h])
ITEM = dict(crate=crate, barrel=barrel, drum=drum, sacks=sacks, cart=cart, pcart=lambda a, w, h, d: cart(a, w, h, d, 'linen'), stall=stall, well=well, tomb=tomb, coffin=coffin, fountain=fountain, still=still, herbs=herbs, altar=altar, statue=statue, pillar=pillar, cannon=cannon, shot=shot, brazier=brazier, siege=siege, rackw=rackw, throne=throne, merlon=merlon, conveyor=conveyor, press=press, toolcab=toolcab, lorry=lorry, pallets=pallets, spool=spool, shelf=shelf, furnace=furnace, ladle=ladle, boiler=boiler, gears=gears, wagon=wagon, gift=gift, stand=stand, bench=bench, ticket=ticket, jack=jack, tent1=tent1, candy=candy, puppet=puppet, drumbig=drumbig, ringbox=ringbox, cage=cage, cannon2=cannon2, carousel=carousel, bigtop=bigtop, counter=counter, rack=rack)
# ---------- крыши домов
def gable(r, h, m, wall, eave=.32, pitch=.62):   # двускатная крыша над прямоугольником
    x0, z0, x1, z1 = r; ax = x1 - x0 > z1 - z0; w = (z1 - z0) if ax else (x1 - x0); L_ = (x1 - x0) if ax else (z1 - z0); H = w / 2 * pitch; c = ((x0 + x1) / 2, h, (z0 + z1) / 2); a = At(c, 0 if ax else pi / 2); a(); n = max(1, round(L_ / 2)); k = max(1, round(w / 2.4))
    for s in (-1, 1):
        for i in range(n):
            for j in range(k): f = lambda u, v: (-L_ / 2 - .12 + (L_ + .24) * u, H * (1 - v) - eave * pitch * v, s * (w / 2 + eave) * v); q = [f(i / n, j / k), f((i + 1) / n, j / k), f((i + 1) / n, (j + 1) / k), f(i / n, (j + 1) / k)]; K.put(a.g, m, q, [[0, 3, 2, 1] if s > 0 else [0, 1, 2, 3]], False, ref='keep'); K.put(a.g, 'beam', [(x, y - .06, z) for x, y, z in q], [[0, 1, 2, 3] if s > 0 else [0, 3, 2, 1]], False, ref='keep')
        e = s * L_ / 2; K.put(a.g, wall, [(e, 0, -w / 2), (e, 0, w / 2), (e, H, 0)], [[0, 2, 1] if s > 0 else [0, 1, 2]], False, ref='keep')
    a.tube(m, [(-L_ / 2 - .12, H + .01, 0), (L_ / 2 + .12, H + .01, 0)], .07, 6)
def tower(x, z, r, h, m, roof, n=12, y0=0.):
    a = At((x, y0, z), 0); a(); k = max(3, round(h / 1.5)); [a.lathe(m, (0, h * i / k, 0), [(r, 0), (r, h / k)], n, n > 9) for i in range(k)]; a.lathe(m, (0, h, 0), [(r, 0), (r * 1.14, .3), (r * 1.14, .9), (r * .9, .9), (r * .9, .4), (0, .4)], n, n > 9); [(K.at(a.w((0, h + .9, 0)), t), a.box(m, (0, .22, r * 1.03), (.5, .44, .24), .03)) for t in np.arange(8) / 8 * 2 * pi]; a()
    if roof: a.lathe(roof, (0, h + .8, 0), [(r * 1.22, 0), (r * .7, r * 1.1), (r * .3, r * 2.2), (0, r * 3)], n, n > 9)
def ring_far(f):   # что видно за последними домами
    for i in range(30): t = i / 30 * 2 * pi + rnd(-.06, .06); d = rnd(44, 58); f(d * cos(t), d * sin(t), t, i)
# ---------- пять обликов
def solids():   # всё, что стоит у стен: вещи выше пояса, перегородки, помосты, лестницы, перила
    o = []
    for q in J['items']:
        h = max(q['s'][0], q['s'][2]) / 2
        if q['s'][1] > 1.3 or q['p'][1] > .9: o.append((q['p'][0] - h, q['p'][1], q['p'][2] - h, q['p'][0] + h, q['p'][1] + q['s'][1], q['p'][2] + h))
    for w in J['walls']: (a, b), (c, d) = w['a'], w['b']; o.append((min(a, c) - .1, w['y'][0], min(b, d) - .1, max(a, c) + .1, w['y'][1], max(b, d) + .1))
    for d in J['decks']: o.append((d['r'][0], d['y'] - .25, d['r'][1], d['r'][2], d['y'] + .1, d['r'][3]))
    for q in J['ramps']: o.append((q['r'][0], min(q['ya'], q['yb']) - .2, q['r'][1], q['r'][2], max(q['ya'], q['yb']) + .1, q['r'][3]))
    for x0, z0, x1, z1, y, h in J['rails']: o.append((min(x0, x1) - .05, y, min(z0, z1) - .05, max(x0, x1) + .05, y + h, max(z0, z1) + .05))
    return o
def hits(a, b): SOL[:] = SOL or solids(); return any(all(o[k] < b[k] and o[k + 3] > a[k] for k in range(3)) for o in SOL)
SOL = []
def clear(r, u, w, top=3.4):   # место на стене не занято
    x, y, z = on(r, u, 0, .25).p; e = (.22, w / 2) if r['ax'] == 'x' else (w / 2, .22); return not hits((x - e[0], y + .15, z - e[1]), (x + e[0], y + top, z + e[1]))
free = lambda r, u, w: abs(u - r.get('used', -99)) > .75 + w / 2 and clear(r, u, w)
def common(RUN, CR, BLK, M):
    for q in J['items']:
        if q['k'] in ITEM and q['m'] != 'none': a = At((q['p'][0], q['p'][1] - .015, q['p'][2]), q['yaw']); a(); ITEM[q['k']](a, *q['s'])
        else: print('НЕТ ВЕЩИ', q['k'])
    W = S['part']
    for w in J['walls']:   # перегородки
        (x0, z0), (x1, z1) = w['a'], w['b']; ax = abs(x1 - x0) > abs(z1 - z0); l = abs(x1 - x0) if ax else abs(z1 - z0); y0, y1 = w['y']; a = At(((x0 + x1) / 2, y0, (z0 + z1) / 2), 0 if ax else pi / 2); a(); h = y1 - y0; low = h > 1.5; mt = w['mat']; fr = W['fr']
        if w['kind'] == 'mirror': [a.box('mirg', (-l / 2 + (i + .5) * l / 2, h / 2, s * .055), (l / 2 - .06, h - .2, .02), .004) for i in (0, 1) for s in (-1, 1)]; a.box('dark', (0, h / 2, 0), (l - .02, h - .02, .08), .01); [a.box('bonegold', (0, y, 0), (l, .12, .16), .03) for y in (.06, h - .06)]; [a.box('bonegold', (x * (l / 2 - .05), h / 2, 0), (.11, h, .17), .03) for x in (-1, 0, 1)]; [a.ball('bulb', (x, h - .06, s * .10), .03, 7) for x in np.linspace(-l * .45, l * .45, 9) for s in (-1, 1)]; continue
        if mt == 'wood': n = max(1, round(l / .22)); [a.box(W['wood'][(i // W.get('strip', 99)) % len(W['wood'])], (-l / 2 + (i + .5) * l / n, h / 2, 0), (l / n - .006, h, .09), .008) for i in range(n)]; [a.box(fr, (0, y, s * .065), (l, .10, .04), .008) for s in (-1, 1) for y in ((.22, h * .55, h - .12) if low else (h / 2,))]
        elif mt == 'metal': n = max(1, round(l / .6)); k = max(1, round(h / .7)); [a.box(W['metal'], (-l / 2 + (i + .5) * l / n, (j + .5) * h / k, 0), (l / n - .002, h / k - .002, .07), .0) for i in range(n) for j in range(k)]; [a.box('cast', (0, y, s * .05), (l, .09, .04), .008) for s in (-1, 1) for y in ((.05, h * .5, h - .06) if low else (h - .06,))]
        elif mt == 'cloth': n = max(2, round(l / .5)); [a.cloth(('n_red', 'n_cream')[i % 2], [[(-l / 2 + (i + e) * l / n, h * (1 - u), s * (.05 + .035 * sin((i + e) * 6) * u)) for e in np.linspace(0, 1, 4)[::s]] for u in np.linspace(0, 1, 5)], i * .3, (0, h, 0), .012) for i in range(n) for s in (-1, 1)]
        else:
            n, k = max(1, round(l / .62)), max(1, round(h / .36))
            for j in range(k):
                o = .5 * (j % 2); X = np.clip((np.arange(n + 2) - o) / n, 0, 1); [a.box(W.get('stone', 'bstone'), ((u + v) / 2 * l - l / 2, (j + .5) * h / k, 0), ((v - u) * l - .008, h / k - .008, .17), .02) for u, v in zip(X, X[1:]) if v - u > .02]
        ends = {True: [], False: []}
        if low:   # косяки там, где проём
            for s in (-1, 1): a.box(fr, (s * (l / 2 - .045), h / 2, 0), (.11, h, .20), .012)
        elif y0 > .5: a.box(fr, (0, .05, 0), (l + .1, .13, .22), .012)
    for x0, z0, x1, z1, y, h in J['rails']:
        ax = abs(x1 - x0) > abs(z1 - z0); l = abs(x1 - x0) if ax else abs(z1 - z0); a = At(((x0 + x1) / 2, y, (z0 + z1) / 2), 0 if ax else pi / 2); a(); n = max(1, round(l / 1.1)); m = W['rail']; [a.box(m, (-l / 2 + i * l / n, h / 2, 0), (.06, h, .06), .01) for i in range(n + 1)]; [a.box(m, (-l / 2 + (i + .5) * l / n, h - .03, 0), (l / n, .06, .08), .012).box(m, (-l / 2 + (i + .5) * l / n, h * .5, 0), (l / n, .04, .04), .008) for i in range(n)]
    for d in J['decks']:
        x0, z0, x1, z1 = d['r']; y, th = d['y'], d['th']; ax = x1 - x0 > z1 - z0; l, w = (x1 - x0, z1 - z0) if ax else (z1 - z0, x1 - x0); n = round(l / (.24 if d['mat'] == 'wood' else .5)); m = 'floorwood' if d['mat'] == 'wood' else 'f_conc' if 0 else 'cast'; k = 1 if d['mat'] == 'wood' else max(1, round(w / .5))
        for i in range(n):
            for j in range(k): a = At(((x0 + (i + .5) * l / n, y, z0 + (j + .5) * w / k) if ax else (x0 + (j + .5) * w / k, y, z0 + (i + .5) * l / n)), 0 if ax else pi / 2); a(); a.box(m, (0, -.03, 0), (l / n - .008, .06, w / k - .006), .008); (a.box('rusty', (0, .002, 0), (l / n * .7, .006, .03), .001).box('rusty', (0, .002, 0), (.03, .006, w / k * .7), .001) if k > 1 else None)
        for s in (-1, 1):
            for i in range(max(1, round(l / 1.5))): q = max(1, round(l / 1.5)); u = -l / 2 + (i + .5) * l / q; c = (((x0 + x1) / 2 + u, y - .11, (z0 + z1) / 2 + s * (w / 2 - .07)) if ax else ((x0 + x1) / 2 + s * (w / 2 - .07), y - .11, (z0 + z1) / 2 + u)); a = At(c, 0 if ax else pi / 2); a(); a.box('beam' if d['mat'] == 'wood' else 'cast', (0, 0, 0), (l / q - .004, .12, .12), .012)
    for q in J['ramps']:
        if not q['layer']: continue
        x0, z0, x1, z1 = q['r']; ax = q['ax'] == 'x'; l, w = (x1 - x0, z1 - z0) if ax else (z1 - z0, x1 - x0); up = q['yb'] - q['ya']; n = round(abs(up) / .17); wd = q.get('mat') == 'wood'
        for i in range(n): t = (i + .5) / n; y = q['ya'] + up * t; c = (x0 + t * l, y, (z0 + z1) / 2) if ax else ((x0 + x1) / 2, y, z0 + t * l); a = At(c, 0 if ax else pi / 2); a(); [a.box('floorwood' if wd else 'cast', (0, -.02, (j - 1) * w / 3), (l / n + .05, .05, w / 3 - .01), .01) for j in range(3)]
        for s in (-1, 1): p = [(x0 + t * l, q['ya'] + up * t - .10, (z0 + z1) / 2 + s * w / 2 * .97) if ax else ((x0 + x1) / 2 + s * w / 2 * .97, q['ya'] + up * t - .10, z0 + t * l) for t in np.linspace(0, 1, 8)]; a = At(p[4], 0); K.at(); a.tube('beam' if wd else 'f_haz', p, .055, 4, False)
    for x, y, z, e in J['lamps']:   # лампа под потолком
        a = At((x, y, z), 0); a(); c = [v for r, v, _ in CR if r[0] <= x <= r[2] and r[1] <= z <= r[3]]; t = (max(c) - y) if c else .4; S['lamp'](a, max(.05, t))
    for n, q in J['site'].items():   # буква точки: на земле и на щите
        ch = 'A' if n == 'A' else 'B'; best = None
        c = (q[0] + q[2]) / 2, (q[1] + q[3]) / 2; G = M['G']
        for d in np.arange(0, 6, .5):
            for t in np.arange(12) / 12 * 2 * pi:
                x, z = c[0] + d * cos(t), c[1] + d * sin(t); i, j = int((x - M['BX']) / G), int((z - M['BZ']) / G); y = M['Y'][i, j]
                if np.isnan(y) or np.nanmax(M['Y'][i - 5:i + 6, j - 5:j + 6]) - np.nanmin(M['Y'][i - 5:i + 6, j - 5:j + 6]) > .02 or np.isnan(M['Y'][i - 5:i + 6, j - 5:j + 6]).any() or any(np.hypot(x - o['p'][0], z - o['p'][2]) < 1.25 + max(o['s'][0], o['s'][2]) / 2 for o in J['items'] if abs(o['p'][1] - y) < 1) or hits((x - 1.15, y + .02, z - 1.15), (x + 1.15, y + 2, z + 1.15)): continue
                best = (x, float(y), z); break
            if best: break
        if best: a = At(best, 0); K.at((best[0], best[1] + .006, best[2]), 0, -pi / 2); [a.slab(S['mark'], [(1.1 * cos(t), 1.1 * sin(t)) for t in np.linspace(u, u + .42, 5)] + [(1.0 * cos(t), 1.0 * sin(t)) for t in np.linspace(u + .42, u, 5)], 0, .006) for u in np.arange(10) / 10 * 2 * pi]; K.at((best[0], best[1] + .006, best[2] + .52), 0, -pi / 2); letter(a, ch, 1.1, S['mark'], -.004)
        near = sorted([r for r in RUN if r['kind'] == 'wall' and r['len'] > 3 and top_free(r, 0) > 3], key=lambda r: -r['len']); k = 0
        for r in near:
            m = on(r, r['len'] / 2).p
            if q[0] - 4 < m[0] < q[2] + 4 and q[1] - 4 < m[2] < q[3] + 4 and k < 3 and (U := [u for u in sorted(np.arange(.9, r['len'] - .8, .3), key=lambda u: abs(u - r['len'] / 2)) if clear(r, u, 1.6, 3.9)]): r['used'] = U[0]; a = on(r, U[0], 0); a(); banner(a, 1.25, 1.7, S['ban'][0], S['ban'][1], ch, S['ban'][2], y=min(3.6, r['y1'] - r['y0'] - .25)); k += 1
def dress(RUN, CR, BLK, M):
    common(RUN, CR, BLK, M); S['do'](RUN, CR, BLK, M)
def beams(CR, m, st=1.3, h=.16, skip=()):   # балки под потолком
    for (x0, z0, x1, z1), y, w in CR:
        if w in skip: continue
        ax = x1 - x0 < z1 - z0; l, s = (z1 - z0, x1 - x0) if ax else (x1 - x0, z1 - z0); n = max(1, int(l / st)); k = max(1, round(s / 1.6))
        for i in range(n):
            for j in range(k): u = (i + .5) / n * l; v = (j + .5) / k * s; a = At((x0 + v, y - h / 2, z0 + u) if ax else (x0 + u, y - h / 2, z0 + v), 0 if ax else pi / 2); a(); a.box(m, (0, 0, 0), (s / k, h, .15), .015)
def across(RUN, y, f, gap=5.5, most=9.5, seed=0):   # верёвки между стенами напротив
    W = [r for r in RUN if r['kind'] == 'wall' and r['len'] > 2.5]; done = []
    for r in W:
        if r['s'] < 0: continue
        for o in W:
            if o['ax'] != r['ax'] or o['s'] > 0 or not 2.5 < o['p'] - r['p'] < most: continue
            a, b = max(r['a'], o['a']), min(r['b'], o['b'])
            for t in np.arange(a + 1.2, b - .8, gap):
                hy = max(r['y0'], o['y0']) + y + rnd(-.1, .3); hy = min(hy, r['y1'] - .2, o['y1'] - .2)
                if hy < max(r['y0'], o['y0']) + 2.6: continue
                q = t + rnd(-.6, .6); p0, p1 = ((r['p'], hy, t), (o['p'], hy + rnd(-.2, .2), q)) if r['ax'] == 'x' else ((t, hy, r['p']), (q, hy + rnd(-.2, .2), o['p'])); c = ((p0[0] + p1[0]) / 2, (p0[2] + p1[2]) / 2)
                if any(np.hypot(c[0] - d[0], c[1] - d[1]) < 3 for d in done): continue
                done.append(c); f(p0, p1, len(done))
def lamp_oil(a, t): a.tube('cast', [(0, 0, 0), (0, t, 0)], .010, 5).lathe('cast', (0, -.34, 0), [(0, 0), (.09, .01), (.10, .04), (.08, .05)], 8).lathe('w_lit', (0, -.29, 0), [(.075, 0), (.09, .20)], 8).lathe('cast', (0, -.09, 0), [(.11, 0), (.05, .07), (.015, .10), (0, .10)], 8)
def lamp_shade(a, t): a.tube('cast', [(0, 0, 0), (0, t, 0)], .010, 5).lathe('f_corg' if 0 else 'cast', (0, -.16, 0), [(.26, 0), (.24, .05), (.08, .13), (.05, .18), (0, .18)], 16).ball('bulb', (0, -.15, 0), (.07, .06, .07), 10)
def lamp_wheel(a, t):
    a.tube('cast', [(0, 0, 0), (0, t, 0)], .014, 5).tube('cast', [(.42 * cos(u), -.20, .42 * sin(u)) for u in np.linspace(0, 2 * pi, 21)], .028, 6); [a.tube('cast', [(0, 0, 0), (.42 * cos(u), -.20, .42 * sin(u))], .010, 5).lathe('wax', (.42 * cos(u), -.18, .42 * sin(u)), [(.025, 0), (.025, .11), (0, .11)], 7).ball('bulb', (.42 * cos(u), -.045, .42 * sin(u)), (.014, .03, .014), 6) for u in np.arange(6) / 6 * 2 * pi]
def lamp_paper(a, t): m = pick('neon', 'bulb', 'w_lit'); a.tube('cast', [(0, 0, 0), (0, t, 0)], .008, 5).lathe(m, (0, -.36, 0), [(.05, 0), (.13, .06), (.17, .16), (.13, .27), (.05, .33)], 12).lathe('cast', (0, -.04, 0), [(.055, 0), (.055, .03), (0, .04)], 9)
def do_ash(RUN, CR, BLK, M):
    beams(CR, 'beam', 1.5)
    for r in RUN:
        if r['kind'] == 'in': band(r, 'travd', 0, .22, .05) if r['y0'] == r['y0b'] else None; continue
        if r['kind'] == 'over': [(lambda a: a.box('beam', (0, .06, .02), (1.0, .16, .12), .015))(on(r, (i + .5) * r['len'] / max(1, round(r['len'])))()) for i in range(max(1, round(r['len'])))]; continue
        if r['kind'] != 'wall': continue
        flat = r['y0'] == r['y0b']; coping(r, 'travd', .34, .16, .05); H = r['y1'] - max(r['y0'], r['y0b'])
        if flat: band(r, 'travd', 0, .34, .07)
        [(lambda a: a.tube('beam', [(0, 0, -.1), (0, rnd(-.02, .02), .34)], .055, 7))(on(r, u, H - .55)()) for u in np.arange(.5, r['len'] - .3, .85)] if r['len'] > 1.8 else None
        for k, u in enumerate(slots(r, 3.1, .3)):
            if not free(r, u, 1.6): continue
            q = G_.random(); a = on(r, u)
            if q < .20 and flat: a(); door(a, 1.05, 1.8, 'n_teal' if G_.random() < .4 else 'beam', 'travd', True); a = on(r, u, 2.55)(); awning(a, 1.7, pick('sailr', 'n_blue', 'n_teal'), 'sail', 0, .9)
            elif q < .52: a = on(r, u, H - 1.95 if H > 3.6 else 1.35)(); window(a, .62, .95, 'travd', 'pane2' if G_.random() < .8 else 'w_lit', (3, 4), 'travd', True, 'n_teal' if G_.random() < .35 else None)
            elif q < .66: a = on(r, u)(); banner(a, .95, 1.35, pick('w_wine', 'w_must', 'w_azured', 'sailr'), 'brass', pick('face', None, None), 'gold', y=min(2.85, H - .7), tail=False)
            elif q < .78: a = on(r, u, 2.75)(); awning(a, 2.2, pick('sailr', 'n_blue', 'w_must'), 'sail', 0, 1.15)
            elif q < .90: a = on(r, u, 2.35)(); lantern(a)
            if G_.random() < .25 and flat: b = on(r, u + rnd(.9, 1.3), 0, .17)(); s = rnd(.8, 1.2); b.lathe(pick('pot', 'clay'), (0, 0, 0), [(.07 * s, 0), (.14 * s, .12 * s), (.13 * s, .26 * s), (.06 * s, .34 * s), (.08 * s, .40 * s), (.06 * s, .40 * s), (0, .3 * s)], 12)
    across(RUN, 3.5, lambda p, q, i: garland(p, q, .35, flag(('w_wine', 'w_must', 'n_teal', 'sail', 'w_azure')), .34, 'coir') if i % 3 else shade(p, q))
    for r, h in BLK:
        w, d = r[2] - r[0], r[3] - r[1]; c = ((r[0] + r[2]) / 2, (r[1] + r[3]) / 2)
        if min(w, d) > 4 and G_.random() < .55: a = At((c[0], h, c[1]), 0); a(); q = min(w, d) * .30; a.lathe('a_wall2', (0, 0, 0), [(q * 1.05, 0), (q * 1.05, .7), (q, .75)], 18).lathe('a_teal' if G_.random() < .5 else 'a_wall2', (0, .75, 0), [(q * cos(t), q * .92 * sin(t)) for t in np.linspace(0, pi / 2, 8)], 18).lathe('brass', (0, .75 + q * .92, 0), [(.08, 0), (.05, .2), (.11, .3), (.02, .5), (0, .7)], 9)
        elif min(w, d) > 2.4: a = At((c[0] + rnd(-.5, .5), h, c[1]), 0); a(); s = rnd(1.4, 2.2); a.box('a_wall2', (0, s * .5, 0), (s, s, s), .05).box('travd', (0, s + .05, 0), (s + .2, .14, s + .2), .03)
    for x, z, s in ((16.5, 24.4, 1.), (-28.5, 8, 1.1), (18.5, 6, 1.2), (-12, 14, 1.), (-9.5, -5.5, .9), (32.6, -6, 1.2), (-32.5, -16, 1.2), (9.5, -16, 1.), (-14, 29, 1.1), (18, 31, 1.2)): palm(x, z, M, s)
    def far(x, z, t, i):
        a = At((x * 1.0, 0, z * 1.0), -t); a(); h = rnd(5, 9)
        if i % 5 == 0: tower(x, z, 1.8, h + 5, 'a_wall2', 'a_teal', 12)
        else: w = rnd(6, 10); a.box('a_wall' if i % 2 else 'a_wall2', (0, h / 2, 0), (w, h, w), .1).box('travd', (0, h + .1, 0), (w + .3, .3, w + .3), .05); [a.box('dark', (x_, h * .7, s * (w / 2 + .01)), (.5, .8, .04), .01) for x_ in (-w * .25, 0, w * .25) for s in (-1, 1)]
    ring_far(far)
    for i in range(16): t = i / 16 * 2 * pi; d = rnd(105, 135); a = At((d * cos(t), -2, d * sin(t)), t); K.at(a.p, t); R_ = rnd(14, 26); H = rnd(10, 24); K.lathe(a.g, 'travm' if 0 else 'travsm', (0, 0, 0), [(R_ * 1.4, 0), (R_ * 1.05, H * .35), (R_, H * .4), (R_ * .92, H * .85), (R_ * .84, H), (0, H * 1.02)], 11, True, squash=.6)
def shade(p, q):   # полотнище от солнца между домами
    p, q = np.array(p, float), np.array(q, float); a = At((p + q) / 2, 0); K.at(a.p, 0); d = q - p; u = d / np.linalg.norm(d); s = np.cross(u, (0, 1, 0)); w = 1.1; m = pick('sailr', 'sail', 'w_must')
    P = [[tuple(-d / 2 + d * t + s * w * e - np.array([0, .5 * 4 * t * (1 - t) * (1 - .25 * abs(e)), 0])) for t in np.linspace(0, 1, 9)] for e in np.linspace(-1, 1, 5)]; a.cloth(m, P, rnd(0, 6), (0, 0, 0), .012); a.cloth(m, [r[::-1] for r in P], 0, (0, 0, 0), .012)
def palm(x, z, M, s=1.):
    i, j = int((x - M['BX']) / M['G']), int((z - M['BZ']) / M['G']); h0 = M['T'][min(i, M['T'].shape[0] - 1), min(j, M['T'].shape[1] - 1)]; a = At((x, h0 - .5, z), rnd(0, 6)); a(sc=s); P = [(.10 * t * t, 3.4 * t, 0) for t in np.linspace(0, 1, 8)]; a.tube('coir', P, list(np.linspace(.17, .11, 8)), 8)
    for k in range(11): t = k / 11 * 2 * pi + rnd(-.1, .1); L_ = rnd(1.5, 1.9); dr = rnd(.5, 1.0); f = lambda u, e: (.10 + (L_ * u) * cos(t) - e * .26 * sin(t) * sin(pi * min(1, u * .9 + .1)), 3.4 + .55 * sin(u * 1.7) * (1 - .2 * dr) - dr * u * u * 1.3 - abs(e) * .12, L_ * u * sin(t) + e * .26 * cos(t) * sin(pi * min(1, u * .9 + .1))); P = [[f(u, e) for e in (-1, 0, 1)] for u in np.linspace(0, 1, 7)]; a.cloth('leafg', P, k * .6, (0, 3.4, 0), .035)
def do_plague(RUN, CR, BLK, M):
    beams(CR, 'beamd', 1.2)
    for r in RUN:
        flat = r['y0'] == r['y0b']; H = r['y1'] - max(r['y0'], r['y0b'])
        if r['kind'] == 'in': (band(r, 'beamd', 0, .30, .04) if flat else None); continue
        if r['kind'] == 'over': band(r, 'beamd', -.02, .22, .10, 1.); continue
        if r['kind'] != 'wall': continue
        band(r, 'stoned', 0, .55, .07, 1.) if flat else None; timb = r['mat'] != 'brick' and H > 3.4; band(r, 'beamd', 2.35, .18, .10, 1.5) if H > 3.2 else None; band(r, 'beamd', H - .2, .2, .12, 1.5)
        n = max(1, round(r['len'] / 1.55))
        for i in range(n + 1):
            if r['len'] > 1.2: a = on(r, min(r['len'] - .08, max(.08, i * r['len'] / n)), 2.5)(); a.box('beamd', (0, (H - 2.7) / 2, .04), (.15, H - 2.7, .08), .012)
        for i in range(n):
            u = (i + .5) * r['len'] / n; w = r['len'] / n; a = on(r, u)
            if H > 3.8 and w > 1.1 and free(r, u, 1): q = G_.random(); b = on(r, u, 2.85)(); (window(b, .66, .85, 'beamd', pick('w_lit', 'pane2', 'pane2', 'pane2'), (2, 3), 'beamd', False, pick('n_dark', 'n_teal', None)) if q < .55 else b.tube('beamd', [(-w * .42, -.2, .035), (w * .42, H - 3.1, .035)], .055, 4, False) if q < .85 else None)
            if not free(r, u, 1.2) or w < 1.1 or not flat: continue
            q = G_.random()
            if q < .17: a(); door(a, .95, 1.7, pick('beamd', 'n_dark', 'n_teal'), 'stoned'); (letterx(a) if G_.random() < .6 else None)
            elif q < .30: b = on(r, u, .85)(); window(b, .75, .95, 'beamd', 'pane2', (2, 2), 'stoned'); [b.box('woodlight', (0, y, .10), (1.1, .14, .03), .008) for y in (.2, .5, .78)]
            elif q < .40: b = on(r, u, 2.25)(); lantern(b, 'cast', 'w_lit'); LIGHTS.append([*b.w((0, -.1, .5)), .22])
            elif q < .50: b = on(r, u, 1.35)(); poster(b, .55, .75, 'page', 'cred' if G_.random() < .5 else 'dark', 0, rnd(-.08, .08))
            elif q < .58: b = on(r, u, 0, .16)(); [b.ball('sackc', (rnd(-.2, .2), .12 + .16 * j, 0), (.22, .13, .14), 9) for j in range(2)]
            elif q < .66 and H > 3.2: b = on(r, u, 2.3)(); b.tube('cast', [(0, .3, 0), (0, .3, .8)], .02, 6).tube('cast', [(0, .02, .02), (0, .3, .5)], .012, 5); K.at(b.w((0, -.08, .5)), b.yaw + pi / 2); b.slab(pick('n_dark', 'wood'), [(-.32, -.26), (.32, -.26), (.36, 0), (.32, .26), (-.32, .26), (-.36, 0)], -.02, .02, .006); face(b, 'bonegold', (0, 0), .18, .02); [b.tube('cast', [(s * .2, .26, 0), (s * .2, .38, 0)], .006, 4) for s in (-1, 1)]
    across(RUN, 3.3, lambda p, q, i: garland(p, q, .3, (flag(('linen', 'sheet', 'n_dark', 'linen'), .5, .62, False) if i % 2 else (lambda b, k: lamp_oil(b, .02) if k % 3 == 1 else None)), .62, 'coir'), 6.)
    for k, (r, h) in enumerate(BLK):
        if min(r[2] - r[0], r[3] - r[1]) > 1.9: gable(r, h, ('rooft', 'roof', 'rooft')[k % 3], 'p_wall', .34, .78 if min(r[2] - r[0], r[3] - r[1]) < 7 else .55); c = (rnd(r[0] + .8, r[2] - .8), rnd(r[1] + .8, r[3] - .8)); a = At((c[0], h, c[1]), 0); a(); a.box('brick', (0, 1.4, 0), (.62, 2.8, .62), .02).box('stoned', (0, 2.8, 0), (.78, .14, .78), .02); [a.lathe('clay', (s * .15, 2.87, 0), [(.09, 0), (.07, .3), (.05, .3), (0, .1)], 9) for s in (-1, 1)]
    def far(x, z, t, i):
        if i % 6 == 0: tower(x, z, 2.2, rnd(12, 17), 'stoned', 'roof', 8)
        else: w = rnd(6, 9); h = rnd(5, 9); a = At((x, 0, z), 0); a(); a.box(pick('p_wall', 'p_wall2', 'p_wall3'), (0, h / 2, 0), (w, h, w), .05); gable((x - w / 2, z - w / 2, x + w / 2, z + w / 2), h, pick('rooft', 'roof'), 'p_wall', .3, .9)
    ring_far(far)
    for x, z in ((-7, 21), (7, 27), (-7, 25.4)): tree(x, z, 0)
def letterx(a): [a.slab('cred', [(-.30, .5 + (0 if s > 0 else .7)), (-.24, .44 + (0 if s > 0 else .82)), (.30, 1.2 - (0 if s > 0 else .7)), (.24, 1.26 - (0 if s > 0 else .82))], .075, .08) for s in (-1, 1)]
def tree(x, z, y, s=1., m='bark'):   # голое дерево: ветки делятся по одному правилу
    a = At((x, y, z), rnd(0, 6)); a(sc=s)
    def br(p, d, l, r, k):
        q = p + d * l; mid = (p + q) / 2 + np.array([rnd(-.1, .1), 0, rnd(-.1, .1)]) * l; a.tube(m, [tuple(p), tuple(mid), tuple(q)], [r, r * .85, r * .68], 6 if k > 2 else 5)
        if k == 0: return
        for i in range(2 if k < 4 else 3): v = d * .9 + np.array([rnd(-.75, .75), rnd(-.05, .45), rnd(-.75, .75)]); br(q, v / np.linalg.norm(v), l * rnd(.62, .82), r * .66, k - 1)
    br(np.zeros(3), np.array([0, 1., 0]), 1.25, .15, 5)
def do_citadel(RUN, CR, BLK, M):
    beams(CR, 'bstone', 2.0, .22)
    for r in RUN:
        flat = r['y0'] == r['y0b']; H = r['y1'] - max(r['y0'], r['y0b'])
        if r['kind'] == 'in':
            (band(r, 'basalt', 0, .30, .05) if flat else None)
            for u in slots(r, 4.2, .6): (torch(on(r, u)(), min(1.85, H - .75)) if flat and G_.random() < .8 else None)
            continue
        if r['kind'] == 'over': band(r, 'basalt', 0, .26, .12, .7); continue
        if r['kind'] != 'wall': continue
        (band(r, 'basalt', 0, .42, .08, .9) if flat else None); band(r, 'basalt', H - .46, .20, .16, 1.); coping(r, 'bstone', .6, .10, .12)
        [(lambda a: (a.p.__setitem__(1, r['y1'] + .10), a(), a.box('bstone', (0, .33, -.16), (.62, .66, .5), .03).box('basalt', (0, .69, -.16), (.70, .10, .58), .025)))(on(r, u)) for u in np.arange(.55, r['len'] - .2, 1.15)]
        P = slots(r, 3.6, .2)
        for k in range(len(P) + 1 if len(P) else 0):
            u = r['len'] / 2 + (k - len(P) / 2) * 3.6
            if .3 < u < r['len'] - .3 and free(r, u, .6): a = on(r, u)(); a.box('bstone', (0, (H - .5) / 2, .05), (.52, H - .5, .10), .02).box('basalt', (0, .26, .055), (.62, .52, .11), .02)
        for k, u in enumerate(P):
            if not free(r, u, 1.4): continue
            q = G_.random(); a = on(r, u)
            if q < .30: a(); banner(a, 1.0, 1.9, pick('w_wine', 'w_plum', 'w_coald'), 'brass', 'face', 'gold', y=min(3.7, H - .75))
            elif q < .55 and flat: a(); torch(a, 1.95)
            elif q < .78: b = on(r, u, 2.2)(); b.slab('soot', arc(.20, 1.0), 0, .012); b.tube('basalt', [(x_, y_, .04) for x_, y_ in arc(.30, 1.06, -.03)[2:]] + [(-.15, -.03, .04)], .055, 5, False)
            elif q < .90: b = on(r, u, 2.5)(); b.ball('bstone', (0, 0, .10), (.36, .40, .20), 14); face(b, 'soot', (0, 0), .30, .285); [b.tube('bstone', [(s * .22, .28, .08), (s * .42, .52, .12), (s * .5, .36, .16)], [.10, .07, .03], 7) for s in (-1, 1)]
            else: b = on(r, u, 2.9)(); [b.tube('cast', [(s * .25, -.09 * i, .06 + .02 * (i % 2)), (s * .25, -.09 * i - .075, .06 + .02 * (i % 2))], .016, 5) for i in range(12) for s in (-1, 1)]
    across(RUN, 4.2, lambda p, q, i: garland(p, q, .45, flag(('w_wine', 'w_coald', 'w_plum')), .36, 'cast'), 9.)
    for x, z, r, h, f in ((-31.5, -31, 2.6, 13, 'roof'), (31.8, -31.4, 2.6, 13, 'roof'), (31, 29, 2.4, 10, 'roof'), (-31, 30, 2.4, 10, 'roof'), (-11.5, -17, 2.0, 12, 'roof'), (11.5, -17, 2.0, 12, 'roof'), (0, -36, 5, 17, 'roof'), (-21.5, 2, 2.0, 11, None), (17, 15, 2.6, 9, None)): tower(x, z, r, h, 'bstone', f, 14)
    def far(x, z, t, i): a = At((x * 1.5, -14, z * 1.5), t); a(); q = rnd(9, 18); h = rnd(12, 34); a.lathe('basalt', (0, 0, 0), [(q * 1.3, 0), (q, h * .4), (q * .55, h * .75), (q * .2, h * .95), (0, h)], 9, True, squash=.8)
    ring_far(far)
    for r, h in BLK:
        if min(r[2] - r[0], r[3] - r[1]) > 3 and G_.random() < .5: a = At((rnd(r[0] + 1, r[2] - 1), h, rnd(r[1] + 1, r[3] - 1)), 0); a(); a.tube('beam', [(0, 0, 0), (0, 3.6, 0)], .05, 7); a.cloth('w_wine', [[(1.5 * u, 3.5 - e * .9 - .08 * u, .10 * sin(u * 5)) for e in np.linspace(0, 1, 4)] for u in np.linspace(0, 1, 7)], rnd(0, 6), (0, 3.2, 0), .10)
def do_factory(RUN, CR, BLK, M):
    beams([c for c in CR if c[1] > 3.5], 'cast', 2.2, .30); beams([c for c in CR if c[1] <= 3.5], 'f_concd', 2.4, .12)
    for r in RUN:
        flat = r['y0'] == r['y0b']; H = r['y1'] - max(r['y0'], r['y0b'])
        if r['kind'] in ('over', 'step'): band(r, 'cast', 0, .20, .08, 1.2); n = int(r['len'] / .3); [(lambda a: a.box('f_haz' if i % 2 else 'dark', (0, .10, .085), (.29, .13, .01), .001))(on(r, (i + .5) * r['len'] / n)()) for i in range(n)] if n else None; continue
        if r['kind'] not in ('wall', 'in'): continue
        out = r['kind'] == 'wall'; (band(r, 'f_concd', 0, .40, .06, 1.2) if flat else None); (coping(r, 'f_conc', .34, .14, .05) if out else None)
        if r['len'] < 1.8: continue
        P = slots(r, 3.0, .15)
        for k in range(len(P) + 1 if P else 0):
            u = r['len'] / 2 + (k - len(P) / 2) * 3.0
            if .2 < u < r['len'] - .2 and free(r, u, .5): a = on(r, u)(); a.box('f_conc', (0, H / 2, .06), (.40, H, .12), .02)
        for u in P:
            if not free(r, u, 1.5): continue
            q = G_.random(); a = on(r, u)
            if q < .42 and H > 3.4:
                w, h = 1.9, min(1.7, H - 2.1); b = on(r, u, 1.75)(); nx, ny = 5, 3; [b.box('cast', (0, y, .03), (w + .12, .07, .07), .008) for y in (0, h)]; [b.box('cast', (s * w / 2, h / 2, .03), (.07, h, .07), .008) for s in (-1, 1)]
                for i in range(nx):
                    for j in range(ny): (b.box(pick('w_lit', 'pane2', 'pane2', 'pane2', 'soot'), (-w / 2 + (i + .5) * w / nx, (j + .5) * h / ny, .008), (w / nx - .03, h / ny - .03, .012), .0))
                [b.box('cast', (-w / 2 + i * w / nx, h / 2, .025), (.025, h, .03), .003) for i in range(1, nx)]; [b.box('cast', (0, j * h / ny, .025), (w, .025, .03), .003) for j in range(1, ny)]
            elif q < .56 and flat: a(); [a.box('f_corr' if 0 else pick('f_cor', 'f_corg'), (x, .95, .02), (.62, 1.9, .05), .0) for x in (-.32, .32)]; [a.box('cast', (s * .68, .98, .05), (.10, 1.96, .10), .01) for s in (-1, 1)]; a.box('cast', (0, 1.98, .05), (1.46, .10, .12), .01); n = 9; [a.box('f_haz' if i % 2 else 'dark', (-.6 + .15 * i, 2.09, .06), (.148, .10, .08), .002) for i in range(9)]
            elif q < .68 and H > 2.4: b = on(r, u, 2.0)(); b.box('cast', (0, .25, .05), (.86, .5, .10), .015); [b.box('steel', (0, .07 + .09 * i, .105), (.76, .05, .02), .004) for i in range(5)]
            elif q < .78: b = on(r, u, 1.5)(); poster(b, .6, .8, pick('n_cream', 'f_haz'), pick('cred', 'dark'), 0, 0)
            elif q < .88 and flat: a(); a.box('green', (0, 1.25, .06), (.5, .7, .12), .015).box('cast', (0, 1.25, .125), (.44, .62, .012), .004).ball('cred', (-.1, 1.42, .13), .03, 8).ball('pglow', (.1, 1.42, .13), .03, 8).tube('rubber', [(0, 1.6, .06), (0, 2.1, .04), (.2, H - .3, .04)], .02, 6)
        if r['len'] > 3 and H > 2.55 and flat and G_.random() < .8:   # трубы вдоль стены
            y = min(H - .45, 2.75 if H < 3.6 else H - .75); a = on(r, r['len'] / 2, y)(); L_ = r['len'] / 2 - .06; k = pick(1, 2, 2); [pipe(a, [(-L_, -.0 - .2 * i, .16), (L_, -.0 - .2 * i, .16)], (.075, .05)[i], ('rusty', 'copper')[i]) for i in range(k)]; [a.box('cast', (x, -.1, .08), (.05, .40, .16), .006) for x in np.arange(-L_ + .5, L_, 2.0)]
            if G_.random() < .6: v = rnd(-L_ + .5, L_ - .5); pipe(a, [(v, 0, .16), (v, -.5, .13), (v, -y + .05, .13)], .055, 'rusty'); K.at(a.w((v, -y + 1.2, .20)), a.yaw, pi / 2); a.tube('cred', [(.13 * cos(t), .03, .13 * sin(t)) for t in np.linspace(0, 2 * pi, 15)], .016, 6); a.tube('cred', [(-.13, .03, 0), (.13, .03, 0)], .012, 5).tube('cred', [(0, .03, -.13), (0, .03, .13)], .012, 5)
    across(RUN, 4.0, lambda p, q, i: garland(p, q, .5, (lambda b, k: lamp_shade(b, .02) if k == 2 else None), 1.6, 'rubber', .014), 7.)
    for x0, x1 in ((23.6, 24.4), (26.8, 27.6)) if 0 else (): pass
    for x in (24.9, 26.4):   # рельсы в тупике
        for z in np.arange(3, 21, 1.5): a = At((x, 0, z + .75), 0); a(); a.box('steel', (0, .035, 0), (.07, .07, 1.5), .008)
    [(lambda a: a.box('beam', (0, .01, 0), (2.3, .04, .22), .008))(At((25.65, 0, z), 0)()) for z in np.arange(3.2, 21, .75)]
    for r, h in BLK:
        w, d = r[2] - r[0], r[3] - r[1]
        if min(w, d) > 3.5:
            n = int(w / 3); a = At((r[0], h, (r[1] + r[3]) / 2), 0); a()
            for i in range(n): x = (i + .02) * w / n; L_ = w / n; P = [(x, 0), (x + L_ * .96, 0), (x + L_ * .9, L_ * .52)]; a.slab('f_cor', P, -d * .42, d * .42); a.box('w_lit' if G_.random() < .3 else 'pane2', (x + L_ * .945, L_ * .24, 0), (.05, L_ * .38, d * .78), .0)
    def far(x, z, t, i):
        a = At((x, 0, z), -t); a(); h = rnd(6, 11)
        if i % 5 == 0: a.lathe('f_brk', (0, 0, 0), [(1.6, 0), (1.35, 8), (1.1, 19), (1.25, 19.3), (1.25, 20), (.9, 20), (.9, 18)], 14); [a.lathe('n_cream', (0, y, 0), [(1.6 - y * .026, 0), (1.58 - y * .026, .8)], 14) for y in (14.5, 17)]
        elif i % 5 == 2: a.lathe('f_corr', (0, 3, 0), [(3, 0), (3, 7), (0, 8.6)], 16); [a.tube('cast', [(2.6 * cos(u), 0, 2.6 * sin(u)), (2.6 * cos(u), 3, 2.6 * sin(u))], .16, 6) for u in np.arange(6) / 6 * 2 * pi]
        else: a.box(pick('f_brk', 'f_concd', 'f_cor'), (0, h / 2, 0), (rnd(8, 11), h, 8), .05); [a.box('pane2', (0, h * q, s * 4.01), (6, h * .16, .03), .0) for q in (.35, .7) for s in (-1, 1)]
    ring_far(far)
def do_carnival(RUN, CR, BLK, M):
    tent = [c for c in CR if c[2] == 'sail']; beams([c for c in CR if c[2] != 'sail'], 'n_cream', 1.8, .12)
    for (x0, z0, x1, z1), y, _ in tent:   # мачты и растяжки шатра
        for x in (x0 + 3, x1 - 3): a = At((x, 0, (z0 + z1) / 2), 0); a(); a.tube('bonegold', [(0, 2.6, 0), (0, y, 0)], .06, 8); garland((x0, y - .5, z0 + .1), (x, y - .08, (z0 + z1) / 2), .3, bulb, .4); garland((x1, y - .5, z1 - .1), (x, y - .08, (z0 + z1) / 2), .3, bulb, .4)
    cols = ('n_red', 'n_blue', 'n_viol', 'n_teal', 'n_pink')
    for k0, r in enumerate(RUN):
        flat = r['y0'] == r['y0b']; H = r['y1'] - max(r['y0'], r['y0b'])
        if r['kind'] == 'in':
            (band(r, 'bonegold', 0, .16, .05) if flat else None); band(r, 'bonegold', H - .14, .10, .05)
            if r['mat'] == 'w_curt':   # комната зеркал
                for u in slots(r, 1.6, .25): (lambda a: (a.box('mirg', (0, 1.25, .03), (1.0, 1.9, .02), .003), [a.box('bonegold', (s * .53, 1.25, .04), (.09, 2.05, .07), .02) for s in (-1, 1)], [a.box('bonegold', (0, y, .04), (1.15, .10, .07), .02) for y in (.25, 2.25)], [a.ball('bulb', (s * .53, y, .085), .022, 6) for s in (-1, 1) for y in np.linspace(.4, 2.1, 6)]))(on(r, u)())
            continue
        if r['kind'] == 'over': n = max(1, int(r['len'] / .35)); [(lambda a, i: a.ball('bulb', (0, .10, .05), .035, 7))(on(r, (i + .5) * r['len'] / n)(), i) for i in range(n)]; continue
        if r['kind'] != 'wall': continue
        c = cols[k0 % 5]; band(r, 'n_cream', H - .30, .12, .07); (band(r, 'n_dark', 0, .30, .06) if flat else None); n = max(1, int(r['len'] / .42)); L_ = r['len'] / n
        for i in range(n): a = on(r, (i + .5) * L_); a.p[1] = r['y1']; a(); a.slab(c if i % 2 else 'n_cream', [(-L_ / 2 + .005, -.02), (L_ / 2 - .005, -.02), (L_ / 2 - .005, .26)] + [(L_ / 2 * cos(t), .26 + .16 * sin(t)) for t in np.linspace(.3, pi - .3, 5)] + [(-L_ / 2 + .005, .26)], -.03, .02); (a.ball('bulb', (0, -.12, .06), .032, 7) if i % 2 == 0 else None)
        for u in slots(r, 2.7, .2):
            if not free(r, u, 1.5): continue
            q = G_.random(); a = on(r, u)
            if q < .22: a = on(r, u, 1.45)(); poster(a, .95, 1.3, 'n_cream', pick('cred', 'n_viol', 'dark'), 0, rnd(-.06, .06))
            elif q < .42 and H > 3.2: b = on(r, u, min(H - .55, 2.9))(); awning(b, 2.1, pick(*cols), 'n_cream', 0, .9, .34); [b.box('dark', (0, -1.35, .01), (1.6, .9, .03), .005), b.box('bonegold', (0, -1.84, .06), (1.8, .08, .14), .012)] if flat else None; face(b, 'neon' if G_.random() < .5 else 'cream', (0, -1.35), .32, .03) if flat else None
            elif q < .55 and flat: a(); door(a, .95, 1.7, pick(*cols), 'bonegold', G_.random() < .5, 'brass')
            elif q < .72: b = on(r, u, 2.05)(); star(b, .42); 
            elif q < .84 and H > 3: b = on(r, u)(); banner(b, .8, 1.3, pick('n_red', 'n_viol', 'n_blue'), 'bonegold', 'face', 'cream', y=2.9)
            else: b = on(r, u, 2.0)(); b.ball('cream', (0, 0, .10), (.42, .46, .16), 14).ball('cred', (0, .0, .27), .09, 9); face(b, 'dark', (0, 0), .34, .25); [b.ball(pick('n_red', 'n_teal'), (s * .44, .16, .08), (.18, .22, .14), 9) for s in (-1, 1)]
    across(RUN, 3.2, lambda p, q, i: garland(p, q, .4, bulb if i % 2 else flag(cols + ('n_cream',)), .34, 'cast'), 3.2, 13.)
    for k, (r, h) in enumerate(BLK):
        w, d = r[2] - r[0], r[3] - r[1]
        if min(w, d) > 3.5: c = ((r[0] + r[2]) / 2, (r[1] + r[3]) / 2); q = min(w, d) * .46; a = At((c[0], h, c[1]), 0); a(); n = 12; m = cols[k % 5]; a.lathe('n_cream', (0, 0, 0), [(q, 0), (q, .8)], n, False); [a.cloth(m if i % 2 else 'n_cream', [[(q * 1.08 * (1 - u) * cos(t), .8 + q * 1.1 * u ** 1.3, q * 1.08 * (1 - u) * sin(t)) for t in (np.array([i, i + .5, i + 1]) / n * 2 * pi)[::-1]] for u in (.98, .7, .4, .15, 0)], 0, None, 0.) for i in range(n)]; a.tube('bonegold', [(0, .8 + q * 1.05, 0), (0, 2.0 + q * 1.1, 0)], .04, 6); a.cloth(m, [[(.9 * u, 1.9 + q * 1.1 - e * .45 * (1 - u), .05 * sin(u * 5)) for e in (0, .5, 1)] for u in np.linspace(0, 1, 5)], k, (0, 2 + q, 0), .12)
    def far(x, z, t, i):
        a = At((x, 0, z), pi / 2 - t + pi); a()
        if i % 7 == 3: R_ = 9; a.p[1] = 0; [a.tube('cast', [(s * 4, 0, q), (0, 11, q)], .2, 6) for s in (-1, 1) for q in (-.8, .8)]; [a.tube('n_cream', [(R_ * cos(u), 11 + R_ * sin(u), q) for u in np.linspace(0, 2 * pi, 41)], .12, 6) for q in (-.6, .6)]; [a.tube('cast', [(0, 11, 0), (R_ * cos(u), 11 + R_ * sin(u), 0)], .06, 5).box(cols[j % 5], (R_ * cos(u), 10.1 + R_ * sin(u), 0), (1.2, 1.0, 1.2), .15).ball('bulb', (R_ * cos(u + .2), 11 + R_ * sin(u + .2), .7), .14, 7) for j, u in enumerate(np.arange(12) / 12 * 2 * pi)]
        elif i % 3 == 0: q = rnd(4, 6); n = 12; m = pick(*cols); a.lathe('n_cream', (0, 0, 0), [(q, 0), (q, 4)], n, False); [a.cloth(m if j % 2 else 'n_cream', [[(q * 1.1 * (1 - u) * cos(v), 4 + q * 1.3 * u ** 1.2, q * 1.1 * (1 - u) * sin(v)) for v in (np.array([j, j + .5, j + 1]) / n * 2 * pi)[::-1]] for u in (.98, .6, .3, 0)], 0, None, 0.) for j in range(n)]
        else: h = rnd(4, 7); a.box(pick(*cols), (0, h / 2, 0), (rnd(5, 8), h, 4), .05); [a.ball('bulb', (x_, h + .1, 2.05), .1, 6) for x_ in np.linspace(-2.4, 2.4, 9)]
    ring_far(far)
def star(b, r): b.slab('bonegold', [(r * (1 if i % 2 == 0 else .45) * sin(i * pi / 5), r * (1 if i % 2 == 0 else .45) * cos(i * pi / 5)) for i in range(10)], 0, .05, .02); [b.ball('bulb', (r * .82 * sin(i * 2 * pi / 5), r * .82 * cos(i * 2 * pi / 5), .06), .035, 7) for i in range(5)]; face(b, 'dark', (0, 0), r * .42, .052)
def do_range(RUN, CR, BLK, M):
    beams(CR, 'beam', 1.6, .18)
    for r in RUN:
        H = r['y1'] - r['y0']; band(r, 'basalt', 0, .30, .06) if r['kind'] == 'in' else None
        if r['kind'] != 'in' or r['len'] < 2.5: continue
        for k, u in enumerate(slots(r, 2.6, .3)):
            a = on(r, u); p = a.p
            if p[2] < -14.5 or abs(p[0]) > 6.9 and 0 < p[2] < 3.2: continue
            if p[2] > -2.6: a(); (banner(a, .9, 1.5, *(('w_wine', 'brass', 'face', 'gold') if k % 2 else ('w_azured', 'steel', 'face', 'steel')), y=2.9) if k % 2 == 0 or r['ax'] == 'z' else torch(a, 1.9))
            else: a(); (torch(a, 1.9) if k % 2 else window(on(r, u, 1.2)(), .7, 1.1, 'beam', 'w_lit', (2, 3), 'basalt', True))
    for z in (-6.2, -9.2, -12.2):   # линии на полу
        for i in range(12): a = At((-4.6 + i * .84, .004, z), 0); a(); a.box('n_cream', (0, 0, 0), (.6, .006, .06), .001)
    for i in range(10): a = At((-4.5 + i, 0, -14.75), 0); a(); [a.box('woodlight', (0, .35 + .7 * j, 0), (.98, .68, .12), .012) for j in range(4)]
AIR = lambda top, low, sky, sun, lamp: dict(top=top, low=low, sky=sky, sun=sun, lamp=lamp)
STYLE = dict(
    range=dict(floor={'': 'flags', 'floorwood': 'floorwood', 'stone': 'flags'}, wall={'': 'bstone'}, ceil={'': 'wood'}, roof='roof', curb='basalt', part=dict(fr='beam', wood=['wood'], metal='f_cor', rail='beam'), lamp=lamp_wheel, mark='n_cream', ban=('w_wine', 'brass', 'gold'), air=AIR('100c14', '18121c', .3, ([.3, 1, .2], 'ffd9a0', 0), 'ffb868'), do=do_range),
    ash=dict(floor={'': 'sandm', 'stone': 'flags', 'stairs': 'travd'}, wall={'': 'a_wall', 'bstone': 'travd'}, ceil={'': 'a_wall2', 'bstone': 'travd'}, roof='a_wall2', curb='travd', part=dict(fr='beam', wood=['woodlight', 'wood'], strip=1, metal='f_corr', rail='beam'), lamp=lamp_oil, mark='n_red', ban=('w_wine', 'brass', 'gold'), air=AIR('86a8d8', 'f4dcb8', 1.5, ([.55, .62, .38], 'ffe0b4', 2.1), 'ffcf9a'), do=do_ash),
    plague=dict(floor={'': 'p_cob', 'ground': 'ground', 'floorwood': 'floorwood', 'stone': 'flags', 'stairs': 'stoned'}, wall={'': 'p_wall', 'brick': 'p_wall', 'plaster': 'p_wall3'}, ceil={'': 'floorwood'}, roof='rooft', curb='stoned', part=dict(fr='beamd', wood=['beamd', 'wood'], strip=1, metal='f_corr', rail='beamd'), lamp=lamp_oil, mark='n_cream', ban=('w_mossd', 'cast', 'bonegold'), air=AIR('8a9ab4', 'aab89c', 2.5, ([-.5, .45, .55], 'c8d0ff', 1.1), 'ffc68c'), do=do_plague),
    citadel=dict(floor={'': 'flags', 'ground': 'ground', 'floorwood': 'floorwood', 'stairs': 'basalt'}, wall={'': 'bstone'}, ceil={'': 'bstone'}, roof='basalt', curb='basalt', part=dict(fr='basalt', wood=['wood'], metal='cast', stone='basalt', rail='cast'), lamp=lamp_wheel, mark='n_cream', ban=('w_wine', 'brass', 'gold'), air=AIR('9a94c4', 'd8b0a4', 2.1, ([.6, .30, -.45], 'ffbc88', 2.2), 'ffc080'), do=do_citadel),
    factory=dict(floor={'': 'f_conc', 'ground': 'ground', 'metal': 'cast', 'stairs': 'cast'}, wall={'': 'f_brk'}, ceil={'': 'f_concd', 'metal': 'f_cor'}, roof='f_concd', curb='f_concd', part=dict(fr='cast', wood=['woodlight'], metal='f_corg', rail='f_haz'), lamp=lamp_shade, mark='f_haz', ban=('n_red', 'cast', 'cream'), air=AIR('9aa6b0', 'c4b89c', 2.0, ([-.35, .8, -.3], 'ffe6c0', 1.3), 'ffdcb0'), do=do_factory),
    carnival=dict(hues=('n_blue', 'n_cream', 'n_teal', 'n_red', 'n_viol', 'n_cream'), floor={'': 'ground', 'floorwood': 'floorwood', 'marble': 'tile', 'sand': 'sandm', 'stairs': 'floorwood'}, wall={'': 'n_viol', 'planks': 'n_blue', 'velvetw': 'w_curt', 'sail': 'sailr'}, ceil={'': 'n_dark', 'sail': 'sailr', 'velvetw': 'w_night'}, roof='n_dark', curb='n_red', part=dict(fr='bonegold', wood=['n_red', 'n_cream'], strip=1, metal='f_cor', rail='bonegold'), lamp=lamp_paper, mark='n_cream', ban=('n_red', 'bonegold', 'cream'), air=AIR('7a88c8', 'a888b8', 1.9, ([.4, .6, -.5], 'b8c4ff', 1.3), 'ffb0a0'), do=do_carnival))
for k_, v_ in STYLE.items(): v_['id'] = k_

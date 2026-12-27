# camp_kit.py: вещи летнего лагеря. Каждая функция лепит одну модель в свой Kit; твёрдое кладёт через K.solid
import numpy as np
from kit import Kit, R3
pi = np.pi; sin, cos = np.sin, np.cos; M = {}
def mdl(f): M[f.__name__] = f; return f
circ = lambda r, n=20, c=(0, 0), sy=1.: [(c[0] + r * cos(a), c[1] + r * sy * sin(a)) for a in np.arange(n) / n * 2 * pi]
def ring(c, r, ax='z', n=25): return [(c[0] + r * cos(a), c[1] + r * sin(a), c[2]) if ax == 'z' else (c[0] + r * cos(a), c[1], c[2] + r * sin(a)) if ax == 'y' else (c[0], c[1] + r * cos(a), c[2] + r * sin(a)) for a in np.linspace(0, 2 * pi, n)]
def log(K, a, b, r, m='bark', n=9, ends=True, seg=1.1, wob=.012, seed=0):   # бревно: чуть неровное, со светлыми спилами
    g = np.random.default_rng(seed + int(abs(a[0] * 71 + a[1] * 131 + a[2] * 37) * 10)); a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); k = max(2, int(np.ceil(L / seg)) + 1); P = a + (b - a) * np.linspace(0, 1, k)[:, None]; P[1:-1] += g.normal(0, wob, (k - 2, 3)); K.tube('p', m, P, r * g.uniform(.96, 1.04, k), n, smooth=True)
    if ends:
        d = (b - a) / L; q = int(np.abs(d).argmax()); yaw = {0: pi / 2, 1: 0, 2: 0}[q]
        for p, s in ((a, -1), (b, 1)): K.tube('p', 'woodlight', [p + d * s * .002, p + d * s * .012], [r * .90, r * .86], n, smooth=False)
R_ = .115   # радиус бревна в стене
def logwall(K, ax, c, a, b, h, holes=(), over=.28):   # стена из брёвен; дырки (от, до, низ, верх)
    n = int(round(h / (R_ * 1.82))); st = h / n
    for i in range(n):
        y = st * (i + .5); e = a - over; seg = []
        for h0, h1, y0, y1 in sorted(holes):
            if y0 - .02 < y < y1 + .02: seg.append((e, h0)); e = h1
        seg.append((e, b + over))
        for q0, q1 in seg:
            if q1 - q0 < .06: continue
            p = (lambda u: (u, y, c)) if ax == 'x' else (lambda u: (c, y, u)); log(K, p(q0), p(q1), R_, 'wood', 9, seed=i)
    e = a; T = .26
    def sol(u0, u1, y0, y1):
        if u1 - u0 > .03 and y1 - y0 > .03: K.solid(((u0 + u1) / 2, (y0 + y1) / 2, c) if ax == 'x' else (c, (y0 + y1) / 2, (u0 + u1) / 2), (u1 - u0, y1 - y0, T) if ax == 'x' else (T, y1 - y0, u1 - u0))
    for h0, h1, y0, y1 in sorted(holes):
        sol(e, h0, 0, h); sol(h0, h1, 0, y0); sol(h0, h1, y1, h); e = h1
        f = lambda u, y, du, dy: K.box('p', 'woodlight', (u, y, c) if ax == 'x' else (c, y, u), (du, dy, .34) if ax == 'x' else (.34, dy, du), .025)   # наличник
        f(h0 - .02, (y0 + y1) / 2, .13, y1 - y0 + .1); f(h1 + .02, (y0 + y1) / 2, .13, y1 - y0 + .1); f((h0 + h1) / 2, y1 + .05, h1 - h0 + .3, .14)
        if y0 > .1: f((h0 + h1) / 2, y0 - .03, h1 - h0 + .3, .10)
    sol(e, b, 0, h)
def planks(K, x0, x1, z0, z1, y=0., m='floorwood', w=.24, th=.06, ax='x'):   # настил из отдельных досок
    g = np.random.default_rng(3); L0, L1 = (z0, z1) if ax == 'x' else (x0, x1); n = max(1, int(round((L1 - L0) / w))); s = (L1 - L0) / n
    for i in range(n):
        u = L0 + s * (i + .5); dy = g.uniform(-.006, .006); a0, a1 = (x0, x1) if ax == 'x' else (z0, z1); cut = [a0, a1] if a1 - a0 < 3 else [a0, a0 + (a1 - a0) * g.uniform(.3, .7), a1]
        for q0, q1 in zip(cut[:-1], cut[1:]): K.box('p', m, ((q0 + q1) / 2, y - th / 2 + dy, u) if ax == 'x' else (u, y - th / 2 + dy, (q0 + q1) / 2), (q1 - q0 - .012, th, s - .014) if ax == 'x' else (s - .014, th, q1 - q0 - .012), .010)
def roofg(K, w, d, y, h, over=.55, m='roof', rows=7, gable=True):   # двускатная крыша, конёк вдоль X; черепица рядами
    g = np.random.default_rng(5)
    for s in (-1, 1):
        a = np.arctan2(h, d / 2); L = np.hypot(h, d / 2) + over
        for r in range(rows):
            t0 = r / rows * L; n = max(4, int((w + 2 * over) / .62)); sw = (w + 2 * over) / n; off = (r % 2) * sw / 2
            for i in range(n + (r % 2)):
                x0 = max(-w / 2 - over, -w / 2 - over + i * sw - off); x1 = min(w / 2 + over, -w / 2 - over + (i + 1) * sw - off)
                if x1 - x0 < .05: continue
                t = t0 + L / rows * .55; z, yy = s * t * cos(a), y + h - t * sin(a) + .05
                K.at(((x0 + x1) / 2, yy, z), 0, s * (a + .055)).box('p', m, (0, g.uniform(-.008, .008), 0), (x1 - x0 - .012, .055, L / rows * 1.16), .016).at()
        for x in (-w / 2 - over, w / 2 + over): P0, P1 = (x, y + h, 0), (x, y + h - L * sin(a), s * L * cos(a)); K.tube('p', 'woodlight', [P0, P1], .075, 6, smooth=False)
        K.put('p', 'wood', [(q, y + h - .03 - t * sin(a), s * t * cos(a)) for t in (0, L * .98) for q in (-w / 2 - over + .05, w / 2 + over - .05)], [[0, 1, 3, 2]], ref=(0, -50, 0))
    log(K, (-w / 2 - over - .1, y + h + .06, 0), (w / 2 + over + .1, y + h + .06, 0), .10, 'wood', 9)
    if gable:
        for x in (-w / 2, w / 2):
            n = int(h / (R_ * 1.82))
            for i in range(n): yy = (i + .5) * h / n; hw = (d / 2) * (1 - yy / h); (log(K, (x, y + yy, -hw), (x, y + yy, hw), R_, 'wood', 9, ends=False) if hw > .15 else None)
def lantern(K, x, y, z, s=1., m='gwarm'): K.lathe('p', 'iron', (x, y, z), [(.03 * s, .52 * s), (.16 * s, .42 * s), (.17 * s, .38 * s), (.02 * s, .38 * s)], 10).lathe('p', m, (x, y, z), [(.09 * s, .02 * s), (.13 * s, .20 * s), (.12 * s, .37 * s), (0, .38 * s)], 10).lathe('p', 'iron', (x, y, z), [(0, -.05 * s), (.13 * s, -.03 * s), (.14 * s, .03 * s), (0, .03 * s)], 10); [K.tube('p', 'iron', [(x + .15 * s * cos(a), y, z + .15 * s * sin(a)), (x + .16 * s * cos(a), y + .40 * s, z + .16 * s * sin(a))], .012 * s, 4, False) for a in np.arange(4) * pi / 2]
def hanglamp(K, x, y, z, top): K.tube('p', 'dark', [(x, top, z), (x, y + .22, z)], .012, 5, False).lathe('p', 'cgreen', (x, y, z), [(.30, 0), (.27, .04), (.10, .20), (.05, .24), (0, .24)], 18).lathe('p', 'cream', (x, y - .003, z), [(0, .16), (.10, .15), (.285, .01)], 18).ball('p', 'gwhite', (x, y + .03, z), .075, 12)
def bunk(K, p, yaw, a='cred', b='blue'):   # двухъярусная кровать с матрасом, подушкой и скомканным одеялом
    K.at(p, yaw); g = np.random.default_rng(int(abs(p[0] * 10 + p[2]) * 7))
    for x in (-.95, .95):
        for z in (-.42, .42): K.box('p', 'woodlight', (x, .85, z), (.09, 1.7, .09), .018)
    for y, bl in ((.38, 'green'), (1.22, b)):
        for z in (-.42, .42): K.box('p', 'woodlight', (0, y, z), (1.86, .13, .05), .015)
        for i in range(8): K.box('p', 'wood', (-.82 + i * .235, y - .02, 0), (.09, .025, .82), .006)
        K.box('p', 'ccream', (0, y + .12, 0), (1.80, .15, .78), .06, smooth=True).ball('p', 'cream', (-.68, y + .24, 0), (.18, .085, .28), 14)
        X, Z = np.linspace(-.42, .88, 12), np.linspace(-.46, .46, 9); V = [(x, y + .235 + .022 * sin(x * 9 + z * 5) + .018 * sin(z * 13 - x * 4) - .20 * max(0, abs(z) - .40) / .06 * .9, z) for z in Z for x in X]; F = [[j * 12 + i, j * 12 + i + 1, j * 12 + i + 13, j * 12 + i + 12] for j in range(8) for i in range(11)]; K.put('p', bl, V + [(q[0], q[1] - .03, q[2]) for q in V], F + [[t + 108 for t in f[::-1]] for f in F], True)
    for i in range(4): K.box('p', 'wood', (.95, .35 + i * .33, 0), (.05, .05, .36), .01)
    K.solid((0, .30, 0), (1.98, .60, .94)).solid((0, 1.25, 0), (1.98, .30, .94)); K.at()
def table(K, p, yaw, w=1.3, d=.8, h=.62, m='woodlight'):
    K.at(p, yaw); planks(K, -w / 2, w / 2, -d / 2, d / 2, h, m, .16, .045); [K.box('p', 'wood', (sx * (w / 2 - .09), (h - .05) / 2, sz * (d / 2 - .09)), (.08, h - .05, .08), .015) for sx in (-1, 1) for sz in (-1, 1)]; K.box('p', 'wood', (0, h - .10, 0), (w - .14, .09, d - .14), .01).solid((0, h / 2, 0), (w, h, d)); K.at()
def stool(K, p): K.at(p).lathe('p', 'woodlight', (0, 0, 0), [(0, .34), (.17, .34), (.18, .36), (.17, .40), (0, .40)], 16); [K.tube('p', 'wood', [(.10 * cos(a), .35, .10 * sin(a)), (.16 * cos(a), 0, .16 * sin(a))], .022, 6, False) for a in np.arange(3) * 2.09]; K.at()
def crate(K, p, z, yaw=0.):
    h = np.array(z) / 2; K.at(p, yaw).box('p', 'woodlight', (0, h[1], 0), np.array(z) * .95, .02).solid((0, h[1], 0), z); [K.box('p', 'wood', (sx * (h[0] - .03), h[1], sz * h[2] * .97), (.08, z[1], .03), .008).box('p', 'wood', (sx * h[0] * .97, h[1], sz * (h[2] - .03)), (.03, z[1], .08), .008) for sx in (-1, 1) for sz in (-1, 1)]; [K.box('p', 'wood', (0, y, sz * h[2] * .97), (z[0], .07, .03), .008).box('p', 'wood', (sz * h[0] * .97, y, 0), (.03, .07, z[2]), .008) for y in (.05, z[1] - .05) for sz in (-1, 1)]; K.at()
def barrel(K, p, k=1., m='wood'): K.at(p, .4, scale=k).lathe('p', m, (0, 0, 0), [(0, 0), (.27, 0), (.34, .25), (.355, .42), (.34, .60), (.27, .85), (.25, .85), (.25, .80), (0, .80)], 18).solid((0, .42, 0), (.6, .85, .6)); [K.lathe('p', 'iron', (0, y, 0), [(r, 0), (r + .012, .01), (r + .012, .06), (r, .07)], 18) for y, r in ((.10, .305), (.66, .322))]; K.at()
def jar(K, p, m): K.lathe('p', m, p, [(0, 0), (.055, 0), (.06, .04), (.06, .13), (.04, .16), (0, .165)], 12).lathe('p', 'steel', (p[0], p[1] + .155, p[2]), [(.042, 0), (.045, .03), (0, .032)], 12)
def shelf(K, p, yaw, w=1.6, h=1.8):
    g = np.random.default_rng(int(abs(p[0] * 13 + p[2] * 7) * 10)); K.at(p, yaw); [K.box('p', 'wood', (s * w / 2, h / 2, 0), (.05, h, .34), .01) for s in (-1, 1)]; K.box('p', 'wood', (0, h / 2, -.16), (w, h, .02), .004).solid((0, h / 2, 0), (w + .05, h, .36))
    for i in range(4):
        y = .10 + i * (h - .16) / 3; K.box('p', 'woodlight', (0, y, 0), (w - .04, .035, .32), .008); x = -w / 2 + .14
        while x < w / 2 - .12 and i < 3:
            q = g.integers(4)
            if q == 0: jar(K, (x, y + .018, g.uniform(-.05, .06)), g.choice(['green', 'cred', 'ccream', 'teal'])); x += .16
            elif q == 1: K.box('p', str(g.choice(['cred', 'cblue', 'cgreen', 'page'])), (x + .03, y + .14, -.02), (.05, .24, .18), .008); x += .07
            elif q == 2: K.box('p', str(g.choice(['woodlight', 'cyel', 'navy'])), (x + .10, y + .09, 0), (.22, .15, .22), .015); x += .28
            else: x += .16
    K.at()
# --- домик на 4 места: веранда спереди (z+), дверь спереди и сбоку, два окна, через которые можно лезть
CW, CD, CH = 6.4, 5.0, 2.5
@mdl
def cabin(K):
    y0 = .0; planks(K, -CW / 2, CW / 2, -CD / 2, CD / 2, .05, 'floorwood'); K.solid((0, -.02, 0), (CW, .14, CD))
    logwall(K, 'x', CD / 2, -CW / 2, CW / 2, CH, [(-1.75, -.65, .0, 2.05), (.75, 1.95, .78, 1.80)]); logwall(K, 'x', -CD / 2, -CW / 2, CW / 2, CH, [(-1.9, -.7, .78, 1.80)]); logwall(K, 'z', -CW / 2, -CD / 2, CD / 2, CH); logwall(K, 'z', CW / 2, -CD / 2, CD / 2, CH, [(-1.7, -.6, .0, 2.05)])
    roofg(K, CW, CD, CH, 1.75); [log(K, (x, CH + .02, -CD / 2), (x, CH + .02, CD / 2), .09, 'wood', 8, ends=False) for x in (-1.6, 0, 1.6)]
    planks(K, -CW / 2, CW / 2, CD / 2 + .14, CD / 2 + 1.75, .05, 'woodlight'); K.solid((0, -.02, CD / 2 + .95), (CW, .14, 1.7))   # веранда
    for s in (-1, 0, 1):
        x = s * (CW / 2 - .1) if s else .35; log(K, (x, 0, CD / 2 + 1.65), (x, 2.45, CD / 2 + 1.65), .085, 'bark', 8, ends=False)
    for x0, x1 in ((.35, CW / 2 - .1),): [log(K, (x0, y, CD / 2 + 1.65), (x1, y, CD / 2 + 1.65), .05, 'bark', 7, ends=False) for y in (.45, .85)]; K.solid(((x0 + x1) / 2, .5, CD / 2 + 1.65), (x1 - x0, 1., .14))
    K.at((0, CH - .06, CD / 2 + .92), 0, .24); [K.box('p', 'roof', (-CW / 2 - .1 + i * .56 + .28, .0, 0), (.545, .05, 2.0), .014) for i in range(12)]; K.at(); lantern(K, -.30, 1.72, CD / 2 + .24, .62); K.box('p', 'iron', (-.30, 2.08, CD / 2 + .20), (.05, .05, .20), .01)
    K.box('p', 'woodlight', (-1.2, 2.32, CD / 2 + .17), (.95, .26, .05), .02)
    bunk(K, (-2.12, .05, -1.85), 0); bunk(K, (2.15, .05, 1.0), pi / 2, 'cred', 'red'); table(K, (.55, .05, -.4), .1); stool(K, (-.32, .05, -.2)); stool(K, (1.05, .05, .45)); K.lathe('p', 'tin', (.35, .67, -.4), [(0, 0), (.05, 0), (.055, .09), (.048, .09), (.045, .01), (0, .01)], 14); jar(K, (.85, .67, -.25), 'ccream'); K.box('p', 'page', (.55, .68, -.55), (.24, .012, .17), .002)
    P = circ(1.0, 28, sy=.72); K.slab('p', 'rug', P, 0, .02) if 0 else K.put('p', 'rug', [(x, .062, z + .2) for x, z in P], [list(range(28))], ref=(0, 9, 0)); hanglamp(K, .5, 1.95, -.2, CH + .1)
    [K.box('p', 'iron', (CW / 2 - .18, 1.5, .9 + i * .3 - 3.0), (.08, .05, .03), .01) for i in range(0)]
@mdl
def lodge(K):   # главный корпус: столовая, кухня, комната вожатых. 18 на 10
    W, D, H = 18., 10., 3.1; planks(K, -W / 2, W / 2, -D / 2, D / 2, .05, 'floorwood', .3); K.solid((0, -.02, 0), (W, .14, D))
    logwall(K, 'x', D / 2, -W / 2, W / 2, H, [(-6.9, -5.7, .8, 1.95), (-3.2, -2.1, 0, 2.05), (2.1, 3.2, 0, 2.05), (5.7, 6.9, .8, 1.95)]); logwall(K, 'x', -D / 2, -W / 2, W / 2, H, [(-4.2, -3.0, .8, 1.95), (1.0, 2.1, 0, 2.05)]); logwall(K, 'z', -W / 2, -D / 2, D / 2, H, [(-.55, .55, 0, 2.05)]); logwall(K, 'z', W / 2, -D / 2, D / 2, H, [(-2.6, -1.4, .8, 1.95)])
    logwall(K, 'z', 4.4, -D / 2, D / 2, H, [(-3.6, -2.5, 0, 2.05), (1.6, 2.7, 0, 2.05)], 0); logwall(K, 'x', -.4, 4.4, W / 2, H, [(6.2, 7.3, 0, 2.05)], 0)
    roofg(K, W, D, H, 2.6, rows=11); [log(K, (x, H, -D / 2), (x, H, D / 2), .12, 'wood', 8, ends=False) for x in np.arange(-7.5, 8, 2.5)]
    planks(K, -5, 5, D / 2 + .14, D / 2 + 2.2, .05, 'woodlight'); K.solid((0, -.02, D / 2 + 1.15), (10, .14, 2.1)); K.at((0, H - .20, D / 2 + 1.15), 0, .20); [K.box('p', 'roof', (-5.2 + i * .58, 0, 0), (.565, .055, 2.5), .014) for i in range(19)]; K.at(); [log(K, (x, 0, D / 2 + 2.1), (x, 2.8, D / 2 + 2.1), .10, 'bark', 8, ends=False) for x in (-4.8, -1.4, 1.4, 4.8)]; [K.solid((x, 1.4, D / 2 + 2.1), (.2, 2.8, .2)) for x in (-4.8, -1.4, 1.4, 4.8)]
    for s in (-1, 1): [log(K, (s * 4.8, y, D / 2 + 2.1), (s * 1.4 if 0 else s * 3.4, y, D / 2 + 2.1), .05, 'bark', 7, ends=False) for y in (.45, .85)]; lantern(K, s * 1.4, 1.75, D / 2 + .28, .75)
    for x, z in ((-6.4, 1.8), (-6.4, -1.9), (-1.4, 1.8), (-1.4, -1.9)):   # длинные столы со скамьями, на одном брошенный ужин
        table(K, (x, .05, z), 0, 2.8, .85, .70); [K.at((x, .05, z + s * .72)).box('p', 'woodlight', (0, .38, 0), (2.7, .05, .28), .015) and [K.box('p', 'wood', (q, .18, 0), (.07, .36, .24), .01) for q in (-1.1, 1.1)] for s in (-1, 1)]; [K.solid((0, .2, 0), (2.7, .4, .28)) for _ in (0,)]; K.at((x, .05, z - .72)).solid((0, .2, 0), (2.7, .4, .28)).at()
        g = np.random.default_rng(abs(int(x * 10 + z))); [K.lathe('p', 'china', (x + q, .75, z + g.uniform(-.2, .2)), [(0, 0), (.08, .0), (.13, .02), (.13, .026), (.075, .01), (0, .008)], 16) for q in (-1, -.3, .5, 1.1)]; K.lathe('p', 'tin', (x + .1, .75, z), [(0, 0), (.10, 0), (.13, .12), (.12, .12), (.09, .01), (0, .01)], 16)
    K.box('p', 'brick', (-1.0, 1.5, -D / 2 + .5), (2.2, 3.0, .8), .04).solid((-1.0, 1.5, -D / 2 + .5), (2.2, 3., .8)).box('p', 'dark', (-1.0, .62, -D / 2 + .88), (1.15, 1.0, .10), .03).box('p', 'stone', (-1.0, 1.32, -D / 2 + .62), (2.5, .16, 1.0), .04); [K.lathe('p', 'fire', (-1.0 + x, .16, -D / 2 + .95), [(0, 0), (.08, .06), (.09, .16), (.04, h * .8), (0, h)], 9, squash=.4) for x, h in ((-.24, .30), (0, .46), (.22, .34))]; [log(K, (-1.45, .16 + .1 * (i == 2), -D / 2 + .92 + .09 * (i % 2)), (-.55, .16 + .1 * (i == 2), -D / 2 + .92 + .09 * (1 - i % 2)), .055, 'bark', 7) for i in range(3)]
    for i, x in enumerate((-1.75, -.3)): K.at((x, 1.40, -D / 2 + .6)).lathe('p', 'gold', (0, 0, 0), [(.10, 0), (.10, .03), (.03, .06), (.03, .14), (.09, .20), (.12, .30), (.10, .30), (0, .22)], 14).at()   # кубки
    log(K, (5.0, 1.0, -4.6), (8.6, 1.0, -4.6), .01, 'wood') if 0 else None   # кухня: плита, мойка, стол
    K.box('p', 'enam', (5.6, .48, -4.45), (1.1, .9, .75), .04).solid((5.6, .48, -4.45), (1.1, .9, .75)); [K.lathe('p', 'dark', (5.6 + x, .93, -4.45 + z), [(0, 0), (.14, 0), (.14, .02), (0, .02)], 16) for x in (-.27, .27) for z in (-.17, .17)]; K.lathe('p', 'tin', (5.33, .95, -4.6), [(0, 0), (.17, 0), (.19, .20), (.18, .20), (.16, .02), (0, .02)], 18); K.box('p', 'dark', (5.6, .45, -4.06), (.8, .45, .03), .02)
    K.box('p', 'woodlight', (7.6, .45, -4.5), (2.4, .85, .7), .02).box('p', 'marblew', (7.6, .90, -4.5), (2.5, .06, .76), .015).solid((7.6, .46, -4.5), (2.5, .95, .76)); shelf(K, (8.62, .05, -3.0), -pi / 2, 1.5, 2.0); table(K, (6.6, .05, -2.2), 0, 1.7, .8, .8, 'marblew')
    bunk(K, (8.25, .05, 3.0), pi / 2, 'cblue', 'yellow'); table(K, (5.5, .05, 4.3), 0, 1.5, .75, .72); shelf(K, (5.0, .05, .05), 0, 1.2, 1.9)
    hanglamp(K, -6.4, 2.25, 0, H); hanglamp(K, -1.4, 2.25, 0, H); hanglamp(K, 6.7, 2.2, -2.8, H); hanglamp(K, 6.7, 2.2, 2.4, H)
    K.at((4.4 - .16, 1.9, .3), -pi / 2).box('p', 'gold', (0, 0, 0), (1.5, 1.0, .05), .03).box('p', 'cgreen', (0, 0, .03), (1.36, .86, .03), .01); [K.box('p', str(m), (x, y, .055), (.26, .20, .008), .002) for x, y, m in ((-.45, .2, 'page'), (0, .1, 'cream'), (.42, .22, 'page'), (-.3, -.22, 'ccream'), (.2, -.2, 'page'))]; K.at()
    K.at((-1., 2.35, -D / 2 + .95)); K.ball('p', 'wood', (0, 0, 0), (.30, .22, .06), 14).ball('p', 'bark', (0, .02, .14), (.15, .19, .20), 14).ball('p', 'bark', (0, -.07, .33), (.09, .09, .13), 12).ball('p', 'dark', (0, -.05, .45), (.045, .035, .03), 8); [K.tube('p', 'bone', [(s * .08, .16, .1), (s * .28, .34, .08), (s * .34, .58, .12)], [.03, .024, .006], 7).tube('p', 'bone', [(s * .25, .30, .08), (s * .42, .36, .12), (s * .50, .50, .16)], [.02, .016, .005], 6).ball('p', 'dark', (s * .07, .06, .29), .022, 8) for s in (-1, 1)]; K.at()   # голова лося
@mdl
def gatehouse(K):   # сторожка у ворот
    W, D, H = 4.2, 3.6, 2.5; planks(K, -W / 2, W / 2, -D / 2, D / 2, .05); K.solid((0, -.02, 0), (W, .14, D)); logwall(K, 'x', D / 2, -W / 2, W / 2, H, [(-.55, .55, 0, 2.05)]); logwall(K, 'x', -D / 2, -W / 2, W / 2, H, [(-.6, .6, .8, 1.8)]); logwall(K, 'z', -W / 2, -D / 2, D / 2, H, [(-.6, .6, .8, 1.8)]); logwall(K, 'z', W / 2, -D / 2, D / 2, H, [(-1.2, -.1, 0, 2.05)]); roofg(K, W, D, H, 1.4, .45, rows=6)
    table(K, (-1.35, .05, -1.2), 0, 1.2, .7, .72); stool(K, (-1.2, .05, -.4)); K.box('p', 'dark', (-1.55, .86, -1.3), (.34, .20, .20), .03).tube('p', 'steel', [(-1.42, .95, -1.35), (-1.35, 1.35, -1.4)], .008, 5).ball('p', 'gred', (-1.46, .90, -1.19), .015, 6); K.at((-1.95, .05, .8), pi / 2); K.box('p', 'iron', (0, 1.0, .08), (.6, .85, .16), .02); K.at(); hanglamp(K, 0, 1.95, 0, H); lantern(K, -.95, 1.7, D / 2 + .24, .6)
@mdl
def boathouse(K):   # лодочный сарай: сквозной, у воды
    W, D, H = 5.4, 6.0, 2.6; planks(K, -W / 2, W / 2, -D / 2, D / 2, .05, 'wood', .28); K.solid((0, -.02, 0), (W, .14, D)); logwall(K, 'x', D / 2, -W / 2, W / 2, H, [(-.55, .55, 0, 2.05)]); logwall(K, 'x', -D / 2, -W / 2, W / 2, H, [(-.55, .55, 0, 2.05)]); logwall(K, 'z', -W / 2, -D / 2, D / 2, H, [(-.6, .6, .8, 1.8)]); logwall(K, 'z', W / 2, -D / 2, D / 2, H); roofg(K, W, D, H, 1.7, rows=8)
    [K.at((W / 2 - .25, .5 + i * .72, .3), 0, pi / 2, pi / 2 * 0).at() for i in range(0)]; shelf(K, (-W / 2 + .36, .05, -1.9), pi / 2, 1.4, 1.7); crate(K, (1.9, .05, -2.2), (.9, .7, .8), .2); barrel(K, (2.1, .05, -1.1)); barrel(K, (-2.1, .05, 2.3), .95, 'cblue')
    for y, m in ((.75, 'cred'), (1.55, 'cyel')):   # каноэ на стойке у стены
        n = 13; X = np.linspace(-1.7, 1.7, n); V = []; [V.extend([(W / 2 - .55 + .32 * np.sqrt(max(0, 1 - (x / 1.72) ** 2)) * sin(a), y - .26 * np.sqrt(max(0, 1 - (x / 1.75) ** 4)) * cos(a) + .10 * (x / 1.7) ** 4, x + .5) for a in np.linspace(-1.5, 1.5, 9)]) for x in X]; F = [[i * 9 + j, i * 9 + j + 1, i * 9 + j + 10, i * 9 + j + 9] for i in range(n - 1) for j in range(8)]; K.put('p', m, V + [(a, b + .03, c) for a, b, c in V], F + [[t + n * 9 for t in f[::-1]] for f in F], True); [K.box('p', 'wood', (W / 2 - .5, y - .30, z), (.85, .06, .08), .01) for z in (-.5, 1.5)]
    K.solid((W / 2 - .5, .9, .5), (.8, 1.8, 3.6)); hanglamp(K, 0, 2.0, 0, H)
@mdl
def shed(K):   # сарай с инструментами
    W, D, H = 4.4, 3.8, 2.4; planks(K, -W / 2, W / 2, -D / 2, D / 2, .05, 'wood'); K.solid((0, -.02, 0), (W, .14, D)); logwall(K, 'x', D / 2, -W / 2, W / 2, H, [(-1.4, -.3, 0, 2.05)]); logwall(K, 'x', -D / 2, -W / 2, W / 2, H, [(.3, 1.4, 0, 2.05)]); logwall(K, 'z', -W / 2, -D / 2, D / 2, H); logwall(K, 'z', W / 2, -D / 2, D / 2, H, [(-.6, .6, .8, 1.8)]); roofg(K, W, D, H, 1.3, .45, rows=6)
    table(K, (-1.1, .05, -1.35), 0, 1.6, .7, .75, 'wood'); shelf(K, (-W / 2 + .36, .05, .5), pi / 2, 1.5, 1.8); crate(K, (1.6, .05, 1.2), (.8, .65, .8), .1); [K.at((W / 2 - .2, 1.2, z), -pi / 2).tube('p', 'woodlight', [(0, -.7, 0), (0, .4, 0)], .018, 6).box('p', 'iron', (0, .45, 0), (.30, .12, .03), .01).at() for z in (-1.3, 1.0)]; hanglamp(K, 0, 1.9, 0, H); K.box('p', 'iron', (-.8, .86, -1.35), (.26, .12, .14), .02).box('p', 'cred', (-1.4, .88, -1.4), (.40, .18, .22), .02)
@mdl
def door(K):   # дощатая дверь на петле: петля в нуле, вправо 1.06
    for i in range(6): K.box('p', 'woodlight', (.09 + i * .177, 1.0, 0), (.168, 2.0, .055), .010)
    for y in (.35, 1.65): K.box('p', 'wood', (.53, y, .04), (1.0, .15, .035), .01).box('p', 'iron', (.30, y, .062), (.56, .05, .012), .004); [K.ball('p', 'iron', (.10 + q * .16, y, .07), .016, 6) for q in range(3)]
    K.at((.53, 1.0, .04), 0, 0, .90).box('p', 'wood', (0, 0, 0), (1.30, .13, .03), .01).at(); [K.ball('p', 'brass', (.96, .98, s * .07), (.035, .035, .025), 12) for s in (-1, 1)]
    for y in (.35, 1.65): K.tube('p', 'iron', [(0, y - .07, .02), (0, y + .07, .02)], .022, 8, False)
@mdl
def doorbits(K):   # обломки выбитой двери
    g = np.random.default_rng(4)
    for i in range(9): K.at((g.uniform(-.5, .5), .03 + .02 * (i % 3), g.uniform(-.8, .6)), g.uniform(0, 3), 0, g.uniform(-.06, .06)); L = g.uniform(.4, 1.1); K.put('p', 'woodlight', [(x, y, z) for y in (0, .045) for x, z in ((-L / 2, -.08), (L / 2 - .1, -.08), (L / 2, .0), (L / 2 - .15, .08), (-L / 2 + .08, .08))], [[0, 1, 2, 3, 4], [9, 8, 7, 6, 5]] + [[q, (q + 1) % 5, 5 + (q + 1) % 5, 5 + q] for q in range(5)])
    K.at()
@mdl
def locker(K):   # шкаф, в котором можно спрятаться: лицом в +Z
    for s in (-1, 1): K.box('p', 'teal', (s * .40, .98, 0), (.05, 1.90, .72), .012)
    K.box('p', 'teal', (0, 1.93, 0), (.88, .07, .76), .02).box('p', 'teal', (0, .06, 0), (.86, .12, .74), .02).box('p', 'teal', (0, 1.0, -.34), (.80, 1.86, .03), .005).box('p', 'dark', (0, .98, -.31), (.74, 1.76, .02), .003)
    for s in (-1, 1):
        K.box('p', 'teal', (s * .195, .99, .35), (.375, 1.76, .035), .014); [K.box('p', 'dark', (s * .195, 1.48 + i * .055, .372), (.26, .022, .012), .003) for i in range(5)]; [K.box('p', 'dark', (s * .195, .25 + i * .055, .372), (.26, .022, .012), .003) for i in range(3)]; K.box('p', 'steel', (s * .05, 1.02, .385), (.022, .16, .035), .008); [K.tube('p', 'steel', [(s * .385, y, .36), (s * .385, y + .10, .36)], .014, 6, False) for y in (.3, 1.55)]
    K.solid((0, .98, 0), (.90, 1.96, .76))
@mdl
def outhouse(K):   # деревянная будка с месяцем: тоже укрытие
    for s in (-1, 1): [K.box('p', 'woodlight', (s * .62, 1.05, -.54 + i * .216), (.05, 2.1, .206), .008) for i in range(6)]
    [K.box('p', 'woodlight', (-.53 + i * .212, 1.05, -.62), (.202, 2.1, .05), .008) for i in range(6)]; [K.box('p', 'wood', (-.40 + i * .20, 1.0, .62), (.19, 1.9, .05), .01) for i in range(5)]; [K.box('p', 'woodlight', (s * .58, 1.05, .62), (.16, 2.1, .08), .012) for s in (-1, 1)]; [K.box('p', 'woodlight', (0, y, .655), (.92, .11, .03), .008) for y in (.35, 1.6)]
    K.slab('p', 'gmoon', [(.10 * cos(a), 1.35 + .10 * sin(a)) for a in np.linspace(.8, 5.5, 14)] + [(.045 + .075 * cos(a), 1.35 + .075 * sin(a)) for a in np.linspace(5.2, 1.1, 12)], .648, .655); K.at((0, 2.18, 0), 0, .12); [K.box('p', 'roof', (-.68 + i * .272, 0, .02), (.262, .05, 1.65), .012) for i in range(6)]; K.at(); K.box('p', 'iron', (.34, 1.0, .665), (.05, .16, .04), .01).solid((0, 1.0, 0), (1.3, 2.1, 1.3))
@mdl
def pallet(K):   # заслон: щит из досок, который роняют поперёк дороги. Стоит прислонённым к столбу; ноль внизу, ось падения X
    for i in range(7): K.box('p', 'woodlight', (-.92 + i * .307, .85, 0), (.27, 1.7, .04), .010)
    for y in (.25, .85, 1.45): K.box('p', 'wood', (0, y, .045), (2.1, .16, .05), .012); [K.ball('p', 'iron', (-.92 + q * .307, y, .075), .014, 6) for q in range(7)]
@mdl
def palpost(K): [log(K, (s * 1.22, -.2, 0), (s * 1.22, 1.9, 0), .11, 'bark', 9) for s in (-1, 1)]; [K.solid((s * 1.22, .9, 0), (.24, 1.9, .24)) for s in (-1, 1)]; [K.tube('p', 'coir', ring((s * 1.22, y, 0), .125, 'y', 13), .018, 5) for s in (-1, 1) for y in (1.45, 1.49, 1.53)]
@mdl
def cage(K):   # клетка Хохотуна: кованая, с колпаком и бубенцами, внизу призрачный огонь
    K.lathe('p', 'stone', (0, 0, 0), [(0, 0), (1.05, 0), (1.05, .10), (.92, .16), (.92, .26), (0, .26)], 24, smooth=False); r = .74
    for a in np.arange(14) / 14 * 2 * pi + .22:
        if abs(((a - pi / 2 + pi) % (2 * pi)) - pi) < .42: continue
        K.tube('p', 'iron', [(r * cos(a), .26, r * sin(a)), (r * cos(a), 1.75, r * sin(a)), (r * .72 * cos(a), 2.15, r * .72 * sin(a)), (.05 * cos(a), 2.42, .05 * sin(a))], .022, 6).ball('p', 'iron', (r * cos(a), 1.0, r * sin(a)), .036, 8)
    for y, q in ((.30, .035), (1.0, .020), (1.75, .030)): K.tube('p', 'brass' if y > 1.5 else 'iron', [(r * cos(a), y, r * sin(a)) for a in np.linspace(pi / 2 + .42, pi / 2 + 2 * pi - .42, 30)], q, 7)
    K.lathe('p', 'velvetp', (0, 2.38, 0), [(.26, 0), (.20, .14), (.10, .40), (.03, .62), (0, .64)], 14).ball('p', 'gold', (0, 3.04, 0), .06, 10); [K.lathe('p', 'velvetr', (.24 * cos(a), 2.33, .24 * sin(a)), [(0, -.10), (.05, 0), (.08, .08), (0, .10)], 8).ball('p', 'gold', (.26 * cos(a), 2.20, .26 * sin(a)), .035, 8) for a in np.arange(6) * pi / 3]
    [K.lathe('p', 'ggreen', (.80 * cos(a), .16, .80 * sin(a)), [(.0, 0), (.05, .03), (.045, .08), (0, .16)], 8) for a in np.arange(7) / 7 * 2 * pi + .1]
    K.solid((0, .13, 0), (1.6, .26, 1.6)); [K.solid((r * cos(a), 1.1, r * sin(a)), (.22, 2.0, .22)) for a in np.linspace(pi / 2 + .62, pi / 2 + 2 * pi - .62, 12)]
@mdl
def cagegate(K):   # дверца клетки: петля в нуле, вправо .62
    [K.tube('p', 'iron', [(x, .30, .03 * sin(x / .62 * pi)), (x, 1.72, .03 * sin(x / .62 * pi))], .020, 6, False) for x in np.linspace(.02, .60, 5)]; [K.tube('p', 'brass', [(x, y, .03 * sin(x / .62 * pi)) for x in np.linspace(0, .62, 7)], .024, 7) for y in (.32, 1.0, 1.70)]; K.box('p', 'brass', (.55, 1.0, .05), (.13, .20, .07), .02).ball('p', 'dark', (.55, 1.0, .09), (.018, .03, .01), 8)
@mdl
def campfire(K):
    g = np.random.default_rng(8)
    for a in np.arange(13) / 13 * 2 * pi: r = g.uniform(.15, .22); K.ball('p', 'grey', (.88 * cos(a), .07, .88 * sin(a)), (r, r * .75, r * .9), 9, False)
    [log(K, (.55 * cos(a), .08, .55 * sin(a)), (.05 * cos(a + 2), .62, .05 * sin(a + 2)), .065, 'bark', 8) for a in np.arange(6) * 1.05]; K.lathe('p', 'dark', (0, .0, 0), [(0, .05), (.55, .04), (.75, .0), (0, .0)], 18, smooth=False); [K.ball('p', 'gwarm', (g.uniform(-.35, .35), .07, g.uniform(-.35, .35)), (.05, .03, .05), 6) for _ in range(12)]; K.solid((0, .2, 0), (1.5, .5, 1.5))
@mdl
def seatlog(K): log(K, (-1.15, .26, 0), (1.15, .26, 0), .25, 'bark', 14, seg=.4, wob=.015); [K.box('p', 'bark', (s * .7, .06, 0), (.16, .16, .5), .03) for s in (-1, 1)]; K.solid((0, .25, 0), (2.3, .5, .46))
@mdl
def picnic(K):
    planks(K, -.95, .95, -.38, .38, .74, 'woodlight', .19, .045); [planks(K, -.95, .95, s * .72 - .13, s * .72 + .13, .42, 'woodlight', .13, .04) for s in (-1, 1)]
    for x in (-.65, .65): [K.at((x, .36, s * .30), 0, s * .42).box('p', 'wood', (0, 0, 0), (.06, .84, .09), .01).at() for s in (-1, 1)]; K.box('p', 'wood', (x, .38, 0), (.05, .08, 1.6), .01).box('p', 'wood', (x, .69, 0), (.05, .07, .7), .01)
    K.solid((0, .38, 0), (1.9, .76, .8)).solid((0, .2, .72), (1.9, .42, .26)).solid((0, .2, -.72), (1.9, .42, .26))
@mdl
def woodpile(K):
    for r in range(5): [log(K, (-.92 + i * .235 + (r % 2) * .117, .12 + r * .20, -.42), (-.92 + i * .235 + (r % 2) * .117, .12 + r * .20, .42), .112, 'bark', 9, seg=.5) for i in range(9 - r % 2)]
    for s in (-1, 1): log(K, (s * 1.12, 0, .3), (s * 1.12, 1.3, .3), .05, 'bark', 7); log(K, (s * 1.12, 0, -.3), (s * 1.12, 1.3, -.3), .05, 'bark', 7)
    K.solid((0, .55, 0), (2.4, 1.1, .9)); K.at((1.75, 0, .2)); log(K, (0, 0, 0), (0, .42, 0), .24, 'bark', 14, seg=.2); K.solid((0, .2, 0), (.45, .42, .45)); K.at((1.72, .42, .2), .4, 0, .35).tube('p', 'woodlight', [(0, 0, 0), (0, .62, 0)], .022, 7, False).put('p', 'steel', [(x, y, z) for z in (-.012, .012) for x, y in ((-.02, .0), (.05, .06), (-.19, .10), (-.22, -.07), (-.19, -.10))], [[0, 1, 2, 3, 4], [9, 8, 7, 6, 5]] + [[q, (q + 1) % 5, 5 + (q + 1) % 5, 5 + q] for q in range(5)]).at()
@mdl
def lamppost(K): log(K, (0, -.3, 0), (0, 3.5, 0), .085, 'bark', 9); log(K, (0, 3.2, 0), (0, 3.4, .75), .05, 'bark', 7); K.tube('p', 'iron', [(0, 3.36, .68), (0, 3.12, .68)], .012, 5, False); lantern(K, 0, 2.62, .68, 1.0); K.solid((0, 1.5, 0), (.22, 3, .22))
@mdl
def signpost(K):
    log(K, (0, -.3, 0), (0, 2.7, 0), .075, 'bark', 9); K.solid((0, 1.2, 0), (.2, 2.4, .2))
    for i, (y, a) in enumerate(((2.35, .0), (2.0, pi / 2 + .3), (1.65, pi - .2))): K.at((0, y, 0), a).slab('p', 'woodlight', [(-.18, -.13), (.88, -.13), (1.08, 0), (.88, .13), (-.18, .13)], .075, .115, .012); [K.ball('p', 'iron', (0, q, .12), .015, 6) for q in (-.06, .06)]; K.at()
@mdl
def arch(K):   # въездная арка лагеря
    for s in (-1, 1): log(K, (s * 3.3, -.3, 0), (s * 3.3, 4.4, 0), .20, 'bark', 12); log(K, (s * 3.3, 3.0, 0), (s * 2.3, 4.1, 0), .09, 'bark', 8); K.solid((s * 3.3, 2, 0), (.45, 4.4, .45)); lantern(K, s * 3.3, 3.0, .32, .8)
    log(K, (-3.9, 4.2, 0), (3.9, 4.2, 0), .18, 'bark', 11); log(K, (-3.7, 5.1, 0), (3.7, 5.1, 0), .12, 'bark', 10); K.box('p', 'woodlight', (0, 4.66, 0), (5.6, .68, .10), .03); [K.box('p', 'wood', (s * 2.75, 4.66, 0), (.12, .85, .16), .02) for s in (-1, 1)]
@mdl
def gateleaf(K):   # створка ворот: петля в нуле, вправо 3.0
    [log(K, (.08, y, 0), (3.0, y, 0), .055, 'bark', 8) for y in (.35, 1.05, 1.75)]; [log(K, (x, .1, 0), (x, 2.1, 0), .06, 'bark', 8) for x in (.08, 1.5, 2.95)]; log(K, (.15, .4, .08), (2.85, 1.7, .08), .045, 'bark', 7); [K.tube('p', 'iron', ring((2.7 + .02 * i, 1.05 - i * .06, .09), .045, 'z' if i % 2 else 'x', 10), .012, 5) for i in range(5)]
@mdl
def fence(K): [log(K, (s * 1.5, -.3, 0), (s * 1.5, 1.35, 0), .075, 'bark', 8) for s in (-1,)]; [log(K, (-1.55, y, .06), (1.55, y + d, .06), .055, 'bark', 7) for y, d in ((.45, .04), (.95, -.05))]
@mdl
def lever(K): K.box('p', 'iron', (0, .55, 0), (.34, 1.1, .30), .03).box('p', 'cyel', (0, 1.12, 0), (.40, .06, .36), .015).box('p', 'dark', (0, .80, .155), (.10, .42, .01), .004).box('p', 'cred', (0, .30, .156), (.22, .14, .012), .004)
@mdl
def leverarm(K): K.tube('p', 'steel', [(0, 0, 0), (0, 0, .34)], .020, 8, False).ball('p', 'cred', (0, 0, .36), .05, 14)
@mdl
def wagon(K):   # старый пикап лагеря: перед в -Z. Без левого переднего колеса, стоит на полене, капот приоткрыт
    W = .92; T, C = 'teal', 'ccream'
    def prism(m, P, x0, x1, bv=.05):
        P = np.array(P, float); n = len(P); q = np.roll(P, -1, 0) - np.roll(P, 1, 0); nr = np.stack([q[:, 1], -q[:, 0]], 1); nr /= np.linalg.norm(nr, axis=1, keepdims=True); ar = (P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1]).sum(); nr *= np.sign(ar); I = P - nr * bv; R = [(I, x0), (P, x0 + bv), (P, x1 - bv), (I, x1)]; V = [(x, y, z) for p, x in R for z, y in p]; K.put('p', m, V, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(3) for j in range(n)] + [list(range(n)), list(range(3 * n, 4 * n))])
    def body(m, y0, y1, z0, z1, x=W): prism(m, [(z0, y0), (z1, y0), (z1, y1), (z0, y1)], -x, x, .06)
    K.box('p', 'dark', (0, .42, .1), (1.3, .16, 4.2), .04); prism('petrol', [(-2.15, .50), (-.78, .50), (-.78, 1.10), (-1.95, 1.04), (-2.18, .90)], -W * .62, W * .62, .08)   # нос узкий
    for s in (-1, 1):
        for z, f in ((-1.45, 1), (1.45, 0)):   # крылья дугой над колёсами
            A = np.linspace(-.25, pi + .25, 15); r0, r1 = .47, .53; V = []
            for x in (s * W * .60, s * (W + .10)): V += [(x, .42 + r * sin(a), z + r * 1.05 * cos(a)) for a in A for r in (r0, r1)]
            n = 30; F = [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(14)] + [[n + 2 * i, n + 2 * i + 1, n + 2 * i + 3, n + 2 * i + 2] for i in range(14)] + [[2 * i + q, 2 * i + 2 + q, n + 2 * i + 2 + q, n + 2 * i + q] for i in range(14) for q in (0, 1)] + [[0, 1, n + 1, n], [28, 29, n + 29, n + 28]]; K.put('p', 'petrol', V, F, True)
        K.box('p', 'dark', (s * (W - .02), .44, .02), (.24, .05, 1.9), .02).lathe('p', 'dark', (s * .62, .0, 0), [(0, 0)] * 2 + [(.001, .001)], 4) if 0 else K.box('p', 'dark', (s * (W - .02), .44, .02), (.24, .05, 1.9), .02)
        K.tube('p', 'steel', [(s * .60, .84, -2.10), (s * .60, .84, -2.26)], [.17, .18], 20).ball('p', 'pane2', (s * .60, .84, -2.25), (.15, .15, .05), 16)
    prism('petrol', [(-.82, .48), (.62, .48), (.62, 1.12), (-.82, 1.12)], -W, W, .05); prism('ccream', [(-.60, 1.66), (.50, 1.68), (.56, 1.78), (.40, 1.86), (-.45, 1.85), (-.64, 1.76)], -W + .04, W - .04, .05)   # кабина и крыша
    for s in (-1, 1): K.tube('p', 'petrol', [(s * (W - .06), 1.08, -.80), (s * (W - .10), 1.72, -.52)], .045, 8, False).tube('p', 'petrol', [(s * (W - .06), 1.08, .56), (s * (W - .09), 1.72, .50)], .05, 8, False).tube('p', 'petrol', [(s * (W - .06), 1.08, -.02), (s * (W - .09), 1.70, .0)], .03, 6, False).box('p', 'steel', (s * (W + .01), .95, .30), (.03, .035, .15), .01).box('p', 'steel', (s * (W + .005), 1.13, -.1), (.03, .025, 1.36), .006).tube('p', 'steel', [(s * W, 1.10, -.70), (s * (W + .20), 1.24, -.74)], .012, 5, False).ball('p', 'steel', (s * (W + .22), 1.28, -.74), (.07, .09, .02), 12)
    K.put('p', 'pane', [(-W + .10, 1.12, -.79), (W - .10, 1.12, -.79), (W - .14, 1.68, -.53), (-W + .14, 1.68, -.53)], [[0, 1, 2, 3]], ref=(0, 1.4, -9)); K.box('p', 'seaty', (0, .78, .22), (1.55, .16, .50), .06, smooth=True).box('p', 'seaty', (0, 1.08, .46), (1.55, .52, .13), .06, smooth=True).box('p', 'wood', (0, 1.02, -.64), (1.62, .20, .22), .04).tube('p', 'dark', [(-.42 + .17 * cos(a), 1.16 + .13 * sin(a), -.36 - .08 * sin(a)) for a in np.linspace(0, 2 * pi, 19)], .018, 7).tube('p', 'dark', [(-.42, 1.16, -.36), (-.42, 1.02, -.62)], .018, 6, False)
    planks(K, -W + .06, W - .06, .68, 2.32, .62, 'woodlight', .22, .05, 'z'); [[K.box('p', 'woodlight', (s * (W - .04), .78 + i * .20, 1.50), (.045, .16, 1.68), .012) for i in range(3)] and [K.box('p', 'wood', (s * (W - .01), .95, z), (.05, .66, .08), .012) for z in (.74, 1.5, 2.26)] for s in (-1, 1)]; [K.box('p', 'woodlight', (0, .78 + i * .20, 2.32), (1.72, .16, .045), .012) for i in range(3)]; K.box('p', 'woodlight', (0, .9, .68), (1.72, .5, .045), .012)
    K.at((0, .74, -2.20)); [K.box('p', 'steel', (-.33 + i * .083, 0, 0), (.025, .40, .05), .008) for i in range(9)]; K.box('p', 'dark', (0, 0, .03), (.74, .42, .02), .02).tube('p', 'steel', [(-.40, -.22, 0), (.40, -.22, 0), (.40, .20, 0), (.28, .27, 0), (-.28, .27, 0), (-.40, .20, 0), (-.40, -.22, 0)], .024, 7, False).at(); K.box('p', 'steel', (0, .44, -2.36), (1.9, .13, .08), .04).box('p', 'steel', (0, .44, 2.42), (1.9, .12, .07), .03); [K.ball('p', 'cred', (s * .78, .62, 2.40), (.06, .06, .03), 10) for s in (-1, 1)]
    K.box('p', 'dark', (0, .72, -1.4), (.8, .30, 1.0), .05).box('p', 'iron', (0, .90, -1.40), (.42, .16, .62), .03); [K.lathe('p', 'tin', (x, .97, z), [(0, 0), (.05, 0), (.05, .05), (0, .06)], 10) for x in (-.12, .12) for z in (-1.6, -1.4, -1.2)]; K.tube('p', 'rubber', [(-.2, .9, -1.8), (-.35, 1.0, -1.7), (-.3, .95, -1.2)], .03, 7)
    log(K, (-W - .02, .0, -1.45), (-W - .02, .20, -1.45), .17, 'bark', 11, seg=.1); K.solid((0, .8, 0), (1.95, 1.6, 4.6))
    crate(Kit_shim(K), (.35, .62, 1.7), (.6, .42, .5), .2)
class Kit_shim:   # ящик в кузове без своей коллизии
    def __init__(s, K): s.K = K
    def __getattr__(s, n): return (lambda *a, **k: s) if n == 'solid' else (lambda *a, **k: (getattr(s.K, n)(*a, **k), s)[1])
@mdl
def hood(K): K.box('p', 'petrol', (0, .03, -.62), (1.08, .05, 1.28), .025).box('p', 'steel', (0, .065, -.62), (.03, .02, 1.2), .006); [K.box('p', 'dark', (s * .545, -.02, -.6 + i * .10), (.012, .05, .05), .003) for s in (-1, 1) for i in range(6)]   # капот: петля сзади в нуле
@mdl
def wheel(K):   # колесо: ось X
    K.at((0, 0, 0), pi / 2); P = [(.20, -.09), (.36, -.105), (.415, -.07), (.42, 0), (.415, .07), (.36, .105), (.20, .09)]; n = 32; V = [(r * cos(a), r * sin(a), z) for r, z in P for a in np.arange(n) / n * 2 * pi]; K.put('p', 'rubber', V, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(6) for j in range(n)], True); [K.box('p', 'rubber', (.418 * cos(a), .418 * sin(a), z), (.03, .03, .055), .006) for a in np.arange(28) / 28 * 2 * pi for z in (-.05, .05)]
    for s in (-1, 1): K.tube('p', 'ccream', [(0, 0, s * .05), (0, 0, s * .085)], [.235, .225], 24, False).tube('p', 'steel', [(0, 0, s * .08), (0, 0, s * .11)], [.13, .10], 20, False); [K.ball('p', 'steel', (.165 * cos(a), .165 * sin(a), s * .088), .017, 6) for a in np.arange(5) * 1.257]
    K.at()
@mdl
def battery(K): K.box('p', 'dark', (0, .11, 0), (.34, .20, .20), .02).box('p', 'cred', (0, .222, 0), (.35, .03, .21), .010); [K.lathe('p', 'copper' if s < 0 else 'tin', (s * .11, .235, .03), [(0, 0), (.022, 0), (.018, .045), (0, .047)], 10) for s in (-1, 1)]; [K.lathe('p', 'cyel', (-.09 + i * .06, .236, -.05), [(0, 0), (.016, 0), (.016, .012), (0, .013)], 8) for i in range(4)]; K.box('p', 'cyel', (0, .11, .103), (.20, .09, .005), .001).tube('p', 'dark', [(-.13, .23, 0), (-.13, .33, 0), (.13, .33, 0), (.13, .23, 0)], .012, 6)
@mdl
def canister(K): K.box('p', 'cred', (0, .21, 0), (.33, .40, .15), .045, smooth=False); [K.box('p', 'cred', (0, .21, s * .078), (.20, .26, .012), .005) for s in (-1, 1)]; [K.at((0, .21, s * .086), 0, 0, a).box('p', 'cred', (0, 0, 0), (.30, .02, .008), .003).at() for s in (-1, 1) for a in (.85, -.85)]; [K.tube('p', 'cred', [(-.08, .41, z), (-.07, .46, z), (.06, .46, z), (.07, .41, z)], .013, 7) for z in (-.045, 0, .045)]; K.tube('p', 'steel', [(.12, .39, 0), (.17, .46, 0)], .032, 10, False).tube('p', 'dark', [(.17, .46, 0), (.18, .475, 0)], .036, 10, False)
@mdl
def keys(K):   # связка с деревянным брелоком
    K.tube('p', 'brass', ring((0, .02, 0), .055, 'y', 21), .006, 6); K.at((-.09, .015, .02), .3).lathe('p', 'cred', (0, 0, 0), [(0, -.012), (.05, -.012), (.055, 0), (.05, .014), (0, .014)], 18).at()
    for a, m in ((.2, 'steel'), (.75, 'brass'), (-.4, 'tin')): K.at((.055 * cos(a), .018 + .004 * a, .055 * sin(a)), -a).tube('p', m, ring((.03, 0, 0), .024, 'y', 15), .006, 6).box('p', m, (.11, 0, 0), (.12, .007, .014), .002).box('p', m, (.145, 0, .014), (.012, .006, .018), .001).box('p', m, (.165, 0, .012), (.010, .006, .014), .001).at()
@mdl
def oars(K):
    for s in (-1, 1): K.at((s * .09, .05, 0), s * .10); K.tube('p', 'woodlight', [(0, 0, -.95), (0, 0, .55)], .024, 8, False).slab('p', 'cred', [(-.02, 0)] * 0 + [(-.075, -.018), (.075, -.018), (.075, .018), (-.075, .018)], .55, 1.05, .01).tube('p', 'dark', [(0, 0, -1.0), (0, 0, -.82)], .029, 8, False); K.at()
@mdl
def medkit(K): K.box('p', 'white', (0, .10, 0), (.34, .20, .22), .03).box('p', 'steel', (0, .13, 0), (.345, .012, .225), .003).box('p', 'cred', (0, .09, .112), (.045, .12, .006), .002).box('p', 'cred', (0, .09, .112), (.12, .045, .006), .002).box('p', 'cred', (0, .203, 0), (.05, .005, .13), .001).box('p', 'cred', (0, .203, 0), (.13, .005, .05), .001).tube('p', 'dark', [(-.07, .20, 0), (-.06, .25, 0), (.06, .25, 0), (.07, .20, 0)], .011, 6)
@mdl
def cracker(K):   # связка петард: отвлечь маньяка
    [K.at((.045 * cos(a), .0, .045 * sin(a))).lathe('p', ('cred', 'cyel', 'cblue')[i % 3], (0, 0, 0), [(0, 0), (.026, 0), (.026, .17), (0, .172)], 12).tube('p', 'coir', [(0, .17, 0), (.01, .21, .005), (-.6 * .045 * cos(a), .245, -.6 * .045 * sin(a))], .005, 4).at() for i, a in enumerate(np.arange(6) * pi / 3)]; K.tube('p', 'coir', ring((0, .09, 0), .076, 'y', 21), .008, 5).tube('p', 'coir', [(0, .24, 0), (.02, .30, .01), (-.01, .34, 0)], .006, 5)
@mdl
def toolbox(K): K.box('p', 'cred', (0, .10, 0), (.46, .19, .22), .02).box('p', 'dark', (0, .20, 0), (.47, .02, .23), .006).box('p', 'cred', (0, .235, 0), (.44, .06, .18), .025).tube('p', 'steel', [(-.12, .26, 0), (-.10, .32, 0), (.10, .32, 0), (.12, .26, 0)], .013, 7); [K.box('p', 'steel', (s * .13, .19, .115), (.05, .07, .015), .005) for s in (-1, 1)]
@mdl
def rowboat(K):   # лодка: нос в -Z
    n = 17; Z = np.linspace(-1.9, 1.7, n); V = []; m = 11
    for z in Z: w = .72 * (1 - max(0, (-z - .1) / 1.85) ** 2.2) * (1 - .22 * max(0, z / 1.7) ** 2) + .015; h = .50 + .16 * max(0, -z / 1.9) ** 2; V += [(w * np.sign(sin(a)) * abs(sin(a)) ** .75, h - (h + .02) * max(0, cos(a)) ** .62, z) for a in np.linspace(-pi / 2, pi / 2, m)]
    F = [[i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j] for i in range(n - 1) for j in range(m - 1)]; I = [(x * .94, y + .035, z * .97) for x, y, z in V]; K.put('p', 'cblue', V, F + [list(range((n - 1) * m, n * m))], True).put('p', 'woodlight', I, [f[::-1] for f in F], True); [K.tube('p', 'ccream', [V[i * m + j] for i in range(n)], .032, 7) for j in (0, m - 1)]; K.tube('p', 'ccream', [V[(n - 1) * m + j] for j in range(m)], .028, 6); [K.box('p', 'woodlight', (0, .33, z), (w, .05, .28), .015) for z, w in ((-.75, 1.12), (.15, 1.26), (1.1, 1.14))]
    [K.lathe('p', 'steel', (s * .70, .50, -.2), [(.02, 0), (.012, .10), (.04, .12), (.04, .15), (0, .15)], 8) for s in (-1, 1)]
@mdl
def dock(K):   # причал: 9 м вдоль Z от берега (0) в воду (+9)
    planks(K, -1.1, 1.1, 0, 9, .08, 'woodlight', .26, .06); [log(K, (s * 1.02, -.05, 0), (s * 1.02, -.05, 9), .08, 'wood', 8, ends=False) for s in (-1, 1)]
    for z in (.4, 3.2, 6.0, 8.7): [log(K, (s * 1.15, -2.2, z), (s * 1.15, .65 if z > 1 else .3, z), .10, 'bark', 9) for s in (-1, 1)]
    for s in (-1, 1): K.tube('p', 'coir', [(s * 1.15, .55 - .22 * sin(t * pi), 3.2 + 2.8 * t) for t in np.linspace(0, 1, 9)], .022, 6)
    lantern(K, -1.15, .72, 8.7, .75); K.solid((0, .0, 4.5), (2.2, .16, 9)); [K.solid((s * 1.15, .8, 4.5 if s < 0 else 3.0), (.12, 1.7, 9 if s < 0 else 6)) for s in (-1, 1)]; K.solid((0, .8, 9.02), (2.3, 1.7, .12))
def rockf(K, r, seed, m='rockc', sq=.72):   # валун: сплюснутый, со сколами и мхом сверху
    g = np.random.default_rng(seed); n, k = 16, 10; t = np.linspace(.03, pi - .03, k); pl = [(lambda v: v / np.linalg.norm(v))(g.normal(0, 1, 3)) for _ in range(9)]; V = []
    for i in t:
        for j in np.arange(n) / n * 2 * pi:
            v = np.array((sin(i) * cos(j), -cos(i), sin(i) * sin(j))); q = min([1.] + [.80 / max(1e-3, v @ p) for p in pl if v @ p > .80]); V.append(v * q * r * (1, sq, .86) + (0, r * sq * .55, 0))
    F = [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(k - 1) for j in range(n)] + [list(range(n)), list(range((k - 1) * n, k * n))]; mm = [('moss' if np.mean([V[q][1] for q in f]) > r * sq * 1.28 + g.uniform(-.06, .06) * r else m) for f in F]; K.put('p', mm, V, F, False); K.solid((0, r * sq * .6, 0), (r * 1.5, r * sq * 1.7, r * 1.3))
@mdl
def rock0(K): rockf(K, .95, 3)
@mdl
def rock1(K): rockf(K, .62, 9, sq=.62)
@mdl
def rock2(K): rockf(K, 1.45, 14, sq=.8)
@mdl
def deadlog(K): log(K, (-2.1, .30, 0), (2.1, .26, .1), .30, 'bark', 14, seg=.35, wob=.03); log(K, (.6, .4, 0), (1.1, 1.05, .35), .08, 'bark', 7); log(K, (-1.0, .4, .05), (-1.35, .85, -.3), .06, 'bark', 7); [K.lathe('p', 'mush', (x, y, z), [(.0, -.05), (.02, 0), (.09, .01), (.07, .06), (0, .08)], 10) for x, y, z in ((-.3, .60, .06), (-.12, .58, -.08), (.1, .59, .09))]; K.solid((0, .3, 0), (4.2, .62, .55))
@mdl
def stump(K): log(K, (0, -.1, 0), (0, .55, 0), .34, 'bark', 15, seg=.2); [K.tube('p', 'bark', [(.25 * cos(a), .25, .25 * sin(a)), (.55 * cos(a), .06, .55 * sin(a)), (.8 * cos(a), -.08, .8 * sin(a))], [.13, .09, .03], 7) for a in (0.3, 1.6, 2.9, 4.4, 5.4)]; K.solid((0, .25, 0), (.65, .55, .65))
def bough(K, p, a, L, dr, w, m, g):   # ветка ели: загнутая вниз, зубчатый край, толщина складкой
    n = 6; d = np.array((cos(a), 0, sin(a))); s_ = np.array((-sin(a), 0, cos(a))); C, A, B = [], [], []
    for i in range(n + 1):
        t = i / n; c = p + d * L * t + np.array((0, -dr * t ** 1.5 + .10 * L * sin(t * 2.6), 0)); ww = w * (sin(min(1, t * 1.25 + .12) * pi * .82) ** .8) * (1 if i % 2 == 0 else .62) * (0 if i == n else 1); C.append(c + (0, .05 * L * (1 - t), 0)); A.append(c + s_ * ww - (0, ww * .45, 0) + d * (.10 * L if i % 2 == 0 else 0)); B.append(c - s_ * ww - (0, ww * .45, 0) + d * (.10 * L if i % 2 == 0 else 0))
    V = C + A + B; k = n + 1; F = [[i, i + 1, k + i + 1, k + i] for i in range(n)] + [[i + 1, i, 2 * k + i, 2 * k + i + 1] for i in range(n)]; K.put('p', m, V + [v - np.array((0, .02, 0)) for v in V], F + [[q + 3 * k for q in f[::-1]] for f in F], True)
def pinef(K, H, R, seed, tiers):
    g = np.random.default_rng(seed); lean = g.normal(0, .10, 2); tr = lambda y: np.array((lean[0] * (y / H) ** 2, y, lean[1] * (y / H) ** 2)); K.sway(); K.tube('p', 'bark', [tr(y) for y in np.linspace(-.3, H, 7)], np.linspace(R * .125, .03, 7), 9); [K.tube('p', 'bark', [(.1 * cos(a), .35, .1 * sin(a)), (R * .22 * cos(a), .08, R * .22 * sin(a)), (R * .36 * cos(a), -.12, R * .36 * sin(a))], [R * .10, R * .06, .02], 6) for a in np.arange(5) * 1.257 + g.uniform(0, 1)]
    y0 = max(H * .27, min(2.5, H * .42)); K.sway(.0035, (0, 0, 0), g.uniform(0, 1), 1.0)
    for i in range(tiers):
        t = i / (tiers - 1); y = y0 + (H * .96 - y0) * t ** .92; r = R * (1 - t) ** .85 + .16; n = max(4, int(9 - 4.5 * t))
        for j in range(n): a = j / n * 2 * pi + i * 1.9 + g.uniform(-.2, .2); bough(K, tr(y), a, r * g.uniform(.82, 1.1), r * g.uniform(.30, .46), r * .30, ('pineb', 'pinec')[int(g.integers(4)) == 0], g)
    K.sway()
@mdl
def pine0(K): pinef(K, 9.5, 2.5, 4, 13)
@mdl
def pine1(K): pinef(K, 7.2, 2.1, 11, 11)
@mdl
def pine2(K): pinef(K, 12.5, 2.7, 23, 16)
@mdl
def pine3(K): pinef(K, 3.0, 1.25, 31, 8)
@mdl
def bush(K):   # куст, в который можно залезть: полый внутри
    g = np.random.default_rng(6); K.sway(.010, (0, 0, 0), .3, 1.)
    for i in range(330):
        a, e = g.uniform(0, 2 * pi), g.uniform(.01, 1.0) ** 1.3 * 1.4 if i % 5 else g.uniform(0, .35); d = np.array((cos(a) * cos(e), sin(e), sin(a) * cos(e))); p = d * np.array((.92, 1.02, .92)) * g.uniform(.82, 1.05); u = np.cross(d, (0, 1, .2)); u /= np.linalg.norm(u) + 1e-9; v = d * .5 + np.array((0, .55, 0)) + g.normal(0, .25, 3); v /= np.linalg.norm(v); s = g.uniform(.19, .31); V = [p - v * s, p + u * s * .5, p + v * s * .55 + d * .05, p + v * s * 1.15, p - u * s * .5, p + d * .045]; K.put('p', ('bushl', 'bushd')[i % 3 == 0], V + [q - d * .012 for q in V], [[0, 1, 5], [1, 2, 5], [2, 3, 5], [3, 4, 5], [4, 0, 5]] + [[6 + k for k in f[::-1]] for f in ([0, 1, 5], [1, 2, 5], [2, 3, 5], [3, 4, 5], [4, 0, 5])], True)
    [K.tube('p', 'bark', [(0, -.05, 0), (.35 * cos(a), .45, .35 * sin(a)), (.62 * cos(a), .85, .62 * sin(a))], [.035, .024, .008], 5) for a in np.arange(7) * .9]; K.sway()
@mdl
def fern(K):
    g = np.random.default_rng(2); K.sway(.03, (0, 0, 0), .5, 1.5)
    for i in range(9):
        a = i * 2.4; L = g.uniform(.42, .62); d = np.array((cos(a), 0, sin(a))); s_ = np.array((-sin(a), 0, cos(a))); n = 7; V, F = [], []
        for q in range(n + 1): t = q / n; c = d * L * t + np.array((0, .52 * L * sin(t * 2.5), 0)); w = .085 * sin(min(1, t + .16) * pi * .9) * (1 if q % 2 == 0 else .55); V += [c + s_ * w - (0, w * .3, 0), c, c - s_ * w - (0, w * .3, 0)]
        for q in range(n): F += [[3 * q, 3 * q + 1, 3 * q + 4, 3 * q + 3], [3 * q + 1, 3 * q + 2, 3 * q + 5, 3 * q + 4]]
        K.put('p', 'fernm', V + [v - np.array((0, .008, 0)) for v in V], F + [[t + len(V) for t in f[::-1]] for f in F], True)
    K.sway()
@mdl
def tent(K):   # палатка: сквозная, внутри спальник
    W, D, H = 2.3, 2.8, 1.55
    for s in (-1, 1): n = 7; Z = np.linspace(-D / 2, D / 2, n); V = [(s * W / 2 * t, H * (1 - t) - .07 * sin(t * pi) - .04 * sin((z / D + .5) * pi), z) for z in Z for t in np.linspace(0, 1, 6)]; F = [[i * 6 + j, i * 6 + j + 1, i * 6 + j + 7, i * 6 + j + 6] for i in range(n - 1) for j in range(5)]; K.put('p', 'tentc', V + [(x, y - .015, z) for x, y, z in V], F + [[t + n * 6 for t in f[::-1]] for f in F], True)
    [K.tube('p', 'woodlight', [(0, 0, z), (0, H + .05, z)], .025, 7, False).tube('p', 'coir', [(0, H, z), (0, 0, z + np.sign(z) * 1.1)], .008, 4, False) for z in (-D / 2, D / 2)]; K.box('p', 'sleepb', (-.45, .07, .1), (.62, .12, 1.8), .06, smooth=True).ball('p', 'cream', (-.45, .13, -.75), (.24, .07, .15), 12); K.solid((-1.0, .3, 0), (.3, .6, D)).solid((1.0, .3, 0), (.3, .6, D))
@mdl
def totem(K):   # резной столб с мордой Хохотуна
    log(K, (0, -.2, 0), (0, 3.4, 0), .28, 'woodlight', 16, seg=.4); K.solid((0, 1.5, 0), (.6, 3.2, .6))
    for y, c in ((.7, 'cgreen'), (1.7, 'velvetp'), (2.7, 'ccream')):
        K.ball('p', c, (0, y, .10), (.34, .36, .30), 18); [K.ball('p', 'ccream', (s * .13, y + .08, .345), (.085, .10, .05), 12).ball('p', 'dark', (s * .125, y + .07, .39), (.035, .045, .02), 8) for s in (-1, 1)]; K.ball('p', 'cred', (0, y - .02, .41), .06, 12).tube('p', 'cred', [(x, y - .17 + 1.6 * x * x, .36 - .5 * x * x) for x in np.linspace(-.17, .17, 9)], .028, 7)
    [K.tube('p', 'woodlight', [(s * .25, 2.75, 0), (s * .75, 3.05, 0), (s * 1.15, 2.95, 0)], [.10, .08, .02], 8) for s in (-1, 1)]; K.lathe('p', 'cred', (0, 3.0, .05), [(.26, 0), (.18, .2), (.04, .6), (0, .62)], 14)
def blade(K, pts, x, m='steel', bv=.006): K.at((0, 0, 0), -pi / 2); K.slab('p', m, pts, -x, x, bv).at()
@mdl
def cleaver(K):   # тесак: рукоять в нуле, лезвие вперёд (-Z), остриём вниз
    K.tube('p', 'dark', [(0, 0, .13), (0, .004, .02), (0, 0, -.11)], [.021, .025, .020], 12); [K.tube('p', 'brass', [(-.026, .002, z), (.026, .002, z)], .007, 8, False) for z in (.07, 0., -.06)]; K.tube('p', 'steel', [(0, 0, .125), (0, 0, .145)], [.024, .020], 12, False).box('p', 'steel', (0, 0, -.125), (.044, .060, .030), .008)
    hole = [(-.52 + .022 * cos(a), .045 + .022 * sin(a)) for a in np.arange(12) / 12 * 2 * pi]
    V = []; F = []; P = [(-.135, .040), (-.20, .085), (-.56, .080), (-.575, .060), (-.570, -.150), (-.54, -.168), (-.18, -.160), (-.150, -.110), (-.135, -.035)]; I = [(-.15, .030), (-.205, .072), (-.55, .068), (-.560, .055), (-.555, -.085), (-.53, -.095), (-.20, -.090), (-.165, -.070), (-.15, -.030)]; n = len(P)
    for x in (-.0085, .0085): V += [(x, y, z) for z, y in I]
    V += [(0, y, z) for z, y in P]; F += [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, 2 * n + (i + 1) % n, 2 * n + i] for i in range(n)] + [[n + i, n + (i + 1) % n, 2 * n + (i + 1) % n, 2 * n + i] for i in range(n)]; K.put('p', 'steel', V, F, False)
    for x in (-1, 1): K.tube('p', 'dark', [(x * .0080, .045, -.515), (x * .0095, .045, -.515)], .020, 16, False)
@mdl
def killarm(K):   # правая рука Мясника от первого лица: кулак в нуле держит рукоять, предплечье уходит назад-вниз
    for i in range(4): z = -.052 + i * .033; K.tube('p', 'bglove', [(-.030, .030, z), (-.048, .002, z), (-.034, -.032, z), (.006, -.036, z)], [.019, .0205, .0195, .017], 12)
    K.ball('p', 'bglove', (.026, .006, .000), (.034, .044, .066), 20); K.tube('p', 'bglove', [(.030, .032, -.030), (.012, .046, -.058), (-.018, .040, -.066)], [.022, .021, .017], 12)
    K.tube('p', 'bglove', [(.030, -.005, .02), (.055, -.045, .10), (.085, -.10, .22)], [.042, .052, .064], 18).tube('p', 'bglove', [(.083, -.097, .212), (.089, -.107, .235)], [.074, .076], 18, False); K.tube('p', 'bskin', [(.085, -.10, .22), (.13, -.18, .42)], [.060, .078], 18, False).tube('p', 'bshirt', [(.125, -.17, .40), (.19, -.29, .70)], [.095, .12], 18, False)

# ---- вещи остальных маньяков: рукоять в нуле, вперёд -Z
@mdl
def machete(K):   # мачете охотника: длинное, зазубренное, рукоять в обмотке
    K.tube('p', 'dleat', [(0, 0, .12), (0, .005, .03), (0, 0, -.09)], [.020, .024, .019], 12); [K.tube('p', 'crust', [(0, 0, z), (0, 0, z - .012)], .0255, 12, False) for z in (.09, .06, .03, 0., -.03)]; K.box('p', 'rusty', (0, 0, -.10), (.030, .075, .022), .006)
    P = [(-.11, .028), (-.40, .036), (-.62, .050), (-.70, .030), (-.735, -.015), (-.68, -.068), (-.50, -.072), (-.30, -.052), (-.11, -.030)]; I = [(z * .985 - .003, y * .62) for z, y in P]; n = len(P); V = [(x, y, z) for x in (-.0055, .0055) for z, y in I] + [(0, y, z) for z, y in P]
    K.put('p', 'steel', V, [list(range(n)), list(range(n, 2 * n))] + [[i, (i + 1) % n, 2 * n + (i + 1) % n, 2 * n + i] for i in range(n)] + [[n + i, n + (i + 1) % n, 2 * n + (i + 1) % n, 2 * n + i] for i in range(n)], False)
    for i in range(7): K.box('p', 'rusty', (0, .036 + .003 * i, -.20 - i * .055), (.006, .020, .020), .002)
@mdl
def xbow(K):   # арбалет следопыта: ложе, стальные плечи, ворот, прицельная трубка
    K.slab('p', 'gunwood', [(-.030, .02), (.030, .02), (.034, -.02), (.026, -.055), (-.026, -.055), (-.034, -.02)], .10, -.62, .010).slab('p', 'gunwood', [(-.024, .025), (.024, .025), (.028, -.13), (-.028, -.13)], .42, .30, .012); K.tube('p', 'gunwood', [(0, -.010, .08), (0, -.030, .20), (0, -.045, .34)], [.034, .028, .040], 12)
    K.box('p', 'dark', (0, .026, -.26), (.022, .012, .68), .004).box('p', 'brass', (0, -.02, -.60), (.080, .085, .050), .010); K.tube('p', 'dark', [(0, -.055, -.05), (0, -.10, -.02), (0, -.13, .02)], [.018, .020, .017], 10)
    for s in (1, -1): K.tube('p', 'steel', [(s * .03, 0, -.61), (s * .18, .010, -.60), (s * .31, .012, -.53), (s * .385, .006, -.43)], [.021, .018, .013, .008], 10); K.tube('p', 'crust', [(s * .380, .008, -.435), (s * .02, .034, -.14)], .0040, 6, False); K.tube('p', 'crust', [(s * .10, .006, -.605), (s * .135, .008, -.603)], .024, 10, False)
    K.tube('p', 'brass', [(0, .085, -.30), (0, .085, -.06)], .020, 14, False).tube('p', 'steel', [(0, .085, -.31), (0, .085, -.29)], .026, 14, False).ball('p', 'blue', (0, .085, -.305), (.021, .021, .006), 12).box('p', 'brass', (0, .055, -.24), (.014, .05, .018), .003).box('p', 'brass', (0, .055, -.11), (.014, .05, .018), .003)
    K.tube('p', 'steel', [(.0, -.01, -.625), (0, -.075, -.66), (0, -.08, -.60)], .008, 8)
@mdl
def bolt(K): K.tube('p', 'woodlight', [(0, 0, .22), (0, 0, -.20)], .0075, 8, False); K.tube('p', 'steel', [(0, 0, -.19), (0, 0, -.22), (0, 0, -.29)], [.012, .016, .001], 8, False); [K.box('p', 'cred', (.018 * cos(a), .018 * sin(a), .17), (.030 if abs(cos(a)) > .7 else .003, .030 if abs(sin(a)) > .7 else .003, .075), .001) for a in (0, pi / 2, pi, 3 * pi / 2)]
@mdl
def beartrap(K):   # капкан раскрыт: дуги с зубьями лежат, посередине тарелка
    K.box('p', 'rusty', (0, .018, 0), (.74, .020, .055), .005).box('p', 'rusty', (0, .018, 0), (.055, .018, .30), .005).lathe('p', 'steel', (0, .026, 0), [(0, 0), (.085, 0), (.090, .008), (0, .014)], 18)
    for s in (1, -1):
        P = [(.29 * cos(a), .030 + .012 * sin(a), s * (.02 + .27 * sin(a))) for a in np.linspace(0, pi, 7)]; K.tube('p', 'rusty', P, .0125, 8)
        for a in np.linspace(.25, pi - .25, 9): c = np.array((.29 * cos(a), .032 + .012 * sin(a), s * (.02 + .27 * sin(a)))); K.tube('p', 'steel', [c, c + (-.018 * cos(a), .055, -.028 * s * sin(a))], [.0125, .001], 6, False)
        K.tube('p', 'steel', [(s * .30, .02, 0), (s * .37, .045, 0), (s * .44, .02, 0)], [.020, .026, .018], 8)
    for i in range(7): K.tube('p', 'dark', [(.44 + i * .035, .012, .010 * (-1) ** i), (.465 + i * .035, .012, -.010 * (-1) ** i)], .008, 6)
    K.tube('p', 'rusty', [(.70, .10, 0), (.70, -.10, 0)], .014, 8, False)
@mdl
def beartrapc(K):   # захлопнулся
    K.box('p', 'rusty', (0, .018, 0), (.74, .020, .055), .005).box('p', 'rusty', (0, .018, 0), (.055, .018, .30), .005)
    for s in (1, -1):
        K.tube('p', 'rusty', [(.29 * cos(a), .03 + .255 * sin(a), s * (.018 + .075 * sin(a))) for a in np.linspace(0, pi, 7)], .0125, 8)
        for a in np.linspace(.3, pi - .3, 9): c = np.array((.29 * cos(a), .03 + .255 * sin(a), s * (.018 + .075 * sin(a)))); K.tube('p', 'steel', [c, c + (-.015 * cos(a), -.012, -.055 * s)], [.0125, .001], 6, False)
        K.tube('p', 'steel', [(s * .30, .02, 0), (s * .37, .045, 0), (s * .44, .02, 0)], [.020, .026, .018], 8)
    for i in range(7): K.tube('p', 'dark', [(.44 + i * .035, .012, .010 * (-1) ** i), (.465 + i * .035, .012, -.010 * (-1) ** i)], .008, 6)
@mdl
def rockwall(K):   # глыбы, которыми громила заваливает проход: 2.6 м в ширину, 1.9 в высоту
    g = np.random.default_rng(6); K.solid((0, .85, 0), (2.7, 1.7, .8))
    for i, (x, y, r) in enumerate(((-1.0, .42, .50), (-.28, .46, .56), (.48, .40, .52), (1.10, .38, .44), (-.72, 1.10, .44), (.08, 1.14, .47), (.80, 1.04, .40), (-.30, 1.62, .33), (.42, 1.60, .29), (-1.25, .95, .27), (1.28, .92, .24))):
        n = 16; V = []; q = g.normal(size=(13, 3)); q /= np.linalg.norm(q, axis=1)[:, None]; cu = g.uniform(.66, .84, 13)
        for t in np.linspace(.05, pi - .05, 11):
            for a in np.arange(n) / n * 2 * pi: d = np.array((np.sin(t) * np.cos(a), np.cos(t), np.sin(t) * np.sin(a))); k = min([1.] + [w_ / max(.01, float(d @ e)) for e, w_ in zip(q, cu)]) * 1.15; V.append(np.array((x, y, .10 * (-1) ** i)) + d * k * r * (1.05, .95, .82))
        F = [[j * n + m, (j + 1) * n + m, (j + 1) * n + (m + 1) % n, j * n + (m + 1) % n] for j in range(10) for m in range(n)] + [list(range(n))[::-1], list(range(10 * n, 11 * n))]; K.put('p', ['rockc', 'qrockb'][i % 2], V, F, False)
    for x, z in ((-1.35, .45), (-.6, .55), (.2, .5), (.9, .52), (1.45, -.3), (-1.0, -.5), (.4, -.52)): K.ball('p', 'rockc', (x, .06, z), (.12, .08, .10), 8, False)
def _fist(K, m, k=1.):
    for i in range(4): z = (-.052 + i * .033) * k; K.tube('p', m, [(-.030 * k, .030 * k, z), (-.048 * k, .002, z), (-.034 * k, -.032 * k, z), (.006, -.036 * k, z)], [.019 * k, .0205 * k, .0195 * k, .017 * k], 12)
    K.ball('p', m, (.026 * k, .006, .000), (.034 * k, .044 * k, .066 * k), 20); K.tube('p', m, [(.030 * k, .032 * k, -.030 * k), (.012 * k, .046 * k, -.058 * k), (-.018 * k, .040 * k, -.066 * k)], [.022 * k, .021 * k, .017 * k], 12); K.tube('p', m, [(.030 * k, -.005, .02), (.055, -.045, .10), (.085, -.10, .22)], [.040 * k, .048 * k, .056 * k], 18)
@mdl
def killarmh(K):   # охотник: перчатка, рукав, клочья накидки
    _fist(K, 'dleat'); K.tube('p', 'crust', [(.083, -.097, .212), (.090, -.108, .238)], [.066, .070], 18, False).tube('p', 'moss', [(.085, -.10, .22), (.13, -.18, .42), (.19, -.29, .70)], [.066, .085, .11], 18)
    g = np.random.default_rng(2)
    for i in range(26): t = g.uniform(.1, 1); a = g.uniform(0, 2 * pi); c = np.array((.085 + .105 * t, -.10 - .19 * t, .24 + .46 * t)); o = np.array((np.cos(a), np.sin(a), 0)) * (.066 + .04 * t); K.tube('p', ['leafd', 'grass', 'moss'][i % 3], [c + o, c + o * 1.35 + (0, -.02, -.05), c + o * 1.3 + (0, -.05, -.11)], [.016, .018, .002], 6)
@mdl
def killarmw(K):   # призрачный: костлявая кисть с когтями и лохмотья рукава
    K.ball('p', 'bskinw', (.02, 0, 0), (.034, .042, .058), 18); K.tube('p', 'bskinw', [(.025, -.005, .03), (.05, -.05, .14), (.085, -.10, .26)], [.026, .024, .030], 14)
    for i in range(4): z = -.045 + i * .030; y = .035 - i * .020; K.tube('p', 'bskinw', [(.010, y, z - .02), (-.012, y + .012, -.10 + i * .012), (-.045, y + .004, -.185 + i * .016), (-.085, y - .018, -.255 + i * .022)], [.017, .014, .012, .0095], 10).tube('p', 'black', [(-.083, y - .016, -.250 + i * .022), (-.115, y - .040, -.300 + i * .024), (-.13, y - .075, -.335 + i * .026)], [.0095, .006, .001], 8)
    K.tube('p', 'bskinw', [(.0, -.03, .02), (-.05, -.045, -.03), (-.085, -.05, -.10)], [.018, .014, .010], 10).tube('p', 'black', [(-.083, -.05, -.097), (-.10, -.06, -.15)], [.009, .001], 8)
    V = []; n = 26
    for t in np.linspace(0, 1, 7):
        for a in np.arange(n) / n * 2 * pi: r = .058 + .075 * t + .010 * np.sin(a * 5) * (1 - .4 * t); V.append((.075 + .10 * t + r * np.cos(a), -.09 - .20 * t + r * np.sin(a) * 1.05, .20 + .50 * t - (.045 * np.sin(a * 4) + .03 * np.sin(a * 9)) * (1 - t)))
    K.put('p', 'wrag', V, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(6) for j in range(n)] + [[(i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n, i * n + j] for i in range(6) for j in range(n)], True)
@mdl
def killarmb(K):   # громила: каменный кулак в железных обручах и ручища
    g = np.random.default_rng(9); K.ball('p', 'stoned', (0, 0, -.02), (.135, .130, .140), 16, False)
    for a, e in zip(np.arange(13) * 2.4, np.linspace(-1.2, 1.2, 13)): K.ball('p', ['stoned', 'rockc'][int(a * 7) % 2], (.085 * np.sin(a) * np.cos(e), .088 * np.sin(e), -.02 - .095 * np.cos(a) * np.cos(e)), np.array((.062, .056, .060)) * g.uniform(.9, 1.15), 9, False)
    for m in (R3(0, 0, 0), R3(0, pi / 2, 0)): K.tube('p', 'rusty', [m @ np.array((.155 * np.cos(t), .012, .155 * np.sin(t))) + (0, 0, -.02) for t in np.linspace(0, 2 * pi, 25)], .013, 8)
    K.tube('p', 'bskinb', [(.02, -.02, .08), (.06, -.075, .20), (.12, -.17, .42), (.20, -.30, .72)], [.070, .098, .125, .15], 20); K.tube('p', 'rusty', [(.055, -.07, .185), (.068, -.09, .235)], [.112, .118], 20, False)
@mdl
def killarmr(K):   # следопыт: две руки в перчатках, правая у спуска, левая под ложем
    _fist(K, 'dleat', .95); K.at((-.02, -.045, -.36), yaw=-.5, roll=1.2); _fist(K, 'dleat', .92); K.at((0, 0, 0)); K.tube('p', 'coatr', [(.085, -.10, .22), (.13, -.18, .42), (.19, -.29, .70)], [.064, .078, .10], 18).tube('p', 'coatr', [(-.10, -.10, -.18), (-.13, -.20, .10), (-.10, -.33, .50)], [.056, .074, .10], 18).tube('p', 'brass', [(.083, -.097, .212), (.089, -.107, .230)], [.068, .070], 18, False)

# ---- «Проклятое поместье»: реликвии, инструменты, детали загадок (1 метр загадки = 100 точек окна)
@mdl
def hcandle(K): K.lathe('p', 'dark', (0, 0, 0), [(0, 0), (.10, 0), (.11, .02), (.05, .035), (.04, .07), (.07, .09), (.07, .10), (0, .10)], 20).lathe('p', 'black', (0, .10, 0), [(0, 0), (.040, 0), (.043, .06), (.038, .16), (.030, .20), (0, .19)], 16).tube('p', 'dark', [(0, .28, 0), (.004, .33, 0)], .005, 5).ball('f', 'flame', (0, .37, 0), (.022, .048, .022), 10); [K.ball('p', 'black', (.042 * cos(a), .13 + .03 * (i % 3), .042 * sin(a)), (.010, .030, .010), 8) for i, a in enumerate(np.arange(5) * 1.3)]
@mdl
def hknife(K): K.at((0, .03, 0), pitch=pi / 2).slab('p', 'steel', [(-.022, 0), (.022, 0), (.026, .14), (.012, .27), (0, .30), (-.018, .22)], -.004, .004, .003).box('p', 'gold', (0, -.01, 0), (.12, .022, .022), .008).lathe('p', 'black', (0, -.14, 0), [(0, 0), (.017, 0), (.020, .05), (.014, .13)], 12).ball('p', 'gold', (0, -.15, 0), .022, 12).ball('p', 'cred', (0, -.01, .012), .010, 10).at()
@mdl
def hring(K): K.tube('p', 'gold', ring((0, .09, 0), .075, 'z', 33), .013, 10).lathe('p', 'gold', (0, .155, 0), [(.018, 0), (.030, .02), (.026, .03)], 14).ball('p', 'cred', (0, .195, 0), (.028, .022, .028), 12)
@mdl
def hdoll(K):
    K.lathe('p', 'cpink', (0, 0, 0), [(0, 0), (.13, 0), (.135, .015), (.09, .10), (.050, .19), (.045, .21), (0, .22)], 22).ball('p', 'china', (0, .28, 0), (.066, .070, .062), 18).ball('p', 'cyel', (0, .30, .014), (.076, .068, .066), 16).lathe('p', 'white', (0, .018, 0), [(.128, 0), (.140, .006), (.126, .014)], 22)
    for s in (1, -1): K.tube('p', 'china', [(s * .045, .19, 0), (s * .10, .15, -.02), (s * .115, .11, -.05)], [.018, .015, .013], 8).ball('p', 'black', (s * .024, .285, -.057), .0095, 8).ball('p', 'cyel', (s * .080, .27, .01), (.026, .046, .026), 10).ball('p', 'cpink', (s * .034, .262, -.053), (.012, .008, .006), 8)
    K.box('p', 'cred', (0, .262, -.060), (.016, .004, .004), .001).ball('p', 'cred', (0, .355, 0), (.03, .014, .014), 8)
@mdl
def hbell(K): K.lathe('p', 'gold', (0, 0, 0), [(.095, 0), (.100, .008), (.080, .03), (.062, .08), (.050, .12), (.018, .14), (0, .142)], 26).lathe('p', 'dwood', (0, .14, 0), [(.012, 0), (.018, .03), (.024, .08), (.014, .12), (0, .125)], 14).ball('p', 'dark', (0, .012, 0), .020, 10)
@mdl
def hmirror(K): K.at((0, .03, 0), pitch=-pi / 2).tube('p', 'gold', [(.090 * cos(a), .16 + .115 * sin(a), 0) for a in np.linspace(0, 2 * pi, 29)], .014, 8).slab('p', 'steel', [(.088 * cos(a), .16 + .113 * sin(a)) for a in np.linspace(0, 2 * pi, 28, endpoint=False)], -.006, .006, .002).lathe('p', 'gold', (0, -.13, 0), [(0, 0), (.016, .004), (.020, .03), (.012, .09), (.018, .17), (0, .18)], 12).ball('p', 'cred', (0, .285, .004), .014, 10).at()
@mdl
def hfuse(K): K.at((0, .035, 0), roll=pi / 2).lathe('p', 'china', (0, -.07, 0), [(0, 0), (.030, 0), (.030, .14), (0, .14)], 16).lathe('p', 'brass', (0, -.095, 0), [(0, 0), (.026, 0), (.034, .006), (.034, .032), (.026, .034)], 16).lathe('p', 'brass', (0, .062, 0), [(.026, 0), (.034, .002), (.034, .028), (.026, .034), (0, .034)], 16).box('p', 'cred', (0, 0, .029), (.034, .06, .004), .002).at()
@mdl
def hkey(K): K.tube('p', 'gold', ring((0, .02, -.10), .042, 'y', 21), .010, 8).tube('p', 'gold', [(0, .02, -.058), (0, .02, .12)], .010, 8).box('p', 'gold', (.028, .02, .105), (.045, .010, .016), .003).box('p', 'gold', (.022, .02, .078), (.034, .010, .013), .003).ball('p', 'gold', (0, .02, -.05), .016, 8)
@mdl
def hnote(K): K.at((0, .008, 0), yaw=.2).slab('p', 'page', [(-.10, -.14), (.10, -.14), (.105, .0), (.10, .14), (-.10, .14), (-.096, .02)], -.001, .002, .001) if 0 else K.box('p', 'page', (0, .006, 0), (.21, .003, .29), .001).box('p', 'page', (.02, .010, .01), (.20, .003, .28), .001); [K.box('p', 'dark', (-.01 + .01 * (i % 2), .0125, -.10 + i * .028), (.13 - .02 * (i % 3), .0008, .005), .0) for i in range(7)]; K.ball('p', 'cred', (.06, .013, .115), (.018, .005, .018), 10)
@mdl
def hbatt(K): [K.at((s * .034, 0, 0)).lathe('p', 'dark', (0, 0, 0), [(0, 0), (.030, 0), (.030, .10), (0, .10)], 16).lathe('p', 'copper', (0, .10, 0), [(.030, 0), (.030, .035), (.012, .036), (.010, .045), (0, .045)], 16).at() for s in (-1, 1)]
@mdl
def halarm(K):
    K.at((0, .11, 0), pitch=pi / 2).lathe('p', 'cred', (0, -.035, 0), [(0, 0), (.082, 0), (.088, .008), (.088, .062), (.080, .07)], 26).lathe('p', 'white', (0, -.034, 0), [(0, -.004), (.076, -.004), (.076, 0)], 26).at()
    for s in (-1, 1): K.at((s * .052, .205, 0), roll=-s * .5).lathe('p', 'brass', (0, 0, 0), [(.040, 0), (.036, .020), (0, .032)], 14).at().tube('p', 'brass', [(s * .05, .04, 0), (s * .07, .0, 0)], .008, 6)
    K.box('p', 'black', (0, .125, -.041), (.007, .046, .004), .001).box('p', 'black', (.018, .11, -.041), (.036, .007, .004), .001).box('p', 'brass', (0, .225, 0), (.012, .05, .012), .003).tube('p', 'brass', [(-.03, .24, 0), (0, .262, 0), (.03, .24, 0)], .005, 6)
@mdl
def hward(K): K.lathe('p', 'brass', (0, 0, 0), [(0, 0), (.075, 0), (.080, .012), (.045, .020), (.040, .035), (0, .035)], 20).lathe('p', 'wax', (0, .03, 0), [(0, 0), (.032, 0), (.034, .05), (.030, .12), (0, .118)], 16).tube('p', 'dark', [(0, .145, 0), (.003, .17, 0)], .004, 5).ball('f', 'flame', (0, .20, 0), (.018, .038, .018), 10).tube('p', 'brass', ring((.095, .02, 0), .025, 'z', 13), .006, 6)
@mdl
def hrattle(K): K.ball('p', 'cblue', (0, .055, -.09), .055, 18).tube('p', 'cyel', ring((0, .055, -.09), .056, 'y', 25), .007, 6).tube('p', 'white', [(0, .045, -.04), (0, .02, .09)], .012, 8).tube('p', 'cred', ring((0, .022, .125), .032, 'y', 17), .010, 7); [K.ball('p', 'cyel', (.055 * cos(a), .085, -.09 + .040 * sin(a)), .010, 8) for a in np.arange(5) * 1.257]
@mdl
def hball(K):   # детский мяч в две краски
    for i in range(6): a = np.linspace(i * pi / 3, (i + 1) * pi / 3, 7); K.put('p', ('cred', 'ccream', 'cblue')[i % 3], [(.17 * sin(t) * cos(q), .17 + .17 * cos(t), .17 * sin(t) * sin(q)) for t in np.linspace(.001, pi - .001, 15) for q in a], [[r * 7 + c, r * 7 + c + 1, r * 7 + c + 8, r * 7 + c + 7] for r in range(14) for c in range(6)], True)
@mdl
def hvase(K): K.lathe('p', 'china', (0, 0, 0), [(0, 0), (.06, 0), (.065, .01), (.10, .10), (.105, .16), (.06, .24), (.045, .28), (.065, .31), (.058, .31), (.038, .28), (0, .27)], 24).tube('p', 'cblue', ring((0, .14, 0), .106, 'y', 27), .005, 6).tube('p', 'gold', ring((0, .31, 0), .062, 'y', 25), .005, 6)
@mdl
def rclock(K):   # циферблат к игроку (+Z)
    K.slab('p', 'dwood', circ(2.25, 60), -.35, -.05, .05).tube('p', 'gold', [(2.05 * cos(a), 2.05 * sin(a), .02) for a in np.linspace(0, 2 * pi, 73)], .09, 10).slab('p', 'ivory', circ(2.0, 60), -.06, -.02, .0)
    for i in range(60): a = i * pi / 30; r = (1.62, 1.86) if i % 5 == 0 else (1.78, 1.86); K.at((sin(a) * sum(r) / 2, cos(a) * sum(r) / 2, 0), roll=-a).box('p', 'black', (0, 0, -.005), (.07 if i % 5 == 0 else .025, r[1] - r[0], .02), .004).at()
@mdl
def rhour(K): K.slab('p', 'black', [(-.05, -.18), (.05, -.18), (.045, .55), (.15, .68), (0, 1.02), (-.15, .68), (-.045, .55)], 0, .05, .012).lathe('p', 'gold', (0, 0, 0), [(0, 0)], 6) if 0 else K.slab('p', 'black', [(-.05, -.18), (.05, -.18), (.045, .55), (.15, .68), (0, 1.02), (-.15, .68), (-.045, .55)], 0, .05, .012)
@mdl
def rminute(K): K.slab('p', 'black', [(-.035, -.25), (.035, -.25), (.030, 1.15), (.085, 1.25), (0, 1.62), (-.085, 1.25), (-.030, 1.15)], .06, .10, .010).slab('p', 'gold', circ(.13, 24), .05, .14, .02)
@mdl
def rkeyw(K): K.box('p', 'ivory', (0, 0, 0), (.62, 2.5, .22), .03).box('p', 'ivory', (0, -1.18, .10), (.62, .14, .04), .02)
@mdl
def rkeyb(K): K.box('p', 'black', (0, 0, .12), (.34, 1.5, .30), .05)
@mdl
def rpiano(K): K.box('p', 'dwood', (0, 1.55, -.05), (6.6, .5, .6), .06).box('p', 'velvetr', (0, 1.28, .10), (6.0, .07, .3), .02).box('p', 'dwood', (-3.2, 0, -.05), (.36, 2.9, .6), .06).box('p', 'dwood', (3.2, 0, -.05), (.36, 2.9, .6), .06).box('p', 'dwood', (0, -1.5, -.08), (6.6, .34, .6), .06).box('p', 'gold', (0, 1.62, .27), (1.1, .16, .03), .01).box('p', 'black', (0, 0, -.30), (6.2, 2.7, .1), .01)
@mdl
def rbook(K): K.box('p', 'cred', (0, 0, 0), (.78, 2.3, .5), .08); [K.box('p', 'gold', (0, y, .245), (.80, .05, .03), .01) for y in (-.95, -.75, .75, .95)]; K.box('p', 'ccream', (0, 0, .245), (.56, 1.15, .02), .01)
@mdl
def rshelf(K): K.box('p', 'dwood', (0, -1.78, -.2), (6.7, .22, 1.0), .03).box('p', 'dwood', (0, 1.42, -.2), (6.7, .20, 1.0), .03).box('p', 'dwood', (-3.35, -.2, -.2), (.22, 3.4, 1.0), .03).box('p', 'dwood', (3.35, -.2, -.2), (.22, 3.4, 1.0), .03).box('p', 'wood', (0, -.2, -.65), (6.7, 3.4, .08), .01); [K.slab('p', 'brass', [(-.42 + x, -1.72), (.42 + x, -1.72), (.42 + x, -1.86), (-.42 + x, -1.86)], .30, .33, .005) for x in np.arange(5) * 1.2 - 2.4]
@mdl
def rtable(K): K.slab('p', 'dwood', circ(1.75, 60, (0, -.05), .92), -.30, -.12, .05).slab('p', 'velvetr', circ(1.35, 50, (0, -.05), .92), -.13, -.10, .01).tube('p', 'gold', [(1.36 * cos(a), -.05 + 1.25 * sin(a), -.10) for a in np.linspace(0, 2 * pi, 61)], .02, 6); [K.slab('p', 'white', circ(.34, 30, (.95 * x, -.05 + .85 * y)), -.10, -.05, .02) for x, y in ((0, 1), (1, 0), (0, -1), (-1, 0))]
@mdl
def rcard(K): K.box('p', 'gold', (0, 0, 0), (.96, 1.12, .10), .03).box('p', 'ccream', (0, 0, .045), (.84, 1.0, .03), .01)
@mdl
def rhouse(K):   # кукольный дом в разрезе: 3x2 комнаты и крыша
    for i, m in enumerate(('wallred', 'wallgr', 'wallblu', 'wallvio', 'wallyel', 'tile')): x, y = (i % 3 - 1) * 1.72, (-.98 if i > 2 else .42); K.box('p', m, (x, y, -.42), (1.66, 1.30, .05), .0).box('p', 'floorwood', (x, y - .66, -.15), (1.66, .05, .55), .01)
    [K.box('p', 'white', (x, -.30, -.12), (.09, 2.85, .66), .01) for x in (-2.60, -.86, .86, 2.60)]; [K.box('p', 'white', (0, y, -.12), (5.3, .08, .68), .01) for y in (1.12, -.30, -1.70)]; K.slab('p', 'roof', [(-2.95, 1.14), (2.95, 1.14), (1.9, 1.86), (-1.9, 1.86)], -.45, .22, .03)
@mdl
def rradio(K): K.box('p', 'dwood', (0, -.1, -.35), (6.2, 3.5, .6), .20).box('p', 'coir', (-1.7, .05, -.03), (2.2, 2.4, .06), .03).box('p', 'ivory', (1.3, .65, -.03), (3.0, .95, .06), .02).box('p', 'brass', (1.3, 1.15, .0), (3.12, .07, .10), .02).box('p', 'brass', (1.3, .15, .0), (3.12, .07, .10), .02).box('p', 'brass', (-.23, .65, .0), (.07, 1.0, .10), .02).box('p', 'brass', (2.83, .65, .0), (.07, 1.0, .10), .02); [K.box('p', 'dwood', (-1.7, y, .02), (2.3, .07, .06), .02) for y in (-.7, -.2, .3, .8)]
@mdl
def rknob(K): K.at((0, 0, 0), pitch=pi / 2).lathe('p', 'black', (0, 0, 0), [(0, .0), (.46, 0), (.48, .06), (.40, .26), (.36, .30), (0, .30)], 40).lathe('p', 'brass', (0, .30, 0), [(0, 0), (.22, 0), (.20, .03), (0, .03)], 30).at().box('p', 'white', (0, .33, .30), (.05, .16, .03), .01)
@mdl
def rsafe(K): K.box('p', 'steel', (0, -.05, -.40), (5.6, 4.1, .6), .12).box('p', 'iron', (0, -.05, -.10), (4.9, 3.5, .14), .06); [K.box('p', 'dark', (x, .55, .0), (.92, 1.25, .10), .04).box('p', 'ivory', (x, .55, .045), (.74, 1.05, .03), .02) for x in (-1.25, 0, 1.25)]; K.tube('p', 'brass', [(1.7 * cos(a) * .32, -1.15 + 1.7 * sin(a) * .32, .16) for a in np.linspace(0, 2 * pi, 41)], .05, 8); [K.tube('p', 'brass', [(0, -1.15, .16), (.54 * cos(a), -1.15 + .54 * sin(a), .16)], .04, 7) for a in np.arange(5) * 1.2566]; K.ball('p', 'brass', (0, -1.15, .16), .13, 12)
@mdl
def rarrow(K): K.slab('p', 'brass', [(-.26, -.12), (.26, -.12), (0, .20)], 0, .10, .03)

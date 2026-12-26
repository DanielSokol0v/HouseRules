"""tex.py ПАПКА : текстуры дома, <имя>.png и карта нормалей <имя>_n.png"""
import sys, numpy as np
from PIL import Image
O = sys.argv[1]; N = 1024; Y, X = np.mgrid[0:N, 0:N] / N; g = np.random.default_rng(3); T = 2 * np.pi
def nz(f, o=4, sx=1, sy=1, s=0):   # бесшовный шум
    r = np.random.default_rng(s); out = 0; a = 1; tot = 0
    for i in range(o):
        m = f * 2 ** i; q = r.random((max(1, int(m * sy)), max(1, int(m * sx)))); h, w = q.shape; y, x = Y * h, X * w; yi, xi = y.astype(int), x.astype(int); u, v = x - xi, y - yi; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        P = lambda a_, b_: q[a_ % h, b_ % w]; out = out + a * ((P(yi, xi) * (1 - u) + P(yi, xi + 1) * u) * (1 - v) + (P(yi + 1, xi) * (1 - u) + P(yi + 1, xi + 1) * u) * v); tot += a; a *= .5
    return out / tot
H = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]); mix = lambda a, b, t: a + (b - a) * np.clip(t, 0, 1)[..., None]; ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def save(n, c, h, k=3., gl=None):
    c = np.broadcast_to(c, (N, N, 3)); Image.fromarray((np.clip(c, 0, 1) * 255).astype('u1')).save(f'{O}/{n}.png')
    bl = lambda q, n: sum(np.roll(q, (i, j), (0, 1)) for i in (-n, 0, n) for j in (-n, 0, n)) / 9
    cav = bl(bl(h, 4), 9) - h; hi = (h - h.min()) / (np.ptp(h) + 1e-6); ao = np.clip(1 - cav * 5, .25, 1); gl = np.clip(gl, 0, 1) if gl is not None else np.clip(.5 + (nz(9, 5, s=91) - .5) * 1.3 + (hi - .5) * .35 - np.clip(cav * 3, 0, .5), 0, 1); Image.fromarray((np.stack([ao, gl, hi], -1) * 255).astype('u1')).save(f'{O}/{n}_m.png')   # затенение щелей, глянец, высота
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k * 16; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k * 16; l = np.sqrt(dx * dx + dy * dy + 1); Image.fromarray(((np.stack([-dx / l, dy / l, 1 / l], -1) * .5 + .5) * 255).astype('u1')).save(f'{O}/{n}_n.png')
# обои: крупный узор из завитков и глаз-медальонов, повтор 1,5 м
def motif(x, y):
    r = np.hypot(x, y * .82); a = np.arctan2(x, -y); m = ss(.02, 0, np.abs(r - .19 - .035 * np.cos(6 * a)) - .012); m = np.maximum(m, ss(.02, 0, np.hypot(x / 1.0, y / .55) - .085) - ss(.0, -.02, np.hypot(x, y) - .035)); 
    for s in (-1, 1):
        for q in (-1, 1): cx, cy = .13 * s, .30 * q; d = np.hypot(x - cx, y - cy); t = np.arctan2(y - cy, x - cx) * s * q; m = np.maximum(m, ss(.018, 0, np.abs(d - .035 - .014 * ((t + np.pi) % T)) - .010) * (d < .14))
    return np.maximum(m, ss(.02, 0, np.abs(x) - .012 * (1 + np.cos(T * y * 3))) * (np.abs(y) > .24))
x, y = X - .5, Y - .5; m = np.maximum(motif(x, y), motif((X % 1) - np.where(X > .5, 1, 0), (Y % 1) - np.where(Y > .5, 1, 0))); f = nz(8, 5, s=1); line = ss(.012, .004, np.abs(((X * 4) % 1) - .5) * .25 - .0)
save('wallpaper', mix(H('4b3a78') * (.88 + .24 * f)[..., None], H('7a62ae') * (.9 + .2 * f)[..., None], m), m * .10 + nz(64, 2, s=2) * .04)
save('wallpaper2', mix(H('2f5f73') * (.88 + .24 * f)[..., None], H('4a8c98') * (.9 + .2 * f)[..., None], m), m * .10 + nz(64, 2, s=2) * .04)
# дерево: вертикальные доски, годовые слои с сучками, поры, лак со следами времени
def wood(n, a, b, k=5, gap=.010, dirt=.35):
    i = np.floor(X * k); u = (X * k) % 1; o = g.random(k)[i.astype(int)]; o2 = g.random(k)[i.astype(int)]; w = nz(2, 3, 2, 1, 8) + .35 * nz(5, 3, 2, 1, 9); e = np.minimum(u, 1 - u) / k; s = ss(gap * .15, gap * .8, e)
    kn = 0
    for q in range(k):   # сучок на каждой второй доске
        if q % 2: continue
        cx, cy = (q + .3 + .4 * g.random()) / k, g.random(); dy = ((Y - cy + .5) % 1) - .5; kn = kn + np.exp(-(((X - cx) / .022) ** 2 + (dy / .05) ** 2)) * (i == q)
    ph = (u - .5) * 3.2 + w * 5.5 + o * 20 + kn * 5; ring = (ph % 1) ** 1.6; por = nz(110, 2, 1, .05, 7); fib = nz(60, 3, 1, .03, 17); wear = nz(5, 5, s=18); t = .15 + .40 * ring + .22 * (fib - .5) + .30 * (o2 - .5) + .20 * wear - .25 * ss(.35, .9, kn)
    c = mix(H(a), H(b), t) * (1 - .20 * ss(.58, .72, por))[..., None] * (.35 + .65 * s)[..., None] * (1 - dirt * ss(.030, .0, e) * .5)[..., None]; save(n, c, s * .45 + ring * .020 + fib * .030 - .05 * ss(.58, .72, por) + .03 * wear, 2.2, gl=.62 - .30 * ss(.55, .75, wear) - .25 * ring * .3 - .5 * (1 - s) - .25 * ss(.58, .72, por))
wood('wood', '2c1620', '86483a'); wood('woodlight', '6f4029', 'cf9560', 4); wood('floorwood', '3c2126', '94604a', 6, .006)
# пол: крупная шахматка с фаской
def checker(n, a, b, k=4):
    u, v = (X * k) % 1, (Y * k) % 1; c = (np.floor(X * k) + np.floor(Y * k)) % 2; e = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)); s = ss(.004, .022, e); q = nz(4, 6, s=11); vein = ss(.035, .0, np.abs(nz(5, 5, s=12) - .5)) * .5
    save(n, (mix(H(a), H(b), c) * (.86 + .28 * q)[..., None] + (vein * .10)[..., None]) * (.4 + .6 * s)[..., None], s * .35)
def veins(f, seed, w=.02): d = nz(f, 5, s=seed); q = nz(f * .5, 4, s=seed + 1); u = np.abs(nz(f, 5, s=seed + 2) + .55 * (d - .5) - .5); return ss(w, 0, u) * (.35 + .65 * q), d
def checker(n, a, b, k=4):   # плиты: у каждой свой рисунок прожилок, фаска, затёртости
    iu, iv = np.floor(X * k).astype(int), np.floor(Y * k).astype(int); u, v = (X * k) % 1, (Y * k) % 1; c = (iu + iv) % 2; e = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)); s = ss(.003, .016, e); v1, d1 = veins(4, 11); v2, d2 = veins(7, 14, .012); q = nz(3, 6, s=11); rn = g.random((k, k))[iv, iu]; vv = np.where(c > 0, v1, v2); scr = ss(.80, .95, nz(40, 2, 1, .06, 19)) * nz(3, 3, s=20)
    col = mix(H(a), H(b), c.astype(float)) * (.80 + .22 * q + .16 * rn)[..., None]; col = np.where((c > 0)[..., None], mix(col, H('8f7f78'), vv * .55), mix(col, H('b9cddd'), vv * .50)); col = mix(col, H('b58a5a'), .22 * ss(.6, .8, d1) * c); save(n, col * (.30 + .70 * s)[..., None], s * .30 - vv * .010, gl=.80 - .35 * vv - .30 * scr - .25 * ss(.05, .0, e) - .20 * ss(.55, .75, nz(6, 5, s=21)))
checker('marble', '22384e', 'd8ccb8')
v, d = veins(3, 101, .035); v2, d2 = veins(6, 105, .014); save('marblew', mix(mix(H('f4ecdf') * (.90 + .14 * d)[..., None], H('a89b9c'), v * .60), H('c79f6a'), v2 * .45), -v * .02 + d * .01, 2., gl=.78 - .3 * v)
# ковёр: ворс, медальоны и двойная кайма с завитком
pile = nz(230, 2, s=21); q = nz(6, 5, s=22); ax = np.abs(X - .5); yy = Y * 4; r = np.floor(yy); fy = yy % 1 - .5
def med(x, y): r = np.hypot(x, y); a = np.arctan2(y, x); return np.maximum(ss(.012, 0, np.abs(r - .085 - .022 * np.cos(8 * a)) - .008), np.maximum(ss(.012, 0, np.abs(r - .042 - .010 * np.cos(4 * a + np.pi / 4)) - .007), ss(.012, 0, r - .016)))
gold = np.zeros((N, N))
for cx, o in ((-.17, 0.), (.17, 0.), (0, .5), (-.34, .5), (.34, .5)): y2 = ((Y * 4 + o) % 1 - .5) / 4; gold = np.maximum(gold, med((X - .5 - cx) * 1.55, y2 * 1.55) * (ax < .355))
lat = ss(.010, 0, np.abs((np.abs(((X - .5) / .34 + Y * 4) % 1 - .5)) - .5) * .17 - .002) * 0; band = (ax > .385) & (ax < .470); wv = ss(.010, .004, np.abs(ax - .4275 - .020 * np.sin(Y * T * 8))); dots = ss(.012, .008, np.hypot(ax - .4275 + .020 * np.sin(Y * T * 8) * 1.2, ((Y * 8) % 1 - .5) / 8 * 1.)); line = np.maximum(ss(.008, .005, np.abs(ax - .378)), ss(.010, .007, np.abs(ax - .480)))
c = H('9c1b38') * (.80 + .30 * q)[..., None]; c = np.where(band[..., None], H('4a1030') * (.85 + .25 * q)[..., None], c); c = mix(c, H('6d1129'), .6 * ss(.52, .60, nz(12, 4, s=24)) * ~band); m = np.maximum(np.maximum(gold * .85, line), np.maximum(wv, dots) * band); c = mix(c, H('e6b14c') * (.85 + .25 * q)[..., None], m); save('carpet', c * (.72 + .40 * pile)[..., None], pile * .05 + m * .035, 2., gl=.35 + .15 * m)
y0, x0 = Y - .5, X - .5; rr = np.hypot(x0, y0); a = np.arctan2(y0, x0); e = np.maximum(np.abs(x0), np.abs(y0)); bd = lambda p, w: ss(w + .003, w, np.abs(e - p)); c = H('1f5a63') * (.85 + .25 * q)[..., None]; fl = ss(.010, 0, np.abs(rr - .22 - .045 * np.cos(12 * a)) - .012) + ss(.010, 0, np.abs(rr - .12 - .030 * np.cos(6 * a)) - .010) + ss(.010, 0, rr - .035); fl2 = ss(.010, 0, np.abs(rr - .30 - .020 * np.cos(24 * a)) - .006); c = mix(c, H('b8324a'), ss(.265, .255, rr) * .75); c = mix(c, H('f0cf8a'), np.clip(fl + fl2, 0, 1)); c = np.where((e > .40)[..., None], H('7a1f3a') * (.85 + .25 * q)[..., None], c); zz = np.where(np.abs(x0) > np.abs(y0), y0, x0); c = mix(c, H('f0cf8a'), (e > .41) * (e < .465) * ss(.012, .008, np.abs(e - .4375 - .016 * np.sign(np.sin(zz * T * 12))))); c = mix(c, H('f0cf8a'), np.maximum(bd(.40, .004), bd(.475, .005))); save('rug', c * (.74 + .38 * pile)[..., None], pile * .06, 2., gl=.3 + 0 * X)
# бархат (мебель, шторы), эмаль и лак, металл, лист растения, рогожка, потолок-небо
fold = nz(5, 4, 1, .35, 111); save('velvet', H('ffffff') * (.66 + .16 * fold + .20 * nz(200, 2, s=112))[..., None], nz(200, 2, s=112) * .03 + fold * .10, 2., gl=.25 + .45 * fold)
w1 = nz(5, 5, s=121); ch = ss(.70, .74, nz(16, 5, s=122)) * ss(.5, .7, w1); save('enamel', H('ffffff') * (.92 + .10 * w1)[..., None] * (1 - .20 * ch)[..., None], -ch * .02 + nz(30, 3, 1, .15, 123) * .008, 2., gl=.62 - .3 * ch + .2 * (w1 - .5))
sc = ss(.84, .95, nz(70, 2, 1, .04, 131)) + ss(.86, .96, nz(60, 2, .05, 1, 132)); w1 = nz(6, 5, s=133); d1 = nz(14, 3, s=134); save('metal', H('ffffff') * (.74 + .20 * w1 + .10 * d1)[..., None] * mix(H('ffffff'), H('a8673f'), ss(.62, .78, w1) * .55), d1 * .10 - sc * .02, 2., gl=.70 - .35 * sc - .55 * ss(.58, .75, w1))
save('gold', mix(H('f2c050') * (.84 + .26 * nz(8, 5, s=41))[..., None], H('7a4a1c'), .22 * ss(.62, .85, nz(9, 5, s=43))), nz(24, 4, s=42) * .06, 2., gl=.75 - .5 * ss(.58, .78, nz(9, 5, s=43)) - .2 * sc)
u = np.abs(X - .5) * 2; vn = np.abs(((Y * 9 + u * 1.7) % 1) - .5); vein = np.maximum(ss(.05, .015, np.abs(X - .5)), ss(.09, .02, .5 - vn) * .7 * (1 - u * .6)); save('leaf', mix(mix(H('2f6b3c'), H('5fa35a'), .5 * nz(7, 4, s=141) + .4 * (1 - u)), H('b9d98a'), vein * .75) * (.85 + .2 * nz(60, 2, s=142))[..., None], -vein * .04 + .05 * vn, 2., gl=.70 - .3 * vein)
p1 = np.sin(X * T * 60) * np.sin(Y * T * 60); save('coir', mix(H('6a4a2c'), H('b98f58'), .5 + .3 * p1 + .5 * (nz(160, 2, s=151) - .5)), p1 * .08 + nz(160, 2, s=151) * .08, 2., gl=.2 + 0 * X)
c = mix(H('141a4a'), H('2a2f78'), nz(3, 5, s=161)); r7 = np.random.default_rng(8)
st = np.zeros((N, N)); gl_ = np.zeros((N, N))
for _ in range(46): cx, cy, R = r7.random(), r7.random(), r7.choice([.006, .009, .014, .024]); dx, dy = (X - cx + .5) % 1 - .5, (Y - cy + .5) % 1 - .5; rr = np.hypot(dx, dy); an = np.arctan2(dy, dx); st = np.maximum(st, ss(.0015, -.0015, rr - R * (.62 + .38 * np.cos(5 * an + cx * 9)))); gl_ = np.maximum(gl_, np.exp(-(rr / (R * 2.2)) ** 2) * .22)
save('ceil', mix(mix(c, H('6f78d8'), gl_), H('f2c860'), st), st * .04 + nz(20, 4, s=162) * .05, 2., gl=.25 + .55 * st)
# корешки книг: 16 штук в ряд
c = np.zeros((N, N, 3)); hh = np.zeros((N, N)); gm = np.zeros((N, N)); u = (X * 16) % 1; i = np.floor(X * 16).astype(int); pal = [H(v) for v in ('7c1f2d', '1f4f5e', '2c5a38', 'c9a86a', '4a2a68', '8a4a22', '20284f', 'a33a2a', '3a2a24', '5f6f2a', 'b9b0a0', '6a1f4f', '1f6a62', '94702a', '35364a', '8f2f4f')]
for q in range(16):
    m = i == q; c[m] = pal[q]; b = g.integers(0, 4); bands = [.08, .92] + ([.20, .80] if b % 2 else [.30]) + ([.5] if b == 2 else []); gd = np.zeros((N, N)); [np.maximum(gd, ss(.010, .006, np.abs(Y - v)), out=gd) for v in bands]; ttl = (np.abs(Y - .60) < .10) & (np.abs(u - .5) < .26) & (nz(130, 1, 1, 1.4, 200 + q) > .48) & (((Y * 60) % 1) > .35); gd = np.maximum(gd, ttl * .95); em = np.hypot((u - .5) / 1.6, (Y - .36) * 6) if b > 1 else 9 + 0 * X; gd = np.maximum(gd, ss(.24, .20, em) - ss(.15, .11, em)); gm = np.where(m, gd, gm)
rd = 1 - (np.abs(u - .5) * 2) ** 4; lt = nz(60, 3, s=171); c = mix(c * (.72 + .45 * lt)[..., None], H('efc566'), gm * .92) * (.35 + .65 * rd)[..., None] * (1 - .35 * ss(.62, .8, nz(9, 4, s=172)))[..., None]; save('books', c, rd * .22 + lt * .02 + gm * .02, 2., gl=.40 + .35 * gm)
save('plaster', H('6b6788') * (.85 + .3 * nz(6, 6, s=31))[..., None], nz(20, 4, s=32) * .10);
def brick(n, a, b, mo, kx=4, ky=8, r=.05):
    row = np.floor(Y * ky); u = (X * kx + .5 * (row % 2)) % 1; v = (Y * ky) % 1; i = np.floor(X * kx + .5 * (row % 2)) % kx; t = g.random((ky, kx))[row.astype(int), i.astype(int)]; w = (nz(24, 3, s=51) - .5) * .05; e = np.minimum(np.minimum(u, 1 - u) / kx * ky, np.minimum(v, 1 - v)) + w; s = ss(.02, r + .06, e)
    save(n, mix(H(mo), mix(H(a), H(b), t) * (.75 + .5 * nz(12, 5, s=52))[..., None], s), s * .6 + nz(30, 4, s=53) * .15)
brick('stone', '5b5f7c', '7f82a0', '34364c', 3, 5); brick('brick', '6a4a68', '8a5f74', '3a2f48', 5, 12)
row = np.floor(Y * 8); u = (X * 6 + .5 * (row % 2)) % 1; v = (Y * 8) % 1; t = g.random((8, 6))[row.astype(int), (np.floor(X * 6 + .5 * (row % 2)) % 6).astype(int)]; edge = v - .72 + .55 * (np.abs(u - .5) * 2) ** 2.5 * .5; s = ss(.02, -.06, edge); save('roof', mix(H('262a48'), mix(H('3f4a7a'), H('5a5f94'), t) * (.8 + .4 * nz(16, 4, s=61))[..., None], s * (.5 + .5 * v) + .15), s * (.3 + .6 * v))
pass
def cells(n, seed, jit=.36):   # бесшовные камни: расстояния до двух ближайших центров и номер камня
    r = np.random.default_rng(seed); jx, jy = r.uniform(-jit, jit, (2, n, n)); gx, gy = np.floor(X * n), np.floor(Y * n); d1 = np.full((N, N), 9.); d2 = d1.copy(); idn = np.zeros((N, N), int)
    for oy in range(-2, 3):
        for ox in range(-2, 3):
            cx, cy = gx + ox, gy + oy; ix, iy = cx.astype(int) % n, cy.astype(int) % n; px = cx + .5 + jx[iy, ix] + .5 * (iy % 2); dd = np.hypot(X * n - px, (Y * n - cy - .5 - jy[iy, ix]) * 1.12); cl = dd < d1; d2 = np.where(cl, d1, np.minimum(d2, dd)); d1 = np.where(cl, dd, d1); idn = np.where(cl, iy * n + ix, idn)
    return d1, d2, idn
d1, d2, idn = cells(12, 81); rr = np.random.default_rng(82).random((144, 3)); st = ss(.04, .26, d2 - d1); dome = st * (1 - .35 * d1); moss = ss(.50, .70, nz(4, 4, s=83)); c = mix(H('4a4658'), H('7d7484'), rr[idn, 0])
c = mix(c, H('6a5a60'), .5 * rr[idn, 1]) * (.86 + .24 * nz(24, 4, s=84))[..., None]; c = mix(mix(H('211d2c'), H('2c4434'), moss), c, st); wet = ss(.52, .66, nz(3, 3, s=85)); save('road', c * (1 - .28 * wet)[..., None], dome * .55 * (1 - .4 * wet) + nz(40, 3, s=86) * .05, 3., gl=.30 + .55 * wet)
bl = np.zeros((N, N)); hue = np.zeros((N, N)); r = np.random.default_rng(87)   # трава: тысячи штрихов-травинок
for k in range(9000):
    x0, y0, an, L = r.random() * N, r.random() * N, r.normal(0, .5), r.uniform(10, 26); t = np.arange(int(L)); xs = (x0 + np.sin(an) * t + .02 * t * t * np.sin(an * 3)).astype(int) % N; ys = (y0 - np.cos(an) * t).astype(int) % N; h = .25 + .75 * t / L; v = r.random(); m = h > bl[ys, xs] * .9
    for o in (0, 1): bl[ys[m], (xs[m] + o) % N] = h[m]; hue[ys[m], (xs[m] + o) % N] = v
c = mix(mix(H('1c2c34'), H('2e4a44'), bl), H('5f8060'), bl * hue * .75); c = mix(c, H('4a4038'), .55 * ss(.60, .74, nz(5, 4, s=88))); save('ground', c, bl * .35 + nz(8, 4, s=72) * .3)
save('bark', mix(H('2a2438'), H('5a4a5c'), nz(6, 5, 5, 1, 75)), nz(6, 5, 5, 1, 75) * .8)
save('fabric', H('ffffff') * (.82 + .2 * nz(100, 2, s=81))[..., None], nz(100, 2, s=81) * .14); print('готово')

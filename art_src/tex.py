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
def save(n, c, h, k=3.):
    c = np.broadcast_to(c, (N, N, 3)); Image.fromarray((np.clip(c, 0, 1) * 255).astype('u1')).save(f'{O}/{n}.png')
    bl = lambda q, n: sum(np.roll(q, (i, j), (0, 1)) for i in (-n, 0, n) for j in (-n, 0, n)) / 9
    cav = bl(bl(h, 4), 9) - h; hi = (h - h.min()) / (np.ptp(h) + 1e-6); ao = np.clip(1 - cav * 5, .25, 1); gl = np.clip(.5 + (nz(9, 5, s=91) - .5) * 1.3 + (hi - .5) * .35 - np.clip(cav * 3, 0, .5), 0, 1); Image.fromarray((np.stack([ao, gl, hi], -1) * 255).astype('u1')).save(f'{O}/{n}_m.png')   # затенение щелей, глянец, высота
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
# дерево: вертикальные доски
def wood(n, a, b, k=5, gap=.010):
    i = np.floor(X * k); u = (X * k) % 1; o = g.random(k)[i.astype(int)]; gr = nz(5, 5, 10, 1, 7); w = nz(3, 3, 3, 1, 8); ring = .5 + .5 * np.sin((X * k * 9 + w * 14 + o * 30)); e = np.minimum(u, 1 - u) / k; s = ss(gap * .2, gap, e)
    save(n, mix(H(a), H(b), .25 + .35 * gr + .3 * ring + .25 * (o - .5)) * (.45 + .55 * s)[..., None], s * .55 + ring * .05 + gr * .06)
wood('wood', '3a2030', '7d4a3f'); wood('woodlight', '7a4a34', 'c98f5a', 4); wood('floorwood', '4a2c30', '8a5a48', 6, .006)
# пол: крупная шахматка с фаской
def checker(n, a, b, k=4):
    u, v = (X * k) % 1, (Y * k) % 1; c = (np.floor(X * k) + np.floor(Y * k)) % 2; e = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)); s = ss(.004, .022, e); q = nz(4, 6, s=11); vein = ss(.035, .0, np.abs(nz(5, 5, s=12) - .5)) * .5
    save(n, (mix(H(a), H(b), c) * (.86 + .28 * q)[..., None] + (vein * .10)[..., None]) * (.4 + .6 * s)[..., None], s * .35)
checker('marble', '2c4256', 'cfc3b0')
# ковёр
q = nz(90, 2, s=21); b1 = ss(.012, .0, np.abs(np.abs(X - .5) - .43) - .018); b2 = ss(.01, 0, np.abs(np.abs(X - .5) - .375) - .005); yy = (Y * 6) % 1; xx = ((X - .5) * 5 + 10 + .5 * (np.floor(Y * 6) % 2)) % 1; rh = ss(.16, .13, np.hypot(xx - .5, yy - .5)) * (np.abs(X - .5) < .35)
save('carpet', mix(H('8a1f3c') * (.75 + .5 * q)[..., None], H('e8b04a') * (.8 + .4 * q)[..., None], np.clip(b1 + b2 + rh * .55, 0, 1)), q * .12 + (b1 + rh) * .05)
save('plaster', H('6b6788') * (.85 + .3 * nz(6, 6, s=31))[..., None], nz(20, 4, s=32) * .10); save('gold', H('e6b040') * (.80 + .4 * nz(10, 5, s=41))[..., None], nz(24, 4, s=42) * .08)
def brick(n, a, b, mo, kx=4, ky=8, r=.05):
    row = np.floor(Y * ky); u = (X * kx + .5 * (row % 2)) % 1; v = (Y * ky) % 1; i = np.floor(X * kx + .5 * (row % 2)) % kx; t = g.random((ky, kx))[row.astype(int), i.astype(int)]; w = (nz(24, 3, s=51) - .5) * .05; e = np.minimum(np.minimum(u, 1 - u) / kx * ky, np.minimum(v, 1 - v)) + w; s = ss(.02, r + .06, e)
    save(n, mix(H(mo), mix(H(a), H(b), t) * (.75 + .5 * nz(12, 5, s=52))[..., None], s), s * .6 + nz(30, 4, s=53) * .15)
brick('stone', '5b5f7c', '7f82a0', '34364c', 3, 5); brick('brick', '6a4a68', '8a5f74', '3a2f48', 5, 12)
row = np.floor(Y * 8); u = (X * 6 + .5 * (row % 2)) % 1; v = (Y * 8) % 1; t = g.random((8, 6))[row.astype(int), (np.floor(X * 6 + .5 * (row % 2)) % 6).astype(int)]; edge = v - .72 + .55 * (np.abs(u - .5) * 2) ** 2.5 * .5; s = ss(.02, -.06, edge); save('roof', mix(H('262a48'), mix(H('3f4a7a'), H('5a5f94'), t) * (.8 + .4 * nz(16, 4, s=61))[..., None], s * (.5 + .5 * v) + .15), s * (.3 + .6 * v))
save('ground', mix(H('26384a'), H('4a6350'), nz(7, 6, s=71) * 1.6 - .3), nz(20, 5, s=72) * .5); save('road', mix(H('3b3648'), H('6a5f6c'), nz(12, 6, s=73) * 1.5 - .25), nz(40, 4, s=74) * .4); save('bark', mix(H('2a2438'), H('5a4a5c'), nz(6, 5, 5, 1, 75)), nz(6, 5, 5, 1, 75) * .8)
save('fabric', H('ffffff') * (.82 + .2 * nz(100, 2, s=81))[..., None], nz(100, 2, s=81) * .14); print('готово')

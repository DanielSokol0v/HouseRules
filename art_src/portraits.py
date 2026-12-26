"""portraits.py ПАПКА : снимки _p0..7 -> холсты маслом (мазки, лак, трещины), общий лист 4 на 2: portraits.png, _n, _m"""
import sys, numpy as np
from PIL import Image
O = sys.argv[1]; N = 512; g = np.random.default_rng(5); Y, X = np.mgrid[0:N, 0:N] / N
def noise(f, s): r = np.random.default_rng(s).random((f + 1, f + 1)); return np.asarray(Image.fromarray((r * 255).astype('u1')).resize((N, N), Image.BICUBIC)) / 255.
def oil(a, R=4):   # Кувахара: из четырёх квадрантов берётся самый ровный, получаются мазки
    I = lambda z: np.pad(z, ((1, 0), (1, 0)) + ((0, 0),) * (z.ndim - 2)).cumsum(0).cumsum(1); p = np.pad(a, ((R, R), (R, R), (0, 0)), 'edge'); l = p.mean(-1); S, S1, S2 = I(p), I(l), I(l * l); n = (R + 1) ** 2; best = np.full((N, N), 9.); out = a.copy()
    for dy in (0, R):
        for dx in (0, R): y, x = np.mgrid[0:N, 0:N]; y, x = y + dy, x + dx; q = lambda T: T[y + R + 1, x + R + 1] - T[y, x + R + 1] - T[y + R + 1, x] + T[y, x]; v = q(S2) / n - (q(S1) / n) ** 2; m = v < best; best = np.where(m, v, best); out[m] = (q(S) / n)[m]
    return out
C, M, Q = np.zeros((1024, 2048, 3)), np.zeros((1024, 2048, 3)), np.zeros((1024, 2048, 3))
seeds = g.random((90, 2))
for i in range(8):
    im = Image.open(f'{O}/_p{i}.png').convert('RGB'); w_, h_ = im.size; k_ = min(w_, h_); a = np.asarray(im.crop(((w_ - k_) // 2, (h_ - k_) // 2, (w_ + k_) // 2, (h_ + k_) // 2)).resize((N, N), Image.LANCZOS)) / 255.; bgm = np.clip(1 - np.abs(a - a[4, 4]).max(-1) / .05, 0, 1)[..., None]; bg = np.array([[.30, .16, .12], [.14, .20, .18], [.25, .18, .08], [.16, .13, .26]])[i % 4]; r = np.hypot(X - .45, Y - .42)[..., None]; a = a * (1 - bgm) + bgm * bg * (1.5 - 1.5 * r) * (.8 + .4 * noise(9, i)[..., None])
    a = oil(oil(a, 3), 2); st = noise(120, 40 + i) * .5 + noise(60, 50 + i) * .5; a = a * (.90 + .22 * st)[..., None]; a = a * np.array([1.06, 1.0, .84]); a = a * (1.12 - .85 * np.hypot(X - .5, Y - .5)[..., None] ** 1.6); s2 = np.random.default_rng(i).random((150, 2)); wx, wy = X + .02 * (noise(14, 70 + i) - .5), Y + .02 * (noise(14, 80 + i) - .5); d1 = np.full((N, N), 9.); d2 = d1.copy()
    for sx, sy in s2: d = np.hypot(wx - sx, wy - sy); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
    cr = np.clip(1 - (d2 - d1) / .0022, 0, 1) * np.clip(noise(5, 90 + i) * 4 - 2.2, 0, 1); a = a * (1 - .45 * cr[..., None]); h = st * .5 - cr * .6 + .10 * np.sin(X * 1600) * np.sin(Y * 1600); dx, dy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 1.1, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 1.1; l = np.sqrt(dx * dx + dy * dy + 1); y0, x0 = i // 4 * N, i % 4 * N
    C[y0:y0 + N, x0:x0 + N] = a; M[y0:y0 + N, x0:x0 + N] = np.stack([-dx / l, dy / l, 1 / l], -1) * .5 + .5; Q[y0:y0 + N, x0:x0 + N] = np.stack([1 - .5 * cr, .62 + .2 * (st - .5) - .4 * cr, h * 0 + .5], -1)
for n, z in (('', C), ('_n', M), ('_m', Q)): Image.fromarray((np.clip(z, 0, 1) * 255).astype('u1')).save(f'{O}/portraits{n}.png')

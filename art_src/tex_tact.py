"""tex_tact.py ПАПКА : глина с саманом, штукатурка с кирпичом, булыжник, профлист, бетон, крашеные доски. Правила из tex.py; почти белые, цвет даёт материал"""
import os
exec(open(os.path.join(os.path.dirname(__file__), 'tex_kart.py'), encoding='utf8').read().split('W = np.ones(3)')[0].split('"""', 2)[2]); W = np.ones(3)
g1 = nz(150, 2, s=901); f0 = nz(4, 5, s=902); f1 = nz(13, 4, s=903); f2 = nz(40, 3, s=904)
def bricks(nx, ny, s, gap=.07):   # кладка: маска кирпича, его случайный тон
    r = np.floor(Y * ny); u = X * nx + .5 * (r % 2); fx, fy = u % 1, (Y * ny) % 1; id_ = (np.floor(u) % nx * 31 + r * 17).astype(int); t = np.random.default_rng(s).random(997)[id_ % 997]; w = .02 * (nz(30, 2, s=s + 1) - .5); ex = np.minimum(fx, 1 - fx) * ny / nx * 1. + w * 3; ey = np.minimum(fy, 1 - fy) + w * 3; return ss(gap * .4, gap * 1.5, np.minimum(ex * nx / ny * (ny / nx) ** 0, ey)), t
def cracks(f, s, w=.012): u = np.abs(nz(f, 5, s=s) - .5); return ss(w, 0, u) * ss(.45, .62, nz(3, 3, s=s + 1))
# глина: гладко затёртая, полосы от руки, выбоины с саманным кирпичом
br, t = bricks(5, 11, 911, .09); hole = ss(.655, .675, f0 * .8 + f1 * .2); edge = ss(.625, .66, f0 * .8 + f1 * .2); sw = nz(7, 4, 1.0, .35, 912); ck = cracks(5, 913, .009); str_ = ss(.70, .80, nz(90, 2, 1, .12, 914))
c = W * (.80 + .22 * (f0 - .5) + .16 * (sw - .5) + .06 * (g1 - .5))[..., None]; c = mix(c, H('fff0d0'), .30 * ss(.45, .7, nz(3, 3, s=915))); c = mix(c, H('8a5a34'), .55 * ck + .20 * str_); b_ = W * (.50 + .20 * t + .14 * (f2 - .5))[..., None] * np.array([1., .86, .70]); b_ = mix(H('5a4430') + 0 * b_, b_, br); c = mix(c * (1 - .25 * edge)[..., None], b_, hole)
save('adobe', c, (1 - hole) * (.20 + sw * .035 + f2 * .02 - ck * .03) + hole * (br * .09 + f2 * .02), 2.2, gl=.22 + .1 * f1 - .1 * hole)
# старая штукатурка: крупные обвалы до кирпича, потёки, сетка трещин
br, t = bricks(4, 12, 921, .10); q = nz(3, 5, s=922) * .8 + f1 * .2; hole = ss(.60, .615, q); edge = ss(.575, .605, q); ck = np.maximum(cracks(6, 923, .008), cracks(3, 925, .006)); drip = ss(.55, .8, nz(26, 3, 1., .05, 926)) * nz(4, 2, s=927)
c = W * (.80 + .20 * (f0 - .5) + .10 * (f1 - .5) + .06 * (g1 - .5))[..., None]; c = mix(c, H('5e6a58'), .32 * drip); c = mix(c, H('3a3430'), .6 * ck); b_ = mix(H('4a4038') + 0 * W * t[..., None], np.stack([.62 + .22 * t, .36 + .12 * t, .28 + .10 * t], -1) * (.8 + .4 * f2)[..., None], br); c = mix(c * (1 - .35 * edge)[..., None], b_, hole)
save('oldplast', c, (1 - hole) * (.20 + f1 * .02 - ck * .03) + hole * (br * .09 + f2 * .02), 2.4, gl=.20 + .12 * f1 + .15 * drip)
# булыжник: выпуклые камни в земле, мокрые
def cob(k, s):
    r = np.random.default_rng(s); P = (np.stack(np.meshgrid(np.arange(k), np.arange(k)), -1).reshape(-1, 2) + .5 + .5 * ((np.arange(k * k) // k) % 2)[:, None] * [1, 0] + r.uniform(-.17, .17, (k * k, 2))) / k; d1 = np.full((N, N), 9.); d2 = d1.copy(); w = np.zeros((N, N)); v = r.random(k * k)
    for i, (a, b) in enumerate(P): d = np.hypot((X - a + .5) % 1 - .5, (Y - b + .5) % 1 - .5) + .003 * (f2 - .5); m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); w = np.where(m, v[i], w); d1 = np.where(m, d, d1)
    return (d2 - d1) * k, w, d1 * k
e, w, dd = cob(11, 931); j = ss(.05, .24, e); dome = j * (1 - .55 * dd ** 2); wet = ss(.50, .68, nz(3, 4, s=932)); c = W * (.52 + .34 * w + .24 * (f1 - .5) + .10 * (g1 - .5))[..., None]; c = mix(c, H('a89a88'), .25 * (w > .7)); c = mix(H('46403a') * (.8 + .5 * f1)[..., None], c, j); c = mix(c, H('49602e'), .5 * (1 - j) * ss(.45, .6, f0)); save('cobble', c * (1 - .25 * wet)[..., None], dome * .42 + f2 * .02, 2.6, gl=.24 + .45 * wet * j + .1 * j)
# профлист: волна вдоль Y, стыки, ржавые потёки, гвозди
k = 14; wv = .5 + .5 * np.cos(T * X * k); lap = ss(.0, .012, (Y * 2) % 1); jx = np.minimum((X * 2) % 1, 1 - (X * 2) % 1); rust = ss(.50, .72, nz(5, 4, 1.4, .30, 941) * .7 + f1 * .3) ; ed = ss(.10, .0, (Y * 2) % 1) * ss(.3, .7, f1); ru = np.clip(rust + ed, 0, 1); nail = (np.hypot(((X * k) % 1 - .5) / k * 1., (((Y * 2) % 1) - .06) / 2) < .0065) * ((np.floor(X * k) % 2) == 0)
c = W * (.74 + .10 * (f0 - .5) + .06 * (g1 - .5) + .14 * wv)[..., None]; c = mix(c, H('8a4a24') * (.75 + .5 * f2)[..., None], .85 * ru); c = c * (.6 + .4 * lap)[..., None]; c = mix(c, H('4a4038'), 1. * nail); save('corrug', c, wv * .42 + nail * .1 - ru * .02 * f2 + lap * .05, 1.6, gl=.55 - .4 * ru)
# бетон: щиты опалубки, раковины, сколы, ржавые слёзы
fx, fy = (X * 2) % 1, (Y * 3) % 1; sm = ss(.0, .010, np.minimum(np.minimum(fx, 1 - fx) / 2, np.minimum(fy, 1 - fy) / 3) * 2); por = ss(.70, .78, nz(85, 2, s=951)) * ss(.42, .6, f1); hol = np.zeros((N, N))
for a in (.2, .8):
    for b in (.2, .8): hol = np.maximum(hol, ss(.045, .035, np.hypot((fx - a) * 1., (fy - b) / 1.5)))
r_ = np.random.default_rng(953).random(6)[(np.floor(X * 2) + 2 * np.floor(Y * 3)).astype(int)]; ck = cracks(4, 954, .007); st = ss(.55, .82, nz(20, 3, 1., .06, 956)) * ss(.45, .65, f0)
c = W * (.70 + .12 * (r_ - .5) + .24 * (f0 - .5) + .12 * (f1 - .5) + .06 * (g1 - .5))[..., None]; c = mix(c, H('3a3632'), .6 * por + .65 * ck + .6 * (1 - sm) + .55 * hol); c = mix(c, H('8a5a34'), .35 * st); save('concr', c, .2 + sm * .05 - por * .05 - hol * .08 - ck * .04 + f2 * .012, 2.2, gl=.22 + .12 * f1)
# крашеные доски поперёк: облезлая краска до серого дерева, гвозди
nb = 7; v = Y * nb; bi = np.floor(v).astype(int) % nb; fy = v % 1; tn = np.random.default_rng(961).random(nb)[bi]; gr = nz(4, 5, 1.0, 22, 962); peel = ss(.545, .575, nz(6, 5, 1., 2.4, 963) * .75 + f2 * .25 + .10 * (ss(.12, .0, np.minimum(fy, 1 - fy)))); seam = ss(0, .05, np.minimum(fy, 1 - fy)); nl = np.zeros((N, N))
for a in (.08, .92): nl = np.maximum(nl, ss(.007, .004, np.hypot((X - a), (fy - .3) / nb)) + ss(.007, .004, np.hypot((X - a), (fy - .7) / nb)))
c = W * (.80 + .12 * (tn - .5) + .10 * (f0 - .5) + .05 * (g1 - .5))[..., None]; wd = mix(H('5a5048') + 0 * c, H('a89a88'), gr) * (.8 + .3 * tn)[..., None]; c = mix(c, wd, peel); c = mix(c * (.22 + .78 * seam)[..., None], H('4a2a18'), .9 * np.clip(nl, 0, 1)); save('planks', c, seam * .22 + (1 - peel) * .03 + gr * .03 * peel - nl * .03, 2.2, gl=.38 * (1 - peel) + .14)

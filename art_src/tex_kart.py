"""tex_kart.py ПАПКА : текстуры машин (краска кузова, кожа, грим, резина, мякоть), те же правила, что в tex.py"""
import os
exec(open(os.path.join(os.path.dirname(__file__), 'tex.py'), encoding='utf8').read().split('# обои')[0])
def cells(k, s):   # бесшовные ячейки: расстояние до края и номер
    r = np.random.default_rng(s); px, py, idn = r.random((k, k)), r.random((k, k)), r.random((k, k)); x, y = X * k, Y * k; xi, yi = x.astype(int), y.astype(int); a = np.full((N, N), 9.); b = a.copy(); w = np.zeros((N, N))
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            cy, cx = (yi + i) % k, (xi + j) % k; d = np.hypot(xi + j + px[cy, cx] - x, yi + i + py[cy, cx] - y); m = d < a; b = np.where(m, a, np.minimum(b, d)); w = np.where(m, idn[cy, cx], w); a = np.minimum(a, d)
    return b - a, w
W = np.ones(3)
def scratches(n, s, L=120):
    r = np.random.default_rng(s); o = np.zeros((N, N))
    for _ in range(n): t = np.arange(int(r.uniform(.3, 1) * L)); an = r.normal(0, .5); x0, y0 = r.random(2) * N; o[(y0 + np.sin(an) * t).astype(int) % N, (x0 + np.cos(an) * t + 6 * np.sin(t / 40)).astype(int) % N] = r.uniform(.4, 1)
    return o
w1 = nz(5, 5, s=301); chip = ss(.735, .755, nz(26, 4, s=302)) * ss(.50, .62, w1); sc = scratches(90, 303); run = ss(.62, .85, nz(40, 3, 1, .05, 304))
c = W * (.90 + .12 * w1)[..., None]; c = c * (1 - .16 * run)[..., None]; c = mix(c, H('b9b4b8'), chip); c = mix(c, H('ffffff'), .35 * sc); save('carpaint', c, nz(90, 2, s=305) * .012 - chip * .035 - sc * .01, 2., gl=.80 - .45 * chip - .25 * sc - .15 * run + .1 * (w1 - .5))
e, w = cells(46, 311); cr = ss(.10, .02, e); fold = nz(4, 4, s=312); big = ss(.03, .0, np.abs(nz(3, 4, s=313) - .5)) * ss(.45, .6, fold)
save('leather', W * (.86 + .10 * w + .10 * fold - .22 * cr - .25 * big)[..., None], .06 * np.sqrt(np.clip(e, 0, .5)) - .06 * big, 3., gl=.55 + .15 * w - .3 * cr - .2 * big)
e, w = cells(17, 321); e2, w2 = cells(41, 322); zone = ss(.42, .60, nz(4, 4, s=323)); ck = np.maximum(ss(.035, .008, e), .7 * ss(.05, .01, e2) * zone) * (.35 + .65 * zone); br = nz(7, 4, 9, .8, 324)
c = W * (.93 + .09 * br)[..., None]; c = mix(c, H('e8c8b8'), .30 * ss(.55, .75, nz(6, 4, s=325))); c = mix(c, H('6a4a44'), .62 * ck); save('grease', c, br * .03 - ck * .05 + .02 * w * zone, 2.4, gl=.55 + .25 * (br - .5) - .4 * ck)
d = nz(120, 2, s=331); save('rubber', W * (.80 + .20 * d)[..., None] + (H('b8a890') - .8) * (.25 * ss(.5, .75, nz(5, 5, s=332)))[..., None], d * .05, 2., gl=.35 + .3 * nz(6, 4, s=333))
e, w = cells(38, 341); f = nz(10, 4, 1, 3, 342); save('pulp', W * (.78 + .20 * w * f + .16 * ss(0, .4, e) - .05)[..., None], .06 * np.sqrt(np.clip(e, 0, .5)) + .05 * f, 2.6, gl=.55 + .45 * ss(.1, .4, e)); print('готово')

"""tex_race.py ПАПКА : старая кость, каменные плиты, брус, вышитый лён, живой лист, сыр, хлеб. Правила из tex.py; почти белые, цвет даёт материал"""
import os
exec(open(os.path.join(os.path.dirname(__file__), 'tex_kart.py'), encoding='utf8').read().split('W = np.ones(3)')[0].split('"""', 2)[2]); W = np.ones(3)
g1 = nz(150, 2, s=801); f0 = nz(5, 4, s=802); f1 = nz(12, 4, s=803)
# кость: поры, трещинки сеткой, бурые затёки
e, w = cells(26, 804); ck = ss(.030, .006, e) * ss(.42, .62, nz(4, 4, s=805)); por = ss(.66, .80, nz(70, 2, s=806)) * ss(.35, .7, f1); st = ss(.42, .75, f0 * .6 + f1 * .4); c = W * (.92 + .10 * (f1 - .5))[..., None]; c = mix(c, H('b08a58'), .55 * st); c = mix(c, H('3a2616'), .75 * ck + .5 * por); save('boneold', c, f1 * .05 - ck * .05 - por * .035, 2.0, gl=.45 - .3 * st - .2 * ck)
# плиты пола: неровные камни со швом
def flags(k, s, gap=.045):
    e, w = cells(k, s); return ss(gap * .4, gap * 1.6, e), w
j, w = flags(6, 811, .05); hh = nz(9, 4, s=812); chip_ = ss(.62, .74, nz(24, 3, s=813)); c = W * (.50 + .42 * w + .22 * (hh - .5) + .10 * (g1 - .5))[..., None]; c = mix(c, H('caa070'), .20 * ss(.5, .8, f0)); c = c * (1 - .22 * chip_ * j)[..., None]; c = mix(H('2a2420') * (.7 + .5 * f1)[..., None], c, j); save('flags', c, j * .16 + hh * .05 * j + w * .03 * j - chip_ * .015, 2.2, gl=.18 + .45 * j * ss(.4, .7, hh))
# брус: широкие тёсаные доски, волокно вдоль Y, сучки, следы тесла
nb = 4; u = X * nb; bi = u.astype(int); fx = u % 1; sh = np.random.default_rng(821).random(nb + 1)[bi % nb]; gr = nz(3, 5, 26, 1.0, 822); kn = np.zeros((N, N)); r = np.random.default_rng(823); wob_ = np.zeros((N, N))
for _ in range(9): cx, cy = (r.integers(0, nb) + r.uniform(.25, .75)) / nb, r.random(); dx = (X - cx + .5) % 1 - .5; dy = (Y - cy + .5) % 1 - .5; d = np.hypot(dx * 1.0, dy * .45); q = ss(.030, .012, d) * (np.abs(dx) < .12); kn = np.maximum(kn, q); wob_ += .05 * np.exp(-(d / .05) ** 2) * np.sign(dx)
line = .5 + .5 * np.sin(T * ((fx + sh * 7) * 9 + wob_ * 60 + 2.2 * nz(4, 3, s=824))); adz = np.abs(np.sin(T * (Y * 9 + .25 * nz(5, 3, s=825) + sh))) ** .5; seam = ss(0, .035, np.minimum(fx, 1 - fx)); c = W * (.52 + .20 * sh + .20 * gr + .12 * line)[..., None]; c = mix(c, H('5a3418'), .65 * kn); c = c * (.25 + .75 * seam)[..., None]; c = mix(c, H('2a180c'), .55 * ss(.72, .80, gr) * (1 - line) * .8); save('beam', c, seam * .14 + adz * .05 + line * .012 - kn * .03, 2.2, gl=.25 + .3 * line * seam)
# лён: полотняное переплетение и вышитая кайма ромбами
th = 96; wx = np.sin(T * X * th) * .5 + .5; wy = np.sin(T * Y * th) * .5 + .5; pl_ = np.where((np.floor(X * th * 1) + np.floor(Y * th * 1)) % 2 > 0, wx, wy); slub = nz(3, 4, 1, 30, 831) * .5 + nz(3, 4, 30, 1, 832) * .5; save('linen', W * (.72 + .16 * pl_ + .18 * (slub - .5) + .06 * g1)[..., None], pl_ * .035 + slub * .03, 1.6, gl=.12 + .1 * pl_)
# лист: главные и мелкие жилки
e, w = cells(20, 841); e2, _ = cells(60, 842); dv = np.abs(((Y * 5 + np.abs(X - .5) * 2.4) % 1) - .5); vein = np.maximum(ss(.07, .02, dv), ss(.022, .006, np.abs(X - .5))); net_ = ss(.06, .01, e); c = W * (.62 + .26 * w * .5 + .22 * f1)[..., None]; c = mix(c, H('e8f0a0'), .55 * vein + .18 * net_); c = mix(c, H('6a7a20'), .30 * ss(.6, .8, f0)); save('leafy', c, -vein * .07 - net_ * .03 + ss(0, .4, e2) * .015 + .04 * f1, 2.2, gl=.45 + .2 * w - .2 * vein)
# сыр: глазки; хлеб: корка с трещинами и мукой
r = np.random.default_rng(851); ho = np.full((N, N), 9.)
for _ in range(46): cx, cy, q = r.random(), r.random(), r.uniform(.012, .060); ho = np.minimum(ho, np.hypot((X - cx + .5) % 1 - .5, (Y - cy + .5) % 1 - .5) / q)
hol = ss(1.0, .78, ho); rim_ = np.exp(-((ho - 1.08) / .12) ** 2); c = W * (.86 + .14 * f1)[..., None]; c = mix(c, H('b06a18'), .62 * hol); c = mix(c, H('ffffff'), .3 * rim_); save('cheese', c, -hol * .13 + rim_ * .015 + f1 * .03, 2.2, gl=.55 - .3 * hol)
X0, Y0 = X, Y; X = (X0 + .055 * (nz(6, 4, s=866) - .5)) % 1; Y = (Y0 + .055 * (nz(6, 4, s=867) - .5)) % 1; e, w = cells(6, 861); X, Y = X0, Y0; open_ = ss(.40, .60, nz(5, 3, s=868)); ck = ss(.12, .02, e) * open_; fl_ = ss(.50, .72, nz(7, 4, s=862)) * (.6 + .4 * g1); c = mix(H('b8702c') * (.72 + .55 * f1)[..., None], H('f0dab0'), .85 * ck); c = mix(c, H('7a3c14'), .35 * ss(.6, .85, f0)); c = mix(c, H('fff6e6'), .55 * fl_ * (1 - ck)); save('bread', c, -ck * .10 + f1 * .08 + g1 * .014, 2.4, gl=.24 - .1 * fl_); print('ok')

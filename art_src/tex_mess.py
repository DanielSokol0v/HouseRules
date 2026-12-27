"""tex_mess.py ПАПКА : слоистая скала, земля с мелким хламом, трава, наст, лёд. Правила из tex.py; почти белые, цвет даёт материал"""
import os
exec(open(os.path.join(os.path.dirname(__file__), 'tex_tact.py'), encoding='utf8').read().split('# глина: гладко')[0].split('"""', 2)[2])
def cells(k, s, ax=1., jit=.42):   # осколки: расстояние до края, до середины, тон
    r = np.random.default_rng(s); P = (np.stack(np.meshgrid(np.arange(k), np.arange(k)), -1).reshape(-1, 2) + .5 + r.uniform(-jit, jit, (k * k, 2))) / k; d1 = np.full((N, N), 9.); d2 = d1.copy(); w = np.zeros((N, N)); v = r.random(k * k); q = .02 * (f1 - .5)
    for i, (a, b) in enumerate(P): d = np.hypot((X + q - a + .5) % 1 - .5, ((Y + q - b + .5) % 1 - .5) * ax); m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); w = np.where(m, v[i], w); d1 = np.where(m, d, d1)
    return (d2 - d1) * k, d1 * k, w
# скала: плоские грани, слои поперёк, глубокие трещины
e, dd, t = cells(5, 1201, 1.7); e2, d2_, t2 = cells(13, 1203, 1.5); lay = nz(3, 5, .5, 5., 1205); ck = ss(.12, .0, e) ; ck2 = ss(.10, .0, e2) * .5; lv = t * .5 + t2 * .22 + lay * .28; pit = ss(.68, .78, nz(60, 2, s=1207))
c = W * (.50 + .34 * lv + .16 * (f0 - .5) + .10 * (f1 - .5) + .05 * (g1 - .5))[..., None]; c = mix(c, H('fff4e0'), .22 * ss(.55, .75, lay)); c = mix(c, H('2c2630'), .75 * ck + .4 * ck2 + .25 * pit); c = mix(c, H('6a7a4a'), .28 * ss(.6, .75, nz(4, 4, s=1209)) * ss(.4, .7, f2)); save('rock', c, .20 * t + .09 * t2 + .10 * lay - .14 * ck - .05 * ck2 + .02 * f2 - .02 * pit, 3.0, gl=.16 + .10 * f1)
# земля: комья, камешки, гайки и щепки
e, dd, t = cells(17, 1211); st = ss(.42, .30, dd) * (t > .66); r = np.random.default_rng(1213); bit = np.zeros((N, N)); col = np.zeros((N, N, 3))
for i in range(46):
    a, b, th = r.random(), r.random(), r.uniform(0, np.pi); u, v = (X - a + .5) % 1 - .5, (Y - b + .5) % 1 - .5; p, q = u * np.cos(th) + v * np.sin(th), -u * np.sin(th) + v * np.cos(th)
    if i % 2: m = ss(.011, .009, np.hypot(p, q)) * ss(.0045, .0060, np.hypot(p, q)); h = H(('8a8078', 'c89040', 'a04838')[i % 3])
    else: m = ss(.022, .020, abs(p)) * ss(.0045, .0035, abs(q)); h = H(('b89868', '6a8a98', 'c87850')[i % 3])
    col = mix(col, h, m); bit = np.maximum(bit, m)
c = W * (.52 + .30 * (f0 - .5) + .34 * (f1 - .5) + .20 * (f2 - .5) + .08 * (g1 - .5))[..., None] * np.array([1.05, .96, .86]); c = mix(c, (.55 + .4 * t)[..., None] * W, .8 * st); c = mix(c, H('3a2c22'), .35 * ss(.55, .72, nz(8, 3, s=1215))); c = mix(c, col, bit); save('soil', c, .10 * f1 + .05 * f2 + .07 * st * (1 - dd) + .035 * bit, 2.4, gl=.14 + .3 * bit)
# трава: пучки клиньями в три слоя, клевер
h_ = np.zeros((N, N)); cc = W * .30; r = np.random.default_rng(1221)
for L in range(3):
    k = 26 + 8 * L; ox, oy = r.random(2); u = (X * k + 3 * (nz(5, 3, s=1222 + L) - .5) + ox); v = (Y * (k // 3) + .5 * (np.floor(u) % 2) + oy + .35 * np.sin(np.floor(u) * 2.4)); fx, fy = u % 1 - .5, v % 1; w = .46 * (1 - fy) ** .7; m = ss(0, .10, w - abs(fx)); hh = m * (.35 + .65 * fy) * (.5 + .25 * L); s_ = np.sin(np.floor(u) * 12.9898) * .5 + .5; cn = (.42 + .40 * fy + .16 * s_ - .10 * (abs(fx) < .04)); up = hh > h_; h_ = np.where(up, hh, h_); cc = np.where(up[..., None], cn[..., None] * W, cc)
c = cc * (1 + .30 * (f0 - .5))[..., None]; c = mix(c, H('fff0a0'), .20 * ss(.5, .7, nz(4, 3, s=1229))); save('turf', c, h_ * .13 + .05 * f0, 2.2, gl=.18 + .1 * h_)
# наст: мягкие заструги, блёстки
d_ = nz(4, 4, .7, 2.2, 1231); d2 = nz(14, 3, .6, 2., 1232); sp = ss(.80, .86, nz(140, 1, s=1233)); c = W * (.86 + .10 * (d_ - .5) + .08 * (d2 - .5) + .03 * (g1 - .5))[..., None]; c = mix(c, H('b8d0f0'), .35 * ss(.55, .25, d_)); c = mix(c, W, .8 * sp); save('snowy', c, .20 * d_ + .06 * d2 + .01 * f2, 2.2, gl=.25 + .55 * sp)
# лёд: глубина, белые трещины, пузырьки
e, dd, t = cells(4, 1241); a_ = np.maximum(ss(.05, .0, e), .6 * cracks(5, 1243, .010)); ha = ss(.30, .0, e) * .25; bu = ss(.72, .80, nz(70, 2, s=1245)) * ss(.5, .65, f0); c = W * (.62 + .22 * (f0 - .5) + .12 * t)[..., None] * np.array([.86, .96, 1.05]); c = mix(c, W, np.clip(.75 * a_ + ha + .35 * bu, 0, 1)); fr = ss(.52, .70, nz(3, 5, s=1247)); c = mix(c, W * .95, .45 * fr); save('icy', c, .05 * t - .03 * a_ + .02 * fr + .015 * f1, 1.6, gl=.86 - .5 * fr - .2 * a_)

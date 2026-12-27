# blender -b --factory-startup -P stalker.py -- art_src : Наблюдатель, хозяин проклятого поместья. Двух с половиной метров, руки до колен, фарфоровое лицо без рта, фрак расползается дымом
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); src = open(HERE + '/animals.py', encoding='utf8').read(); exec(src[:src.index('bone = [dict(')])
from skin import *
from coat import grid
VX = .0125; pi = np.pi
BONES = [('hips', None, (0, 1.22, 0)), ('spine', 'hips', (0, 1.38, 0)), ('head', 'spine', (0, 2.08, -.02)), ('chest', 'spine', (0, 1.70, 0)), ('neck', 'spine', (0, 1.95, 0)), ('jaw', 'head', (0, 2.14, -.10)),
 ('armL', 'spine', (.205, 1.90, .01)), ('foreL', 'armL', (.300, 1.36, .02)), ('armR', 'spine', (-.205, 1.90, .01)), ('foreR', 'armR', (-.300, 1.36, .02)),
 ('legL', 'hips', (.095, 1.18, 0)), ('footL', 'legL', (.105, .62, -.01)), ('legR', 'hips', (-.095, 1.18, 0)), ('footR', 'legR', (-.105, .62, -.01)), ('tail1', 'hips', (0, 1.22, .10)), ('tail2', 'tail1', (0, .85, .14)),
 ('handL', 'foreL', (.345, .82, .0)), ('handR', 'foreR', (-.345, .82, .0)), ('fingL', 'handL', (.355, .70, -.01)), ('fingR', 'handR', (-.355, .70, -.01)), ('toeL', 'footL', (.11, .08, 0)), ('toeR', 'footR', (-.11, .08, 0))]
BI = {b[0]: i for i, b in enumerate(BONES)}
COAT, LAP, VEST, FACE, HAND, PANT, SHOE, SHRT, HAIR = '1c1a26', '2c2436', '4a1c28', 'e6ddd0', 'b9ada4', '181822', '100e14', 'cfc6ba', '141218'
class Bt(Body):
    def __init__(s): super().__init__(); s.tags = []; s.tag = ''
    def add(s, *a, **k): s.tags.append(s.tag); return super().add(*a, **k)
    def t(s, tag): s.tag = tag; return s
b = Bt()
b.t('coat').ell((0, 1.40, .0), (.128, .17, .098), COAT, 'spine', .05).ell((0, 1.62, .005), (.150, .19, .105), COAT, 'spine', .07).ell((0, 1.82, .012), (.186, .125, .100), COAT, 'spine', .07).ell((.155, 1.895, .010), (.085, .058, .072), COAT, 'spine', .05, both=True).ell((0, 1.24, .0), (.135, .10, .102), COAT, 'hips', .05)
b.cap((.200, 1.890, .01), (.298, 1.38, .02), .056, .042, COAT, 'armL', .025, True).cap((.298, 1.38, .02), (.340, .90, .005), .043, .040, COAT, 'foreL', .02, True)
b.t('cuff').cap((.336, .945, .006), (.343, .865, .003), .047, .052, LAP, 'foreL', .006, True).t('shirt').cap((.343, .872, .003), (.345, .845, .002), .040, .041, SHRT, 'foreL', .004, True)
b.t('hand').cap((.345, .86, .002), (.348, .80, -.002), .024, .028, HAND, 'handL', .012, True).ell((.350, .765, -.006), (.020, .056, .042), HAND, 'handL', .014, both=True)
for i in range(4): z = -.040 + i * .024; b.cap((.352, .735, z), (.356, .655 + .012 * abs(i - 1.4), z * 1.25), .0105, .0095, HAND, 'fingL', .006, True).cap((.356, .655 + .012 * abs(i - 1.4), z * 1.25), (.350, .560 + .022 * abs(i - 1.4), z * 1.35 - .006), .0095, .0050, HAND, 'fingL', .004, True)
b.cap((.346, .775, -.040), (.340, .690, -.076), .0115, .0095, HAND, 'handL', .008, True).cap((.340, .690, -.076), (.338, .630, -.086), .0095, .0050, HAND, 'handL', .004, True)
b.t('pant').cap((.080, 1.20, 0), (.102, .63, -.01), .074, .050, PANT, 'legL', .03, True).cap((.102, .63, -.01), (.108, .12, .012), .051, .042, PANT, 'footL', .02, True)
b.t('shoe').ell((.112, .050, -.050), (.048, .046, .128), SHOE, 'toeL', .02, both=True).ell((.110, .055, .030), (.044, .052, .052), SHOE, 'toeL', .02, both=True)
# жилет, манишка, лацканы, бабочка
b.t('shirt').ell((0, 1.78, -.040), (.058, .16, .062), SHRT, 'spine', .01).t('vest').ell((0, 1.56, -.036), (.076, .17, .078), VEST, 'spine', .01)
b.t('lap').add(lambda p: np.maximum(np.abs(ell(p, (0, 1.70, .004), (.168, .27, .114)) - .004) - .008, np.maximum(np.abs(np.abs(p[..., 0]) - .060 - .30 * np.clip(p[..., 1] - 1.50, 0, .4) * .38) - .026, np.maximum(p[..., 2] + .02, np.maximum(1.46 - p[..., 1], p[..., 1] - 1.93)))), LAP, 'spine', .003)
b.ell((.034, 1.935, -.092), (.030, .020, .012), 'a02838', 'spine', .004, both=True).ell((0, 1.935, -.096), (.010, .012, .012), 'a02838', 'spine', .003)
b.t('shirt').cap((0, 1.90, .0), (0, 1.99, -.008), .054, .047, SHRT, 'neck', .01).t('hand').cap((0, 1.97, -.004), (0, 2.10, -.018), .037, .036, HAND, 'neck', .015)
# голова: длинная маска, запавшие виски
b.t('face').ell((0, 2.262, -.030), (.092, .118, .098), FACE, 'head', .02).ell((0, 2.170, -.052), (.062, .108, .074), FACE, 'head', .05).ell((.050, 2.215, -.094), (.026, .018, .020), FACE, 'head', .03, both=True).ell((0, 2.225, -.128), (.0115, .040, .014), FACE, 'head', .018)
b.t('hair').ell((0, 2.300, .012), (.099, .100, .104), HAIR, 'head', .01).ell((.050, 2.350, -.050), (.050, .030, .052), HAIR, 'head', .02, both=True); [b.cap((sx * (.018 + .02 * i), 2.375 - .006 * i, -.05 + .02 * i), (sx * (.030 + .030 * i), 2.36 - .012 * i, .075 + .008 * i), .016, .010, HAIR, 'head', .012) for i in range(4) for sx in (1, -1)]
b.t('ear').ell((.094, 2.215, -.012), (.010, .030, .018), FACE, 'head', .008, both=True)
# фалды: лоскуты, книзу рвутся
def flap(a0, wd, y1, ph, seed):
    def f(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]; u = np.clip((1.30 - y) / 1.0, 0, 1.2); R = .118 + .16 * u + .012 * np.sin(y * 17 + ph); a = np.arctan2(x, z); da = np.abs((a - a0 + pi) % (2 * pi) - pi); r = np.hypot(x, z * 1.08); tip = y1 + .10 * np.sin(a * 13 + seed) + .06 * np.sin(a * 29 + seed * 2)
        return np.maximum(np.maximum(np.abs(r - R) * .85 - .0095, (da - wd * (1 - .35 * u)) * .14), np.maximum(y - 1.36, tip - y))
    return f
for a0, wd, y1, ph, sd in ((.40, .42, .52, 0, 1), (-.42, .42, .46, 2, 4), (1.25, .46, .60, 1, 7), (-1.28, .46, .66, 3, 9), (2.05, .34, .82, 2, 3), (-2.08, .34, .78, 5, 6)):
    q = flap(a0, wd, y1, ph, sd); b.t('coat').add(lambda p, q=q: np.maximum(q(p), .98 - p[..., 1]), COAT, 'tail1', .004).add(lambda p, q=q: np.maximum(q(p), p[..., 1] - .985), COAT, 'tail2', .004)
TG = np.array(b.tags); EY = (.037, 2.226)
def look(p, n, b):
    D = b.cols(p); idx = D.argmin(-1); tag = TG[idx]; x, y, z = p.T; ax = np.abs(x); N_ = len(p); c = np.zeros((N_, 3)); h = np.zeros(N_); r = np.full(N_, .6); B_ = lambda v, q: np.broadcast_to(hexc(v), (len(q), 3)).astype(np.float64); ang = np.arctan2(x, -z)
    def go(m, f):
        q = np.nonzero(m)[0]
        if len(q): c[q], h[q], r[q] = f(q)
    def cloth(col, k=1., ro=.78): return lambda q: (lambda w, f: (B_(col, q) * (.66 + .5 * f + .16 * w)[:, None], .0010 * w * k + .004 * fbm(p[q] * (1, .25, 1), 14, 3), ro - .15 * f))(np.sin((ang[q] * .13 + y[q]) * 900) * .5 + .5, fbm(p[q], 7, 4))
    def coat(q): o = list(cloth(COAT)(q)); e = ss(1.05, .55, y[q]) * (y[q] < 1.3); o[0] = ov(o[0], '4a3a5a', e * .55 * fbm(p[q], 18, 3)); pin = np.exp(-(((ang[q] * 7) % 1 - .5) / .05) ** 2); o[0] = ov(o[0], '4a4660', pin * .5); return o
    go(tag == 'coat', coat); go(tag == 'cuff', cloth(LAP, 1.4)); go(tag == 'lap', lambda q: (lambda o: (np.where((y[q] > 1.905)[:, None] & (ax[q] < .07)[:, None], hexc('8a2030') * (.7 + .4 * fbm(p[q], 30, 2))[:, None], o[0]), o[1], np.full(len(q), .30)))(cloth(LAP, .3)(q))); go(tag == 'pant', cloth(PANT, .8)); go(tag == 'shoe', lambda q: (B_(SHOE, q) * (.8 + .5 * fbm(p[q], 20, 3))[:, None], .001 * fbm(p[q], 50, 3), .16 + .2 * fbm(p[q], 12, 2)))
    def vest(q): X, Y = x[q], y[q]; o = list(cloth(VEST, .6, .5)(q)); d = np.abs(np.sin((X * 1. + Y) * 95)) * np.abs(np.sin((X * 1. - Y) * 95)); o[0] = ov(o[0], 'a86a3a', ss(.75, .95, d) * .6); o[1] = o[1] + .001 * d; v = (Y * 13) % 1 - .5; bt = np.hypot(X, v / 13) - .0085; o[0] = ov(o[0], 'd8a850', ss(.001, -.001, bt)); o[1] = o[1] + .003 * ss(.002, -.002, bt); o[2] = np.where(bt < 0, .25, o[2]); return o
    go(tag == 'vest', vest); go(tag == 'shirt', lambda q: (B_(SHRT, q) * (.72 + .35 * fbm(p[q], 9, 4))[:, None], .0012 * (np.abs(((x[q] * 70) % 1) - .5) < .12) * (y[q] > 1.5), np.full(len(q), .7)))
    def hand(q): f = fbm(p[q], 26, 4); g_ = ss(.72, .58, y[q]) * (y[q] < 1.); k = ov(B_(HAND, q), '3a2a34', g_ * .85); return k * (.75 + .4 * f)[:, None], .0014 * f + .0012 * np.sin(y[q] * 260) * (y[q] < .72), .55 - .15 * g_
    go(tag == 'hand', hand)
    def crack(q):   # тонкие трещины фарфора: границы крупных клеток
        k = cells(p[q] + .004 * fbm(p[q], 40, 2)[:, None], 30.); return ss(.045, .012, k[3]) if len(k) > 3 else 0 * x[q]
    def face(q):
        X, Y, A = x[q], y[q], ax[q]; fr = z[q] < -.05; f = fbm(p[q], 10, 4); k = B_(FACE, q) * (.80 + .24 * f)[:, None]; hh = np.zeros(len(q)); ro = np.full(len(q), .22)
        cr = crack(q) * ss(.50, .62, fbm(p[q] + 3, 9, 2)); k = ov(k, '3a2a30', cr * .85); hh -= .0016 * cr
        e = np.hypot((A - EY[0]) / .0235, (Y - EY[1] + .18 * (A - EY[0])) / .0205); k = ov(k, '6a4a58', fr * ss(2.1, 1.0, e) * .75); k = ov(k, '08050a', fr * ss(1.08, .94, e)); hh -= .010 * fr * ss(1.15, .55, e)
        t = np.exp(-((A - EY[0] - .004 * np.sin(Y * 90)) / .0042) ** 2) * (Y < EY[1]) * ss(2.090, 2.16, Y); k = ov(k, '120a12', fr * t * .85)   # чёрные потёки из глаз
        m = np.maximum(np.abs(Y - 2.118 - .5 * X * X * 8) - .0016, A - .026); k = ov(k, '4a3038', fr * ss(.0016, 0, m) * .8); hh -= .0018 * fr * ss(.002, 0, m); ro = np.where(e < 1, .9, ro); return k, hh, ro
    go((tag == 'face') | (tag == 'ear'), face); go(tag == 'hair', lambda q: (B_(HAIR, q) * (.7 + .8 * (np.sin((x[q] + .3 * fbm(p[q], 8, 2)) * 420) * .5 + .5))[:, None], .0022 * np.sin((x[q] + .1 * fbm(p[q], 8, 2)) * 420), np.full(len(q), .30)))
    return np.clip(c, 0, 1), h, np.clip(r, .08, 1), np.zeros(N_)
P, N, T = shell(b, np.array((-.50, -.03, -.36)), np.array((.50, 2.45, .40)), 30000)
vi, T_, uv, tg, _ = bake(b, P, N, T, look, lambda p: np.broadcast_to(np.array((0., -1., .2)), p.shape), f'{TEX}/stalker', int(os.environ.get('SIZE', 2048)), aos=((.014, .3), (.05, .4), (.14, .3)))
D = b.cols(P); m = D.min(-1, keepdims=True); wb = np.exp(-(D - m) / .018); W = np.zeros((len(P), len(BONES)))
for i, q in enumerate(b.P): W[:, BI[q[2]]] += wb[:, i]
nm = np.array([q[2] for q in b.P])[D.argmin(-1)]; a = (nm == 'tail1') | (nm == 'tail2'); y = P[:, 1]; W[a] = 0; k1 = ss(1.34, 1.12, y[a]); k2 = ss(1.02, .72, y[a]); W[a, BI['hips']] = 1 - k1; W[a, BI['tail1']] = k1 * (1 - k2); W[a, BI['tail2']] = k1 * k2
W[W < .02] = 0; W /= W.sum(1, keepdims=True)
eye = Body(); fr = b.dist(np.stack([np.full(80, EY[0]), np.full(80, EY[1]), np.linspace(-.25, -.02, 80)], -1)); ze = -.25 + .23 * np.argmax(fr < 0) / 79
for s in (1, -1): eye.ell((s * EY[0], EY[1], ze + .004), (.0072, .0072, .008), 'ffffff', 'head', .002)
VX = .002; pe, ne, te = shell(eye, np.array((-.06, 2.20, ze - .02)), np.array((.06, 2.25, ze + .03)), 500); we = np.zeros((len(pe), len(BONES))); we[:, BI['head']] = 1
skin.write(f'{OUT}/stalker.bin', [('body', P[vi], N[vi], tg, np.c_[np.zeros(len(vi)), np.ones((len(vi), 3))], uv, W[vi], T_), ('glow', pe, ne, np.c_[np.ones((len(pe), 1)), np.zeros((len(pe), 2)), np.ones(len(pe))], np.ones((len(pe), 4)), np.zeros((len(pe), 2)), we, te)])
json.dump([dict(name=a_, parent=q, at=c_) for a_, q, c_ in BONES], open(HERE + '/../art/bones_stalker.json', 'w')); print('НАБЛЮДАТЕЛЬ', len(vi), len(T_), 'глаз z', round(ze, 3))

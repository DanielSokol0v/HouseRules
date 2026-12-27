# blender -b --factory-startup -P butcher.py -- art_src : Мясник, маньяк лагеря. Мешок с зашитой ухмылкой, кожаный фартук, засученные рукава. Лепка и запечённые текстуры как у зверей
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); src = open(HERE + '/animals.py', encoding='utf8').read(); exec(src[:src.index('bone = [dict(')])
from skin import *
from coat import grid
VX = .0115; pi = np.pi
# первые 16 костей в том же порядке, что у зверей
BONES = [('hips', None, (0, .90, 0)), ('spine', 'hips', (0, 1.04, 0)), ('head', 'spine', (0, 1.47, -.05)), ('knotL', 'head', (.05, 1.74, .02)), ('knotR', 'head', (-.05, 1.74, .02)), ('jaw', 'head', (0, 1.50, -.12)),
 ('armL', 'spine', (.27, 1.37, .02)), ('foreL', 'armL', (.44, 1.13, .02)), ('armR', 'spine', (-.27, 1.37, .02)), ('foreR', 'armR', (-.44, 1.13, .02)),
 ('legL', 'hips', (.125, .84, 0)), ('footL', 'legL', (.15, .46, -.01)), ('legR', 'hips', (-.125, .84, 0)), ('footR', 'legR', (-.15, .46, -.01)), ('tail1', 'hips', (0, .92, -.20)), ('tail2', 'tail1', (0, .70, -.23)),
 ('handL', 'foreL', (.55, .88, -.02)), ('handR', 'foreR', (-.55, .88, -.02)), ('toeL', 'footL', (.16, .10, .0)), ('toeR', 'footR', (-.16, .10, .0))]
BI = {b[0]: i for i, b in enumerate(BONES)}
SACK, SKIN, SHIRT, PANTS, APR, BOOT, GLOVE, ROPE, IRON = 'c9a870', 'b98a78', '8c2f2a', '34405a', '6e4128', '2c2a30', '54382a', 'a88a58', '8a8d98'
class Bt(Body):
    def __init__(s): super().__init__(); s.tags = []; s.tag = ''
    def add(s, *a, **k): s.tags.append(s.tag); return super().add(*a, **k)
    def t(s, tag): s.tag = tag; return s
b = Bt(); tor = Body()
for q in (tor, b.t('shirt')): q.ell((0, 1.05, -.02), (.265, .215, .235), SHIRT, 'spine', .05).ell((0, 1.26, .015), (.295, .20, .205), SHIRT, 'spine', .09).ell((0, 1.38, .065), (.255, .115, .150), SHIRT, 'spine', .07)
b.cap((.24, 1.385, .025), (.37, 1.225, .02), .108, .098, SHIRT, 'armL', .05, True).ell((.395, 1.19, .02), (.098, .060, .098), SHIRT, 'armL', .02, both=True, rot=-.65)
b.t('skin').cap((.40, 1.18, .02), (.45, 1.11, .02), .072, .076, SKIN, 'armL', .02, True).cap((.45, 1.11, .02), (.505, .98, 0), .080, .070, SKIN, 'foreL', .02, True)
b.t('glove').cap((.500, .995, .0), (.545, .895, -.02), .074, .058, GLOVE, 'foreL', .008, True).ell((.492, 1.012, .003), (.084, .022, .084), GLOVE, 'foreL', .008, both=True, rot=-.42)
b.ell((.572, .835, -.03), (.052, .066, .062), GLOVE, 'handL', .02, both=True)
for i in range(4): z = -.080 + i * .032; b.cap((.598, .832 - .003 * i, z), (.594, .782, z), .0215, .0205, GLOVE, 'handL', .010, True).cap((.594, .782, z), (.555, .772, z), .0205, .0185, GLOVE, 'handL', .006, True)
b.cap((.548, .850, -.080), (.535, .800, -.105), .024, .021, GLOVE, 'handL', .012, True).cap((.535, .800, -.105), (.556, .768, -.092), .021, .018, GLOVE, 'handL', .006, True)
b.t('pants').ell((0, .895, -.005), (.245, .110, .205), PANTS, 'hips', .03).cap((.120, .84, 0), (.148, .50, -.005), .122, .102, PANTS, 'legL', .035, True).cap((.148, .50, -.005), (.158, .30, .01), .104, .108, PANTS, 'footL', .02, True)
b.t('boot').cap((.158, .33, .01), (.160, .14, .01), .094, .082, BOOT, 'footL', .006, True).ell((.158, .335, .01), (.104, .024, .104), BOOT, 'footL', .008, both=True).ell((.163, .085, -.055), (.086, .078, .150), BOOT, 'toeL', .03, both=True).ell((.163, .066, .045), (.074, .066, .074), BOOT, 'toeL', .02, both=True)
b.t('sole').add(lambda p: np.maximum(ell(p * (1, 0, 1) + (0, .02, 0), (.163, .02, -.030), (.096, .10, .182)), np.abs(p[..., 1] - .020) - .019), '17151a', 'toeL', .003).add(lambda p: np.maximum(ell(p * (-1, 0, 1) + (0, .02, 0), (.163, .02, -.030), (.096, .10, .182)), np.abs(p[..., 1] - .020) - .019), '17151a', 'toeR', .003)
# голова: мешок, перехваченный верёвкой, с узлом на макушке
b.t('sack').ell((0, 1.605, -.075), (.140, .158, .150), SACK, 'head', .03).ell((0, 1.525, -.110), (.122, .092, .118), SACK, 'head', .06).ell((0, 1.595, -.215), (.030, .026, .028), SACK, 'head', .035).ell((.058, 1.655, -.190), (.044, .016, .024), SACK, 'head', .025, both=True, rot=.30)
b.ell((0, 1.445, -.065), (.150, .030, .140), SACK, 'head', .02).ell((0, 1.425, -.055), (.180, .022, .165), SACK, 'spine', .02)
b.cap((0, 1.74, -.04), (.02, 1.80, -.02), .045, .026, SACK, 'head', .03).cap((.02, 1.80, -.02), (.085, 1.835, .015), .024, .044, SACK, 'knotL', .02).cap((.02, 1.80, -.02), (-.030, 1.860, .020), .024, .040, SACK, 'knotR', .02)
def torus(c, R, r, sy=1.): return lambda p: np.hypot(np.hypot(p[..., 0] - c[0], (p[..., 2] - c[2]) / sy) - R, p[..., 1] - c[1]) - r
b.t('rope').add(torus((0, 1.468, -.070), .128, .0125, .95), ROPE, 'head', .003).add(torus((0, 1.490, -.072), .127, .0125, .95), ROPE, 'head', .003).add(torus((.018, 1.793, -.022), .030, .010), ROPE, 'head', .003).cap((.045, 1.470, -.188), (.062, 1.385, -.225), .0115, .010, ROPE, 'jaw', .004).cap((.030, 1.475, -.190), (.020, 1.405, -.232), .0115, .010, ROPE, 'jaw', .004)
# фартук: тонкий лист поверх тела, снизу висит свободно
def apron(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; w = np.where(y > 1.10, .150 + .10 * np.clip((1.32 - y) / .20, 0, 1), .255); d = tor.dist(p); d = np.abs(d - .014) - .0085
    e = np.sqrt(np.clip(1 - (x / .34) ** 2, .02, 1)); f = .012 * np.sin(x * 34 + 1.) * np.clip((1.0 - y) / .4, 0, 1); hang = np.abs(z + .262 * e - .030 * np.clip((.95 - y) / .5, 0, 1) + f) * .92 - .0095; k = np.clip((1.02 - y) / .10, 0, 1); s = d * (1 - k) + hang * k
    return np.maximum(np.maximum(np.maximum(s, np.abs(x) - w), z - .02), np.maximum(y - 1.355, .43 + .5 * x * x - y))
b.t('apron').add(lambda p: np.maximum(apron(p), .92 - p[..., 1]), APR, 'spine', .002).add(lambda p: np.maximum(apron(p), np.maximum(p[..., 1] - .925, .69 - p[..., 1])), APR, 'tail1', .002).add(lambda p: np.maximum(apron(p), p[..., 1] - .695), APR, 'tail2', .002)
def band(y0, y1, off, th, extra=None): return lambda p: np.maximum(np.maximum(np.abs(tor.dist(p) - off) - th, np.abs(p[..., 1] - (y0 + y1) / 2) - (y1 - y0) / 2), extra(p) if extra else -9.)
b.t('belt').add(band(.945, .995, .024, .009), '3a241a', 'spine', .002)
b.t('strap').add(lambda p: np.maximum(np.maximum(np.abs(tor.dist(p) - .012) - .009, np.abs(np.abs(p[..., 0]) - .125 + .30 * np.clip(p[..., 2], 0, .3)) - .021), 1.33 - p[..., 1]), '3a241a', 'spine', .002)
b.t('iron').add(lambda p: np.maximum(np.maximum(np.abs(p[..., 0]) - .042, np.abs(p[..., 1] - .970) - .036), np.abs(tor.dist(p) - .036) - .007), IRON, 'spine', .003)
for s in (1, -1): b.ell((s * .125, 1.335, -.168), (.017, .017, .012), 'c9a04a', 'spine', .003)
TG = np.array(b.tags); EY = (.052, 1.612); SM = lambda x: 1.512 + 2.6 * x * x   # глаза и дуга ухмылки
def look(p, n, b):
    D = b.cols(p); idx = D.argmin(-1); tag = TG[idx]; x, y, z = p.T; ax = np.abs(x); N_ = len(p); c = np.zeros((N_, 3)); h = np.zeros(N_); r = np.full(N_, .6); B_ = lambda v, q: np.broadcast_to(hexc(v), (len(q), 3)).astype(np.float64); ang = np.arctan2(x, -z)
    def go(m, f):
        q = np.nonzero(m)[0]
        if len(q): c[q], h[q], r[q] = f(q)
    def sack(q):
        X, Y, A = x[q], y[q], ax[q]; fr = z[q] < -.10; k = B_(SACK, q); o = list(m_cloth(ang[q] * .15, Y, p[q], k, .0085)); o[1] = o[1] * 1.3
        pt = np.maximum(np.abs(X + .078 - .1 * (Y - 1.68)), np.abs(Y - 1.690)) - .030; m = fr & (pt < 0); o[0] = ov(o[0], '7a4a3a', m * .85); o[1] += .0018 * m; o[0] = ov(o[0], 'f1e2b8', stitch(pt + .0065, X + Y, .0022, .014) * fr)
        e = np.hypot((A - EY[0]) / .034, (Y - EY[1] - .10 * (A - EY[0])) / .024) + .16 * (fbm(p[q], 90, 2) - .5); o[0] = ov(o[0], '6a4a2c', fr * ss(1.9, 1.2, e) * .7); o[0] = ov(o[0], '0b0608', fr * ss(1.06, .96, e)); o[1] -= .007 * fr * ss(1.1, .8, e)
        d = Y - SM(X); on = fr & (A < .098); w = .0075 * np.sqrt(np.clip(1 - (A / .098) ** 2, 0, 1)); o[0] = ov(o[0], '5a3020', on * ss(.020, .006, np.abs(d)) * .6); o[0] = ov(o[0], '120608', on * ss(w + .001, w - .001, np.abs(d))); o[1] -= .005 * on * ss(.010, .004, np.abs(d))
        u = (X / .0245 + .5) % 1 - .5; st = on * (np.abs(d) < .0215 - .004 * np.abs(np.sin(X * 90))) * ss(.0030, .0018, np.abs(u * .0245 + d * .22)); o[0] = ov(o[0], 'e8d6a8', st); o[1] += .0035 * st; o[2] = np.where(st > .5, .7, o[2])
        sm = np.exp(-(X / .004) ** 2) * (Y > 1.66) * (z[q] < 0); o[0] = o[0] * (1 - .45 * sm)[:, None]; o[1] -= .003 * sm; return o
    go(tag == 'sack', sack)
    def shirt(q):
        P_ = p[q]; arm = (ax[q] > .26) & (y[q] < 1.40); u = np.where(arm, np.arctan2(z[q], y[q] - 1.38 + 1.2 * (ax[q] - .25)) * .10, ang[q] * .26); v = np.where(arm, (ax[q] * .62 - y[q] * .78), y[q]); A_, B2 = np.abs((u / .085) % 1 - .5) < .25, np.abs((v / .085) % 1 - .5) < .25; k = B_(SHIRT, q); k = ov(k, '3a1420', A_ * .55); k = ov(k, '3a1420', B2 * .55); ln = np.maximum(np.abs((u / .085) % 1 - .5) < .018, np.abs((v / .085) % 1 - .5) < .018); k = ov(k, 'e0a860', ln * .55); o = m_cloth(u, v, P_, k, .0065); return o
    go(tag == 'shirt', shirt); go(tag == 'skin', lambda q: m_skin(p[q], n[q], B_(SKIN, q)))
    def leather(col, f): return lambda q: (lambda z1, d_: (B_(col, q) * (.72 + .36 * z1 + .10 * ss(.0, .25, d_[3]))[:, None], .0010 * ss(0, .2, d_[3]) + .0035 * z1, .40 + .22 * (1 - z1)))(fbm(p[q], f, 4), cells(p[q], 95.))
    def glove(q): o = list(leather(GLOVE, 16)(q)); e = np.abs(ax[q] * .42 - y[q] + .80) ; o[0] = ov(o[0], 'c9a070', stitch((ax[q] - .492) * .9 - (y[q] - 1.012) * -.4 + .016, z[q], .002, .012) * (y[q] > .97)); return o
    go(tag == 'glove', glove)
    def apr(q):
        X, Y = x[q], y[q]; o = list(leather(APR, 9)(q)); w = np.where(Y > 1.10, .150 + .10 * np.clip((1.32 - Y) / .20, 0, 1), .255); e = np.minimum(np.minimum(w - np.abs(X), 1.355 - Y), Y - .43 - .5 * X * X); o[0] = ov(o[0], '4a2a1a', ss(.024, .020, e) * .6); o[0] = ov(o[0], 'e0b878', stitch(e - .017, X + Y, .0022, .016)); o[1] = o[1] + .0016 * ss(.024, .018, e)
        pk = np.maximum(np.abs(X - .02) - .115, np.abs(Y - .775) - .075); m = z[q] < -.1; o[0] = ov(o[0], '5a3420', m * (pk < 0) * .5); o[1] = o[1] + .0022 * m * ss(.003, -.003, pk); o[0] = ov(o[0], 'e0b878', m * stitch(pk + .010, X + Y, .0022, .016) * (Y < .842))
        for cx, cy, R, sd in ((-.12, 1.10, .085, 1), (.10, .60, .11, 5), (.17, 1.0, .05, 9)): a = np.arctan2(Y - cy, X - cx); d = np.hypot(X - cx, Y - cy) - R * (.62 + .38 * np.sin(a * 5 + sd) * np.sin(a * 3 + sd * 2)); s_ = m * ss(.006, -.004, d); o[0] = ov(o[0], '4a0c12', s_ * .80); o[2] = o[2] * (1 - .45 * s_)
        return o
    go(tag == 'apron', apr); go((tag == 'belt') | (tag == 'strap'), lambda q: leather('3a241a', 22)(q))
    def pants(q): u = np.where(y[q] > .84, ang[q] * .2, np.arctan2(ax[q] - .14, -z[q]) * .11); o = list(m_denim(u, y[q], p[q], B_(PANTS, q))); pt = np.maximum(np.abs(x[q] - .15), np.abs(y[q] - .50)) - .055; m = (z[q] < 0) & (x[q] > 0) & (pt < 0); o[0] = ov(o[0], '6a5a3a', m * .8); o[0] = ov(o[0], 'e8d6a8', stitch(pt + .008, x[q] + y[q], .0022, .015) * (z[q] < 0) * (x[q] > 0)); o[1] = o[1] + .002 * m; return o
    go(tag == 'pants', pants); go(tag == 'boot', lambda q: (lambda o: (o[0], o[1], .24 + .3 * ss(.22, .0, y[q])))(leather(BOOT, 14)(q))); go(tag == 'sole', lambda q: (B_('17151a', q), .004 * (np.sin(z[q] * 230) > 0) * (y[q] < .034), np.full(len(q), .8)))
    def rope(q): a = np.sin((ang[q] * .13 + y[q] * 1.6) * 520); return B_(ROPE, q) * (.72 + .28 * (a * .5 + .5))[:, None], .0028 * a, np.full(len(q), .85)
    go(tag == 'rope', rope); go(tag == 'iron', lambda q: (np.where((ax[q] > .1)[:, None], hexc('c9a04a'), hexc(IRON)) * (.8 + .3 * fbm(p[q], 70, 3))[:, None], .0006 * fbm(p[q], 60, 3), .28 + .15 * fbm(p[q], 40, 2))); return np.clip(c, 0, 1), h, np.clip(r, .08, 1), np.zeros(N_)
P, N, T = shell(b, np.array((-.72, -.03, -.40)), np.array((.72, 1.93, .36)), 30000)
vi, T_, uv, tg, _ = bake(b, P, N, T, look, lambda p: np.broadcast_to(np.array((0., -1., .2)), p.shape), f'{TEX}/butcher', int(os.environ.get('SIZE', 2048)), aos=((.014, .3), (.05, .4), (.14, .3)))
D = b.cols(P); m = D.min(-1, keepdims=True); wb = np.exp(-(D - m) / .020); W = np.zeros((len(P), len(BONES)))
for i, q in enumerate(b.P): W[:, BI[q[2]]] += wb[:, i]
tgp = TG[D.argmin(-1)]; a = tgp == 'apron'; y = P[:, 1]; W[a] = 0; k1 = ss(.98, .84, y[a]); k2 = ss(.74, .60, y[a]); W[a, BI['spine']] = 1 - k1; W[a, BI['tail1']] = k1 * (1 - k2); W[a, BI['tail2']] = k1 * k2   # лист гнётся плавно
lg = tgp == 'pants'; s = ss(.93, .78, P[lg][:, 1]); hp = W[lg]; L = np.where(P[lg][:, 0] > 0, BI['legL'], BI['legR']); hp[:, BI['spine']] = 0; keep = hp[:, [BI['footL'], BI['footR']]].copy(); hp[:] = 0; kn = ss(.55, .42, P[lg][:, 1]); i = np.arange(len(hp)); hp[:, BI['hips']] = 1 - s; hp[i, L] = s * (1 - kn); hp[i, L + 1] = s * kn; W[lg] = hp
W[W < .02] = 0; W /= W.sum(1, keepdims=True)
eye = Body(); fr = [b.dist(np.stack([np.full(80, sx * EY[0]), np.full(80, EY[1]), np.linspace(-.34, -.10, 80)], -1)) for sx in (1, -1)]; ze = -.34 + .24 * np.argmax(fr[0] < 0) / 79
for s in (1, -1): eye.ell((s * EY[0], EY[1], ze + .008), (.0135, .0115, .012), 'ff5a20', 'head', .002)
VX = .003; pe, ne, te = shell(eye, np.array((-.08, 1.58, ze - .02)), np.array((.08, 1.645, ze + .04)), 700); we = np.zeros((len(pe), len(BONES))); we[:, BI['head']] = 1
skin.write(f'{OUT}/butcher.bin', [('body', P[vi], N[vi], tg, np.c_[np.zeros(len(vi)), (tgp[vi] == 'iron') * 1., np.zeros(len(vi)), np.ones(len(vi))], uv, W[vi], T_), ('glow', pe, ne, np.c_[np.ones((len(pe), 1)), np.zeros((len(pe), 2)), np.ones(len(pe))], np.ones((len(pe), 4)), np.zeros((len(pe), 2)), we, te)])
json.dump([dict(name=a_, parent=q, at=c_) for a_, q, c_ in BONES], open(HERE + '/../art/bones_butcher.json', 'w')); print('МЯСНИК', len(vi), len(T_), 'глаз z', round(ze, 3))

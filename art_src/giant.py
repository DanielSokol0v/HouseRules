# blender -b --factory-startup -P giant.py -- art_src : великан-повар для гонки по кухне. Рост 1,95 (в игре умножается), лицо в -Z. Лепка и текстуры как у Мясника
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); src = open(HERE + '/animals.py', encoding='utf8').read(); exec(src[:src.index('bone = [dict(')])
from skin import *
VX = .0125; pi = np.pi
BONES = [('hips', None, (0, .88, 0)), ('spine', 'hips', (0, 1.02, 0)), ('head', 'spine', (0, 1.50, -.06)), ('capt', 'head', (0, 1.90, .06)), ('beard', 'head', (0, 1.52, -.20)), ('jaw', 'head', (0, 1.56, -.14)),
 ('armL', 'spine', (.33, 1.38, .02)), ('foreL', 'armL', (.58, 1.13, .02)), ('armR', 'spine', (-.33, 1.38, .02)), ('foreR', 'armR', (-.58, 1.13, .02)),
 ('legL', 'hips', (.15, .80, 0)), ('footL', 'legL', (.18, .44, -.01)), ('legR', 'hips', (-.15, .80, 0)), ('footR', 'legR', (-.18, .44, -.01)), ('tail1', 'hips', (0, .90, -.30)), ('tail2', 'tail1', (0, .68, -.33)),
 ('handL', 'foreL', (.80, .88, 0)), ('handR', 'foreR', (-.80, .88, 0)), ('browL', 'head', (.07, 1.745, -.26)), ('browR', 'head', (-.07, 1.745, -.26))]
BI = {b[0]: i for i, b in enumerate(BONES)}
SKIN, SHIRT, PANTS, APR, BOOT, HAIR, CAP, BELT = 'dc9a78', 'e4d6b4', '54432f', '7c4c2a', '3a2a20', 'b05424', 'a02c2c', '3a241a'
class Bt(Body):
    def __init__(s): super().__init__(); s.tags = []; s.tag = ''
    def add(s, *a, **k): s.tags.append(s.tag); return super().add(*a, **k)
    def t(s, tag): s.tag = tag; return s
b = Bt(); tor = Body()
for q in (tor, b.t('shirt')): q.ell((0, 1.02, -.07), (.345, .27, .325), SHIRT, 'spine', .07).ell((0, 1.24, .0), (.345, .22, .25), SHIRT, 'spine', .10).ell((0, 1.40, .05), (.30, .12, .17), SHIRT, 'spine', .08)
b.cap((.30, 1.385, .025), (.52, 1.19, .02), .125, .122, SHIRT, 'armL', .05, True).ell((.535, 1.175, .02), (.130, .055, .130), SHIRT, 'armL', .02, both=True, rot=-.80).ell((.515, 1.195, .02), (.135, .040, .135), SHIRT, 'armL', .015, both=True, rot=-.80)
b.t('skin').cap((.53, 1.18, .02), (.60, 1.10, .02), .090, .092, SKIN, 'armL', .02, True).ell((.665, 1.03, .015), (.098, .135, .098), SKIN, 'foreL', .05, both=True, rot=.75).cap((.60, 1.10, .02), (.785, .905, 0), .085, .062, SKIN, 'foreL', .03, True)
b.ell((.835, .840, -.005), (.060, .088, .085), SKIN, 'handL', .03, both=True, rot=.55)
for i in range(4): z = -.078 + i * .042; b.cap((.862, .808, z), (.900, .742, z), .0290, .0270, SKIN, 'handL', .012, True).cap((.900, .742, z), (.868, .700, z), .0265, .0235, SKIN, 'handL', .008, True)
b.cap((.812, .855, -.080), (.812, .790, -.118), .032, .028, SKIN, 'handL', .015, True).cap((.812, .790, -.118), (.840, .745, -.105), .028, .024, SKIN, 'handL', .008, True)
b.t('pants').ell((0, .85, -.065), (.352, .175, .330), PANTS, 'hips', .04).cap((.150, .82, 0), (.178, .48, -.005), .155, .125, PANTS, 'legL', .04, True).cap((.178, .48, -.005), (.185, .30, .01), .125, .125, PANTS, 'footL', .02, True)
b.t('boot').cap((.185, .33, .01), (.188, .14, .01), .112, .100, BOOT, 'footL', .006, True).ell((.185, .34, .01), (.128, .034, .128), BOOT, 'footL', .010, both=True).ell((.192, .085, -.075), (.108, .086, .185), BOOT, 'footL', .03, both=True)
# голова: щёки, картошка вместо носа, надбровья, уши, двойной подбородок
H = b.t('skin'); H.cap((0, 1.40, .0), (0, 1.52, -.04), .150, .145, SKIN, 'spine', .05).ell((0, 1.72, -.055), (.172, .185, .190), SKIN, 'head', .05).ell((.085, 1.655, -.165), (.082, .070, .072), SKIN, 'head', .05, both=True).ell((0, 1.575, -.135), (.120, .075, .105), SKIN, 'head', .05)
b.ell((0, 1.690, -.262), (.046, .064, .050), SKIN, 'head', .03).ell((0, 1.662, -.305), (.062, .050, .054), SKIN, 'head', .03).ell((.048, 1.652, -.275), (.032, .027, .034), SKIN, 'head', .02, both=True)
b.ell((.185, 1.690, -.035), (.026, .062, .040), SKIN, 'head', .015, both=True, rot=-.25).ell((.190, 1.645, -.045), (.020, .024, .022), SKIN, 'head', .012, both=True); b.ell((.078, 1.772, -.215), (.070, .026, .040), SKIN, 'head', .03, both=True, rot=-.12)
EY = (.070, 1.722); eyc = lambda s: (s * EY[0], EY[1], -.196)
b.t('hair').cap((.028, 1.790, -.258), (.128, 1.782, -.215), .021, .013, HAIR, 'browL', .006, True).ell((.165, 1.70, .045), (.050, .10, .075), HAIR, 'head', .03, both=True).ell((0, 1.66, .125), (.155, .11, .060), HAIR, 'head', .04)
b.cap((.020, 1.612, -.290), (.110, 1.570, -.245), .038, .030, HAIR, 'head', .015, True).cap((.110, 1.570, -.245), (.165, 1.590, -.190), .030, .012, HAIR, 'head', .010, True)
for s in (1, -1): b.cap((s * .165, 1.655, -.075), (s * .125, 1.530, -.165), .040, .065, HAIR, 'head', .04)
b.t('beardt').ell((0, 1.525, -.205), (.150, .070, .085), HAIR, 'jaw', .05).ell((0, 1.420, -.250), (.155, .100, .080), HAIR, 'beard', .06).cap((0, 1.38, -.275), (0, 1.235, -.330), .110, .045, HAIR, 'beard', .06); [b.cap((s * .075, 1.40, -.265), (s * .100, 1.270, -.315), .062, .026, HAIR, 'beard', .04) for s in (-1, 1)]
b.t('cap').ell((0, 1.835, -.030), (.192, .050, .200), CAP, 'head', .015).ell((0, 1.880, .0), (.165, .070, .175), CAP, 'head', .03).cap((0, 1.905, .02), (.045, 1.945, .150), .115, .070, CAP, 'capt', .04).cap((.045, 1.945, .150), (.110, 1.860, .245), .070, .036, CAP, 'capt', .03); b.t('gold').ell((.122, 1.825, .262), (.034, .034, .034), 'e2ae48', 'capt', .004).add(lambda p: np.hypot(np.hypot(p[..., 1] - 1.612, p[..., 2] + .045) - .020, p[..., 0] - .194) - .0062, 'e2ae48', 'head', .002)
def apron(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; w = np.where(y > 1.10, .165 + .16 * np.clip((1.30 - y) / .20, 0, 1), .325); d = tor.dist(p); d = np.abs(d - .014) - .0095
    e = np.sqrt(np.clip(1 - (x / .46) ** 2, .02, 1)); f = .016 * np.sin(x * 26 + 1.) * np.clip((.95 - y) / .4, 0, 1); hang = np.abs(z + .395 * e - .06 * np.clip((.95 - y) / .5, 0, 1) + f) * .92 - .0105; k = np.clip((.98 - y) / .10, 0, 1); s = d * (1 - k) + hang * k
    return np.maximum(np.maximum(np.maximum(s, np.abs(x) - w), z - .02), np.maximum(y - 1.345, .40 + .4 * x * x - y))
b.t('apron').add(lambda p: np.maximum(apron(p), .90 - p[..., 1]), APR, 'spine', .002).add(lambda p: np.maximum(apron(p), np.maximum(p[..., 1] - .905, .67 - p[..., 1])), APR, 'tail1', .002).add(lambda p: np.maximum(apron(p), p[..., 1] - .675), APR, 'tail2', .002)
def band(y0, y1, off, th): return lambda p: np.maximum(np.abs(tor.dist(p) - off) - th, np.abs(p[..., 1] - (y0 + y1) / 2) - (y1 - y0) / 2)
b.t('belt').add(band(.945, 1.020, .024, .016), BELT, 'spine', .002); b.t('strap').add(lambda p: np.maximum(np.maximum(np.abs(tor.dist(p) - .012) - .010, np.abs(np.abs(p[..., 0]) - .135 + .25 * np.clip(p[..., 2], 0, .3)) - .024), 1.325 - p[..., 1]), BELT, 'spine', .002)
b.t('gold').add(lambda p: np.maximum(np.maximum(np.maximum(np.abs(p[..., 0]) - .062, np.abs(p[..., 1] - .985) - .048), -np.maximum(np.maximum(np.abs(p[..., 0]) - .042, np.abs(p[..., 1] - .985) - .028), -9)), np.maximum(np.abs(tor.dist(p) - .042) - .010, p[..., 2])), 'e2ae48', 'spine', .003)
b.CUT = (); TG = np.array(b.tags); _d = b.dist   # глазницы вырезаны из лица
def dist(p):
    d = _d(p); q = np.array(p, float); q[..., 0] = np.abs(q[..., 0]); return np.maximum(d, -(np.linalg.norm((q - eyc(1)) / (1, .80, 1), axis=-1) - .0475) * .85)
b.dist = dist
def look(p, n, b):
    D = b.cols(p); tag = TG[D.argmin(-1)]; x, y, z = p.T; ax = np.abs(x); N_ = len(p); c = np.zeros((N_, 3)); h = np.zeros(N_); r = np.full(N_, .6); B_ = lambda v, q: np.broadcast_to(hexc(v), (len(q), 3)).astype(np.float64); ang = np.arctan2(x, -z)
    def go(m, f):
        q = np.nonzero(m)[0]
        if len(q): c[q], h[q], r[q] = f(q)
    def skn(q):
        o = list(m_skin(p[q], n[q], B_(SKIN, q))); P_ = p[q]; hd = P_[:, 1] > 1.45; red = np.exp(-((ax[q] - .09) / .05) ** 2 - ((P_[:, 1] - 1.655) / .045) ** 2) * (P_[:, 2] < -.12) + np.exp(-(P_[:, 0] / .06) ** 2 - ((P_[:, 1] - 1.665) / .045) ** 2) * (P_[:, 2] < -.27); o[0] = ov(o[0], 'c4483a', hd * .55 * np.clip(red, 0, 1)); o[0] = o[0] * (.88 + .22 * fbm(P_, 14, 3))[:, None]
        e = np.linalg.norm((np.stack([ax[q], P_[:, 1], P_[:, 2]], 1) - eyc(1)) / (1, .80, 1), axis=1); o[0] = ov(o[0], '7a3428', hd * ss(.062, .049, e) * .7); wr = np.abs(np.sin((P_[:, 1] - 1.79) * 260 + 2 * fbm(P_, 9, 2))) ** 6 * (P_[:, 1] > 1.785) * hd; o[1] -= .003 * wr; o[0] = o[0] * (1 - .12 * wr)[:, None]; st = ss(.70, .76, fbm(P_, 60, 2)) * hd * (P_[:, 1] < 1.60); o[0] = ov(o[0], '8a4a34', st * .5)
        nl = (ax[q] > .89) & (P_[:, 1] < .73); ha = (ax[q] > .62) & (P_[:, 1] < 1.12) & (P_[:, 1] > .9); o[0] = ov(o[0], '8a4a2a', ha * ss(.60, .70, fbm(P_ * (1, .35, 1), 130, 2)) * .5); return o
    go(tag == 'skin', skn)
    def hair(q): fl = lambda P: np.stack([.25 * np.sin(P[..., 1] * 30) + P[..., 0] * .8, np.full(P.shape[:-1], -1.), np.full(P.shape[:-1], -.25)], -1); o = list(m_fur(p[q], n[q], B_(HAIR, q), fl, .0085, 9)); w_ = fbm(p[q] * (1, .25, 1), 34, 3); o[0] = o[0] * (.70 + .62 * w_)[:, None]; o[1] = o[1] * 2.0 + .011 * w_; return o
    go((tag == 'hair') | (tag == 'beardt'), hair)
    def shirt(q):
        arm = (ax[q] > .34) & (y[q] < 1.42); u = np.where(arm, np.arctan2(z[q], y[q] - 1.38 + 1.0 * (ax[q] - .30)) * .12, ang[q] * .33); v = np.where(arm, ax[q] * .70 - y[q] * .70, y[q]); o = list(m_cloth(u, v, p[q], B_(SHIRT, q), .0075)); f = fbm(p[q] * (1, .5, 1), 9, 3); o[1] = o[1] * 1.4 + .014 * f; o[0] = o[0] * (.82 + .3 * f)[:, None]; st = ss(.60, .72, fbm(p[q], 6, 3, 9.)); o[0] = ov(o[0], 'a07a4a', st * .35)
        pt = np.maximum(np.abs(ax[q] - .43 + .3 * (y[q] - 1.28)), np.abs(y[q] - 1.28)) - .045; m = (x[q] > 0) & (z[q] < .02) & (pt < 0); o[0] = ov(o[0], '7a8a9a', m * .8); o[0] = ov(o[0], '4a3a2a', (x[q] > 0) * (z[q] < .02) * stitch(pt + .008, x[q] + y[q], .0028, .018)); return o
    go(tag == 'shirt', shirt)
    def leather(col, f): return lambda q: (lambda z1, d_: (B_(col, q) * (.70 + .42 * z1 + .10 * ss(.0, .25, d_[3]))[:, None], .0010 * ss(0, .2, d_[3]) + .0045 * z1, .42 + .22 * (1 - z1)))(fbm(p[q], f, 4), cells(p[q], 80.))
    def apr(q):
        X, Y = x[q], y[q]; o = list(leather(APR, 8)(q)); w = np.where(Y > 1.10, .165 + .16 * np.clip((1.30 - Y) / .20, 0, 1), .325); e = np.minimum(np.minimum(w - np.abs(X), 1.345 - Y), Y - .40 - .4 * X * X); o[0] = ov(o[0], '4a2a1a', ss(.030, .024, e) * .6); o[0] = ov(o[0], 'e8c080', stitch(e - .021, X + Y, .0028, .020))
        for cx, cy, R, col in ((-.14, 1.12, .08, 'f0e6d0'), (.12, .62, .11, '8a3a1a'), (.20, 1.0, .06, 'f0e6d0'), (-.18, .70, .07, '6a7a2a'), (.02, .86, .07, '8a3a1a')): a = np.arctan2(Y - cy, X - cx); d = np.hypot(X - cx, Y - cy) - R * (.62 + .38 * np.sin(a * 5 + cx * 40) * np.sin(a * 3 + cy * 20)); o[0] = ov(o[0], col, ss(.008, -.006, d) * .55)
        pk = np.maximum(np.abs(X) - .15, np.abs(Y - .76) - .075); o[0] = ov(o[0], '5a3420', (pk < 0) * .4); o[1] = o[1] + .003 * ss(.004, -.004, pk); o[0] = ov(o[0], 'e8c080', stitch(pk + .013, X + Y, .0028, .020) * (Y < .825)); return o
    go(tag == 'apron', apr); go((tag == 'belt') | (tag == 'strap'), lambda q: leather(BELT, 22)(q)); go(tag == 'boot', lambda q: leather(BOOT, 12)(q))
    def pants(q): u = np.where(y[q] > .80, ang[q] * .3, np.arctan2(ax[q] - .17, -z[q]) * .14); o = list(m_cloth(u, y[q], p[q], B_(PANTS, q), .009)); o[1] = o[1] * 1.6; o[0] = o[0] * (.8 + .4 * fbm(p[q], 8, 3))[:, None]; return o
    go(tag == 'pants', pants)
    def cap_(q): o = list(m_cloth(ang[q] * .2, y[q] + z[q] * .4, p[q], B_(CAP, q), .0085)); f = fbm(p[q], 13, 3); o[1] = o[1] * 1.3 + .010 * f; o[0] = o[0] * (.80 + .35 * f)[:, None]; bd = np.abs(y[q] - 1.822) < .022; o[0] = ov(o[0], 'e4d6b4', bd * (tag[q] == 'cap') * .0); return o
    go(tag == 'cap', cap_); go(tag == 'gold', lambda q: (B_('e2ae48', q) * (.8 + .3 * fbm(p[q], 60, 3))[:, None], .0006 * fbm(p[q], 60, 3), np.full(len(q), .22))); return np.clip(c, 0, 1), h, np.clip(r, .08, 1), np.zeros(N_)
P, N, T = shell(b, np.array((-1.0, -.03, -.50)), np.array((1.0, 2.04, .42)), 34000)
vi, T_, uv, tg, _ = bake(b, P, N, T, look, lambda p: np.broadcast_to(np.array((0., -1., .2)), p.shape), f'{TEX}/giant', int(os.environ.get('SIZE', 2048)), aos=((.014, .3), (.05, .4), (.14, .3)))
D = b.cols(P); m = D.min(-1, keepdims=True); wb = np.exp(-(D - m) / .022); W = np.zeros((len(P), len(BONES)))
for i, q in enumerate(b.P): W[:, BI[q[2]]] += wb[:, i]
tgp = TG[D.argmin(-1)]; a = tgp == 'apron'; y = P[:, 1]; W[a] = 0; k1 = ss(.96, .82, y[a]); k2 = ss(.72, .58, y[a]); W[a, BI['spine']] = 1 - k1; W[a, BI['tail1']] = k1 * (1 - k2); W[a, BI['tail2']] = k1 * k2
lg = tgp == 'pants'; s = ss(.90, .74, P[lg][:, 1]); hp = W[lg]; L = np.where(P[lg][:, 0] > 0, BI['legL'], BI['legR']); hp[:] = 0; kn = ss(.52, .40, P[lg][:, 1]); i = np.arange(len(hp)); hp[:, BI['hips']] = 1 - s; hp[i, L] = s * (1 - kn); hp[i, L + 1] = s * kn; W[lg] = hp
W[W < .02] = 0; W /= W.sum(1, keepdims=True)
skin.write(f'{OUT}/giant.bin', [('body', P[vi], N[vi], tg, np.c_[np.zeros(len(vi)), (tgp[vi] == 'gold') * 1., np.zeros(len(vi)), np.ones(len(vi))], uv, W[vi], T_)])
json.dump([dict(name=a_, parent=q, at=c_) for a_, q, c_ in BONES], open(HERE + '/../art/bones_giant.json', 'w')); print('ВЕЛИКАН', len(vi), len(T_))

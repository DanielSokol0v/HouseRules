# blender -b --factory-startup -P clown.py -- art_src : добрый призрак-клоун Хохотун. Лепка, запечённые текстуры, настоящий рот (губы, зубы, язык) и формы речи
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); src = open(HERE + '/animals.py', encoding='utf8').read(); exec(src[:src.index('bone = [dict(')])
from skin import *
VX = .0075; pi = np.pi
BONES = [('hips', None, (0, .30, 0)), ('spine', 'hips', (0, .40, 0)), ('head', 'spine', (0, .68, .01)), ('hat', 'head', (-.04, 1.13, 0)), ('hat2', 'hat', (-.12, 1.32, .01)), ('hairL', 'head', (.18, .97, .02)), ('hairR', 'head', (-.18, .97, .02)), ('browL', 'head', (.085, 1.080, -.16)), ('browR', 'head', (-.085, 1.080, -.16)),
 ('armL', 'spine', (.145, .505, 0)), ('foreL', 'armL', (.30, .42, 0)), ('handL', 'foreL', (.46, .35, -.04)), ('finL', 'handL', (.55, .335, -.05)), ('armR', 'spine', (-.145, .505, 0)), ('foreR', 'armR', (-.30, .42, 0)), ('handR', 'foreR', (-.46, .35, -.04)), ('finR', 'handR', (-.55, .335, -.05)),
 ('tail1', 'hips', (0, .22, .0)), ('tail2', 'tail1', (0, .04, .04)), ('tail3', 'tail2', (0, -.12, .10))]
BI = {b[0]: i for i, b in enumerate(BONES)}
VIO, TUR, WHT, RED, GLD, HAIR, FACE, MINT = '6a35d9', '14b3ae', 'fffaf0', 'e01f3c', 'ffc93a', 'ff5a22', 'f6ecdc', '9dffc6'
MX, CY = .122, .848; yu = lambda x: .822 + .026 * np.minimum(1, (x / MX) ** 2); yl = lambda x: .762 + .086 * np.minimum(1, (x / MX) ** 2)   # линии губ при полуоткрытом рте
class Cl(Carved):
    def __init__(s): super().__init__(); s.tags = []; s.tag = 'face'
    def add(s, *a, **k): s.tags.append(s.tag); return super().add(*a, **k)
    def cut(s, *a): s.tags.append('cut'); return super().cut(*a)
    def t(s, tag): s.tag = tag; return s
def hull(b, x, y):   # где поверхность лица спереди
    P = np.stack([np.asarray(x, float), np.asarray(y, float), np.full(len(x), -.5)], -1)
    for _ in range(70): P[:, 2] += np.clip(b.dist(P), -.02, .05) * .8
    return P[:, 2]
def make_clown():
    b = Cl(); b.t('face').ell((0, .960, .0), (.218, .196, .200), FACE, 'head', .03).ell((0, .850, -.005), (.226, .122, .192), FACE, 'head', .06).ell((0, .772, -.058), (.135, .056, .108), FACE, 'head', .06).ell((.150, .872, -.108), (.070, .060, .060), FACE, 'head', .035, both=True)
    xs = np.linspace(-MX, MX, 11); zu, zl = hull(b, xs, yu(xs) + .006), hull(b, xs, yl(xs) - .006); X9 = np.array([-.084, -.053, -.0185, .0185, .053, .084]); zt = hull(b, X9, yu(X9)); no = hull(b, np.array([0.]), np.array([.915]))[0]
    b.cap((0, .56, .01), (0, .72, .01), .078, .085, FACE, 'head', .03)
    b.cut(lambda p: np.maximum(np.maximum(p[..., 1] - yu(p[..., 0]), yl(p[..., 0]) - p[..., 1]) * .8, ell(p, (0, .808, -.115), (.135, .085, .125))), '5c0a18', .006)
    tee = Body(); tee.cap((-.095, yu(.09) + .012, zt[0] + .040), (0, yu(0) + .010, zt[2] + .034), .012, .013, 'd8566a', 'head', .004).cap((0, yu(0) + .010, zt[2] + .034), (.095, yu(.09) + .012, zt[-1] + .040), .013, .012, 'd8566a', 'head', .004)   # десна и крупные добрые зубы: своя сетка, губы их не тянут
    for x, z in zip(X9, zt): b_ = abs(x) < .06; [tee.ell((x, yu(x) - .010 + q, z + .018), (.0190 if b_ else .0160, .016 if b_ else .012, .0105), 'fffdf4', 'head', .003) for q in (0, .010)]
    ton = Body(); ton.ell((0, .768, -.108), (.066, .015, .074), 'ff6f8c', 'head', .01).ell((0, .775, -.150), (.050, .014, .036), 'ff7d97', 'head', .02); b.tee, b.ton = tee, ton
    r = lambda i: .0095 + .0050 * np.sin(i / 10 * pi)
    for tag, y, z in (('lipu', yu(xs) + .006, zu), ('lipl', yl(xs) - .006, zl)):
        b.t(tag); [b.cap((xs[i], y[i], z[i]), (xs[i + 1], y[i + 1], z[i + 1]), r(i), r(i + 1), RED, 'head', .004) for i in range(10)]
    b.t('nose').ell((0, .915, no - .020), (.050, .047, .046), 'ff2338', 'head', .003)
    for s, n in ((1, 'browL'), (-1, 'browR')):
        b.t('hair'); q = np.array([(.036, 1.068), (.066, 1.090), (.098, 1.092), (.126, 1.070)]); z = hull(b, q[:, 0], q[:, 1]) - .004; [b.cap((s * q[i, 0], q[i, 1], z[i]), (s * q[i + 1, 0], q[i + 1, 1], z[i + 1]), (.010, .015, .013, .008)[i], (.010, .015, .013, .008)[i + 1], HAIR, n, .004) for i in range(3)]
    for x, y, z, r_ in ((.205, .985, .00, .066), (.255, .955, .02, .068), (.275, 1.015, .03, .060), (.225, 1.055, .02, .060), (.285, .900, .035, .054), (.225, .895, .03, .056), (.245, .990, .085, .062), (.200, 1.050, .080, .055), (.215, .915, .095, .058)): b.t('hair').ell((x, y, z), (r_,) * 3, HAIR, 'hairL', .014, both=True)
    for x, z in ((.02, -.115), (.065, -.105), (-.025, -.105)): b.ell((x, 1.140, z), (.030, .028, .030), HAIR, 'head', .012)
    b.t('hat').cap((-.04, 1.135, 0), (-.12, 1.32, .01), .098, .052, VIO, 'hat', .006).cap((-.12, 1.32, .01), (-.205, 1.405, .02), .052, .024, VIO, 'hat2', .02).cap((-.205, 1.405, .02), (-.275, 1.375, .025), .024, .012, VIO, 'hat2', .012).t('brim').ell((-.036, 1.130, 0), (.124, .020, .118), GLD, 'hat', .006, rot=-.35).t('pom').ell((-.290, 1.352, .025), (.040, .040, .040), WHT, 'hat2', .004)
    b.t('suit').ell((0, .375, 0), (.168, .150, .145), VIO, 'spine', .03).ell((0, .480, 0), (.140, .095, .115), VIO, 'spine', .05).cap((0, .335, 0), (0, .265, .0), .160, .162, VIO, 'hips', .04)
    for i in range(8): a = (i + .5) / 8 * 2 * pi; e = np.array((np.sin(a) * .205, .150, -np.cos(a) * .190)); b.t('suit').cap((np.sin(a) * .128, .270, -np.cos(a) * .118), e, .046, .012, VIO, 'hips', .018).t('bell').ell(tuple(e + (0, -.012, 0)), (.018, .018, .018), GLD, 'hips', .003)
    b.t('tail').cap((0, .27, 0), (0, .04, .04), .140, .100, MINT, 'tail1', .03).cap((0, .04, .04), (0, -.12, .10), .100, .058, MINT, 'tail2', .04).cap((0, -.12, .10), (.05, -.27, .21), .058, .008, MINT, 'tail3', .03)
    for y, R_, th in ((.603, .195, .017), (.630, .158, .015)):   # воротник: складки волной, спереди опущен, чтобы не мешать подбородку
        ph = y * 200; b.t('ruff').add((lambda y, R_, th, ph: lambda p: (lambda r, a: np.maximum(np.abs(p[..., 1] - (y - .10 * (r - .05) + .014 * np.sin(a * 13 + ph) * np.clip(r / R_, 0, 1.2) + np.minimum(0, p[..., 2]) * .42)) - th * .5, r - R_ - .006 * np.sin(a * 13 + ph)) * .62)(np.hypot(p[..., 0], p[..., 2]), np.arctan2(p[..., 0], p[..., 2])))(y, R_, th, ph), WHT, 'spine', .004)
    for y in (.475, .395, .315): z = hull(b, np.array([0.]), np.array([y]))[0]; b.t('pom').ell((0, y, z - .008), (.029, .029, .024), GLD, 'spine' if y > .35 else 'hips', .003)
    for s, L in ((1, 'L'), (-1, 'R')):
        m = lambda *q: (s * q[0], q[1], q[2]); b.t('sleeve').cap(m(.145, .505, 0), m(.30, .42, 0), .054, .062, VIO, 'arm' + L, .025).cap(m(.30, .42, 0), m(.435, .361, -.034), .062, .056, VIO, 'fore' + L, .02)
        ax = np.array(m(.16, -.07, -.04)); ax /= np.linalg.norm(ax); o = np.array(m(.443, .357, -.036)); u = np.cross(ax, (0, 0, 1.)); u /= np.linalg.norm(u); v = np.cross(ax, u)
        b.t('ruff').add((lambda ax, o, u, v: lambda p: (lambda q: (lambda t, x_, y_: (lambda r, a: np.maximum(np.abs(t - .006 * np.sin(a * 9)) - .0075, r - .078 - .005 * np.sin(a * 9)) * .7)(np.hypot(x_, y_), np.arctan2(x_, y_)))(q @ ax, q @ u, q @ v))(p - o))(ax, o, u, v), WHT, 'fore' + L, .003)
        b.t('glove').cap(m(.445, .356, -.037), m(.490, .340, -.045), .036, .040, WHT, 'hand' + L, .012).ell(m(.505, .337, -.048), (.056, .050, .036), WHT, 'hand' + L, .02)
        for i, (dy, a, l) in enumerate(((.030, .36, .90), (.000, .02, 1.), (-.030, -.32, .88))): k = m(.538, .337 + dy, -.050); j = m(.538 + .055 * l * np.cos(a), .337 + dy + .055 * l * np.sin(a), -.058); e = m(.538 + .100 * l * np.cos(a), .337 + dy + .100 * l * np.sin(a * 1.1), -.076); b.cap(k, j, .0225, .0215, WHT, 'fin' + L, .008).cap(j, e, .0215, .0200, WHT, 'fin' + L, .004)
        b.cap(m(.490, .365, -.060), m(.512, .412, -.088), .0235, .0215, WHT, 'hand' + L, .012).cap(m(.512, .412, -.088), m(.535, .436, -.104), .0215, .0190, WHT, 'hand' + L, .004)
    return b
b = make_clown(); EYE = (.086, .990); ER = (.066, .079); TG = np.array(b.tags)
def look(p, n, b):
    D = b.cols(p); cut = TG == 'cut'; U = D.copy(); U[:, cut] = 9; idx = U.argmin(-1); tag = TG[idx]; hole = (np.abs(D[:, cut][:, 0]) < .0035) & (tag == 'face'); x, y, z = p.T; ax = np.abs(x); N_ = len(p); c = np.zeros((N_, 3)); h = np.zeros(N_); r = np.full(N_, .6); sd = np.sign(x)
    def go(m, f):
        q = np.nonzero(m)[0]
        if len(q): c[q], h[q], r[q] = f(q)
    B_ = lambda h_, q: np.broadcast_to(hexc(h_), (len(q), 3)).astype(np.float64)
    def face(q):
        P_, X, Y, A = p[q], x[q], y[q], ax[q]; fr = z[q] < -.02; k = B_(FACE, q); w = .006 * (fbm(P_, 60, 3) - .5); f2 = np.maximum(Y - yu(X), yl(X) - Y); cr = np.where(A > MX, np.hypot(A - MX, Y - CY), 0); d = np.maximum(f2, cr) + w
        k = ov(k, 'ffffff', fr * ss(.040, .037, d)); k = ov(k, RED, fr * ss(.0175, .0155, d)); k = ov(k, 'ff7f8e', np.exp(-((A - .150) ** 2 + (Y - .885) ** 2) / .034 ** 2 * 1.2) * fr * .75)
        e = (Y - EYE[1]) / np.where(Y > EYE[1], .118, .125); dm = np.abs((A - EYE[0]) / .068) + np.abs(e) ** .85 + w * 9; o = np.hypot((A - EYE[0]) / (ER[0] + .010), (Y - EYE[1]) / (ER[1] + .010)); pc = np.where((X > 0)[:, None], hexc(VIO), hexc(TUR)); k = ov(k, pc, fr * np.maximum(ss(1.04, 1.0, dm), ss(1.10, 1.06, o))); k = ov(k, 'ffd76a', fr * ss(.022, .012, np.abs(dm - 1.10)) * (o > 1.12)); k = k * (1 - .30 * fr * ss(1.12, .98, o))[:, None]
        k = ov(k, 'e9b9a0', .35 * ss(.62, .75, fbm(P_, 9, 3, 8.))); a, hh, rr = k * (.965 + .05 * fbm(P_, 20, 3))[:, None], .0004 * fbm(P_, 70, 2), np.full(len(q), .52); return a, hh - .0010 * fr * ss(.0165, .0150, np.abs(d - .0165)) * 0, np.where(d < .0175, .28, .50) + (rr - .55) * .6
    go((tag == 'face') & ~hole, face); go(hole, lambda q: (B_('6a0c1e', q) * np.clip(1.15 + z[q] * 0 - (z[q] + .19) * 5, .25, 1)[:, None], h[q], np.full(len(q), .35)))
    go((tag == 'lipu') | (tag == 'lipl'), lambda q: (lambda t: (B_(RED, q) * (.96 + .05 * t)[:, None], .0002 * t, np.full(len(q), .20)))(np.sin(x[q] * 700 + 2 * val(p[q], 80)) * .5 + .5)); go(tag == 'nose', lambda q: m_plastic(p[q], B_('ff2338', q), .10))
    def hair(q): d_, v_, r_, g_ = cells(p[q], 30); a = np.sin(d_ * 17 + r_ * 6 + np.arctan2(v_[:, 1], v_[:, 0])) * .5 + .5; hh = np.clip(1 - d_, 0, 1); k = B_(HAIR, q); k = ov(k, 'ff9a3a', (hh * a) * .55); return k * (.80 + .22 * hh)[:, None], .006 * hh + .0012 * a, np.full(len(q), .62)
    go(tag == 'hair', hair); go(tag == 'pom', lambda q: (lambda w_: (w_[0], w_[1] * .5, w_[2]))(m_wool(p[q], n[q], b_col(q, idx, b), 85.)))
    def hat(q): q_ = p[q] - (-.04, 1.13, 0); t = q_ @ np.array((-.40, .917, 0)); a = np.arctan2(q_[:, 2], q_[:, 0] + .40 * t); s_ = ss(.44, .50, np.abs((t / .092 + a / (2 * pi)) % 1 - .5) * 2); k = ov(B_(VIO, q), GLD, s_); o = m_cloth(a * .08, t, p[q], k); e = ss(.04, 0, np.abs(s_ - .5)); return o[0], o[1] , o[2]
    go(tag == 'hat', hat); go((tag == 'brim') | (tag == 'bell'), lambda q: (lambda t: (B_(GLD, q) * (.80 + .25 * t)[:, None], .0010 * t, .20 + .12 * t))(fbm(p[q], 60, 3)))
    def ruff(q):
        P_ = p[q]; arm = ax[q] > .30; R_ = np.hypot(x[q], z[q]); up = y[q] - np.minimum(0, z[q]) * .42 + .10 * (R_ - .05) > .616; e = np.where(arm, D[q][:, TG == 'sleeve'].min(-1), np.where(up, .158, .195) - R_); a = np.arctan2(x[q], z[q]); k = B_(WHT, q); ed = np.where(arm, 0, ss(.016, .013, e)); k = ov(k, 'ff4f8f', ed); o = m_cloth(a * R_, R_, P_, k); s_ = np.where(arm, 0, stitch(e - .021, a * .17)); return ov(o[0], 'ff4f8f', s_), o[1] * .5 + .0008 * s_, o[2]
    go(tag == 'ruff', ruff)
    def suit(q):
        P_, X, Y, Z_ = p[q], x[q], y[q], z[q]; sl = tag[q] == 'sleeve'; left = (X > 0) ^ sl; a = np.arctan2(X, -Z_); u = np.where(sl, np.arctan2(Z_, Y - .505 + .5 * (np.abs(X) - .145)) * .06, a * .155); v = np.where(sl, np.abs(X), Y); k = np.where(left[:, None], hexc(VIO), hexc(TUR)).astype(float); gx, gy, rw = grid(u, v, .076, .066); k = ov(k, 'ffe27a', left * star(gx, gy, .022)); w_ = ss(.44, .50, np.abs((u / .040) % 1 - .5) * 2); k = ov(k, 'd9fff2', ~left * w_ * .85)
        pt = np.maximum(np.abs(X - .088 + .10 * (Y - .36)), np.abs(Y - .360 - .10 * (X - .088))) - .030; ptm = ~sl & (Z_ < 0) & (pt < 0); pk = ov(np.broadcast_to(hexc('ff4f8f'), k.shape).astype(float), 'ffd0e0', (np.abs((X / .014) % 1 - .5) < .12) | (np.abs((Y / .014) % 1 - .5) < .12)); k = np.where(ptm[:, None], pk, k); o = list(m_cloth(u, v, P_, k)); o[1] = o[1] + .0018 * ptm; s_ = stitch(np.where(~sl & (Z_ < 0), pt - .004, 9), X + Y, .0020, .013); o[0] = ov(o[0], 'fff4c0', s_); o[1] = o[1] + .001 * s_
        sm = np.where(sl, 9, np.abs(X)); o[0] = o[0] * (1 - .4 * ss(.0035, 0, sm))[:, None]; o[1] = o[1] - .002 * ss(.005, 0, sm); hb = ss(.012, .010, np.abs(Y - .285)) * ~sl; o[0] = ov(o[0], GLD, hb); return o[0], o[1] + .0015 * hb, o[2]
    go((tag == 'suit') | (tag == 'sleeve'), suit)
    def glove(q): P_ = p[q]; o = m_cloth(P_[:, 0], P_[:, 1], P_, B_(WHT, q), .004); A, Y, Z_ = ax[q], y[q], z[q]; ln = np.zeros(len(q)); [ln.__iadd__(ss(.0032, .0018, np.abs(Y - .337 - dy - (A - .50) * dy * 3)) * (np.abs(A - .505) < .024) * (n[q][:, 2] > .3)) for dy in (-.017, 0., .017)]; return ov(o[0], '4a4066', np.clip(ln, 0, 1) * .9), o[1] * .5 - .0012 * ln, np.full(len(q), .62)
    go(tag == 'glove', glove); go(tag == 'tail', lambda q: (lambda t: (ov(B_(MINT, q), 'e6fff0', t * .6), .003 * t, np.full(len(q), .5)))(ss(.45, .75, fbm(p[q] * (1, .35, 1), 16, 3)))); return np.clip(c, 0, 1), h, np.clip(r, .08, 1), np.zeros(N_)
def b_col(q, idx, b): return np.stack([b.P[i][1] for i in idx[q]]) if len(q) else np.zeros((0, 3))
from coat import grid, star
lo, hi = np.array((-.70, -.32, -.36)), np.array((.70, 1.46, .34)); P, N, T = shell(b, lo, hi, 26000)
vi, T2_, uv, tg, _ = bake(b, P, N, T, look, lambda p: np.broadcast_to(np.array((0., -1., .2)), p.shape), f'{TEX}/clown', int(os.environ.get('SIZE', 2048)), aos=((.010, .3), (.035, .4), (.10, .3)))
D = np.stack([f(P) for f, *_ in b.P], -1); D[:, TG == 'cut'] = 9; m = D.min(-1, keepdims=True); wb = np.exp(-(D - m) / .012); W = np.zeros((len(P), len(BONES)))
for i, q in enumerate(b.P): W[:, BI[q[2]]] += wb[:, i]
W[W < .02] = 0; W /= W.sum(1, keepdims=True); tag = TG[D.argmin(-1)]
# формы рта: low сколько точка едет вместе с нижней губой
x, y, z = P.T; ax = np.abs(x); face = np.isin(tag, ('face',)); mid = (yu(x) + yl(x)) / 2; low = np.where(np.isin(tag, ('low', 'tongue', 'lipl')), 1., np.where(face, ss(-.004, .010, mid - y) * ss(.0, -.07, z) * ss(.185, .125, ax) * ss(.660, .705, y), 0.)); low = np.where(np.isin(tag, ('lipl', 'low', 'tongue')), 1, low)
hd = np.isin(tag, ('face', 'up', 'low', 'tongue', 'lipu', 'lipl')) & (z < .02); nar = np.exp(-(((x / .185) ** 2 + ((y - .805) / .075) ** 2) ** 2)) * hd; gap = np.clip(yu(x) - yl(x) - .0150, 0, 1) * (ax < MX); k0 = np.clip(1 - (ax / MX) ** 2, 0, 1); V = lambda a, b_, c_: np.stack(np.broadcast_arrays(a, b_, c_), -1) * 1.
corner = np.exp(-(((ax - MX) / .060) ** 2 + ((y - CY) / .055) ** 2)) * hd; chk = np.exp(-(((ax - .140) / .06) ** 2 + ((y - .872) / .055) ** 2)) * face * (z < 0)
side = .35 + .65 * k0
chinw = np.where(np.isin(tag, ('low', 'tongue', 'lipl')), 1., .10 + .90 * np.exp(-(np.clip(yl(x) - .012 - y, 0, 1) / .022) ** 2)); upw = np.where(np.isin(tag, ('up', 'lipu')), 1., np.where(face, ss(-.004, .010, y - mid) * np.exp(-(np.clip(y - yu(x), 0, 1) / .020) ** 2) * (z < -.02), 0.)) * (ax < MX)   # губы сходятся навстречу, подбородок почти на месте
S_ = {'open': V(0, -.062 * low * side, .016 * low), 'close': V(0, gap * (.80 * low * chinw - .20 * upw), .004 * low * chinw), 'wide': V(np.sign(x) * .020 * corner, .014 * corner + .010 * chk, -.010 * chk), 'round': V(-.42 * x * nar, .006 * nar * (yu(x) < y) - .010 * low * nar, -.026 * nar)}
def vn(P): f = np.cross(P[T[:, 2]] - P[T[:, 0]], P[T[:, 1]] - P[T[:, 0]]); q = np.zeros_like(P); [np.add.at(q, T[:, i], f) for i in range(3)]; return unit(q)
n0 = vn(P); forms = {k: ((P + d)[vi], unit(N + vn(P + d) - n0)[vi]) for k, d in S_.items()}; chin = (P + S_['open'])[face & (z < -.095)][:, 1].min(); rf = P[(tag == 'ruff') & (ax < .12) & (z < -.095)][:, 1].max(); print('ЗАЗОР между открытой челюстью и воротником, см:', round((chin - rf) * 100, 1))
if chin - rf < .005: print('Error: челюсть заходит в воротник')
out = [('body', P[vi], N[vi], tg, np.repeat(np.isin(tag, ('up', 'low', 'tongue', 'lipu', 'lipl', 'nose'), invert=True)[vi][:, None] * (b.dist(P)[vi][:, None] * 0 + 1.) * (np.abs(b.cols(P)[:, TG == 'cut'].min(-1))[vi][:, None] > .006), 4, 1), uv, W[vi], T2_, forms), flat(b, 'eyeL', EYE, ER, .022, 'head', .012), flat(b, 'eyeR', (-EYE[0], EYE[1]), ER, .022, 'head', .012)]
ident = np.zeros((1, len(BONES))); ident[0, BI['head']] = 1; vx = VX
for nm, q in (('teeth', b.tee), ('tongue', b.ton)):
    VX = .0045; q.far = .10; p_, n_, t_ = shell(q, np.array((-.14, .72, -.26)), np.array((.14, .88, .02)), 2600 if nm == 'teeth' else 900); col = q.paint(p_)[0]; X, Y, Z_ = p_.T; na = np.exp(-(((X / .185) ** 2 + ((Y - .805) / .075) ** 2) ** 2)); lw = 1. if nm == 'tongue' else 0.; g_ = np.clip(yu(X) - yl(X) - .0150, 0, 1) * lw; sh = np.clip(.35 + .65 * np.clip((-.09 - Z_) / .08, 0, 1), 0, 1)
    if nm == 'tongue': col = col * (1 - .22 * np.exp(-(X / .005) ** 2))[:, None]
    F2 = {'open': V(0, -.058 * lw, .020 * lw), 'close': V(0, g_ * .85 if lw else 0 * X - .004, (.055 if lw else .026) + 0 * X), 'wide': V(0 * X, 0, 0), 'round': V(-.42 * X * na, 0, .012 * na)}
    out.append((nm, p_, n_, np.c_[np.ones((len(p_), 1)), np.zeros((len(p_), 2)), np.ones(len(p_))], np.c_[col * sh[:, None], np.ones(len(p_))], np.zeros((len(p_), 2)), np.repeat(ident, len(p_), 0), t_, {k: (p_ + d, n_) for k, d in F2.items()}))
skin.write(f'{OUT}/clown.bin', out); json.dump([dict(name=a, parent=q, at=c) for a, q, c in BONES], open(HERE + '/../art/bones_clown.json', 'w')); print('КЛОУН', len(vi), len(T2_))

# coat.py: из чего сшиты звери: шерсть, чешуя, перья, одежда с узором, швами и карманами, кроссовки
import numpy as np
from skin import *
import dolls
FUR = dict(rat=.45, ox=.40, tiger=.60, rabbit=.85, horse=.35, goat=.0, monkey=.65, dog=.70)   # длина меха: доля от полной
HORN = ('f3ead2', 'b59b78', 'f0b93a'); SKIN = ('f3b9b9', 'f7b7c5', 'f2c9b0', 'f28a9b', 'f0a5a5', 'e2402f', 'e2603f', '8a5a44', 'a84a5e', '6b3a33')
def kind(n, col, bone, b):
    m = getattr(b, 'mat', None)
    if m and not callable(col) and col in m: return m[col]
    if m and callable(col) and getattr(b, 'kn', None): return b.kn
    if m and not callable(col) and col == 'fbf3e2': return 'ivory'
    if bone == 'spine' or bone[:3] == 'arm':
        if col == b.cloth[0]: return 'shirt'
    if bone[:4] == 'hips' or bone[:3] == 'leg': return 'shorts'
    if bone[:4] == 'foot' and col == 'f4f1ea': return 'sole'
    if bone[:4] == 'foot' and col == b.shoe[0]: return 'shoe'
    if col == 'd9453b' and n == 'dog': return 'strap'
    if col in HORN: return 'horn'
    if col in SKIN: return 'skin'
    if col in ('f08a9b', '33262a', 'e0707a', 'f7b32b', 'e2932a', 'f2c33c', 'e2405a', 'c98a80'): return 'gloss'
    if n in ('dragon', 'snake'): return 'belly' if col in ('f6e3a1', 'f3f0b8', '62c993') else 'scale'
    if n == 'rooster': return 'feather'
    if n == 'pig' or (n == 'monkey' and col == 'f3cfa6'): return 'skin'
    if n == 'goat': return 'wool' if col == 'fffaf2' and bone == 'head' else 'fur'
    return 'fur'
def flow(bone):
    if bone in ('head', 'jaw'): return lambda p: (p - (0, .70, -.27)) + np.array((0, -.02, .02))
    if bone[:3] == 'ear': return lambda p: p - np.stack([np.sign(p[:, 0]) * .12, np.full(len(p), .80), np.full(len(p), .02)], -1)
    if bone[:4] in ('armL', 'armR', 'fore'): return lambda p: np.stack([np.sign(p[:, 0]), np.full(len(p), -.5), np.zeros(len(p))], -1)
    if bone[:4] == 'tail': return lambda p: np.broadcast_to(np.array((0., .15, 1.)), p.shape)
    return lambda p: np.broadcast_to(np.array((0., -1., .1)), p.shape)
star = lambda x, y, r: (np.hypot(x, y) < r * (.70 + .30 * np.cos(5 * np.arctan2(x, y)))) * 1.
def heart(x, y, r): x, y = np.abs(x) / r, y / r + .15; return ((x ** 2 + (y - .75 * np.sqrt(x)) ** 2) < .85) * 1.
def bonep(x, y, r): a = np.abs(x); return ((np.maximum(a - r, 0) + np.maximum(np.abs(y) - r * .28, 0) <= 0) | (np.hypot(a - r, np.abs(y) - r * .3) < r * .36)) * 1.
def grid(u, v, a, b=None): b = b or a; r = np.floor(v / b); q = (u / a + .5 * (r % 2)) % 1 - .5; return q * a, ((v / b) % 1 - .5) * b, r
def shirt(n, p, c, sleeve):   # u вокруг, v вверх (на рукаве: вдоль руки)
    x, y, z = p.T; ax = np.abs(x); d = np.array((.085, -.045, 0)) / .0962; t = np.where(sleeve, (ax - .115) * d[0] + (y - .5) * d[1], 0) / .0962; r = np.stack([ax - .115, y - .5, z], -1); r = r - (r @ d)[:, None] * d
    u = np.where(sleeve, np.arctan2(r[:, 2], r[:, 1]) * .055, np.arctan2(x, -z) * .135); v = np.where(sleeve, t * .0962, y); front = (z < 0) & ~sleeve; fx, fy = x, y - .455; w = 'cotton'; rough = 0
    if n == 'rat': c = ov(c, 'f7ecd8', ss(.45, .55, np.abs((v / .044) % 1 - .5) * 2)); w = 'knit'
    elif n == 'ox': a, b = ss(.42, .50, np.abs((u / .053) % 1 - .5) * 2), ss(.42, .50, np.abs((v / .048) % 1 - .5) * 2); c = c * (1 - .38 * a - .38 * b)[:, None]; c = ov(c, 'f2d9a0', (np.abs((u / .053) % 1 - .02) < .035) * .8); c = ov(c, 'f2d9a0', (np.abs((v / .048) % 1 - .02) < .035) * .8)
    elif n == 'tiger': c = ov(c, 'ffffff', star(fx, fy, .068) * front); c = ov(c, 'ffd23a', star(fx, fy, .052) * front); c = ov(c, 'ffffff', sleeve * (np.abs(t - .62) < .07)); c = ov(c, 'ffffff', ~sleeve * (np.abs(np.abs(u) - .205) < .010))
    elif n == 'rabbit': gx, gy, q = grid(u, v, .072, .060); c = ov(c, 'ffffff', heart(gx, gy, .017)); w = 'knit'
    elif n == 'dragon':
        q = cells(p * (1, 1, 1), 26, .3); c = ov(c, 'f0b93a', .55 * (np.abs(q[0] - .34) < .05)); c = ov(c, 'f0b93a', front * (np.abs(fx) < .006))
        for yy in (-.055, -.005, .045): c = ov(c, 'f0b93a', front * (np.abs(fy - yy) < .006) * (ax < .040)); c = ov(c, 'ffe08a', front * (np.hypot(fx, fy - yy) < .011))
    elif n == 'snake': gx, gy, q = grid(u, v, .066, .058); k = np.abs(gx) / .024 + np.abs(gy) / .028; c = ov(c, 'f2c33c', k < 1); c = ov(c, 'e2405a', k < .5)
    elif n == 'horse':
        c = c * (1 - .22 * ((y > .505) | sleeve))[:, None]; c = ov(c, 'fff3d8', ~sleeve * (np.abs(y - .505 + .10 * ax * front) < .0035)); c = ov(c, 'fff3d8', front * (np.abs(fx) < .003))
        for yy in (-.07, -.03, .01, .05): c = ov(c, 'fff8ea', front * (np.hypot(fx - .010, fy - yy) < .0085))
    elif n == 'goat': k = np.abs((u / .042) % 1 - .5) * 2; c = ov(c, 'fff3df', np.abs(v - (.455 if 1 else 0) - .013 * (k - .5) - np.where(sleeve, -.405, 0)) < .010); c = ov(c, '8a3b2a', np.abs(v - .420 - .013 * (k - .5) - np.where(sleeve, -.395, 0)) < .006); c = ov(c, '8a3b2a', np.abs(v - .492 - .013 * (.5 - k) - np.where(sleeve, -.42, 0)) < .006); w = 'knit'
    elif n == 'monkey':
        gx, gy, q = grid(u, v, .080, .070); a = np.arctan2(gy, gx); rr = np.hypot(gx, gy); c = ov(c, 'e2603f', rr < .020 * (.65 + .35 * np.abs(np.cos(2.5 * a)))); c = ov(c, 'fff3df', rr < .006); gx, gy, q = grid(u + .04, v + .035, .080, .070); c = ov(c, '3f9a5a', (np.hypot(gx * 1., gy * 2.6 + gx * .9) < .017))
    elif n == 'rooster':
        c = ov(c, 'fff8ec', sleeve * .92); gx, gy, q = grid(u, v, .040); c = ov(c, 'bfe8dc', ~sleeve * (np.hypot(gx, gy) < .0065)); k = front * (y > .455) * (ax < (y - .455) * .55); c = ov(c, 'fff8ec', k); c = ov(c, 'f2b233', front * (np.abs(ax - (y - .455) * .55) < .004) * (y > .45))
        for yy in (-.065, -.030): c = ov(c, 'f2b233', front * (np.hypot(fx, fy - yy) < .009))
    elif n == 'dog': c = ov(c, 'fff3e0', bonep(fx, fy + .01, .036) * front); c = ov(c, 'fff3e0', sleeve * (np.abs(t - .55) < .06) + sleeve * (np.abs(t - .80) < .06))
    elif n == 'pig': k = ss(.42, .50, np.abs((v / .036) % 1 - .5) * 2); c = ov(c, 'ffffff', k); st = (np.abs(ax - .062) < .017) & ~sleeve; c = ov(c, 'e8a23a', st); c = ov(c, 'fff0c8', st * front * (np.hypot(ax - .062, y - .40) < .008)); 
    if n in dolls.TRIM: c, w = dolls.pattern(n, c, u, v, x, y, z, front, sleeve, t, grid, star)
    trim = np.where(sleeve, t > .80, (y < .372) | (y > .560)); tc = dict(rat='c23a30', rabbit='e87aa6', goat='8a3b2a', tiger='2f4fa8', dragon='f0b93a', monkey='e8a51c', dog='3f6a2c', snake='f2c33c', pig='2f3f8a', **dolls.TRIM).get(n)
    if tc: c = ov(c, tc, trim)
    c, h, ro = (m_knit(u, v, p, c) if w == 'knit' else m_cloth(u, v, p, c)); rib = np.sin((np.where(sleeve, u, u)) / .0085 * T2) * .5 + .5; h = np.where(trim, .0022 * rib + .0015, h); c = np.where(trim[:, None], c * (.80 + .22 * rib)[:, None], c)
    e = np.where(sleeve, (t - .78) * .096, np.minimum(np.abs(y - .378), np.abs(y - .555))); h = h - .0018 * ss(.004, .0, np.abs(e)); c = c * (1 - .28 * ss(.004, .0, np.abs(e)))[:, None]; sd = np.where(sleeve, 9, np.abs(np.abs(x) - .0) * 0 + np.abs(np.abs(np.arctan2(x, -z)) - 1.571) * .135); h = h - .0022 * ss(.004, 0, sd); c = c * (1 - .25 * ss(.004, 0, sd))[:, None]
    return c, h, ro
def shorts(n, p, c, bone):
    x, y, z = p.T; ax = np.abs(x); th = np.where(y > .27, np.arctan2(x, -z), np.arctan2(ax - .077, -z)); u = th * .11; den = n in ('rat', 'tiger', 'horse', 'monkey', 'dog', 'ox', 'goat', 'mole', 'hedge', 'beaver', 'bear'); c, h, r = m_denim(u, y, p, c) if den else m_cloth(u, y, p, c); dark = lambda c, m, k=.35: c * (1 - k * np.clip(m, 0, 1))[:, None]
    th0 = c.mean(0); tr = hexc('e8b04a') if den else np.clip(th0 * 1.35 + .10, 0, 1); T_ = lambda c, h, d, al: (ov(c, tr, stitch(d, al)), h + .0012 * stitch(d, al)); b = ss(.352, .356, y); h = h + .0020 * b; c = dark(c, ss(.004, 0, np.abs(y - .353)), .4); c, h = T_(c, h, y - .359, u * 1.); 
    s = np.abs(np.abs(th) - 1.571) * .11; h = h + .0016 * ss(.006, .001, s); c = dark(c, ss(.003, 0, s), .35); c, h = T_(c, h, np.where(y < .35, s - .0075, 9), y); q = np.hypot((ax - .125) / .062, (y - .352) / .058); fr = (z < 0) & (y < .352) & (y > .25); c = dark(c, fr * ss(.05, 0, np.abs(q - 1)), .45); h = h - .002 * fr * ss(.06, 0, np.abs(q - 1)); c, h = T_(c, h, np.where(fr, (q - 1.14) * .058, 9), np.arctan2(y - .352, ax - .125) * .06)
    bk = (z > .03) & (y > .262) & (y < .335) & (np.abs(ax - .062) < .034); ed = np.minimum(np.minimum(y - .262, .335 - y), .034 - np.abs(ax - .062)); h = h + .0018 * bk * ss(0, .002, ed); c, h = T_(c, h, np.where(bk, ed - .005, 9), y + ax); c = dark(c, (z > .03) * ss(.002, 0, np.abs(ed)), .35)
    hem = y < .158; h = h + .0022 * ss(.160, .156, y); c = dark(c, ss(.003, 0, np.abs(y - .159)), .4); c, h = T_(c, h, y - .152, th * .062); c = dark(c, (z < 0) * (ax < .0025) * (y > .27), .3); return c, h, r
def shoe(n, p, c):
    x, y, z = p.T; X = np.abs(x) - .082; c0 = c; c, h, r = m_cloth(X, z + y, p, c, .0045); toe = ss(-.084, -.089, z - .02 * (np.abs(X) / .05) ** 2); w = hexc('f7f3ea') if c0.mean() < .85 else hexc('c9d4ea'); pc, ph, pr = m_plastic(p, np.broadcast_to(w, c.shape), .34); c = c + (pc - c) * toe[:, None]; h = h * (1 - toe) + .0022 * toe; r = r * (1 - toe) + pr * toe; tg = (np.abs(X) < .026) & (z > -.074) & (z < -.004) & (y > .055); c = ov(c, np.clip(c0.mean(0) * .72, 0, 1), tg * .85); h = h - .0014 * tg
    l = np.abs(((z + .076) / .0185) % 1 - .5 - .16 * np.sign(X) * (np.abs(X) / .026) * .5) < .20; lc = l & (np.abs(X) < .030) & (z > -.072) & (z < -.006) & (y > .055); c = ov(c, 'ffffff', lc); h = h + .0034 * lc; ey = np.hypot(np.abs(X) - .031, (((z + .076) / .0185) % 1 - .5) * .0185) < .0036; ey = ey & (z > -.072) & (z < -.006) & (y > .055); c = ov(c, 'd8dce8', ey); r = np.where(ey, .25, r)
    c = ov(c, np.clip(c0.mean(0) * .72, 0, 1), ss(.040, .044, z)); st = stitch(np.where(np.abs(z - .037) < .02, z - .037, 9), y); c = ov(c, 'ffffff', st * .8); sw = (np.abs(X) > .035) & (np.abs(y - .050 - (z + .02) * .30) < .0075) & (np.abs(z + .012) < .040); c = ov(c, 'ffffff', sw); h = h + .0012 * sw; return c, h, r
def sole(p, c): y = p[:, 1]; a = np.arctan2(p[:, 0], p[:, 2]); g = ss(.0022, .0008, np.abs(y - .024)); c, h, r = m_plastic(p, c, .45); q = (np.sin((p[:, 0] + p[:, 2]) * 700) > 0) * (y < .018); return ov(c, 'c9c3b8', g + q * .25), h - .0018 * g - .0008 * q, r
def make_look(n, F):
    ex, ey = F.get('eye', (.1, .78)); er = F['er']; mo = F['mouth']; mr = F['mr']
    def look(p, nn, b):
        D0 = b.cols(p); first = D0.argmin(-1); kinds = [kind(n, c, q[2], b) for c, q in zip(b.C, b.P)]; furry = np.array([k in ('fur',) for k in kinds])
        jit = np.where(furry[first], 1., .0) * (val(p, 260) - .5) * .010 + np.where(furry[first], 1., 0.) * (val(p, 90, 3.) - .5) * .006; D = D0 + jit[:, None] * np.array([1 if i % 2 else -1 for i in range(len(b.P))]) * furry; m = D.min(-1, keepdims=True); wc = np.exp(-(D - m) / .0011); idx = D.argmin(-1)
        pj = p + (val(p, 300, 9.) - .5)[:, None] * np.array((.010, .012, .010)) * furry[idx][:, None]; C = np.stack([np.broadcast_to(c(pj) if callable(c) else c, p.shape) for _, c, _, _ in b.P], -2); col = ((C * wc[..., None]).sum(-2) / wc.sum(-1, keepdims=True)).astype(np.float32); c = col.copy(); h = np.zeros(len(p)); r = np.full(len(p), .7); fur = np.zeros(len(p))
        hd = np.array([q[2] in ('head', 'jaw') for q in b.P])[idx]; ear = np.array([q[2][:3] == 'ear' for q in b.P])[idx]; tone = fbm(p, 7, 3, 2.); c = c * (.93 + .14 * tone)[:, None]; c = c * (1 - .12 * hd * ss(.86, .98, p[:, 1]))[:, None]
        bones = [q[2][:4] for q in b.P]
        for k in sorted(set(kinds)):
            for g in sorted(set(bones)):
                q = np.nonzero(np.array([kk == k and gg == g for kk, gg in zip(kinds, bones)])[idx])[0]
                if not len(q): continue
                P_, N_, C_ = p[q], nn[q], c[q]; fl = flow(g if g not in ('spin', 'hips') else 'body')
                if k == 'fur': o = m_fur(P_, N_, C_, fl); fur[q] = FUR.get(n, .3) * (.55 if g[:3] == 'ear' else .7 if g[:4] in ('fore', 'foot') else 1.) if n != 'goat' else .25
                elif k == 'wool': o = m_wool(P_, N_, C_)
                elif k == 'scale': o = m_scale(P_, N_, C_, fl, 34. if n == 'dragon' else 40.)
                elif k == 'belly': w = np.sin(P_[:, 1] * 230) * .5 + .5; a, hh, rr = m_skin(P_, N_, C_); o = a * (.88 + .14 * w)[:, None], hh + .0010 * w, rr - .08
                elif k == 'feather': o = m_down(P_, N_, C_, fl); fur[q] = .45 if g == 'head' else .25
                elif k == 'horn': o = m_horn(P_, C_, np.array((.5, .8, .3)))
                elif k == 'gloss': o = m_plastic(P_, C_, .16)
                elif k == 'strap': a, hh, rr = m_cloth(P_[:, 0], P_[:, 1], P_, C_); st = stitch(np.abs(P_[:, 1] - .562) - .013, P_[:, 0]); o = ov(a, 'ffe9b0', st), hh + .001 * st, rr * .8
                elif k == 'skin': o = m_skin(P_, N_, C_); w = (np.sin(P_[:, 2] * 420) * .5 + .5) * (g == 'tail') * (n == 'rat'); o = o[0] * (1 - .16 * w)[:, None], o[1] + .0012 * w, o[2]
                elif k == 'shirt': o = shirt(n, P_, C_, np.full(len(q), g[:3] == 'arm'))
                elif k == 'shorts': o = shorts(n, P_, C_, g)
                elif k == 'shoe': o = shoe(n, P_, C_)
                elif k == 'sole': o = sole(P_, C_)
                elif k in dolls.EXTRA: o = dolls.EXTRA['shine' if k == 'metal' and n[:2] == 'i_' else k](P_, N_, C_)
                c[q], h[q], r[q] = o
        x, y, z = p.T; front = z < -.02; ax = np.abs(x); e = np.hypot((ax - ex) / er[0], (y - ey) / er[1]); c = np.where((hd & front)[:, None], c * (1 - .42 * ss(1.28, 1.02, e))[:, None], c)
        ck = np.exp(-(((ax - ex - .066) / .036) ** 2 + ((y - ey + .092) / .025) ** 2) * 1.4) * (hd & front); c = ov(c, 'ff7d86', ck * F.get('blush', .55)); g = np.array([k in ('gloss', 'horn', 'skin', 'metal', 'felt', 'ivory', 'leath', 'wood', 'bark') for k in kinds]); near = D0[:, g].min(-1) if g.any() else np.full(len(p), 9.); mm = np.hypot(x / (mr[0] * 1.15), (y - mo[1]) / (mr[1] * 1.5)); keep = ss(.0, .016, near) * np.where(hd & front, ss(1.10, 1.65, e) * ss(1., 1.7, mm), 1); cl = np.array([k in ('shirt', 'shorts', 'shoe', 'sole', 'strap') for k in kinds]); fur = fur * keep * (ss(.0, .012, D0[:, cl].min(-1)) if cl.any() else 1.); return np.clip(c, 0, 1), h, np.clip(r, .08, 1), fur
    return look
def tangent(b):   # направление роста шерсти: по нему же наклоняется ворс
    def f(p):
        D = np.stack([q[0](p) for q in b.P], -1); w = np.exp(-(D - D.min(-1, keepdims=True)) / .02); w /= w.sum(-1, keepdims=True); o = np.zeros_like(p)
        for i, q in enumerate(b.P): v = flow(q[2] if q[2] not in ('spine', 'hips') else 'body')(p); o = o + unit(v) * w[:, i:i + 1]
        return o
    return f

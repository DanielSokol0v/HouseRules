# things.py: вещи «Приключения». Лепка и ткани те же, что у кукол (dolls.py): у каждой вещи своя модель i_<ключ из Tale.ITEMS>. Середина (0, .5, 0), вдвое крупнее, чем в игре
import numpy as np
from skin import *
import dolls
from dolls import rbox, tor, cyl, dome, V, TAU_
TAU = TAU_
NAMES = 'needle thread lucktip fate quilt clips lids curtain paw specs glove jingle laces locket kingbtn potion elixir bread kit bomb scroll pick tome tea candy k_ball k_lamp k_needle k_button k_shears k_spool k_match k_tape k_foil bag'.split()
def turn(p, c, a):   # разворот точки вокруг Z в точке c
    q = p - V(*c); s, k = np.sin(a), np.cos(a); return np.stack([k * q[..., 0] + s * q[..., 1], -s * q[..., 0] + k * q[..., 1], q[..., 2]], -1)
def blade(p, c, w, up, dn, t, a=0.):   # клинок с гранями: полуширина, вверх, вниз, толщина
    q = turn(p, c, a); y = q[..., 1]; h = np.where(y > 0, y / up, -y / dn); return (np.abs(q[..., 0]) / w + h + np.abs(q[..., 2]) / t - 1) * min(w, t) * .72
def disc(p, c, r, h, e=.012): q = p - V(*c); return cyl(np.stack([q[..., 0], q[..., 2], q[..., 1]], -1), (0, 0, 0), r, h, e)   # шайба лицом к -Z
def m_crust(p, n, c): f = fbm(p, 9, 3); q = val(p, 300); up = ss(-.3, .9, n[:, 1]); k = ss(.62, .72, fbm(p, 26, 3, 4.)); return c * (.72 + .30 * f + .06 * q)[:, None] * (1 - .30 * up * f)[:, None] * (1 - .25 * k)[:, None], .003 * f - .0014 * k, .42
def m_paper(p, n, c): f = fbm(p, 8, 3); q = val(p * (1, .3, 1), 240); s = ss(.62, .72, fbm(p, 14, 3, 7.)); return c * (.84 + .14 * f + .08 * q)[:, None] * (1 - .16 * s)[:, None], .0005 * q + .002 * f, .85
def m_foil(p, n, c): d, v, r, g = cells(p, 17, 1.); d2, _, r2, g2 = cells(p, 41, 1.); return c * (.78 + .30 * r + .10 * r2)[:, None], .010 * np.clip(d, 0, 1) + .004 * np.clip(d2, 0, 1), .16 + .12 * r
def m_glow(p, n, c): f = fbm(p * (1, .5, 1), 9, 3); return c * (.80 + .35 * f)[:, None], .001 * f, .35
def m_wind(p, n, c): t = p[:, 1] / .016 * np.pi + .5 * np.sin(np.arctan2(p[:, 0], p[:, 2])); a = np.abs(np.sin(t)); return c * (.55 + .45 * a + .12 * val(p, 420))[:, None], .0040 * a, .60
def m_shine(p, n, c): z = fbm(p, 22, 3); s = ss(.60, .66, val(p * (1, 6, 1), 46)); return c * (.95 + .10 * z)[:, None] * (1 - .07 * s)[:, None], .0010 * z, .17 + .16 * z   # начищенный металл
dolls.EXTRA.update(shine=m_shine, crust=m_crust, paper=m_paper, foil=m_foil, glow=m_glow, wind=m_wind)
def path(b, P, r, col, k=.004):
    r = list(r) if np.ndim(r) else [r] * len(P)
    for i in range(len(P) - 1): b.cap(tuple(P[i]), tuple(P[i + 1]), r[i], r[i + 1], col, 'hips', k)
    return b
def heart(b, c, s, col, z=.05, k=.01):
    f = lambda p: (lambda q: np.minimum(cap(q, (0, -.95, 0), (.42, .30, 0), .10, .55), cap(q, (0, -.95, 0), (-.42, .30, 0), .10, .55)))((p - V(*c)) / s * V(1, 1, s / z * .55)) * min(s, z / .55) * .9
    return b.add(f, col, 'hips', k)
def make(n, Body):
    n = n[2:]; b = Body(); H = 'hips'; M = b.mat = {}; F = dict(thing=1, eye=(9., 9.), er=(.01, .01), mouth=(9., 9.), mr=(.01, .01), blush=0.)
    def A(f, col, m, k=.004): M[col] = m; b.add(f, col, H, k); return b
    def L(c, r, col, m, k=.004, **q): M[col] = m; b.ell(c, r, col, H, k, **q); return b
    def T(a, c, r0, r1, col, m, k=.004): M[col] = m; b.cap(a, c, r0, r1, col, H, k); return b
    def way(P, r, col, m, k=.004): M[col] = m; return path(b, P, r, col, k)
    def flame(x, y, z, s):
        for dx, h, r, c in ((0, .30, .085, 'ff8a1e'), (-.055, .19, .055, 'ff6a14'), (.060, .21, .052, 'ff7a18')): way([(x + dx * s, y, z), (x + dx * s * 1.5, y + h * .45 * s, z), (x + dx * s * .9 + .02 * s, y + h * s, z)], [r * s, r * .8 * s, .008 * s], c, 'glow', .03 * s)
        L((x, y + .02 * s, z - .055 * s), (.042 * s, .085 * s, .045 * s), 'fff0a0', 'glow', .012)
    def torso(col, m, trim, tm):
        A(lambda p: np.maximum(ell(p, (0, .50, 0), (.300, .400, .215)), np.maximum(.17 - p[..., 1], np.maximum(p[..., 1] - .84, .115 - np.hypot((p[..., 0]) * .8, p[..., 1] - .90)))) - .012, col, m, .02)
        for s in (-1, 1): L((s * .235, .745, 0), (.105, .085, .135), col, m, .03); A(lambda p, s=s: tor(p, (s * .285, .610, 0), .135, .022, 'x'), trim, tm, .006); A(lambda p, s=s: ell(p, (s * .262, .610, 0), (.050, .125, .125)), '1c1824', 'felt', .003)
        A(lambda p: np.maximum(np.abs(ell(p, (0, .50, 0), (.310, .410, .222))) - .014, np.abs(p[..., 1] - .178) - .022), trim, tm, .006); A(lambda p: ell(p, (0, .800, .02), (.105, .045, .10)), '1c1824', 'felt', .003)
    def shears(bl, hd, screw, hm):
        for s in (-1, 1):
            A(lambda p, s=s: blade(p, (s * .080, .60, s * .014), .062, .40, .22, .034, s * -.20), bl, 'metal', .004); way([(s * -.010, .46, s * .014), (s * -.085, .36, 0), (s * -.125, .30, 0)], [.030, .028, .026], hd, hm, .012); A(lambda p, s=s: tor(p, (s * -.185, .165, 0), .115, .034, 'z', (.86, 1.15)), hd, hm, .015)
        A(lambda p: disc(p, (0, .470, -.030), .046, .026), screw, 'metal'); A(lambda p: rbox(p, (0, .470, -.060), (.032, .007, .008), .003, .5), '4a3a20', 'metal')
    def needle(col, a, c, l, m='metal', r=.021):
        d = V(np.sin(a), -np.cos(a), 0); c = V(*c); T(tuple(c - d * l * .5), tuple(c + d * l * .35), r, r * .85, col, m); T(tuple(c + d * l * .35), tuple(c + d * l * .62), r * .85, .003, col, m); A(lambda p: tor(turn(p, c - d * l * .60, a), (0, 0, 0), .062, r * .95, 'z', (.55, 1.25)), col, m, .008)
    def flask(gl, body, lab):
        for q in body: L(*q, gl, 'gel', .05)
    if n == 'needle':
        A(lambda p: rbox(p, (0, .235, 0), (.400, .055, .190), .022), '8a5a34', 'wood'); A(lambda p: rbox(p, (0, .335, 0), (.340, .070, .135), .016), '7a8494', 'bark', .003); A(lambda p: rbox(p, (.0, .405, 0), (.335, .018, .130), .010), 'b8c0cc', 'felt', .002)
        for s in (-1, 1): A(lambda p, s=s: rbox(p, (s * .372, .315, 0), (.030, .060, .150), .014), 'c89a50', 'metal')
        needle('dfe4ee', -1.05, (.02, .545, -.02), .62); [way([(-.29, .44, -.03), (-.29 - .11 * np.cos(a), .44 + .14 * np.sin(a), -.05)], [.012, .003], 'ffb030', 'glow') for a in (.2, .8, 1.4)]
    elif n in ('thread', 'k_spool'):
        g = n == 'k_spool'; wd, wm = ('e8b040', 'metal') if g else ('9a6436', 'wood'); th, tm = ('3ad8c0', 'glow') if g else ('ff7a20', 'glow')
        for y in (.20, .70): A(lambda p, y=y: cyl(p, (0, y, 0), .270, .045, .022), wd, wm); A(lambda p, y=y: tor(p, (0, y, 0), .262, .016), 'c88a30' if g else '7a4a24', wm)
        A(lambda p: np.maximum(np.hypot(p[..., 0], p[..., 2]) - .200 - .020 * np.sin((p[..., 1] - .24) * 7.5) - .007 * np.abs(np.sin(p[..., 1] * 100)), np.abs(p[..., 1] - .45) - .21) * .8, th, tm, .003); way([(.10, .50, -.20), (.24, .40, -.24), (.33, .24, -.25), (.30, .12, -.30), (.38, .06, -.34)], .014, th, tm)
        A(lambda p: cyl(p, (0, .755, 0), .085, .020, .01), '7a4a24' if not g else 'c88a30', wm)
        if g: [L((.262 * np.cos(a), .70, .262 * np.sin(a)), (.032,) * 3, ('d83a5a', '5a8af0')[i % 2], 'gloss') for i, a in enumerate(np.arange(8) / 8 * TAU)]
        else: flame(0, .78, 0, 1.)
    elif n == 'lucktip':
        A(lambda p: blade(p, (0, .56, 0), .185, .44, .16, .062), 'dfe6f2', 'metal'); A(lambda p: blade(p, (0, .55, 0), .085, .26, .10, .082), 'e8b84a', 'metal', .003); T((0, .40, 0), (0, .16, 0), .046, .038, '9a6436', 'wood', .01); [A(lambda p, y=y: tor(p, (0, y, 0), .046, .014), 'c83a48', 'thread') for y in (.36, .33, .30)]
        for i in range(4): a = i * TAU / 4 + .78; L((.052 * np.cos(a), .215 + .052 * np.sin(a) + .02, -.075), (.050, .050, .018), '3fae4a', 'gloss', .008)
        way([(0, .20, -.07), (.03, .12, -.08), (.09, .08, -.08)], [.012, .010, .008], '3fae4a', 'gloss')
    elif n == 'fate': shears('dfe6f2', 'c8303c', 'e8b84a', 'gloss')
    elif n == 'k_shears': shears('f0c050', 'd89a30', 'd83a5a', 'metal'); [L((s * -.185, .032, 0), (.030, .030, .034), 'd83a5a', 'gloss') for s in (-1, 1)]
    elif n == 'quilt': torso('4a78b0', 'quilt', 'c86a3a', 'felt'); [L((0, y, -.205 + abs(y - .5) * .10), (.030, .030, .016), 'f0d050', 'gloss') for y in (.32, .45, .58)]; A(lambda p: rbox(p, (.125, .35, -.195), (.062, .055, .012), .010, 0, 0, -.35), 'c86a3a', 'felt')
    elif n == 'clips':
        torso('5a5e72', 'felt', '8a5a34', 'leath')
        for j in range(8):
            for i in range(-4, 5):
                x = i * .064 + .032 * (j % 2); y = .25 + j * .066
                if abs(x) > .275 or (j > 6 and abs(x) < .1): continue
                q = 1 - (x / .31) ** 2 - ((y - .5) / .41) ** 2
                if q > .02: z = -.222 * np.sqrt(q) - .010; A(lambda p, x=x, y=y, z=z, i=i: tor(p, (x, y, z), .034, .0095, 'z', (.72, 1.2)), ('d8deea', 'c89a50', 'b06a70')[(i * 3 + j * 5) % 7 // 3], 'metal', .001)
    elif n == 'lids':
        torso('6a4a38', 'leath', 'c89a50', 'metal')
        for x, y, r, c in ((0, .53, .125, 'd84a3a'), (-.165, .66, .085, 'dfe4ee'), (.165, .66, .085, 'e8b84a'), (-.150, .38, .090, '4a9a6a'), (.150, .38, .090, '4a7ac0'), (0, .29, .072, 'e8b84a')):
            z = -.222 * np.sqrt(max(.05, 1 - (x / .31) ** 2 - ((y - .5) / .41) ** 2)) - .012; A(lambda p, x=x, y=y, r=r, z=z: disc(p, (x, y, z), r, .026, .016), c, 'metal', .002); A(lambda p, x=x, y=y, r=r, z=z: tor(p, (x, y, z - .022), r * .66, .008, 'z'), c, 'metal', .003)
    elif n == 'curtain':
        def cl(p): y = p[..., 1]; a = np.arctan2(p[..., 0], p[..., 2]); r = np.hypot(p[..., 0], p[..., 2] * 1.25); t = np.clip((.84 - y) / .72, 0, 1); R = .130 + .250 * t ** .8 + .034 * t * np.cos(a * 11 + 1.5 * np.sin(a * 2)); return np.maximum((r - R) * .75, np.maximum(.10 + .012 * np.cos(a * 11) - y, y - .84)) - .01
        A(cl, '7a2a6a', 'felt', .01); A(lambda p: np.maximum(np.abs(cl(p)) - .014, np.abs(p[..., 1] - .150) - .030), 'e8b84a', 'metal', .003); A(lambda p: np.maximum(cl(p) - .004, np.maximum(np.abs(p[..., 0]) - .012 - np.clip(.8 - p[..., 1], 0, 1) * .16, p[..., 2])), '2a1030', 'felt', .003)
        for i in range(12): a = i * TAU / 12; L((.165 * np.cos(a), .830 + .012 * (i % 2), .135 * np.sin(a)), (.070, .058, .068), 'f4ead8', 'wool', .012)
        L((0, .760, -.180), (.052, .052, .026), 'd83a5a', 'gloss'); A(lambda p: tor(p, (0, .760, -.172), .056, .014, 'z'), 'e8b84a', 'metal'); [way([(s * .03, .72, -.18), (s * .06, .60, -.225), (s * .055, .48, -.255)], [.010, .010, .026], 'e8b84a', 'metal') for s in (-1, 1)]
    elif n == 'paw':
        way([(-.05, .80, 0), (.05, .62, 0), (.02, .42, 0), (-.12, .28, 0), (-.24, .30, 0)], [.060, .125, .150, .120, .040], 'e88a3a', 'wool', .05); L((-.24, .295, 0), (.085, .070, .080), 'fff4e4', 'wool', .02); A(lambda p: rbox(p, (-.055, .815, 0), (.075, .055, .075), .030, .45), 'e8b84a', 'metal'); A(lambda p: tor(p, (-.095, .925, 0), .052, .013, 'z'), 'e8b84a', 'metal')
        for i in range(4): A(lambda p, i=i: tor(p, (-.12 - .045 * i, .985 - .012 * i * i, 0), .034, .010, 'zy'[i % 2]), 'c8ccd8', 'metal')
    elif n == 'specs':
        for s in (-1, 1): A(lambda p, s=s: tor(p, (s * .205, .50, -.12), .165, .026, 'z'), 'e8b84a', 'metal'); A(lambda p, s=s: ell(p, (s * .205, .50, -.12), (.160, .160, .016)), '9adcf0', 'gloss', .002); way([(s * .370, .54, -.12), (s * .400, .55, .05), (s * .390, .53, .26), (s * .385, .43, .36)], [.018, .015, .015, .024], '7a3a2a', 'gloss'); A(lambda p, s=s: rbox(p, (s * .15 + .02, .56, -.137), (.050, .012, .004), .003, .7), 'ffffff', 'gloss', .001)
        way([(-.045, .53, -.12), (0, .565, -.13), (.045, .53, -.12)], .018, 'e8b84a', 'metal')
    elif n == 'glove':
        L((0, .54, 0), (.200, .195, .130), 'b03a2c', 'leath', .03)
        for i in range(4): L((-.150 + i * .098, .725 - .014 * abs(i - 1.4), -.045), (.060, .092, .088), 'b03a2c', 'leath', .010); L((-.150 + i * .098, .665, -.120), (.036, .034, .026), 'e8b84a', 'metal')
        L((.215, .52, -.055), (.070, .125, .070), 'b03a2c', 'leath', .015, rot=.5); T((0, .38, 0), (0, .20, 0), .150, .185, 'f0e2c8', 'leath', .010); A(lambda p: tor(p, (0, .195, 0), .185, .030), 'b03a2c', 'leath'); A(lambda p: tor(p, (0, .375, 0), .160, .022), 'e8b84a', 'metal'); [L((.178 * np.sin(a), .285, -.178 * np.cos(a)), (.024, .024, .024), 'e8b84a', 'metal') for a in (-.9, -.45, 0, .45, .9)]; A(lambda p: blade(p, (0, .53, -.128), .062, .075, .075, .030), 'f2d050', 'gloss')
    elif n == 'jingle':
        A(lambda p: np.maximum(ell(p, (0, .44, 0), (.270, .270, .270)), -np.minimum(rbox(p, (0, .27, -.0), (.022, .20, .40), .01), np.minimum(rbox(p, (0, .27, 0), (.40, .20, .022), .01), 9))), 'f0b838', 'metal', .004); L((0, .42, 0), (.236, .236, .236), '2a1c18', 'leath'); A(lambda p: tor(p, (0, .465, 0), .270, .024), 'd89a28', 'metal', .008); [L((s * .10 * 0 + .0, .185, s * 0), (.04, .02, .04), 'f0b838', 'metal') for s in (1,)]
        A(lambda p: tor(p, (0, .755, 0), .056, .019, 'z'), 'f0b838', 'metal', .008)
        for s in (-1, 1): L((s * .130, .790, -.01), (.115, .062, .040), 'c8303c', 'felt', .02, rot=s * .30); way([(s * .03, .745, -.04), (s * .11, .66, -.20), (s * .19, .60, -.235)], [.018, .028, .036], 'c8303c', 'felt', .01)
        L((0, .755, -.045), (.042, .042, .036), 'c8303c', 'felt', .005)
    elif n == 'laces':
        A(lambda p: rbox(p, (0, .175, .02), (.140, .050, .340), .045), 'f4f0ea', 'leath'); L((0, .275, -.180), (.135, .095, .165), '3a7ad0', 'felt', .05); L((0, .330, .130), (.130, .150, .200), '3a7ad0', 'felt', .05); T((0, .40, .14), (0, .56, .20), .115, .110, '3a7ad0', 'felt', .04); L((0, .225, -.300), (.110, .065, .070), 'f4f0ea', 'leath', .01); L((0, .610, .20), (.082, .030, .080), '1c1824', 'felt', .003); T((0, .37, -.12), (0, .56, .10), .060, .066, 'f4f0ea', 'felt', .01)
        for i in range(4): y = .365 + .050 * i; z = -.165 + .058 * i; way([(-.085, y - .01, z + .02), (0, y + .035, z - .025), (.085, y + .018, z + .02)], .015, 'ffd040', 'thread')
        for s in (-1, 1): way([(0, .60, .05), (s * .10, .66, .01), (s * .17, .60, -.01), (s * .08, .56, .02), (0, .59, .05)], .013, 'ffd040', 'thread'); [way([(s * .115, .36 + .045 * i, .12), (s * (.19 + .02 * i), .41 + .075 * i, .24 + .02 * i), (s * (.23 + .03 * i), .44 + .10 * i, .38 + .02 * i)], [.030, .042, .014], 'fff6e8', 'felt', .016) for i in range(4)]
    elif n == 'locket':
        heart(b, (0, .42, 0), .250, 'e8b84a', .085); M['e8b84a'] = 'metal'; heart(b, (0, .43, -.040), .165, 'd8304a', .070, .003); M['d8304a'] = 'gloss'; A(lambda p: tor(p, (0, .665, 0), .044, .014, 'x'), 'e8b84a', 'metal')
        for i in range(27):   # цепочка петлёй от ушка и обратно
            a = (i + .5) / 27 * TAU; q = V(.250 * np.sin(a) * (1 - .30 * np.cos(a)), .935 - .245 * np.cos(a), 0); d = V(.250 * np.cos(a), .245 * np.sin(a), 0); w = np.arctan2(d[1], d[0]); A(lambda p, q=q, i=i, w=w: tor(turn(p, q, w), (0, 0, 0), .031, .0100, 'zy'[i % 2], (1.25, .8)), 'd8a038', 'metal', .001)
    elif n in ('kingbtn', 'k_button'):
        k = n == 'k_button'; y = .50 if k else .42; r = .36 if k else .28; a_, bm = ('c8243c', 'gloss') if k else ('f0b838', 'metal')
        holes = lambda p: np.min([np.hypot(p[..., 0] - sx * .085, p[..., 1] - y - sy * .085) - .038 for sx in (-1, 1) for sy in (-1, 1)], 0)
        A(lambda p: np.maximum(disc(p, (0, y, 0), r, .055, .03), -holes(p)), a_, bm); A(lambda p: tor(p, (0, y, 0), r, .052, 'z'), 'e8b040', 'metal', .012); A(lambda p: tor(p, (0, y, -.045), r * .66, .015, 'z'), 'f4d070', 'metal'); [L((r * np.cos(a), y + r * np.sin(a), -.048), (.030, .030, .022), ('5a8af0', 'f4f0ff')[i % 2], 'gloss') for i, a in enumerate(np.arange(8) / 8 * TAU + .39)]
        for s in (-1, 1): way([(s * -.085, y - .085, .02), (s * -.085, y - .085, -.055), (0, y, -.082), (s * .085, y + .085, -.055), (s * .085, y + .085, .02)], .018, '3ad8c0' if k else 'c8303c', 'glow' if k else 'thread')
        if not k: A(lambda p: tor(p, (0, .770, 0), .125, .026), 'f4c848', 'metal', .006); [(way([(.125 * np.sin(a), .78, .125 * np.cos(a)), (.150 * np.sin(a), .895, .150 * np.cos(a))], [.030, .008], 'f4c848', 'metal', .012), L((.150 * np.sin(a), .905, .150 * np.cos(a)), (.024,) * 3, 'd8304a', 'gloss')) for a in np.arange(6) / 6 * TAU]
    elif n in ('potion', 'elixir'):
        e = n == 'elixir'; g = '3ac060' if e else 'e0304a'; M[g] = 'gel'
        if e: A(lambda p: rbox(p, (0, .38, 0), (.170, .225, .170), .060, 0, 0, .78), g, 'gel'); T((0, .58, 0), (0, .74, 0), .080, .062, g, 'gel', .05)
        else: L((0, .37, 0), (.240, .225, .240), g, 'gel', .02); T((0, .56, 0), (0, .72, 0), .070, .062, g, 'gel', .06)
        A(lambda p: tor(p, (0, .745, 0), .066, .022), 'e8f0f4', 'gloss'); T((0, .75, 0), (0, .84, 0), .050, .060, 'b88a58', 'bark'); A(lambda p: tor(p, (0, .655, 0), .076, .016), 'e8b84a', 'metal'); way([(.07, .65, -.03), (.13, .56, -.12), (.15, .50, -.16)], .009, 'c83a48', 'thread')
        A(lambda p: rbox(p, (.165, .45, -.215 + .02 * e), (.048, .060, .010), .006, -.25, 0, .45), 'f0e0b8', 'paper'); heart(b, (0, .37, -.232 if not e else -.236), .075, 'fff0f0', .030, .002); M['fff0f0'] = 'gloss'
        for x, y, r in ((-.13, .47, .030), (-.09, .53, .018), (.12, .26, .024)): L((x, y, -.185 if not e else -.150), (r, r, r), 'ffb0b8' if not e else 'b0ffc0', 'gloss')
    elif n == 'bread':
        L((0, .42, 0), (.400, .200, .220), 'd8923c', 'crust', .02); [L((-.29 + i * .083, .600 - .9 * (i * .083 - .29) ** 2, -.02 * (-1) ** i), (.050, .034, .085), 'e8b060', 'crust', .012, rot=.5) for i in range(8)]
        g = np.random.default_rng(4); [L((x, .42 + .195 * np.sqrt(max(0, 1 - (x / .4) ** 2 - (z / .22) ** 2)), z), (.013, .007, .009), 'fff0c8', 'ivory', .001) for x, z in g.uniform((-.30, -.17), (.30, -.05), (26, 2))]
        L((.355, .40, -.03), (.075, .105, .120), 'f4dca8', 'crust', .006); [L((.405, .36 + .035 * i, -.09 + .045 * (i % 3)), (.035, .024, .030), ('9ac050', 'e88a3a')[i % 2], 'gloss', .003) for i in range(4)]; A(lambda p: cyl(p, (0, .225, 0), .43, .016, .012), 'e6e8f6', 'paper')
    elif n == 'kit':
        A(lambda p: np.maximum(cyl(p, (0, .28, 0), .330, .130, .025), -cyl(p, (0, .40, 0), .300, .10, .01)), '3a6ab8', 'metal'); A(lambda p: tor(p, (0, .405, 0), .328, .016), 'e8b84a', 'metal'); A(lambda p: cyl(p, (0, .62, .300), .330, .035, .02, -1.25), '3a6ab8', 'metal'); A(lambda p: tor(turn(p, (0, 0, 0), 0) @ np.array([[1, 0, 0], [0, np.cos(1.25), np.sin(1.25)], [0, -np.sin(1.25), np.cos(1.25)]]).T * 1., tuple(np.array([[1, 0, 0], [0, np.cos(1.25), np.sin(1.25)], [0, -np.sin(1.25), np.cos(1.25)]]) @ V(0, .62, .300)), .325, .014), 'e8b84a', 'metal') if 0 else None
        for y0, x0 in ((.62, 0),): A(lambda p: rbox(p, (0, .63, .262), (.040, .150, .030), .010, 0, -.32), 'f4f0ea', 'gloss'); A(lambda p: rbox(p, (0, .63, .262), (.150, .040, .030), .010, 0, -.32), 'f4f0ea', 'gloss')
        L((-.12, .43, -.08), (.125, .100, .125), 'd83a34', 'felt'); [(T((-.12 + dx, .50, -.08 + dz), (-.12 + 1.9 * dx, .64, -.08 + 1.9 * dz), .007, .007, 'c8ccd8', 'metal'), L((-.12 + 1.9 * dx, .645, -.08 + 1.9 * dz), (.022,) * 3, c, 'gloss')) for dx, dz, c in ((.05, .02, 'f2d050'), (-.05, .03, '5ab0f0'), (0, -.06, 'f8f0f4'))]
        for x, z, c in ((.13, -.13, '4ab060'), (.16, .08, 'e8a030'), (-.02, .16, '8a5ac8')): T((x, .34, z), (x, .47, z), .062, .062, c, 'wind'); A(lambda p, x=x, z=z: cyl(p, (x, .505, z), .068, .018, .008), 'a87040', 'wood')
    elif n == 'bomb':
        st = lambda p: np.where(((p[..., 0:1] + .5 * p[..., 1:2]) / .11) % 1 < .5, hexc('e0384a'), hexc('fff0d8')); b.kn = 'paper'; ax = lambda p: np.hypot(p[..., 1] - .46, p[..., 2])
        b.add(lambda p: np.maximum(ax(p) - .135, np.abs(p[..., 0]) - .200) - .02, st, H, .02)
        for s in (-1, 1): A(lambda p, s=s: (lambda t, a: np.maximum(ax(p) - (.050 + .55 * np.clip(t, 0, 1) + .020 * np.cos(a * 9) * np.clip(t * 6, 0, 1)), np.maximum(-t - .03, t - .20 - .015 * np.cos(a * 9))) * .7)(s * p[..., 0] - .235, np.arctan2(p[..., 1] - .46, p[..., 2])), 'f2c040', 'paper', .02); A(lambda p, s=s: tor(p, (s * .240, .46, 0), .070, .022, 'x'), '3a8ad8', 'felt')
        way([(0, .60, 0), (.03, .70, -.01), (-.02, .78, 0), (.04, .86, 0)], .013, '4a3a30', 'thread'); flame(.045, .885, 0, .42); A(lambda p: blade(p, (0, .46, -.155), .10, .11, .11, .035), 'f2d050', 'gloss'); [L((x, y, z), (.018,) * 3, c, 'gloss') for x, y, z, c in ((-.40, .22, -.2, 'e0384a'), (.42, .24, -.15, '3a8ad8'), (.2, .20, -.25, 'f2c040'))] if 0 else None
    elif n == 'scroll':
        for y in (.80, .20): T((-.260, y, 0), (.260, y, 0), .072, .072, 'ecd8a4', 'paper'); [(T((s * .26, y, 0), (s * .315, y, 0), .034, .034, '7a4a28', 'wood'), L((s * .345, y, 0), (.040, .048, .048), 'e8b84a', 'metal')) for s in (-1, 1)]
        A(lambda p: rbox(p - np.stack([0 * p[..., 0], 0 * p[..., 0], .03 * np.sin(p[..., 1] * 12)], -1), (0, .50, -.045), (.250, .300, .012), .008), 'f2e2b4', 'paper'); [A(lambda p, i=i: rbox(p, (-.03 * (i % 3), .68 - .062 * i, -.060 + .03 * np.sin((.68 - .062 * i) * 12)), (.170 - .030 * (i % 3), .010, .006), .004), '5a3a7a', 'felt', .001) for i in range(5)]
        L((.10, .315, -.075), (.066, .066, .024), 'c8243c', 'gloss'); A(lambda p: tor(p, (.10, .315, -.095), .036, .008, 'z'), 'e04a5a', 'gloss'); [way([(.10, .29, -.07), (.10 + dx, .15, -.10)], [.018, .026], 'c8243c', 'gloss') for dx in (-.04, .05)]
    elif n == 'pick':
        A(lambda p: tor(p, (0, .78, 0), .110, .018, 'z'), 'c89a50', 'metal')
        for i, (a, c) in enumerate(((-.42, 'b8bcc8'), (0, 'e8b84a'), (.42, '9aa0b0'))):
            d = V(np.sin(a), -np.cos(a), 0); q = V(0, .70, .035 * (i - 1)) + d * .0; A(lambda p, q=q, d=d: tor(p, q + d * .06, .062, .017, 'z'), c, 'metal'); e = q + d * .55; T(tuple(q + d * .12), tuple(e), .020, .017, c, 'metal', .008); s = V(d[1], -d[0], 0) * -1
            [T(tuple(e - d * o), tuple(e - d * o + s * l), .016, .013, c, 'metal', .005) for o, l in (((.0, .075), (.07, .05)), ((.0, .09), (.05, .05), (.10, .09)), ((.0, .06), (.03, .06)))[i]]
        A(lambda p: rbox(p, (.165, .76, -.02), (.050, .080, .012), .008, .4), 'c8303c', 'leath')
    elif n == 'tome':
        for i in range(5): A(lambda p, i=i: rbox(p, (-.30 + .150 * i, .50, 0), (.090, .270, .011), .007, 0, 0, .62 * (-1) ** i), 'fff4d0', 'paper', .002); [A(lambda p, i=i, j=j: rbox(p, (-.30 + .150 * i, .70 - .058 * j, -.016 ), (.062 - .016 * ((i + j) % 3), .009, .004), .003, 0, 0, .62 * (-1) ** i), ('3a4a8a', '3a4a8a', 'c8303c')[(i * 2 + j) % 3], 'felt', .0005) for j in range(7)]
        A(lambda p: rbox(p, (.38, .50, .07), (.012, .285, .055), .008), 'c8303c', 'leath')
    elif n == 'tea':
        A(lambda p: np.maximum(ell(p, (0, .50, 0), (.260, .300, .260)), np.maximum(p[..., 1] - .60, -ell(p, (0, .54, 0), (.225, .270, .225)))) - .012, 'f4f4fa', 'gloss'); A(lambda p: cyl(p, (0, .525, 0), .232, .018, .01), 'a8501c', 'gel'); A(lambda p: tor(p, (0, .605, 0), .250, .018), 'e8b84a', 'metal'); A(lambda p: tor(p, (.285, .43, 0), .092, .025, 'z'), 'f4f4fa', 'gloss', .015); A(lambda p: tor(p, (0, .225, 0), .130, .026), 'f4f4fa', 'gloss', .015)
        A(lambda p: cyl(p, (0, .175, 0), .370, .018, .012), 'f4f4fa', 'gloss', .02); A(lambda p: tor(p, (0, .195, 0), .365, .018), 'e8b84a', 'metal'); way([(-.10, .53, -.10), (-.15, .625, -.215), (-.17, .48, -.265), (-.165, .38, -.262)], .008, 'fffaf0', 'thread'); A(lambda p: rbox(p, (-.165, .335, -.250), (.045, .055, .010), .006, .1), '4ab060', 'paper')
        for i in range(5): a = i * TAU / 5; L((.045 * np.cos(a), .42 + .045 * np.sin(a), -.262), (.032, .032, .014), 'd8405a', 'gloss')
        L((0, .42, -.276), (.022, .022, .012), 'f2d050', 'gloss'); [way([(x, .60, 0), (x + .04, .70, 0), (x - .03, .80, 0), (x + .02, .92, 0)], [.022, .030, .024, .005], 'e8eef8', 'felt', .02) for x in (-.07, .08)]
    elif n == 'candy':
        T((0, .02, 0), (0, .42, 0), .019, .019, 'f4e4c0', 'wood'); c = 'e8342c'; M[c] = 'gel'; L((0, .55, 0), (.190, .150, .060), c, 'gel', .04); L((-.145, .74, 0), (.092, .092, .055), c, 'gel', .05); T((-.08, .60, 0), (-.13, .70, 0), .085, .075, c, 'gel', .05); T((-.22, .74, 0), (-.305, .715, 0), .030, .010, c, 'gel', .02); [L((-.19 + .05 * i, .845 - .012 * abs(i - 1), 0), (.036, .046, .036), c, 'gel', .02) for i in range(3)]; L((-.185, .640, 0), (.030, .046, .030), c, 'gel', .015)
        for i in range(4): a = .25 + .36 * i; way([(.12, .58, 0), (.12 + .20 * np.cos(a), .58 + .23 * np.sin(a), 0), (.12 + .27 * np.cos(a - .35), .58 + .27 * np.sin(a - .35), 0)], [.055, .048, .022], c, 'gel', .02)
        L((.02, .55, -.050), (.100, .070, .026), 'ff6a50', 'gel', .01); [L((-.165, .755, s * .052), (.018, .018, .012), 'fff0d0', 'gloss') for s in (-1, 1)]; way([(-.035, .345, -.02), (.05, .39, -.025), (-.03, .41, .02)], .013, '3a8ad8', 'felt')
    elif n == 'k_ball':
        L((0, .55, 0), (.255, .255, .255), 'f0f6ff', 'glow'); g = np.random.default_rng(7)
        for i in range(26): h = 1 - 1.75 * (i + .5) / 26; a = i * 2.39996; r = np.sqrt(1 - h * h); d = V(r * np.cos(a), h, r * np.sin(a)); q = V(0, .55, 0) + d * .235; T(tuple(q), tuple(q + d * (.070 + .05 * g.random())), .040, .008, 'bfe0ff', 'gloss')
        A(lambda p: cyl(p, (0, .15, 0), .200, .035, .02), 'e8b84a', 'metal'); T((0, .16, 0), (0, .24, 0), .10, .055, 'e8b84a', 'metal', .03)
        for i in range(4): a = i * TAU / 4 + .78; way([(.05 * np.cos(a), .22, .05 * np.sin(a)), (.22 * np.cos(a), .29, .22 * np.sin(a)), (.275 * np.cos(a), .44, .275 * np.sin(a)), (.245 * np.cos(a), .52, .245 * np.sin(a))], [.028, .024, .020, .010], 'e8b84a', 'metal', .012)
    elif n == 'k_lamp':
        A(lambda p: cyl(p, (0, .17, 0), .220, .045, .02), 'c8923a', 'metal'); A(lambda p: cyl(p, (0, .235, 0), .170, .030, .015), 'c8923a', 'metal'); L((0, .45, 0), (.150, .190, .150), 'ffc860', 'glow'); flame(0, .38, -.10, .62)
        for i in range(6): a = i * TAU / 6 + .52; way([(.185 * np.cos(a), .24, .185 * np.sin(a)), (.215 * np.cos(a), .45, .215 * np.sin(a)), (.165 * np.cos(a), .66, .165 * np.sin(a))], .017, 'c8923a', 'metal')
        A(lambda p: tor(p, (0, .45, 0), .213, .013), 'c8923a', 'metal'); A(lambda p: dome(p, (0, .655, 0), (.225, .130, .225)), 'c8923a', 'metal'); L((0, .800, 0), (.055, .050, .055), 'c8923a', 'metal', .02); A(lambda p: tor(p, (0, .925, 0), .088, .018, 'z'), '8a5a34', 'leath'); [L((.215 * np.cos(a), .665, .215 * np.sin(a)), (.024,) * 3, 'd83a5a', 'gloss') for a in np.arange(6) / 6 * TAU]
    elif n == 'k_needle':
        needle('f4c048', 0., (0, .47, 0), .86, r=.030); [A(lambda p, y=y: tor(p, (0, y, 0), .036, .013), 'd89a30', 'metal') for y in (.76, .72, .36)]; L((0, .74, -.034), (.024, .030, .016), 'd8304a', 'gloss')
        way([(0, 1.0, 0), (.10, .95, -.03), (.15, .80, -.06), (.04, .66, -.08), (-.10, .58, -.04), (-.08, .48, .07), (.07, .42, .06), (.12, .32, -.04), (.02, .24, -.08), (-.12, .18, -.04)], .013, 'd8304a', 'thread')
    elif n == 'k_match':
        A(lambda p: rbox(p, (0, .32, 0), (.042, .320, .042), .010), 'e8c890', 'wood'); A(lambda p: rbox(p, (0, .585, 0), (.044, .055, .044), .012), '3a2a24', 'bark', .01); L((0, .690, 0), (.078, .105, .078), 'd8303a', 'felt', .02); flame(0, .78, 0, 1.45)
    elif n == 'k_tape':
        A(lambda p: np.maximum(disc(p, (0, .48, 0), .340, .135, .012), -disc(p, (0, .48, 0), .205, .30, .01)), 'e8c04a', 'gloss'); A(lambda p: np.maximum(disc(p, (0, .48, 0), .222, .142, .006), -disc(p, (0, .48, 0), .188, .30, .01)), 'b08850', 'card', .002); [A(lambda p, r=r: tor(p, (0, .48, -.135), r, .005, 'z'), 'c89a30', 'gloss', .002) for r in (.25, .28, .31)]
        way([(.02, .815, 0), (.20, .800, 0), (.38, .73, 0), (.46, .74, 0)], .010, 'e8c04a', 'gloss') if 0 else A(lambda p: rbox(p, (.235, .800, 0), (.235, .008, .130), .006, .10), 'e8c04a', 'gloss', .004); [A(lambda p, i=i: blade(p, (.475, .824, -.105 + i * .042), .045, .006 * 4, .006 * 4, .020), 'e8c04a', 'gloss', .003) for i in range(6)]
        A(lambda p: disc(p, (0, .48, .02), .215, .030, .006), 'b08850', 'card', .002); heart(b, (0, .49, -.03), .135, 'e0304a', .050, .003); M['e0304a'] = 'gloss'
    elif n == 'k_foil':
        A(lambda p: np.maximum(dome(p, (0, .36, 0), (.300, .400, .310)), -ell(p, (0, .28, -.0), (.245, .24, .255))), 'd8e0ee', 'foil', .01); A(lambda p: tor(p, (0, .365, 0), .300, .034, 'y', (1., 1.03)), 'c8d2e4', 'foil', .015); way([(0, .72, 0), (.02, .84, 0), (-.03, .93, .02)], [.075, .045, .020], 'd8e0ee', 'foil', .03)
        for s in (-1, 1): way([(s * .24, .56, .02), (s * .37, .66, .03), (s * .40, .80, .03)], [.070, .045, .012], 'd8e0ee', 'foil', .025)
        L((0, .52, -.275), (.055, .055, .030), 'd8303a', 'gloss'); A(lambda p: tor(p, (0, .52, -.270), .060, .016, 'z'), 'e8b84a', 'metal'); L((0, .355, 0), (.250, .03, .260), '3a3a48', 'felt')
    elif n == 'bag':
        L((0, .33, 0), (.290, .235, .260), 'a06a38', 'leath', .03); T((0, .50, 0), (0, .62, 0), .150, .075, 'a06a38', 'leath', .06); [L((.120 * np.cos(a), .735 + .02 * (i % 2), .120 * np.sin(a)), (.060, .070, .050), 'a06a38', 'leath', .03) for i, a in enumerate(np.arange(8) / 8 * TAU)]
        A(lambda p: tor(p, (0, .635, 0), .088, .024), 'e8b84a', 'thread'); [way([(s * .03, .63, -.09), (s * .12, .52, -.20), (s * .13, .42, -.25)], [.013, .013, .026], 'e8b84a', 'thread') for s in (-1, 1)]; A(lambda p: disc(p, (0, .33, -.255), .080, .020), 'f0c048', 'metal'); A(lambda p: tor(p, (0, .33, -.270), .056, .008, 'z'), 'd89a30', 'metal')
        for x, z, a in ((.30, -.20, .2), (.38, -.10, .0), (-.33, -.16, -.2), (.22, -.32, .1)): A(lambda p, x=x, z=z, a=a: cyl(p, (x, .115, z), .070, .017, .008, a), 'f0c048', 'metal')
    return b, F

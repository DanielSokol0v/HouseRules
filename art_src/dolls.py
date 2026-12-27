# dolls.py: жители, враги и боссы «Приключения». Тот же способ, что у главных героев (animals.py): плавная лепка, те же кости, глаза и рот, свои ткани
import numpy as np
from skin import *
NAMES = 'owl mole toad bear cat hedge beaver moth shroom spool wolf dummy slime pin sheet bog sock queen tailor drag'.split()
V = lambda *a: np.array(a, float)
def rbox(p, c, r, e=.02, rot=0., tilt=0., yaw=0.):   # брусок с мягкими рёбрами: rot вокруг Z, tilt вокруг X, yaw вокруг Y
    q = p - V(*c)
    if yaw: s, k = np.sin(yaw), np.cos(yaw); q = np.stack([k * q[..., 0] - s * q[..., 2], q[..., 1], s * q[..., 0] + k * q[..., 2]], -1)
    if tilt: s, k = np.sin(tilt), np.cos(tilt); q = np.stack([q[..., 0], k * q[..., 1] + s * q[..., 2], -s * q[..., 1] + k * q[..., 2]], -1)
    if rot: s, k = np.sin(rot), np.cos(rot); q = np.stack([k * q[..., 0] + s * q[..., 1], -s * q[..., 0] + k * q[..., 1], q[..., 2]], -1)
    d = np.abs(q) - (V(*r) - e); return np.linalg.norm(np.maximum(d, 0), axis=-1) + np.minimum(d.max(-1), 0) - e
def tor(p, c, R, r, ax='y', sq=(1., 1.)):   # кольцо вокруг оси; sq сплющивает по двум другим
    q = p - V(*c); a, b, h = dict(y=(0, 2, 1), z=(0, 1, 2), x=(1, 2, 0))[ax]; return np.hypot(np.hypot(q[..., a] / sq[0], q[..., b] / sq[1]) * min(sq) - R * min(sq), q[..., h]) - r
def cyl(p, c, r, h, e=.012, tilt=0.):   # шайба стоймя: радиус, половина высоты
    q = p - V(*c)
    if tilt: s, k = np.sin(tilt), np.cos(tilt); q = np.stack([q[..., 0], k * q[..., 1] + s * q[..., 2], -s * q[..., 1] + k * q[..., 2]], -1)
    a = np.hypot(q[..., 0], q[..., 2]) - (r - e); b = np.abs(q[..., 1]) - (h - e); return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - e
def dome(p, c, r, flat=.0):   # половина эллипсоида, срез снизу по c.y+flat
    q = (p - V(*c)) / V(*r); k0 = np.linalg.norm(q, axis=-1); k1 = np.linalg.norm(q / V(*r), axis=-1) + 1e-9; d = k0 * (k0 - 1) / k1; b = c[1] + flat - p[..., 1]; k = .035; h = np.clip(.5 - .5 * (d - b) / k, 0, 1); return d * (1 - h) + b * h + k * h * (1 - h)
def m_quilt(p, n, c, tint=.30, f=6.5, th='efe0c0'):   # лоскуты и стежки через край
    d, v, r, g = cells(p, f, .7); a = np.floor(r * 5) / 4; c = c * (1 - tint * .5 + tint * a)[:, None]; w = val(p, 420); e = ss(.05, .02, g); s = lic(p, n, lambda q: np.stack([q[:, 1], -q[:, 0], q[:, 2] * 0 + .1], -1), .0040, 5); c = c * (.90 + .14 * s)[:, None]; c = c * (1 - .40 * e)[:, None]; z = (np.sin((p @ V(1, .9, .8)) * 190) > .15) * (g < .055); c = ov(c, th, z * .85); return c, .0006 * s + .0030 * ss(.0, .12, g) + .0018 * z, .86
def m_felt(p, n, c): q = val(p, 620); w = fbm(p, 60, 3); f = fbm(p, 9, 3); return c * (.80 + .16 * q + .12 * w + .14 * f)[:, None], .0005 * q + .0012 * w + .0030 * f, .92
def m_card(p, n, c):   # картон: гофра на торцах, вмятины, волокно
    a = np.abs(n); q = val(p * (1, .2, 1), 260); f = fbm(p, 12, 3); edge = ss(.55, .9, a[:, 1]); w = np.sin((p[:, 0] + p[:, 2]) * 520) * .5 + .5; ln = np.sin(p[:, 1] * 300) * .5 + .5; c = c * (.82 + .10 * q + .22 * f)[:, None] * (1 - .16 * edge * w)[:, None] * (1 - .05 * ln)[:, None]; cr = ss(.03, .0, np.abs(fbm(p, 7, 2, 3.) - .5)); return c * (1 - .20 * cr)[:, None], .0016 * edge * w + .0003 * ln - .0018 * cr + .002 * f, .88
def m_metal(p, n, c): d, v, r, g = cells(p, 26, .8); z = fbm(p, 40, 3); s = ss(.57, .63, val(p * (1, 5, 1), 60)); return c * (.86 + .16 * z + .08 * r)[:, None] * (1 - .18 * s)[:, None], .0016 * np.clip(d, 0, 1) + .0004 * z, .20 + .22 * z
def m_thread(p, n, c, ax=2, w=.0135): t = p[:, ax] + .010 * np.sin(np.arctan2(p[:, 0], p[:, 1] - .42) * 2 + np.floor(p[:, ax] / .05) * 2); a = np.abs(np.sin(t / w * np.pi)); z = val(p, 500); return c * (.50 + .52 * a + .14 * z)[:, None], .0036 * a, .82
def m_wood(p, n, c): t = np.hypot(p[:, 0] + .03 * val(p, 9), p[:, 1] - .4) * 150 + 4 * fbm(p * (1, .25, 1), 18, 3); q = np.sin(t) * .5 + .5; return c * (.74 + .24 * q + .12 * val(p, 200))[:, None], .0010 * q, .48
def m_bark(p, n, c): q = val(p * (1, .22, 1), 70); z = fbm(p * (1, .35, 1), 34, 4); r = ss(.35, .65, z); return c * (.50 + .55 * r + .20 * q)[:, None], .0065 * r + .0015 * q, .90
def m_moss(p, n, c): d, v, r, g = cells(p, 58); h = np.clip(1 - d, 0, 1); f = fbm(p, 8, 3); c = c * (.52 + .62 * h + .25 * r)[:, None]; return ov(c, 'b8c858', .45 * ss(.55, .75, f)), .0075 * h, .92
def m_gel(p, n, c): d, v, r, g = cells(p, 13, .9); b = ss(.30, .22, d) * (r > .55); z = fbm(p, 6, 3); c = c * (.80 + .34 * z)[:, None]; c = c + (.18 * b)[:, None]; return c, .0010 * z, .07
def m_leath(p, n, c): d, v, r, g = cells(p, 130); f = fbm(p, 10, 3); return c * (.72 + .22 * f + .16 * ss(.0, .25, g))[:, None], .0010 * ss(0, .3, g) + .003 * f, .50 + .1 * f
def m_sheet(p, n, c):   # простыня: мелкая ткань, складки, кайма
    x, y, z = p.T; u = np.arctan2(x, -z); a = np.sin(u * 40 * 6) * .5; w = val(p, 480); f = fbm(p * (1.6, .5, 1.6), 12, 3); c = c * (.80 + .10 * w + .24 * f)[:, None]; st = np.abs(y - .235) < .003; c = ov(c, '8a94b8', st * (np.sin(u * 60) > 0) * .8); return c, .0008 * w + .004 * f, .88
def m_sock(p, n, c): x, y, z = p.T; u = np.arctan2(x, -z) * .12; return m_knit(u, y + .3 * z, p, c, .0150, .0125)
def m_ivory(p, n, c): z = fbm(p, 50, 3); return c * (.90 + .14 * z)[:, None], .0003 * z, .28
EXTRA = dict(quilt=m_quilt, felt=m_felt, card=m_card, metal=m_metal, thread=m_thread, wood=m_wood, bark=m_bark, moss=m_moss, gel=m_gel, leath=m_leath, sheet=m_sheet, sock=m_sock, ivory=m_ivory)
# ---------- рубахи жителей: (цвет, вид ткани) ----------
def pattern(n, c, u, v, x, y, z, front, sleeve, t, grid, star, ov=ov):
    ax = np.abs(x); w = 'cotton'
    if n == 'owl':
        gx, gy, q = grid(u, v, .058, .062); k = np.abs(gx) / .024 + np.abs(gy) / .028; c = ov(c, '6e2430', k < 1); c = ov(c, 'e0b050', np.abs(k - 1) < .09); k = front * (y > .44) * (ax < (y - .44) * .62); c = ov(c, 'f6eedc', k); c = ov(c, '3a5a8a', front * (y > .47) * (ax < .016 + (.56 - y) * .1)); w = 'knit'
    elif n == 'bear': c = c * (1 - .18 * (np.sin(u * 260) > .6))[:, None]
    elif n == 'cat':
        k = front * (ax < .050 + (y - .40) * .12); c = ov(c, 'f8f4ee', k); c = ov(c, 'c8a040', front * (np.abs(ax - (.050 + (y - .40) * .12)) < .0035))
        for yy in (.38, .42, .46): c = ov(c, '20202c', front * (np.hypot(x, y - yy) < .008))
        c = ov(c, 'f8f4ee', sleeve * (t > .82))
    elif n == 'mole': gx, gy, q = grid(u, v, .030); c = c * (1 - .16 * ((np.floor(u / .012) + np.floor(v / .012)) % 2))[:, None]; pk = front * (np.abs(ax - .070) < .030) * (np.abs(y - .40) < .026); c = ov(c, 'e8c070', pk * (np.minimum(.030 - np.abs(ax - .070), .026 - np.abs(y - .40)) < .005)); c = ov(c, 'f0d080', front * (ax < .006))
    elif n == 'toad': gx, gy, q = grid(u, v, .072, .066); c = ov(c, 'f2cf5a', star(gx, gy, .017)); c = ov(c, 'f2cf5a', (np.hypot(gx - .036, gy) < .012) & (np.hypot(gx - .030, gy) > .011))
    elif n == 'hedge': gx, gy, q = grid(u, v, .040); c = ov(c, 'ffffff', np.hypot(gx, gy) < .0085)
    elif n == 'beaver':
        a, b = ss(.42, .50, np.abs((u / .050) % 1 - .5) * 2), ss(.42, .50, np.abs((v / .046) % 1 - .5) * 2); c = c * (1 - .45 * a - .40 * b)[:, None]; c = ov(c, 'f2dcb0', (np.abs((u / .050) % 1 - .02) < .04) * .7); c = ov(c, '4a6a9a', ~sleeve * (np.abs(ax - .062) < .020)); c = ov(c, 'f0c860', front * (np.hypot(ax - .062, y - .40) < .009))
    return c, w
TRIM = dict(owl='5a1c28', bear='3a2820', cat='14141e', mole='5a3a24', toad='f2cf5a', hedge='2a5a9a', beaver='7a2420')
# ---------- лепка ----------
def make(n, base, Body, ell, cap, stripes, zig):
    F = dict(eye=(.098, .775), er=(.052, .064), iris='3a2418', mouth=(0, .665), mr=(.050, .030), lid='888888', blush=.55); hexc3 = lambda h: hexc(h)
    def limbs(b, arm, hand, shoe, leg=None, up=.052, claws=None, sole='3a3038'):   # руки, ноги, ступни без одежды
        b.cap((.115, .50, 0), (.20, .455, 0), up, up, arm, 'armL', .025, True).cap((.225, .44, 0), (.285, .40, 0), up * .86, up * .80, arm, 'foreL', .02, True).ell((.305, .385, 0), (up, up * .96, up * .96), hand, 'foreL', .02, both=True)
        b.cap((.075, .27, 0), (.078, .20, 0), up * 1.15, up * 1.05, leg or arm, 'legL', .025, True).cap((.079, .17, 0), (.080, .10, 0), up * .95, up * .9, leg or arm, 'footL', .02, True).ell((.082, .050, -.025), (.062, .050, .088), shoe, 'footL', .015, both=True)
        if claws:
            for i in (-1, 0, 1): b.cap((.335, .365 + i * .028, -.030), (.375, .345 + i * .034, -.050), .013, .004, claws, 'foreL', .004, True).cap((.082 + i * .030, .030, -.100), (.082 + i * .034, .018, -.135), .014, .005, claws, 'footL', .004, True)
        return b
    def fangs(b, y, z, x=.030, h=.032, r=.012, col='fbf3e2', up=False): b.cap((x, y, z), (x * .95, y + (h if up else -h), z - .004), r, r * .25, col, 'head', .003, True)
    if n == 'owl':
        b = base('7d5638', 'd8b98c', '8e2f3a', '3a2c28', 'd8963a', head=(.262, .225, .222), arm='7d5638'); b.mat = {'d8963a': 'skin', 'f0a838': 'gloss', 'e8d2ac': 'fur', 'f4ead6': 'fur', '3a2c40': 'felt', 'e8b84a': 'metal', 'b87830': 'metal'}
        b.ell((.092, .775, -.130), (.115, .118, .100), 'e8d2ac', 'head', .02, both=True).cap((0, .730, -.215), (0, .690, -.292), .036, .008, 'f0a838', 'head', .010).cap((0, .682, -.205), (0, .660, -.262), .026, .007, 'f0a838', 'jaw', .006)
        b.cap((.125, .925, -.01), (.225, 1.075, .02), .055, .012, '7d5638', 'earL', .03, True).ell((.115, .888, -.170), (.078, .024, .040), 'f4ead6', 'head', .012, rot=.35, both=True)
        for i in range(4): b.ell((.325 + .010 * i, .405 - i * .040, .010 * i), (.055, .026, .036), '7d5638', 'foreL', .012, rot=-.6, both=True)
        for x in (-.05, 0, .05): b.cap((x * .6, .31, .10), (x * 1.5, .22, .27), .040, .022, '7d5638', 'tail1', .015)
        for s in (-1, 1): b.add(lambda p, s=s: tor(p, (s * .098, .775, -.238), .078, .0105, 'z'), 'e8b84a', 'head', .003)
        b.cap((-.022, .790, -.246), (.022, .790, -.246), .010, .010, 'e8b84a', 'head', .003); b.add(lambda p: rbox(p, (0, 1.010, .01), (.185, .016, .185), .010, 0, -.10, .78), '3a2c40', 'head', .004).add(lambda p: cyl(p, (0, .960, .01), .130, .050, .015), '3a2c40', 'head', .010).cap((.0, 1.028, .01), (.150, 1.030, -.120), .007, .007, 'e8b84a', 'head', .002).cap((.150, 1.030, -.120), (.158, .930, -.128), .008, .017, 'e8b84a', 'head', .003)
        F.update(nomouth=1, iris='d07a10', er=(.060, .068), lid='7d5638')
    elif n == 'mole':
        b = base('4a4660', '8a84a0', '9a6236', '5a4a3a', '4a3426', head=(.245, .215, .225), hand='f2a0a8', arm='4a4660'); b.mat = {'f2a0a8': 'skin', 'f08a9b': 'gloss', '5f8a4a': 'felt', 'e8c070': 'felt', '8a5a34': 'leath', 'c8b890': 'felt', 'e0a840': 'metal', '7ac0e0': 'gloss', 'f4e8cc': 'ivory'}; b.cloth = b.cloth
        b.ell((0, .690, -.175), (.120, .080, .110), '8a84a0', 'head', .05).ell((0, .715, -.285), (.046, .040, .034), 'f08a9b', 'head', .008)
        for i in range(6): a = i * 1.047 + .5; b.ell((.040 * np.cos(a), .715 + .036 * np.sin(a), -.300), (.018, .018, .016), 'f08a9b', 'head', .008)
        for i in (-1, 0, 1): b.cap((.330, .375 + i * .030, -.030), (.392, .352 + i * .040, -.062), .019, .006, 'f4e8cc', 'foreL', .006, True)
        b.add(lambda p: cyl(p, (0, .915, .01), .285, .013, .010, -.06), '5f8a4a', 'head', .01).add(lambda p: dome(p, (0, .915, .01), (.180, .135, .180)), '5f8a4a', 'head', .015).add(lambda p: tor(p, (0, .935, .01), .178, .016), 'e8c070', 'head', .003)
        for s in (-1, 1): b.add(lambda p, s=s: tor(p, (s * .062, .958, -.170), .042, .015, 'z'), 'e0a840', 'head', .003).ell((s * .062, .958, -.168), (.040, .040, .016), '7ac0e0', 'head', .002)
        b.add(lambda p: rbox(p, (0, .455, .185), (.125, .135, .075), .035), '8a5a34', 'spine', .01).add(lambda p: rbox(p, (0, .420, .262), (.075, .060, .025), .018), '8a5a34', 'spine', .006).cap((-.150, .625, .185), (.150, .625, .185), .052, .052, 'c8b890', 'spine', .004)
        for x in (-.085, .085): b.add(lambda p, x=x: tor(p, (x, .625, .185), .054, .010, 'x'), '5f8a4a', 'spine', .002).cap((x, .560, .10), (x, .545, -.085), .014, .014, '8a5a34', 'spine', .004)
        F.update(eye=(.086, .800), er=(.030, .036), mouth=(0, .632), mr=(.040, .022), iris='2a1a18', lid='4a4660')
    elif n == 'toad':
        sk = lambda p: hexc('6f9c3e') + (hexc('8fbc52') - hexc('6f9c3e')) * ss(.45, .7, fbm(p, 9, 3))[..., None]
        b = base('6f9c3e', 'd8dc98', '5a3a8a', '4a3078', '6f9c3e', head=(.285, .195, .235), hy=.735, hand='6f9c3e', arm='6f9c3e'); b.mat = {'6f9c3e': 'skin', 'd8dc98': 'skin', '86b04a': 'skin', '4a2c7a': 'felt', 'f2cf5a': 'metal', '7a5030': 'bark', '9ad8ff': 'gloss', 'ff9ac8': 'gloss', 'b8f08a': 'gloss', 'c8a878': 'wood'}
        b.ell((0, .672, -.120), (.235, .085, .150), 'd8dc98', 'head', .04).ell((.128, .880, -.085), (.088, .085, .085), '6f9c3e', 'head', .025, both=True)
        for q in ((.20, .80, -.14, .022), (.17, .71, .19, .026), (-.21, .74, .13, .024), (-.05, .90, .05, .022), (.235, .73, -.05, .020), (-.235, .78, -.02, .022), (.03, .845, -.215, .016), (-.04, .830, -.22, .013)): b.ell(q[:3], (q[3],) * 3, '86b04a', 'head', .012)
        b.ell((.016, .735, -.262), (.008, .010, .008), '4a6a28', 'head', .002, both=True); b.cap((0, .30, 0), (0, .16, 0), .150, .190, '54357f', 'hips', .03).add(lambda p: tor(p, (0, .115, 0), .190, .016), 'f2cf5a', 'hips', .004); b.mat['54357f'] = 'felt'
        b.add(lambda p: cyl(p, (0, .935, .055), .300, .012, .010, .10), '4a2c7a', 'head', .01).cap((0, .950, .06), (0, 1.13, .09), .165, .095, '4a2c7a', 'head', .02).cap((0, 1.13, .09), (.05, 1.27, .13), .090, .045, '4a2c7a', 'head', .02).cap((.05, 1.27, .13), (.14, 1.30, .15), .042, .012, '4a2c7a', 'head', .02).add(lambda p: tor(p, (0, .985, .062), .168, .020), 'f2cf5a', 'head', .003)
        b.cap((-.318, .16, -.04), (-.312, .66, -.05), .017, .021, '7a5030', 'foreR', .004).ell((-.31, .70, -.05), (.050, .050, .050), 'b8f08a', 'foreR', .010)
        for x, c in ((-.09, '9ad8ff'), (0, 'ff9ac8'), (.09, 'b8f08a')): b.ell((x, .315, -.165 + abs(x) * .4), (.026, .032, .024), c, 'hips', .004).cap((x, .345, -.165 + abs(x) * .4), (x, .372, -.160 + abs(x) * .4), .013, .015, 'c8a878', 'hips', .003)
        F.update(eye=(.128, .892), er=(.052, .056), mouth=(0, .668), mr=(.125, .034), iris='c8901a', bar=1, lid='6f9c3e')
    elif n == 'bear':
        b = base('7a4a2c', 'd8a878', '5a5e6e', '4a3a34', '3a2a24', head=(.272, .228, .225), hand='7a4a2c'); b.mat = {'8a5230': 'leath', 'e0a840': 'metal', '9adcf0': 'gloss', '4a3a40': 'leath', 'b8bcc8': 'metal', '8a5a34': 'wood', '33262a': 'gloss'}
        b.ell((0, .690, -.170), (.105, .080, .090), 'd8a878', 'head', .04).ell((0, .728, -.252), (.038, .028, .022), '33262a', 'head', .006).ell((.190, .935, .02), (.078, .078, .040), '7a4a2c', 'earL', .025, both=True).ell((.190, .932, -.010), (.048, .048, .024), 'd8a878', 'earL', .006, both=True).ell((.105, .872, -.178), (.050, .018, .024), '5a3420', 'head', .010, rot=.12, both=True)
        b.add(lambda p: np.maximum(ell(p, (0, .36, -.004), (.150, .200, .132)), p[..., 2] + .055), '8a5230', 'spine', .012).cap((.055, .53, -.095), (.080, .585, .0), .014, .014, '8a5230', 'spine', .004, True).add(lambda p: rbox(p, (0, .330, -.140), (.060, .038, .014), .010), '8a5230', 'spine', .004)
        b.add(lambda p: tor(p, (0, .905, -.010), .212, .017, 'y', (1.04, 1.)), '4a3a40', 'head', .006)
        for s in (-1, 1): b.add(lambda p, s=s: tor(p, (s * .066, .922, -.205), .044, .017, 'z'), 'e0a840', 'head', .003).ell((s * .066, .922, -.204), (.042, .042, .016), '9adcf0', 'head', .002)
        b.cap((-.312, .385, .10), (-.312, .385, -.24), .019, .019, '8a5a34', 'foreR', .004).add(lambda p: rbox(p, (-.312, .385, -.265), (.052, .088, .048), .014), 'b8bcc8', 'foreR', .004).ell((0, .315, .125), (.045, .045, .040), '7a4a2c', 'tail1', .015); F.update(mouth=(0, .655), mr=(.050, .026), er=(.044, .054), lid='7a4a2c')
    elif n == 'cat':
        fur = stripes('8e8c9c', '56546a', lambda p: zig(p[..., 1] - np.abs(p[..., 0]) * .35, .5, 60) * np.clip((np.abs(p[..., 0]) - .15) * 40, 0, 1) + zig(p[..., 0], .35, 50) * np.clip((p[..., 1] - .87) * 40, 0, 1) * np.clip((.10 - np.abs(p[..., 0])) * 60, 0, 1)); ta = stripes('8e8c9c', '56546a', lambda p: zig(p[..., 2] + p[..., 1], .2, 50))
        b = base('8e8c9c', 'f2ede6', '2a2838', '3a3450', '1c1a26', head=(.258, .215, .218), hand='f2ede6'); b.P[2] = (b.P[2][0], fur, 'head', .035); b.mat = {'23202e': 'felt', 'c83a48': 'felt', 'f0a0a8': 'gloss', 'fffaf0': 'felt', 'e0a840': 'metal'}
        b.ell((.044, .682, -.185), (.058, .045, .050), 'f2ede6', 'head', .025, both=True).ell((0, .718, -.228), (.022, .016, .014), 'f0a0a8', 'head', .005).cap((.150, .900, .0), (.205, 1.055, .01), .078, .016, '8e8c9c', 'earL', .02, True).cap((.152, .905, -.032), (.198, 1.015, -.018), .046, .010, 'f2b8b8', 'earL', .006, True); b.mat['f2b8b8'] = 'skin'
        for i in range(3):
            for s in (-1, 1): b.cap((s * .085, .690 - .016 * i, -.215), (s * .215, .705 - .034 * i, -.215), .0062, .0040, 'fffaf0', 'head', .001)
        b.add(lambda p: cyl(p, (.02, .960, .01), .190, .012, .009, -.05), '23202e', 'head', .008).add(lambda p: cyl(p, (.02, 1.065, .012), .120, .110, .018, -.05), '23202e', 'head', .012).add(lambda p: tor(p, (.02, .990, .01), .119, .019), 'c83a48', 'head', .003).add(lambda p: rbox(p, (.075, 1.055, -.105), (.036, .050, .006), .005, -.25, 0, .5), 'fffaf0', 'head', .002)
        for s in (-1, 1): b.cap((0, .560, -.118), (s * .062, .562 + 0, -.112), .012, .032, 'c83a48', 'spine', .006)
        b.ell((0, .560, -.128), (.018, .020, .014), 'c83a48', 'spine', .004); [b.add(lambda p, i=i: rbox(p, (.330 + .022 * i, .420 + .006 * i, -.055 - .012 * i), (.030, .046, .0062), .005, -.30 * (i - 1), 0, -.25), 'fffaf0', 'foreL', .001) for i in range(3)]
        b.cap((0, .29, .10), (0, .27, .28), .032, .030, ta, 'tail1', .02).cap((0, .27, .28), (0, .50, .38), .030, .028, ta, 'tail2', .02).cap((0, .50, .38), (.05, .62, .32), .028, .022, ta, 'tail2', .02); F.update(mouth=(0, .650), mr=(.044, .024), iris='4aa84a', slit=1, sly=.55, lid='6e6c80')
    elif n == 'hedge':
        b = base('ecd2a8', 'fff0d8', '4a90d8', '3a5a8a', 'd85a48', head=(.240, .215, .215), hand='ecd2a8'); b.mat = {'6a4a34': 'horn', 'c8ccd8': 'metal', 'f2a0a8': 'skin', '33262a': 'gloss'}
        b.ell((0, .690, -.190), (.075, .060, .105), 'ecd2a8', 'head', .05).ell((0, .712, -.292), (.030, .027, .024), '33262a', 'head', .005).ell((.205, .880, -.02), (.055, .055, .028), 'ecd2a8', 'earL', .018, both=True).ell((.207, .878, -.040), (.034, .034, .016), 'f2a0a8', 'earL', .004, both=True)
        g = np.random.default_rng(3)
        for i in range(62):   # иголки по затылку и спине
            t = i / 62; a = i * 2.39996; h = 1 - 1.55 * t; r = np.sqrt(max(0, 1 - h * h)); d = V(r * np.cos(a), h, r * np.sin(a))
            if d[2] < .10 - .55 * max(0, d[1]): continue
            q = V(0, .755, .01) + d * (.215, .195, .195); d = d + (0, .15, .55); d /= np.linalg.norm(d); b.cap(q, q + d * (.125 + .03 * g.random()), .030, .005, '6a4a34', 'head', .006)
        for i in range(22):
            a = -1.15 + (i % 5) * .575 + .28 * (i // 5 % 2); y = .30 + .058 * (i // 5); d = V(np.sin(a), .1, np.cos(a)); q = V(0, y, 0) + d * (.128, 0, .108); d = d + (0, -.25, .2); d /= np.linalg.norm(d); b.cap(q, q + d * .095, .027, .005, '6a4a34', 'spine' if y > .36 else 'hips', .006)
        b.cap((.05, .935, -.02), (.056, 1.035, -.02), .074, .056, 'c8ccd8', 'head', .004).add(lambda p: tor(p, (.05, .925, -.02), .078, .012), 'c8ccd8', 'head', .003); F.update(eye=(.088, .785), er=(.044, .054), mouth=(0, .640), mr=(.036, .022), lid='ecd2a8')
    elif n == 'beaver':
        b = base('8a5630', 'd8b080', 'c84a38', '4a6a9a', '5a3a24', head=(.265, .218, .222), hand='6a3e24'); b.mat = {'33262a': 'gloss', 'fbf3e2': 'ivory', '6a4a40': 'scale', 'e8c060': 'sock', 'b03a30': 'felt', '6a3e24': 'skin'}
        b.ell((.046, .685, -.185), (.072, .058, .062), 'd8b080', 'head', .03, both=True).ell((0, .728, -.242), (.040, .030, .024), '33262a', 'head', .006).ell((.215, .905, .02), (.052, .052, .030), '8a5630', 'earL', .02, both=True); [b.add(lambda p, s=s: rbox(p, (s * .0185, .598, -.222), (.0170, .034, .010), .008), 'fbf3e2', 'head', .002) for s in (-1, 1)]
        b.cap((0, .26, .10), (0, .16, .20), .045, .050, '6a4a40', 'tail1', .02).ell((0, .115, .345), (.120, .030, .175), '6a4a40', 'tail2', .03, tilt=.16)
        b.add(lambda p: cyl(p, (0, .925, .0), .300, .014, .012, -.05), 'e8c060', 'head', .01).add(lambda p: dome(p, (0, .925, .0), (.168, .125, .168)), 'e8c060', 'head', .015).add(lambda p: tor(p, (0, .945, .0), .164, .017), 'b03a30', 'head', .003); F.update(mouth=(0, .642), mr=(.048, .020), lid='8a5630')
    # ---------- враги ----------
    elif n in ('moth', 'queen'):
        q = n == 'queen'; f, d, r = ('e8dcec', '6a3a8a', 'fdf6ff') if q else ('d8c4a0', '7a5638', 'f8f0dc'); b = Body(); b.mat = {f: 'fur', d: 'fur', r: 'wool', 'fbf3e2': 'ivory', 'e8b84a': 'metal', 'e84a6a': 'gloss', '6ad0f0': 'gloss', '4a3448': 'skin'}
        b.ell((0, .44, 0), (.130, .140, .115), f, 'spine', .02).ell((0, .33, .02), (.115, .095, .105), f, 'hips', .03).ell((0, .755, 0), (.245, .215, .215), f, 'head', .035)
        for i in range(4): b.ell((0, .275 - .040 * i, .095 + .075 * i), (.108 - .018 * i, .088 - .013 * i, .070), d if i % 2 == 0 else f, 'tail1' if i < 2 else 'tail2', .016)
        for i in range(15): a = i * TAU_ / 15; b.ell((.125 * np.cos(a), .555 + .012 * (i % 2), .112 * np.sin(a)), (.054, .046, .054), r, 'spine', .012)
        limbs(b, d, d, d, up=.036, claws='4a3448')
        for s in (1, -1):
            P = [V(s * .075, .93, -.04), V(s * .12, 1.05, -.07), V(s * .20, 1.14, -.10), V(s * .29, 1.17, -.12)]
            for i in range(3): b.cap(P[i], P[i + 1], .017 - .003 * i, .014 - .003 * i, d, 'earL' if s > 0 else 'earR', .006)
            for i in range(9): t = .25 + i * .32; j = min(2, int(t)); c = P[j] + (P[j + 1] - P[j]) * (t - j); k = .062 - .004 * i; b.cap(c, c + V(s * .012, k * .75, -k * .4), .010, .004, d, 'earL' if s > 0 else 'earR', .003).cap(c, c + V(s * .02, -k * .65, -k * .4), .010, .004, d, 'earL' if s > 0 else 'earR', .003)
        fangs(b, .632, -.196, .026, .036, .012); F.update(eye=(.108, .770), er=(.080, .090), iris='d8402a' if not q else 'c81a4a', mouth=(0, .648), mr=(.046, .024), mean=.45 if not q else .8, lid=f, blush=.2, wings='qmoth' if not q else 'qqueen', at=(0, .52, .10), tall=1.25)
        if q:
            b.add(lambda p: tor(p, (0, .955, .0), .135, .024), 'e8b84a', 'head', .004)
            for i in range(7): a = i * TAU_ / 7 - np.pi / 2; c = V(.135 * np.cos(a), .965, .135 * np.sin(a)); b.cap(c, c + V(.02 * np.cos(a), .115 if i == 0 else .085, .02 * np.sin(a)), .028, .010, 'e8b84a', 'head', .008).ell(tuple(c + V(.022 * np.cos(a), .125 if i == 0 else .094, .022 * np.sin(a))), (.021,) * 3, 'e84a6a' if i % 2 == 0 else '6ad0f0', 'head', .002)
            b.ell((0, .535, -.135), (.030, .034, .018), 'e84a6a', 'spine', .003).add(lambda p: tor(p, (0, .535, -.128), .034, .009, 'z'), 'e8b84a', 'spine', .003)
    elif n == 'shroom':
        b = Body(); b.mat = {'f0e2c8': 'felt', 'd8344a': 'gloss', 'fff6e4': 'felt', 'd8b890': 'skin', '6a4028': 'leath', '3a2a22': 'leath', '7a5030': 'bark', 'e0a840': 'metal', 'e07a80': 'skin', '6a9a3a': 'felt'}
        b.ell((0, .40, 0), (.150, .150, .135), 'f0e2c8', 'spine', .02).ell((0, .28, 0), (.165, .110, .150), 'f0e2c8', 'hips', .03).ell((0, .720, 0), (.215, .190, .195), 'f0e2c8', 'head', .03); limbs(b, 'f0e2c8', 'f0e2c8', '6a4028', up=.050)
        b.add(lambda p: dome(p, (0, .855, .01), (.395, .285, .385), -.010), 'd8344a', 'head', .012).add(lambda p: cyl(p, (0, .842, .01), .345, .014, .012), 'd8b890', 'head', .012)
        for a, u, r in ((.4, .62, .070), (1.55, .80, .050), (2.6, .55, .076), (3.8, .78, .056), (4.75, .50, .066), (5.6, .86, .046), (0, .02, .080), (3.2, 1.05, .040), (.95, 1.08, .038), (2.1, 1.10, .036)): d = V(np.sin(u) * np.cos(a), np.cos(u), np.sin(u) * np.sin(a)); b.ell(tuple(V(0, .855, .01) + d * (.388, .278, .378)), (r, r * .62, r), 'fff6e4', 'head', .008)
        b.ell((0, .700, -.205), (.034, .030, .030), 'e07a80', 'head', .010).add(lambda p: tor(p, (0, .355, 0), .158, .017), '3a2a22', 'spine', .004).add(lambda p: rbox(p, (0, .355, -.160), (.034, .028, .012), .008), 'e0a840', 'spine', .003).add(lambda p: tor(p, (0, .535, 0), .135, .030), 'f0e2c8', 'spine', .02)
        b.cap((-.31, .30, .05), (-.31, .52, -.14), .024, .034, '7a5030', 'foreR', .004).cap((-.31, .52, -.14), (-.32, .64, -.22), .038, .062, '7a5030', 'foreR', .02).cap((-.32, .58, -.18), (-.38, .64, -.20), .020, .010, '7a5030', 'foreR', .008).ell((-.30, .645, -.265), (.03, .018, .022), '6a9a3a', 'foreR', .006); fangs(b, .600, -.180, .036, .034, .013, up=True)
        for x in (.05, .115): b.cap((x - .032, .815 - .012, -.198), (x + .032, .815 + .016, -.180), .013, .015, '6a4028', 'head', .003, True)
        F.update(eye=(.082, .750), er=(.046, .052), mouth=(0, .622), mr=(.068, .030), iris='6a3a18', mean=.9, lid='d8c4a0', tall=1.18)
    elif n == 'spool':
        b = Body(); b.mat = {'c83a3a': 'thread', 'c89a60': 'wood', '4a3a44': 'fur', 'b8bcc8': 'metal', 'fbf3e2': 'ivory', '2e242c': 'skin'}; ax = lambda p, z0, r, h: np.maximum(np.hypot(p[..., 0], p[..., 1] - .40) - r, np.abs(p[..., 2] - z0) - h)
        b.add(lambda p: ax(p, .13, .165 + .012 * np.sin(p[..., 2] * 46), .155) - .010, 'c83a3a', 'hips', .004); [b.add(lambda p, z=z: ax(p, z, .195, .016) - .014, 'c89a60', 'hips', .004) for z in (-.035, .300)]
        b.ell((0, .42, -.02), (.10, .10, .06), '4a3a44', 'spine', .02).ell((0, .48, -.165), (.190, .165, .150), '4a3a44', 'head', .02)
        for i, bn in enumerate(('armL', 'armL', 'legL', 'legL')): z = -.10 + .09 * i; q = (-.26, -.09, .10, .30)[i]; f = dict(armL='foreL', legL='footL')[bn]; b.cap((.10, .42, z), (.33, .60 - .02 * i, z + q * .5), .032, .026, '4a3a44', bn, .01, True).cap((.33, .60 - .02 * i, z + q * .5), (.50, .035, z + q * 1.25), .025, .012, '4a3a44', f, .008, True).cap((.485, .085, z + q * 1.2), (.505, .012, z + q * 1.28), .015, .005, 'b8bcc8', f, .002, True)
        for x, y, r in ((.045, .605, .022), (.125, .590, .018)): b.ell((x, y, -.235), (r, r, r), 'fbf3e2', 'head', .003, both=True).ell((x, y, -.235 - r * .75), (r * .5, r * .5, r * .5), '2e242c', 'head', .001, both=True)
        fangs(b, .385, -.265, .040, .060, .018); b.cap((.10, .52, .20), (.22, .30, .30), .010, .010, 'c83a3a', 'hips', .002).cap((.22, .30, .30), (.24, .02, .36), .010, .010, 'c83a3a', 'hips', .002)
        F.update(eye=(.075, .510), er=(.056, .064), mouth=(0, .405), mr=(.066, .024), iris='c82a1a', mean=.8, lid='4a3a44', blush=.0, tall=.78, bones=dict(hips=(0, .40, .1), spine=(0, .42, 0), head=(0, .46, -.06), armL=(.10, .42, -.06), armR=(-.10, .42, -.06), foreL=(.33, .59, -.10), foreR=(-.33, .59, -.10), legL=(.10, .42, .12), legR=(-.10, .42, .12), footL=(.33, .55, .20), footR=(-.33, .55, .20)))
    elif n == 'wolf':
        g, l = '7c8296', 'c4c4cc'; b = Body(); b.mat = {g: 'quilt', l: 'fur', '33262a': 'gloss', 'fbf3e2': 'ivory', 'f8f4ec': 'wool', 'b86a78': 'skin', 'c8404a': 'felt', '3c3844': 'ivory'}
        b.ell((0, .44, -.01), (.158, .165, .130), g, 'spine', .02).ell((0, .31, .005), (.130, .095, .115), g, 'hips', .03).ell((0, .44, -.075), (.105, .130, .070), l, 'spine', .02).ell((0, .760, 0), (.235, .205, .210), g, 'head', .035); limbs(b, g, l, g, up=.056, claws='3c3844')
        b.cap((0, .715, -.15), (0, .690, -.330), .096, .058, l, 'head', .05).ell((0, .738, -.375), (.036, .028, .026), '33262a', 'head', .006).ell((.150, .720, -.07), (.085, .080, .080), l, 'head', .03, both=True)
        b.cap((.125, .900, .0), (.185, 1.110, .02), .078, .014, g, 'earL', .02).cap((.128, .910, -.034), (.180, 1.060, -.012), .046, .010, 'b86a78', 'earL', .005).cap((-.125, .900, .0), (-.175, 1.050, .02), .078, .030, g, 'earR', .02).cap((-.128, .910, -.034), (-.165, 1.000, -.012), .046, .018, 'b86a78', 'earR', .005)
        for x, z in ((.028, -.345), (.055, -.295), (.070, -.240)): b.cap((x, .652, z), (x, .612, z - .004), .013, .003, 'fbf3e2', 'head', .003, True)
        b.ell((.135, .52, -.055), (.045, .038, .035), 'f8f4ec', 'spine', .008).ell((.150, .49, -.050), (.030, .030, .026), 'f8f4ec', 'spine', .008); b.cap((0, .31, .09), (0, .30, .24), .050, .075, g, 'tail1', .02).cap((0, .30, .24), (0, .42, .40), .078, .026, g, 'tail2', .02).add(lambda p: tor(p, (0, .565, -.01), .118, .026), 'c8404a', 'spine', .004)
        for s in (-1, 1): b.cap((s * .050, .845, -.185), (s * .150, .880, -.150), .016, .020, g, 'head', .006)
        F.update(eye=(.092, .800), er=(.046, .050), mouth=(0, .640), mr=(.066, .026), iris='e8b81a', slit=1, mean=.9, lid=g, blush=0., tall=1.12)
    elif n == 'dummy':
        b = Body(); b.mat = {'d8c0a0': 'quilt', 'aeb4c4': 'metal', 'e0a840': 'metal', '16121a': 'skin', 'c8303a': 'fur', '3a4a8a': 'felt', 'a87848': 'wood', '4a3428': 'leath'}
        b.ell((0, .44, 0), (.140, .150, .118), 'd8c0a0', 'spine', .02).ell((0, .31, 0), (.130, .090, .115), 'd8c0a0', 'hips', .03).add(lambda p: np.maximum(ell(p, (0, .455, 0), (.160, .150, .138)), .345 - p[..., 1]), 'aeb4c4', 'spine', .012).cap((0, .575, -.10), (0, .385, -.138), .012, .012, 'e0a840', 'spine', .006).add(lambda p: tor(p, (0, .350, 0), .150, .018), '4a3428', 'hips', .004)
        for i in range(8): a = i * TAU_ / 8; b.add(lambda p, a=a: rbox(p, (.140 * np.sin(a), .270, .128 * np.cos(a)), (.050, .072, .014), .010, 0, 0, -a), '3a4a8a' if i % 2 else 'c8303a_'.strip('_'), 'hips', .006)
        b.mat['c8303a'] = 'felt'; limbs(b, 'd8c0a0', 'aeb4c4', 'aeb4c4', up=.048).ell((.135, .520, 0), (.082, .070, .080), 'aeb4c4', 'armL', .006, both=True).ell((.079, .145, -.012), (.058, .058, .056), 'aeb4c4', 'footL', .008, both=True)
        b.ell((0, .755, 0), (.225, .215, .210), 'aeb4c4', 'head', .03).add(lambda p: rbox(p, (0, .770, -.150), (.150, .058, .080), .040), '16121a', 'head', .004).add(lambda p: tor(p, (0, .885, -.0), .185, .015), 'e0a840', 'head', .004).cap((0, .97, .0), (0, .635, -.224), .001, .001, 'e0a840', 'head', .001)
        for i in range(5): b.add(lambda p, i=i: rbox(p, ((i - 2) * .044, .652, -.188 + abs(i - 2) * .018), (.007, .034, .012), .006), '16121a', 'head', .002)
        for i in range(5): t = i / 4; b.ell((0, 1.00 + .10 * np.sin(t * 2.4), -.09 + .27 * t), (.036, .068, .060), 'd83a44', 'head', .02)
        b.mat['d83a44'] = 'fur'; F.update(eye=(.074, .772), er=(.042, .044), nomouth=1, mouth=(0, .652), mr=(.01, .01), iris='ff7a1a', mean=.7, lid='16121a', blush=0., tall=1.15, right='dspear', left='dshield')
    elif n == 'slime':
        b = Body(); b.mat = {'c03a90': 'gel', 'e0a840': 'metal', 'f0d050': 'gloss', '5ac8e8': 'gloss', 'f8f0e0': 'gloss'}
        b.ell((0, .10, 0), (.330, .105, .300), 'c03a90', 'hips', .06).ell((0, .26, 0), (.265, .200, .240), 'c03a90', 'spine', .08).ell((0, .47, 0), (.215, .195, .195), 'c03a90', 'head', .09).cap((.19, .33, -.02), (.30, .27, -.04), .058, .050, 'c03a90', 'armL', .05, True).cap((.31, .26, -.05), (.36, .20, -.08), .048, .052, 'c03a90', 'foreL', .03, True)
        for a, r in ((.4, .10), (1.5, .085), (2.4, .11), (3.5, .09), (4.4, .10), (5.5, .08)): b.ell((.33 * np.cos(a), .035, .30 * np.sin(a)), (r, .040, r), 'c03a90', 'hips', .05)
        b.add(lambda p: cyl(p, (.045, .672, .01), .138, .030, .012, .0), 'e0a840', 'head', .006).add(lambda p: tor(p, (.045, .648, .01), .140, .010), 'e0a840', 'head', .003)
        for c, x, y, z in (('f0d050', .17, .22, -.175), ('5ac8e8', -.20, .15, -.185), ('f8f0e0', -.10, .10, -.262)): b.ell((x, y, z), (.034, .034, .018), c, 'hips', .004); [b.ell((x + q * .010, y, z - .017), (.005, .005, .004), '4a2040', 'hips', .001) for q in (-1, 1)]
        b.mat['4a2040'] = 'skin'; F.update(eye=(.080, .500), er=(.054, .064), mouth=(0, .385), mr=(.085, .036), iris='3a1030', lid='a02c78', blush=.4, tall=.75, bones=dict(hips=(0, .06, 0), spine=(0, .20, 0), head=(0, .36, 0), armL=(.18, .33, 0), armR=(-.18, .33, 0), foreL=(.30, .27, -.04), foreR=(-.30, .27, -.04)))
    elif n == 'pin':
        b = Body(); b.mat = {'d83a34': 'felt', '4a8a3a': 'felt', 'c8ccd8': 'metal', 'f2d050': 'gloss', '5ab0f0': 'gloss', 'f8f0f4': 'gloss', '3a2420': 'leath'}
        b.add(lambda p: ell(p, (0, .52, 0), (.300, .245, .290)) + .022 * np.abs(np.sin(np.arctan2(p[..., 0], p[..., 2]) * 4)) ** 6 * np.clip(np.hypot(p[..., 0], p[..., 2]) / .1, 0, 1), 'd83a34', 'head', .02)
        for i in range(7): a = i * TAU_ / 7; b.cap((0, .752, 0), (.145 * np.cos(a), .735, .145 * np.sin(a)), .030, .010, '4a8a3a', 'head', .012)
        b.cap((0, .75, 0), (.03, .84, .02), .022, .017, '4a8a3a', 'head', .012); b.cap((.10, .32, 0), (.10, .12, 0), .048, .042, 'd83a34', 'legL', .02, True).ell((.105, .050, -.03), (.066, .052, .092), '3a2420', 'footL', .01, both=True).cap((.27, .47, 0), (.36, .40, -.04), .042, .040, 'd83a34', 'armL', .02, True).ell((.385, .385, -.05), (.050, .048, .048), 'd83a34', 'foreL', .015, both=True)
        g = np.random.default_rng(5); C_ = ('f2d050', '5ab0f0', 'f8f0f4')
        for i in range(17):
            a = i * 2.39996; u = .55 + .85 * ((i * 7) % 17) / 17; d = V(np.sin(u) * np.cos(a), np.cos(u), np.sin(u) * np.sin(a))
            if d[2] < -.45: continue
            q = V(0, .52, 0) + d * (.285, .235, .275); e = q + d * (.13 + .05 * g.random()); b.cap(q, e, .0075, .0075, 'c8ccd8', 'head', .001).ell(tuple(e), (.021,) * 3, C_[i % 3], 'head', .001)
        F.update(eye=(.098, .580), er=(.054, .060), mouth=(0, .445), mr=(.085, .034), iris='2a1a20', mean=.85, lid='b02c28', blush=0., tall=.95, bones=dict(hips=(0, .30, 0), spine=(0, .33, 0), head=(0, .36, 0), armL=(.26, .48, 0), armR=(-.26, .48, 0), foreL=(.35, .41, -.03), foreR=(-.35, .41, -.03), legL=(.10, .33, 0), legR=(-.10, .33, 0), footL=(.10, .13, 0), footR=(-.10, .13, 0))); fangs(b, .425, -.262, .050, .040, .013)
        b.mat['fbf3e2'] = 'ivory'
    elif n == 'sheet':
        def drape(p):
            y = p[..., 1]; a = np.arctan2(p[..., 0], p[..., 2]); r = np.hypot(p[..., 0], p[..., 2]); t = np.clip((.62 - y) / .50, 0, 1); R = .165 + .125 * t ** 1.3 + .030 * t * np.cos(a * 7 + 1.2 * np.sin(a * 2)) + .012 * t * np.cos(a * 13); low = .115 + .035 * np.cos(a * 5 + .6) + .020 * np.cos(a * 9); return np.maximum((r - R) * .80, np.maximum(low - y, y - .66))
        b = Body(); b.mat = {'e6e8f6': 'sheet', '8fa8e0': 'felt', 'e0a0b0': 'felt', '1a1420': 'skin'}
        b.add(drape, 'e6e8f6', 'hips', .03).ell((0, .755, 0), (.222, .222, .205), 'e6e8f6', 'head', .07).cap((.13, .56, -.02), (.24, .52, -.06), .060, .062, 'e6e8f6', 'armL', .04, True).cap((.24, .52, -.06), (.335, .50, -.12), .060, .038, 'e6e8f6', 'foreL', .03, True).cap((0, .95, .02), (.05, 1.04, .08), .055, .016, 'e6e8f6', 'head', .05)
        b.add(lambda p: np.maximum(np.abs(drape(p)) - .006, np.maximum(np.abs(p[..., 0] - .10) - .048, np.maximum(np.abs(p[..., 1] - .36) - .048, p[..., 2]))), '8fa8e0', 'hips', .003).add(lambda p: np.maximum(np.abs(ell(p, (0, .755, 0), (.222, .222, .205))) - .008, np.maximum(np.abs(p[..., 0] + .125) - .045, np.maximum(np.abs(p[..., 1] - .895) - .040, p[..., 2]))), 'e0a0b0', 'head', .003)
        F.update(eye=(.085, .780), er=(.058, .074), mouth=(0, .655), mr=(.052, .040), iris='3a50c0', lid='c4c8e0', mean=.25, blush=.5, tall=1.1, floats=1, bones=dict(tail1=(0, .30, .11)))
    elif n == 'bog':
        b = Body(); b.mat = {'5a7a34': 'moss', '4a6a2c': 'moss', '6a4a34': 'bark', 'e8a0b8': 'felt', '3f8a3a': 'skin', 'f0e2c8': 'felt', 'd8504a': 'gloss', 'fbf0c8': 'ivory'}
        b.ell((0, .40, 0), (.215, .190, .180), '5a7a34', 'spine', .04).ell((0, .24, .01), (.225, .150, .200), '4a6a2c', 'hips', .05).ell((0, .690, -.01), (.275, .215, .230), '5a7a34', 'head', .05)
        b.cap((.18, .48, 0), (.27, .40, -.02), .060, .046, '6a4a34', 'armL', .03, True).cap((.27, .40, -.02), (.345, .22, -.07), .046, .036, '6a4a34', 'foreL', .02, True)
        for i in (-1, 0, 1): b.cap((.345, .22, -.07), (.365 + .035 * i, .115, -.115 - .02 * abs(i)), .026, .009, '6a4a34', 'foreL', .012, True)
        b.cap((.095, .20, 0), (.10, .10, 0), .075, .070, '4a6a2c', 'legL', .03, True).ell((.105, .050, -.03), (.082, .055, .105), '6a4a34', 'footL', .015, both=True)
        for s in (-1, 1): e = 'earL' if s > 0 else 'earR'; b.cap((s * .13, .86, .02), (s * .20, 1.02, .04), .034, .026, '6a4a34', e, .015).cap((s * .20, 1.02, .04), (s * .17, 1.17, .05), .026, .010, '6a4a34', e, .01).cap((s * .20, 1.02, .04), (s * .31, 1.10, .02), .022, .008, '6a4a34', e, .01).cap((s * .19, 1.09, .045), (s * .11, 1.16, .02), .014, .006, '6a4a34', e, .006)
        b.add(lambda p: cyl(p, (.03, .905, -.02), .118, .010, .008, .08), '3f8a3a', 'head', .006)
        for i in range(6): a = i * TAU_ / 6; b.ell((.03 + .040 * np.cos(a), .935, -.02 + .040 * np.sin(a)), (.030, .026, .030), 'e8a0b8', 'head', .004)
        b.cap((.17, .52, .12), (.21, .60, .15), .018, .014, 'f0e2c8', 'spine', .004).ell((.215, .615, .155), (.052, .034, .052), 'd8504a', 'spine', .004).cap((-.18, .32, .12), (-.23, .38, .15), .014, .011, 'f0e2c8', 'hips', .004).ell((-.235, .39, .155), (.038, .026, .038), 'd8504a', 'hips', .004)
        for x in (.035, .095): fangs(b, .545, -.205 + x * .22, x, .042, .016, 'fbf0c8', True)
        F.update(eye=(.100, .735), er=(.050, .056), mouth=(0, .592), mr=(.125, .040), iris='e0b81a', mean=.6, lid='4a6a2c', blush=0., tall=1.18)
    elif n == 'sock':
        kn = lambda p: np.where((((p[..., 1:2] + .35 * p[..., 2:3]) / .085) % 1) < .5, hexc('d84a3a'), hexc('f4ead6')); b = Body(); b.mat = {'3a5aa0': 'sock', 'fbf3e2': 'ivory', 'd83a5a': 'skin', 'f2d050': 'gloss'}; b.kn = 'sock'
        b.add(lambda p: tor(p, (0, .085, .04), .215, .085, 'y', (1.1, 1.)), kn, 'hips', .02).add(lambda p: tor(p, (.02, .205, .03), .140, .075, 'y', (1.1, 1.)), kn, 'hips', .03).cap((.10, .23, .06), (.02, .42, .06), .092, .090, kn, 'spine', .05).cap((.02, .42, .06), (0, .62, .03), .090, .098, kn, 'spine', .05)
        b.ell((0, .760, .0), (.190, .170, .180), kn, 'head', .06).cap((0, .745, -.08), (0, .715, -.255), .140, .098, kn, 'head', .06).ell((0, .705, -.300), (.098, .080, .055), '3a5aa0', 'head', .02).ell((0, .800, .135), (.110, .095, .070), '3a5aa0', 'head', .02).cap((-.27, .07, .10), (-.36, .13, .22), .065, .018, '3a5aa0', 'tail1', .02)
        b.cap((0, .640, -.330), (0, .600, -.400), .014, .011, 'd83a5a', 'jaw', .004).cap((0, .600, -.400), (.026, .580, -.440), .011, .005, 'd83a5a', 'jaw', .004, True)
        for s in (-1, 1): b.add(lambda p, s=s: tor(p, (s * .085, .845, -.150), .062, .014, 'z'), 'f2d050', 'head', .003)
        fangs(b, .660, -.325, .046, .044, .014); F.update(eye=(.085, .845), er=(.052, .052), mouth=(0, .672), mr=(.082, .028), iris='2a8a5a', slit=1, mean=.6, lid='3a5aa0', blush=0., tall=1.0, still=1)
    elif n == 'tailor':
        b = Body(); b.mat = {'2c2a40': 'felt', '20202c': 'felt', 'c83a48': 'felt', 'e6d6c4': 'skin', 'f4ecdc': 'felt', 'f0c848': 'felt', 'c8ccd8': 'metal', '3a2a28': 'fur', 'e0a840': 'metal', 'e84a4a': 'gloss', '5ab0f0': 'gloss', '141018': 'leath'}
        b.ell((0, 1.02, 0), (.150, .220, .112), '2c2a40', 'spine', .03).ell((0, .80, 0), (.128, .120, .104), '2c2a40', 'hips', .04).add(lambda p: np.maximum(ell(p, (0, 1.05, -.012), (.120, .190, .112)), np.maximum(np.abs(p[..., 0]) - .028 - np.clip(p[..., 1] - .98, 0, .3) * .32, p[..., 2])), 'f4ecdc', 'spine', .004); [b.ell((0, y, -.118 + abs(y - 1.0) * .1), (.012, .012, .008), 'e84a4a', 'spine', .002) for y in (.95, 1.02, 1.09)]
        for s in (-1, 1): b.cap((s * .055, .74, .085), (s * .085, .40, .165), .070, .040, '2c2a40', 'tail1', .03).cap((s * .020, 1.205, -.090), (s * .072, 1.040, -.118), .024, .012, 'c83a48', 'spine', .006)
        b.cap((.150, 1.17, 0), (.330, .98, .01), .054, .042, '2c2a40', 'armL', .03, True).cap((.330, .98, .01), (.420, .74, -.05), .042, .036, '2c2a40', 'foreL', .02, True).cap((.420, .74, -.05), (.428, .715, -.055), .046, .046, 'f4ecdc', 'foreL', .004, True).ell((.436, .675, -.062), (.040, .048, .036), 'e6d6c4', 'foreL', .008, both=True)
        for i in range(5): a = (i - 2) * .30; b.cap((.438 + a * .06, .645, -.068 - .012 * i), (.450 + a * .30, .470 + abs(a) * .06, -.120 - .012 * i), .0125, .0045, 'c8ccd8', 'foreL', .003, True)
        b.cap((.066, .72, 0), (.074, .42, -.01), .060, .046, '20202c', 'legL', .02, True).cap((.074, .42, -.01), (.078, .08, 0), .044, .038, '20202c', 'footL', .015, True).cap((.080, .045, .02), (.088, .040, -.150), .044, .028, '141018', 'footL', .01, True)
        b.cap((0, 1.22, 0), (0, 1.32, -.01), .050, .050, 'e6d6c4', 'spine', .02).ell((0, 1.500, 0), (.168, .205, .160), 'e6d6c4', 'head', .02).cap((0, 1.480, -.150), (0, 1.420, -.265), .032, .014, 'e6d6c4', 'head', .02).ell((.160, 1.490, .01), (.028, .052, .030), 'e6d6c4', 'earL', .01, both=True).cap((0, 1.330, -.060), (0, 1.245, -.110), .050, .012, '3a2a28', 'jaw', .02)
        for s in (-1, 1): b.cap((s * .015, 1.415, -.170), (s * .100, 1.420, -.165), .018, .013, '3a2a28', 'head', .006).cap((s * .100, 1.420, -.165), (s * .150, 1.465, -.150), .013, .004, '3a2a28', 'head', .006).cap((s * .035, 1.590, -.150), (s * .115, 1.615, -.125), .012, .016, '3a2a28', 'head', .005).ell((s * .145, 1.560, .05), (.040, .075, .080), '3a2a28', 'head', .015)
        b.add(lambda p: tor(p, (.066, 1.530, -.162), .046, .0095, 'z'), 'e0a840', 'head', .002).add(lambda p: cyl(p, (0, 1.650, .005), .235, .013, .010, -.07), '20202c', 'head', .008).cap((0, 1.66, .005), (.0, 1.95, .035), .145, .160, '20202c', 'head', .012).add(lambda p: tor(p, (0, 1.690, .006), .148, .024), 'c83a48', 'head', .003)
        for i in range(6): a = -1.9 + i * .42; q = V(.155 * np.sin(a), 1.69, -.150 * np.cos(a) + .006); b.cap(q, q + V(.05 * np.sin(a), .10, -.05 * np.cos(a)), .0065, .0065, 'c8ccd8', 'head', .001).ell(tuple(q + V(.05 * np.sin(a), .10, -.05 * np.cos(a))), (.016,) * 3, ('e84a4a', '5ab0f0', 'f0c848')[i % 3], 'head', .001)
        b.mat['f0c848'] = 'tape'; b.add(lambda p: tor(p, (0, 1.225, -.01), .090, .022), 'f0c848', 'spine', .004).cap((.075, 1.215, -.080), (.088, .92, -.125), .020, .020, 'f0c848', 'spine', .003).cap((-.075, 1.215, -.080), (-.082, 1.00, -.122), .020, .020, 'f0c848', 'spine', .003)
        F.update(eye=(.066, 1.530), er=(.034, .044), mouth=(0, 1.368), mr=(.062, .028), iris='c81a2a', mean=.7, lid='c8b8a8', blush=.0, tall=2.05, hi=2.12, bones=dict(hips=(0, .74, 0), spine=(0, .88, 0), head=(0, 1.30, 0), earL=(.16, 1.49, 0), earR=(-.16, 1.49, 0), jaw=(0, 1.35, -.06), armL=(.15, 1.17, 0), armR=(-.15, 1.17, 0), foreL=(.33, .98, .01), foreR=(-.33, .98, .01), legL=(.066, .72, 0), legR=(-.066, .72, 0), footL=(.074, .42, -.01), footR=(-.074, .42, -.01), tail1=(0, .76, .08), tail2=(0, .55, .12)))
    elif n == 'drag':
        c, d, t, m = 'c89a64', 'a87a48', 'e8d8a8', '3a2c24'; b = Body(); b.mat = {c: 'card', d: 'card', t: 'gloss', m: 'skin', 'fbf3e2': 'card', 'd84a3a': 'card', '4a9a6a': 'card', 'e8a030': 'card'}; B = lambda ce, r, col, bone, e=.014, **k: b.add(lambda p: rbox(p, ce, r, e, **k), col, bone, .003)
        B((0, .46, 0), (.175, .165, .140), c, 'spine'); B((0, .27, .01), (.165, .090, .135), c, 'hips'); B((0, .43, -.135), (.120, .150, .018), 'fbf3e2', 'spine'); [B((0, .33 + i * .070, -.152), (.112, .009, .010), 'e8a030', 'spine', .006) for i in range(4)]
        B((0, .800, .02), (.190, .155, .160), c, 'head'); B((0, .745, -.215), (.135, .080, .115), c, 'head'); B((0, .632, -.170), (.118, .030, .120), d, 'jaw'); [B((s * .060, .815, -.318), (.026, .020, .018), d, 'head', .010) for s in (-1, 1)]; [b.ell((s * .060, .815, -.336), (.012, .010, .006), m, 'head', .001) for s in (-1, 1)]
        for s in (-1, 1): [b.cap((s * x, .668, z), (s * x, .628, z), .019, .004, 'fbf3e2', 'head', .002) for x, z in ((.030, -.318), (.080, -.316), (.120, -.280), (.122, -.215))]
        for s in (1, -1):
            L = 'L' if s > 0 else 'R'; b.cap((s * .125, .940, .06), (s * .185, 1.07, .10), .046, .032, 'e8a030', 'ear' + L, .006).cap((s * .185, 1.07, .10), (s * .175, 1.17, .14), .032, .010, 'e8a030', 'ear' + L, .006); B((s * .205, .47, -.01), (.062, .052, .056), c, 'arm' + L, rot=-s * .5); B((s * .280, .405, -.03), (.056, .044, .050), d, 'fore' + L, rot=-s * .6); [b.cap((s * (.315 + .008 * i), .375 + i * .026, -.055), (s * (.350 + .010 * i), .345 + i * .034, -.095), .015, .005, 'fbf3e2', 'fore' + L, .002) for i in (-1, 0, 1)]
            B((s * .100, .200, .0), (.072, .085, .080), c, 'leg' + L); B((s * .102, .062, -.030), (.080, .060, .112), d, 'foot' + L); [b.cap((s * .102 + i * .046, .035, -.135), (s * .102 + i * .048, .022, -.178), .019, .006, 'fbf3e2', 'foot' + L, .002) for i in (-1, 0, 1)]
            B((s * .192, .800, .02), (.006, .158, .024), t, 'head', .004); B((s * .178, .46, .02), (.006, .168, .022), t, 'spine', .004)
        B((0, .805, .02), (.194, .024, .164), t, 'head', .004); B((0, .45, 0), (.180, .022, .145), t, 'spine', .004)
        for i, (z, y, r) in enumerate(((.20, .25, .092), (.32, .22, .070), (.43, .24, .050), (.52, .29, .034))): B((0, y, z), (r, r * .85, .065), c if i % 2 == 0 else d, 'tail1' if i < 2 else 'tail2', tilt=-.15 * i)
        for y, z, k, bn in ((.985, .06, .062, 'head'), (.930, .17, .056, 'head'), (.62, .165, .060, 'spine'), (.49, .170, .064, 'spine'), (.35, .175, .058, 'hips'), (.33, .30, .046, 'tail1'), (.305, .42, .038, 'tail2')): b.cap((0, y - .02, z), (0, y + .035 * (k / .05), z + k * .9), k * .62, .008, '4a9a6a' if bn != 'head' else 'd84a3a', bn, .002)
        for s in (-1, 1): B((s * .085, .952, -.118), (.066, .014, .034), m, 'head', .010, rot=s * .30)
        F.update(eye=(.092, .890), er=(.052, .050), mouth=(0, .690), mr=(.01, .01), nomouth=1, iris='e84a1a', slit=1, mean=.7, lid=d, blush=0., tall=1.2, wings='qdrag', at=(0, .56, .13))
    b.dollF = F; return b, F
TAU_ = 2 * np.pi
def m_tape(p, n, c): y = p[:, 1]; k = (np.abs((y / .022) % 1 - .5) > .42) * 1.; q = m_felt(p, n, c); return ov(q[0], '3a2a20', k * .85), q[1], .6
EXTRA['tape'] = m_tape

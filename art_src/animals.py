# blender -b --factory-startup -P animals.py -- ПАПКА [звери через запятую] : 12 чиби-животных. Тело лепится из плавно слитых эллипсоидов и капсул,
# из них же берутся цвета и привязка к костям. Пишет <зверь>.bin (вершины, нормали, цвета, кости, веса, треугольники) и bones.json. Оси Godot: Y вверх, лицо в -Z.
import sys, os, json, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(globals().get('SRC', __file__))))
import numpy as np, bpy, pyopenvdb as vdb, skin, coat, dolls, things
A = sys.argv[sys.argv.index('--') + 1:]; OUT = A[0]; ONLY = A[1].split(',') if len(A) > 1 else None; VX = .0085; TEX = OUT + '/skins'; os.makedirs(TEX, exist_ok=True)
BONES = [  # имя, родитель, где сустав
 ('hips', None, (0, .30, 0)), ('spine', 'hips', (0, .40, 0)), ('head', 'spine', (0, .56, 0)), ('earL', 'head', (.17, .95, .02)), ('earR', 'head', (-.17, .95, .02)), ('jaw', 'head', (0, .66, -.1)),
 ('armL', 'spine', (.135, .50, 0)), ('foreL', 'armL', (.235, .43, 0)), ('armR', 'spine', (-.135, .50, 0)), ('foreR', 'armR', (-.235, .43, 0)),
 ('legL', 'hips', (.075, .27, 0)), ('footL', 'legL', (.08, .13, 0)), ('legR', 'hips', (-.075, .27, 0)), ('footR', 'legR', (-.08, .13, 0)), ('tail1', 'hips', (0, .30, .11)), ('tail2', 'tail1', (0, .34, .27))]
BI = {b[0]: i for i, b in enumerate(BONES)}
def hexc(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
GLOSS = 'f08a9b 33262a e0707a f3ead2 f0b93a b59b78 f7b32b e2932a f2c33c e2405a f28a9b c98a80 e2603f'.split()
def ell(p, c, r, rot=0., tilt=0.):   # эллипсоид; rot вокруг Z, tilt вокруг X
    q = p - np.array(c, float)
    if rot: s, k = np.sin(rot), np.cos(rot); q = np.stack([k * q[..., 0] + s * q[..., 1], -s * q[..., 0] + k * q[..., 1], q[..., 2]], -1)
    if tilt: s, k = np.sin(tilt), np.cos(tilt); q = np.stack([q[..., 0], k * q[..., 1] + s * q[..., 2], -s * q[..., 1] + k * q[..., 2]], -1)
    r = np.array(r, float); k0 = np.linalg.norm(q / r, axis=-1); k1 = np.linalg.norm(q / r ** 2, axis=-1) + 1e-9; return k0 * (k0 - 1) / k1
def cap(p, a, b, r0, r1): a = np.array(a, float); b = np.array(b, float); d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (r0 + (r1 - r0) * t)
class Body:
    def __init__(s): s.P = []; s.K = []; s.C = []; s.cloth = (); s.shoe = ()
    def add(s, f, color, bone, k=.03): s.P.append((f, color if callable(color) else hexc(color), bone, k)); s.C.append(color); s.K.append((1., 0.) if color in s.cloth and bone[:3] in ('spi', 'hip', 'arm', 'leg') else (0., 1.) if color in s.shoe and bone[:4] == 'foot' else (0., .8) if color in GLOSS else (0., 0.)); return s
    def ell(s, c, r, color, bone, k=.03, rot=0., tilt=0., both=False):
        s.add(lambda p: ell(p, c, r, rot, tilt), color, bone, k)
        if both: s.ell((-c[0], c[1], c[2]), r, color, bone.replace('L', 'R') if bone[-1] == 'L' else bone, k, -rot, tilt)
        return s
    def cap(s, a, b, r0, r1, color, bone, k=.03, both=False):
        s.add(lambda p: cap(p, a, b, r0, r1), color, bone, k)
        if both: s.cap((-a[0], *a[1:]), (-b[0], *b[1:]), r0, r1, color, bone.replace('L', 'R') if bone[-1] == 'L' else bone, k)
        return s
    def near(s, p):   # какие части вообще могут достать до этой кучки точек: остальные не считаем
        if p.ndim != 2 or len(p) < 200: return range(len(s.P))
        a, z = p.min(0), p.max(0); R = np.linalg.norm(z - a) / 2
        if R > .16: return range(len(s.P))
        v = np.array([float(np.asarray(f((a + z)[None] / 2)).ravel()[0]) for f, *_ in s.P]); q = v < min(v.min(), .10) + 2.4 * R + getattr(s, 'far', .10); q |= np.array([i in getattr(s, 'CUT', ()) for i in range(len(v))]); q[0] = True; return np.nonzero(q)[0]
    def cols(s, p):   # расстояния до всех частей, у далёких 9
        D = np.full((len(p), len(s.P)), 9., np.float64)
        for i in s.near(p): D[:, i] = s.P[i][0](p)
        return D
    def dist(s, p):
        d = None
        for f, _, _, k in [s.P[i] for i in s.near(p)]: e = f(p); d = e if d is None else (lambda h: d * h + e * (1 - h) - k * h * (1 - h))(np.clip(.5 + .5 * (e - d) / k, 0, 1))
        return d
    def paint(s, p):   # цвет ближайшей части с узкой границей, вес костей с широкой
        D = np.stack([f(p) for f, *_ in s.P], -1); m = D.min(-1, keepdims=True); wc = np.exp(-(D - m) / .0035); wb = np.exp(-(D - m) / .022)
        C = np.stack([np.broadcast_to(c(p) if callable(c) else c, p.shape) for _, c, _, _ in s.P], -2); col = (C * wc[..., None]).sum(-2) / wc.sum(-1, keepdims=True)
        W = np.zeros((len(p), len(BONES)))
        for i, (_, _, b, _) in enumerate(s.P): W[:, BI[b]] += wb[:, i]
        return col, W / W.sum(1, keepdims=True), (np.array(s.K)[None] * wc[..., None]).sum(1) / wc.sum(1, keepdims=True)
class Carved(Body):   # лепка с вырезами: рот, глазницы
    def __init__(s): super().__init__(); s.CUT = {}
    def cut(s, f, color, k): s.CUT[len(s.P)] = 1; s.P.append((f, hexc(color), 'head', k)); s.C.append(color); s.K.append((0., .5)); return s
    def dist(s, p):
        d = None
        for i in s.near(p):
            f, _, _, k = s.P[i]; e = f(p)
            if d is None: d = e
            elif i in s.CUT: h = np.clip(.5 - .5 * (d + e) / k, 0, 1); d = d * (1 - h) - e * h + k * h * (1 - h)
            else: h = np.clip(.5 + .5 * (e - d) / k, 0, 1); d = d * h + e * (1 - h) - k * h * (1 - h)
        return d
    def paint(s, p):
        D = np.stack([f(p) for f, *_ in s.P], -1); cut = sorted(s.CUT); U = D.copy(); U[:, cut] = 9.; m = U.min(-1, keepdims=True); wc = np.exp(-(U - m) / .0035); wb = np.exp(-(U - m) / .014)
        C = np.stack([np.broadcast_to(c(p) if callable(c) else c, p.shape) for _, c, _, _ in s.P], -2); col = (C * wc[..., None]).sum(-2) / wc.sum(-1, keepdims=True); first = U.argmin(-1)
        for i in cut: t = np.clip((.020 - np.abs(D[:, i])) / .012, 0, 1) * (first < i); col = col * (1 - t[:, None]) + s.P[i][1] * t[:, None]
        W = np.zeros((len(p), len(BONES)))
        for i, (_, _, b, _) in enumerate(s.P): W[:, BI[b]] += wb[:, i]
        return np.clip(col, 0, 1), W / W.sum(1, keepdims=True), (np.array(s.K)[None] * wc[..., None]).sum(1) / wc.sum(1, keepdims=True)
def stripes(base, dark, f): a, b = hexc(base), hexc(dark); return lambda p: a + (b - a) * np.clip(f(p), 0, 1)[..., None]
def base(fur, belly, shirt, shorts, shoe, head=(.255, .225, .225), hy=.755, arm=None, hand=None, muzzle=None):
    b = Body(); b.cloth = (shirt, shorts); b.shoe = (shoe, 'f4f1ea'); arm = arm or fur; hand = hand or fur
    b.ell((0, .43, 0), (.135, .15, .115), shirt, 'spine', .02).ell((0, .315, .002), (.128, .085, .112), shorts, 'hips', .02)
    b.ell((0, hy, 0), (head[0], head[1], head[2]), fur, 'head', .035)
    b.cap((.115, .50, 0), (.20, .455, 0), .052, .055, shirt, 'armL', .02, True).cap((.225, .44, 0), (.285, .40, 0), .042, .040, arm, 'foreL', .018, True).ell((.305, .385, 0), (.052, .050, .050), hand, 'foreL', .02, both=True)
    b.cap((.075, .27, 0), (.078, .20, 0), .062, .064, shorts, 'legL', .02, True).cap((.079, .17, 0), (.080, .10, 0), .044, .042, arm, 'footL', .018, True).ell((.082, .050, -.025), (.062, .048, .092), shoe, 'footL', .012, both=True).ell((.082, .018, -.025), (.066, .018, .097), 'f4f1ea', 'footL', .004, both=True)
    return b
def make(n):
    if n[:2] == 'i_': things.ell, things.cap = ell, cap; return things.make(n, Body)
    if n in dolls.NAMES: return dolls.make(n, base, Body, ell, cap, stripes, lambda p, w, f, o=0: np.clip((np.cos(p * f + o) - w) * 14, 0, 1))
    F = dict(eye=(.098, .775), er=(.052, .064), iris='3a2418', mouth=(0, .665), mr=(.050, .030), cheek='ff8f8f'); zig = lambda p, w, f, o=0: np.clip((np.cos(p * f + o) - w) * 14, 0, 1)
    if n == 'rat':
        b = base('9aa3b5', 'd9dce6', 'e4574c', '3d4a6b', 'e4574c', hand='f3b9b9', arm='9aa3b5'); b.ell((0, .69, -.17), (.105, .080, .085), 'd9dce6', 'head', .05).ell((0, .725, -.262), (.026, .022, .02), 'f08a9b', 'head', .008)
        b.ell((.215, .945, .03), (.125, .125, .030), '9aa3b5', 'earL', .02, both=True).ell((.215, .945, -.002), (.090, .090, .022), 'f3b9b9', 'earL', .006, both=True)
        b.cap((0, .29, .10), (0, .27, .25), .022, .017, 'f0a5a5', 'tail1', .02).cap((0, .27, .25), (.02, .42, .40), .017, .008, 'f0a5a5', 'tail2', .02); F.update(mouth=(0, .655), mr=(.036, .022))
    elif n == 'ox':
        b = base('8a5a3c', 'e8c9a4', '3f8f6b', '5a4632', '3a3a44', head=(.262, .220, .220)); b.ell((0, .665, -.150), (.150, .098, .105), 'edc9ac', 'head', .045).ell((.052, .700, -.240), (.020, .015, .014), '6b3a33', 'head', .004, both=True)
        b.ell((.275, .815, .02), (.085, .040, .032), '8a5a3c', 'earL', .02, rot=-.25, both=True).cap((.150, .925, .0), (.235, .985, -.01), .042, .034, 'f3ead2', 'head', .008, True).cap((.235, .985, -.01), (.250, 1.06, -.02), .034, .012, 'f3ead2', 'head', .012, True)
        b.ell((0, .945, -.08), (.095, .055, .075), '5e3a25', 'head', .03); b.cap((0, .31, .10), (0, .24, .22), .016, .014, '8a5a3c', 'tail1', .02).ell((0, .215, .245), (.032, .045, .032), '5e3a25', 'tail2', .01); F.update(mouth=(0, .625), mr=(.055, .026), eye=(.112, .795), er=(.046, .056))
    elif n == 'tiger':
        fur = stripes('f59a3c', '3b2a28', lambda p: zig(p[..., 1] * 1. + np.abs(p[..., 0]) * -.35, .55, 58) * np.clip((np.abs(p[..., 0]) - .145) * 40, 0, 1) + zig(p[..., 0], .35, 46) * np.clip((p[..., 1] - .885) * 40, 0, 1) * np.clip((.115 - np.abs(p[..., 0])) * 60, 0, 1))
        ta = stripes('f59a3c', '3b2a28', lambda p: zig(p[..., 2] + p[..., 1] * .6, .3, 62)); b = base('f59a3c', 'fff3e0', '4a6fd0', '2f3650', 'ffffff', hand='fff3e0'); b.P[2] = (b.P[2][0], fur, 'head', .035)
        b.ell((.050, .668, -.180), (.072, .055, .055), 'fff3e0', 'head', .03, both=True).ell((0, .712, -.232), (.030, .021, .018), 'e0707a', 'head', .006).ell((.105, .865, -.178), (.045, .018, .03), 'fff3e0', 'head', .01, rot=.2, both=True)
        b.ell((.175, .945, .02), (.075, .075, .032), 'f59a3c', 'earL', .025, both=True).ell((.175, .942, -.008), (.047, .047, .022), 'fff3e0', 'earL', .006, both=True); b.cap((0, .29, .10), (0, .30, .26), .034, .032, ta, 'tail1', .02).cap((0, .30, .26), (0, .50, .36), .032, .030, ta, 'tail2', .02); F.update(iris='4f8a2f', mouth=(0, .640))
    elif n == 'rabbit':
        b = base('fbf3ee', 'ffffff', 'f7a8c4', '7f6bb5', 'f7a8c4'); b.ell((.040, .682, -.190), (.052, .040, .045), 'ffffff', 'head', .025, both=True).ell((0, .716, -.226), (.022, .016, .014), 'f08a9b', 'head', .006)
        b.cap((.095, .93, .02), (.130, 1.19, .05), .046, .056, 'fbf3ee', 'earL', .03, True).cap((.098, .98, -.018), (.130, 1.17, .012), .024, .032, 'f7b7c5', 'earL', .006, True).ell((0, .30, .135), (.058, .058, .055), 'ffffff', 'tail1', .015).ell((0, .665, -.215), (.018, .018, .010), 'ffffff', 'head', .003); F.update(iris='a8324a', mouth=(0, .650), mr=(.034, .022))
    elif n == 'dragon':
        b = base('3fae7a', 'f6e3a1', 'd9453b', '7d2430', 'f0b93a', arm='3fae7a'); b.ell((0, .670, -.175), (.120, .078, .095), '62c993', 'head', .045).ell((.045, .716, -.250), (.024, .020, .016), '3fae7a', 'head', .012, both=True)
        b.cap((.095, .93, .03), (.150, 1.02, .075), .032, .022, 'f0b93a', 'head', .008, True).cap((.150, 1.02, .075), (.205, 1.06, .07), .022, .010, 'f0b93a', 'head', .010, True).cap((.150, 1.02, .075), (.140, 1.10, .11), .018, .008, 'f0b93a', 'head', .010, True)
        b.ell((.275, .800, .06), (.075, .040, .022), 'f6e3a1', 'earL', .012, rot=.5, both=True).ell((.255, .735, .08), (.055, .030, .020), 'f6e3a1', 'earL', .012, rot=.1, both=True)
        for y, z, r in ((.985, .03, .045), (.945, .14, .045), (.845, .215, .042), (.735, .220, .036)): b.ell((0, y, z), (.018, r, r), 'e2603f', 'head', .010)
        b.cap((0, .30, .09), (0, .23, .26), .070, .046, '3fae7a', 'tail1', .03).cap((0, .23, .26), (.03, .30, .44), .046, .016, '3fae7a', 'tail2', .03).ell((.03, .325, .455), (.020, .050, .045), 'e2603f', 'tail2', .01).ell((0, .325, .18), (.014, .035, .035), 'e2603f', 'tail1', .01); F.update(iris='c8791a', mouth=(0, .640), mr=(.058, .028))
    elif n == 'snake':
        pat = stripes('8fcf4e', '4f9a3a', lambda p: zig(p[..., 0], .2, 44) * zig(p[..., 1] + p[..., 2] * .7, .1, 44)); hood = stripes('f3f0b8', 'e0a83c', lambda p: zig(p[..., 1], .25, 75)); b = base('8fcf4e', 'f3f0b8', '6b4fa8', '3c2f66', 'f2c33c'); b.P[2] = (b.P[2][0], lambda p: np.where((p[..., 2:3] > -.02) | (p[..., 1:2] > .90), pat(p), hexc('8fcf4e')), 'head', .035)
        b.ell((0, .672, -.140), (.165, .070, .110), 'f3f0b8', 'head', .05).ell((0, .735, .10), (.395, .270, .050), pat, 'head', .03).ell((0, .720, .070), (.335, .215, .042), hood, 'head', .012).cap((0, .640, -.225), (0, .612, -.300), .011, .009, 'e2405a', 'jaw', .004).cap((0, .612, -.300), (.022, .596, -.335), .009, .004, 'e2405a', 'jaw', .004, True).ell((.030, .728, -.236), (.009, .009, .008), '3a5a28', 'head', .002, both=True)
        b.cap((0, .29, .08), (0, .13, .28), .078, .058, pat, 'tail1', .03).cap((0, .13, .28), (.10, .10, .50), .058, .018, pat, 'tail2', .03); F.update(iris='d8a015', slit=1, mouth=(0, .655), mr=(.070, .024), eye=(.120, .790))
    elif n == 'horse':
        b = base('c98a52', 'f2dcc0', '4aa3c9', '34506b', '6b3f2a', head=(.225, .222, .220)); b.ell((0, .660, -.165), (.120, .100, .125), 'f0d6b8', 'head', .06).ell((.052, .690, -.270), (.017, .020, .012), '8a5a44', 'head', .004, both=True).ell((0, .800, -.205), (.032, .085, .025), 'fff6ea', 'head', .006)
        b.ell((.125, .985, .02), (.040, .080, .030), 'c98a52', 'earL', .02, rot=-.15, both=True).ell((.125, .985, -.006), (.022, .056, .020), 'f2c9b0', 'earL', .005, rot=-.15, both=True)
        for y, z, r in ((.975, -.09, .060), (.990, .01, .070), (.950, .12, .072), (.850, .195, .070), (.730, .210, .062), (.620, .180, .050)): b.ell((.012, y, z), (.048, r, r), '4b2a20', 'head', .03)
        b.cap((0, .31, .10), (0, .30, .21), .036, .046, '4b2a20', 'tail1', .02).cap((0, .30, .21), (0, .14, .30), .050, .016, '4b2a20', 'tail2', .03); F.update(mouth=(0, .622), mr=(.046, .024), eye=(.105, .795), er=(.048, .060))
    elif n == 'goat':
        b = base('f1ece2', 'ffffff', 'e8a23a', '6a7a48', '5a4238'); b.ell((0, .672, -.170), (.095, .080, .085), 'fffaf2', 'head', .05).ell((0, .715, -.246), (.026, .017, .014), 'c98a80', 'head', .005).cap((0, .600, -.185), (0, .530, -.200), .034, .010, 'd9cdb8', 'jaw', .015)
        b.ell((.275, .790, .03), (.085, .036, .030), 'f1ece2', 'earL', .015, rot=-.45, both=True).cap((.085, .945, -.02), (.125, 1.03, .05), .036, .030, 'b59b78', 'head', .008, True).cap((.125, 1.03, .05), (.160, 1.02, .15), .030, .014, 'b59b78', 'head', .010, True)
        for x, y, z in ((0, .965, -.04), (.06, .955, -.02), (-.06, .955, -.02), (0, .985, .03), (.05, .97, .07), (-.05, .97, .07)): b.ell((x, y, z), (.048, .042, .048), 'fffaf2', 'head', .012)
        b.ell((0, .345, .125), (.036, .050, .036), 'fffaf2', 'tail1', .015); F.update(iris='b8862c', bar=1, mouth=(0, .640), mr=(.036, .020))
    elif n == 'monkey':
        b = base('7a4a30', 'f3cfa6', 'f2c33c', '3f6fb0', 'd9453b', hand='f3cfa6'); b.ell((.085, .785, -.115), (.105, .105, .110), 'f3cfa6', 'head', .02, both=True).ell((0, .672, -.140), (.135, .088, .100), 'f3cfa6', 'head', .03).ell((.016, .712, -.238), (.008, .007, .006), '8a5a44', 'head', .002, both=True)
        b.ell((.270, .775, .02), (.075, .080, .034), '7a4a30', 'earL', .015, both=True).ell((.275, .775, -.008), (.047, .052, .024), 'f3cfa6', 'earL', .006, both=True).ell((0, .985, -.03), (.040, .050, .050), '7a4a30', 'head', .03)
        b.cap((0, .29, .10), (0, .26, .27), .022, .021, '7a4a30', 'tail1', .02).cap((0, .26, .27), (0, .46, .42), .021, .020, '7a4a30', 'tail2', .02).cap((0, .46, .42), (0, .56, .33), .020, .020, '7a4a30', 'tail2', .02).cap((0, .56, .33), (0, .49, .28), .020, .014, '7a4a30', 'tail2', .02); F.update(mouth=(0, .648), mr=(.066, .032))
    elif n == 'rooster':
        b = base('fff8ec', 'ffffff', '2f8f8a', 'f59a3c', 'f2b233', hand='fff8ec', arm='fff8ec'); b.cap((0, .715, -.19), (0, .690, -.295), .048, .010, 'f7b32b', 'head', .012).cap((0, .680, -.185), (0, .662, -.245), .034, .010, 'e2932a', 'jaw', .008).ell((.028, .615, -.195), (.026, .046, .022), 'e2402f', 'jaw', .010, both=True)
        for y, z, r in ((.975, -.12, .042), (1.02, -.04, .056), (1.01, .05, .052), (.965, .12, .040)): b.ell((0, y, z), (.028, r * 1.25, r), 'e2402f', 'head', .012)
        for i, c in enumerate(('2f8f8a', 'e2603f', '3a5ab0', 'f2b233', '2f8f8a')): x = (i - 2) * .055; b.cap((x * .3, .33, .10), (x, .45, .24), .030, .032, c, 'tail1', .012).cap((x, .45, .24), (x * 1.6, .47 - abs(x) * .5, .36), .032, .014, c, 'tail2', .012)
        for i in range(3): b.ell((.335, .40 - i * .032, .012 * i), (.050, .020, .030), 'fff8ec', 'foreL', .010, rot=-.5, both=True)
        F.update(nomouth=1, eye=(.112, .790), iris='6b3a18')
    elif n == 'dog':
        b = base('e7b36a', 'fff3e0', '5a8f3f', '7a5a3a', '3a6fb5', hand='fff3e0'); b.ell((0, .672, -.165), (.112, .080, .095), 'fff3e0', 'head', .045).ell((0, .722, -.250), (.036, .026, .020), '33262a', 'head', .006).ell((0, .850, -.165), (.036, .090, .060), 'fff3e0', 'head', .010)
        b.ell((.262, .800, .01), (.052, .125, .070), 'a86f38', 'earL', .025, rot=.28, both=True).cap((0, .30, .10), (0, .37, .21), .036, .034, 'e7b36a', 'tail1', .02).cap((0, .37, .21), (0, .50, .20), .034, .020, 'fff3e0', 'tail2', .02); b.cap((-.085, .562, -.045), (.085, .562, -.045), .024, .024, 'd9453b', 'spine', .006).ell((0, .535, -.105), (.024, .024, .014), 'f2c33c', 'spine', .003); F.update(mouth=(0, .640), mr=(.052, .032))
    elif n == 'pig':
        b = base('f7a9b4', 'ffd3d8', '4f5fae', 'e8e2d8', '4b4b58', head=(.265, .228, .225)); b.ell((0, .690, -.205), (.078, .060, .050), 'f28a9b', 'head', .015).ell((.027, .690, -.252), (.014, .021, .010), 'a84a5e', 'head', .003, both=True)
        b.ell((.170, .945, -.03), (.070, .080, .030), 'f7a9b4', 'earL', .02, rot=-.35, tilt=-.5, both=True).ell((.172, .940, -.055), (.044, .052, .020), 'f28a9b', 'earL', .005, rot=-.35, tilt=-.5, both=True)
        for i in range(9): a = i * .75; b.ell((.028 * np.cos(a), .335 + .028 * np.sin(a), .115 + .010 * i), (.015, .015, .015), 'f28a9b', 'tail1' if i < 4 else 'tail2', .012)
        F.update(mouth=(0, .605), mr=(.050, .024), eye=(.118, .790), iris='2f4f8a')
    return b, F
def make_hand(grab):   # призрачная рука: пальцы в -Z
    b = Body(); c = 'b4ffc6'; b.ell((0, 0, 0), (.150, .060, .135), c, 'hips', .03).cap((0, 0, .10), (0, 0, .34), .070, .050, c, 'hips', .05)
    for x, l in ((-.105, .85), (-.035, 1.), (.038, 1.), (.108, .80)):
        k = np.array((x, 0, -.09)); j = k + np.array((x * .35, .030, -.125 * l)); e = j + (np.array((0, -.115 * l, -.045)) if grab else np.array((x * .3, -.020, -.115 * l))); t = e + (np.array((0, -.045, .085 * l)) if grab else np.array((0, -.045, -.055 * l))); b.cap(k, j, .038, .035, c, 'hips', .02).cap(j, e, .035, .031, c, 'hips', .012).cap(e, t, .031, .014, c, 'hips', .010)
    k = np.array((-.13, -.01, .02)); j = np.array((-.20, -.055, -.07)) if grab else np.array((-.235, -.01, -.045)); e = np.array((-.12, -.135, -.13)) if grab else np.array((-.29, -.035, -.13)); b.cap(k, j, .042, .036, c, 'hips', .02).cap(j, e, .036, .016, c, 'hips', .012); return b, {}
ALL = 'rat ox tiger rabbit dragon snake horse goat monkey rooster dog pig'.split()
def patch(body, c, r, zf, off, n=9):   # выпуклая накладка по форме головы: глаз, рот, щека
    V, U, T = [(c[0], c[1])], [(.5, .5)], []; seg = 28
    for i in range(1, n + 1):
        for j in range(seg): a = j / seg * 2 * np.pi; k = i / n; V.append((c[0] + r[0] * k * np.cos(a), c[1] + r[1] * k * np.sin(a))); U.append((.5 + .5 * k * np.cos(a), .5 - .5 * k * np.sin(a)))
    for j in range(seg): T.append((0, 1 + j, 1 + (j + 1) % seg))
    for i in range(n - 1):
        for j in range(seg): a, b_ = 1 + i * seg + j, 1 + i * seg + (j + 1) % seg; T += [(a, a + seg, b_ + seg), (a, b_ + seg, b_)]
    P = np.array([(x, y, -.5) for x, y in V]); 
    for _ in range(60): P[:, 2] += np.clip(body.dist(P), -.02, .05) * .8   # луч спереди до поверхности
    k = np.hypot((P[:, 0] - c[0]) / r[0], (P[:, 1] - c[1]) / r[1]); P[:, 2] -= off * (1 - k ** 4) + .0015; return P, np.array(U), np.array(T)
def normals(P, T): N = np.zeros_like(P); f = np.cross(P[T[:, 2]] - P[T[:, 0]], P[T[:, 1]] - P[T[:, 0]]); [np.add.at(N, T[:, i], f) for i in range(3)]; return N / (np.linalg.norm(N, axis=1, keepdims=True) + 1e-12)
def grad(b, P, e=.003): return np.stack([b.dist(P + np.eye(3)[i] * e) - b.dist(P - np.eye(3)[i] * e) for i in range(3)], -1)
def shell(b, lo, hi, tris):   # поверхность тела: сетка из объёма, упрощение, точная посадка
    S = np.ceil((hi - lo) / VX).astype(int); K = 14; D = np.full(S, .2, np.float32)
    def block(o):
        q = [np.arange(o[i], min(o[i] + K, S[i])) for i in range(3)]; G = np.stack(np.meshgrid(*[lo[i] + q[i] * VX for i in range(3)], indexing='ij'), -1); c = G.reshape(-1, 3); m = (c.min(0) + c.max(0))[None] / 2; v = float(b.dist(m)[0])
        D[np.ix_(*q)] = b.dist(c).reshape(G.shape[:3]) if abs(v) < K * VX * 1.8 else v
    b.far = .02
    with skin.ThreadPoolExecutor(5) as ex: list(ex.map(block, [(i, j, k) for i in range(0, S[0], K) for j in range(0, S[1], K) for k in range(0, S[2], K)]))
    b.far = .10; g = vdb.FloatGrid(1.); g.copyFromArray(np.ascontiguousarray(D)); P, T3, Q = g.convertToPolygons(isovalue=0., adaptivity=0.); P = lo + P * VX; T = np.concatenate([T3, Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]).astype(int)
    me = bpy.data.meshes.new('s'); me.from_pydata(P.tolist(), [], T.tolist()); o = bpy.data.objects.new('s', me); bpy.context.scene.collection.objects.link(o); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, tris / len(T)); o2 = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); P = np.empty(len(o2.vertices) * 3); o2.vertices.foreach_get('co', P); P = P.reshape(-1, 3); T = np.empty(len(o2.polygons) * 3, int); o2.polygons.foreach_get('vertices', T); T = T.reshape(-1, 3); bpy.data.objects.remove(o)
    for _ in range(2): N = grad(b, P); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9; P = P - N * np.clip(b.dist(P), -.008, .008)[:, None]
    f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); return P, N, (T[:, ::-1] if (f * N[T[:, 0]]).sum() > 0 else T)   # Godot: лицевая сторона по часовой стрелке
def flat(b, name, c, r, off, bone='head', e=.006): p, u, t = patch(b, c, r, 0, off); nn = grad(b, p, e); nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9; w = np.zeros((len(p), len(BONES))); w[:, BI[bone]] = 1; return (name, p, nn, np.zeros((len(p), 4)), np.ones((len(p), 4)), u, w, t[:, ::-1] if (np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]) * nn[t[:, 0]]).sum() > 0 else t)
def steel(b, n, P, what='metal'):   # где металл: по ближайшей части
    q = np.array([coat.kind(n, c, p[2], b) == what for c, p in zip(b.C, b.P)])
    return np.zeros(len(P)) if n not in dolls.NAMES and n[:2] != 'i_' or not q.any() else np.ones(len(P)) if q.all() else np.clip((b.cols(P)[:, ~q].min(-1) - b.cols(P)[:, q].min(-1)) / .004 + .5, 0, 1)
def build(n):
    hand = n[:4] == 'hand'; b, F = make_hand(n == 'hand_grab') if hand else make(n); lo, hi = (np.array((-.40, -.24, -.50)), np.array((.40, .24, .44))) if hand else (np.array((-.62, -.02, -.50)), np.array((.62, F.get('hi', 1.36), .66))); P, N, T = shell(b, lo, hi, 9000 if hand else 7000 if n[:2] == 'i_' else 13000); face = {k: v for k, v in F.items() if k in ('iris', 'slit', 'bar') or n in dolls.NAMES}
    if hand: C, W, KM = b.paint(P); skin.write(f'{OUT}/{n}.bin', [('body', P, N, np.zeros((len(P), 4)), np.c_[C, np.ones(len(P))], KM, W, T)]); return face
    vi, T, uv, tg, fur = skin.bake(b, P, N, T, coat.make_look(n, F), coat.tangent(b), f'{TEX}/{n}', int(os.environ.get('SIZE', 1024))); P, N = P[vi], N[vi]; W = b.paint(P)[1]
    ey = F['eye']; out = [('body', P, N, tg, np.c_[fur, steel(b, n, P), steel(b, n, P, 'glow'), np.ones(len(P))], uv, W, T)] + ([] if F.get('thing') else [flat(b, 'eyeL', ey, F['er'], .012), flat(b, 'eyeR', (-ey[0], ey[1]), F['er'], .012)])
    if not F.get('nomouth') and not F.get('thing'): out.append(flat(b, 'mouth', F['mouth'], F['mr'], .001))
    skin.write(f'{OUT}/{n}.bin', out); print('ЗВЕРЬ', n, len(P), 'вершин', len(T), 'треугольников', flush=True); return face
bone = [dict(name=a, parent=b, at=c) for a, b, c in BONES]; L = ONLY or ALL
for n in L: json.dump(dict(face=build(n)), open(f'{OUT}/{n}.json', 'w'))
if not ONLY or L[0] in ALL: json.dump(bone, open(f'{OUT}/../art/bones.json', 'w'))

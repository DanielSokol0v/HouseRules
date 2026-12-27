# quest_kit.py: куклы и вещи «Приключения». Кукла = части с осью в суставе: _b тело, _h голова, _l _r лапы или крылья. Лицом в -Z
from duel_kit import *
from math import atan2
def norm(v): v = np.array(v, float); return v / max(1e-9, np.linalg.norm(v))
def btn(K, p, r, yaw=0., pitch=0., m='qbtn', th='ivory'):   # пуговица лицом в -Z: бортик, четыре дырки, нитка крестом
    K.at(p, yaw, -pi / 2 + pitch); K.lathe('p', m, (0, 0, 0), [(0, -r * .18), (r * .92, -r * .18), (r, 0), (r * .97, r * .20), (r * .80, r * .25), (r * .70, r * .13), (0, r * .13)][::1], 22)
    for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1)): K.lathe('p', 'pit', (x * r * .24, r * .135, z * r * .24), [(0, 0), (r * .11, 0), (r * .10, r * .02), (0, r * .02)], 9)
    for s in (-1, 1): K.tube('p', th, [(-s * r * .24, r * .13, -r * .24), (0, r * .24, 0), (s * r * .24, r * .13, r * .24)], r * .055, 5)
    K.at()
def seam(K, P, n=8, w=.016, m='pit', nrm=None):   # шов через край вдоль ломаной
    P = [np.array(p, float) for p in P]; L = [np.linalg.norm(b - a) for a, b in zip(P, P[1:])]; T = sum(L); K.tube('p', m, [tuple(p) for p in P], w * .16, 4)
    for i in range(n):
        d = (i + .5) / n * T; j = 0
        while j < len(L) - 1 and d > L[j]: d -= L[j]; j += 1
        c = P[j] + (P[j + 1] - P[j]) * d / L[j]; t = norm(P[j + 1] - P[j]); u = norm(nrm if nrm is not None else c); s = norm(np.cross(t, u)); K.tube('p', m, [tuple(c - s * w + t * w * .4), tuple(c + u * w * .30), tuple(c + s * w - t * w * .4)], w * .20, 5)
def patch(K, p, yaw, pitch, z, m, roll=0., th=.006):   # заплатка со стежками, лицом в -Z
    K.at(p, yaw, pitch, roll); K.box('p', m, (0, 0, 0), (z, z * .9, th), th * .45)
    for i in range(3): [K.tube('p', 'ivory', [((i - 1) * z * .3, s * z * .38, -th * .6), ((i - 1) * z * .3, s * z * .53, -th * .5)], z * .018, 4) for s in (-1, 1)]; [K.tube('p', 'ivory', [(s * z * .42, (i - 1) * z * .27, -th * .6), (s * z * .57, (i - 1) * z * .27, -th * .5)], z * .018, 4) for s in (-1, 1)]
    K.at()
def tooth(K, p, h, w, d=(0, -1, 0), m='ivory'): d = norm(d) * h; K.tube('p', m, [p, tuple(np.array(p) + d * .55), tuple(np.array(p) + d)], [w, w * .62, w * .06], 8)
def eye(K, p, r, m='gwarm', white='white'): K.ball('p', white, p, r, 16); q = np.array(p) + norm((p[0] * .25, 0, -1)) * r * .62; K.ball('p', 'pit', tuple(q), r * .52, 14); K.ball('p', 'gwhite', (q[0] + r * .16, q[1] + r * .20, q[2] - r * .42), r * .13, 8)
def shoe(K, x, m='dleatd', z=0., s=1.): K.ball('p', m, (x, .055 * s, z - .03 * s), (.072 * s, .058 * s, .105 * s), 14).box('p', 'dark', (x, .012 * s, z - .03 * s), (.125 * s, .022 * s, .185 * s), .009)
def heart(K): pass
# ---------- враги ----------
def wing(K, s, k=1., a='qmothw', b='qmothd', eyec='gwarm'):   # крыло мотылька: два лепестка, прожилки, глазок
    for up, L, W, ang in ((1, .50, .36, .42), (0, .36, .30, -.62)):
        c, sn = cos(ang), sin(ang); P = [(L * (.5 - .5 * cos(t)), W * .5 * sin(t) * (.55 + .45 * (.5 - .5 * cos(t))) * (1 + .035 * cos(t * 11))) for t in np.linspace(0, 2 * pi, 41)[:-1]]
        rot = lambda q: (s * k * (q[0] * c - q[1] * sn), k * (q[0] * sn + q[1] * c))
        poly(K, a, [rot(q) for q in P], .005 * k + .002 * up, .0025); poly(K, b, [rot((x * .86 + L * .06, y * .74)) for x, y in P], .0075 * k, .002)
        e = rot((L * .60, 0)); [K.lathe('p', m, (0, 0, 0), [(0, 0), (r, 0), (r * .9, h), (0, h)], 18) for m, r, h in (('pit', W * .20 * k, .010 * k), (eyec, W * .11 * k, .0125 * k)) if K.at((e[0], e[1], 0), 0, -pi / 2)]; [K.lathe('p', m, (0, 0, 0), [(0, 0), (r, 0), (r * .9, h), (0, h)], 18) for m, r, h in (('pit', W * .20 * k, .010 * k), (eyec, W * .11 * k, .0125 * k)) if K.at((e[0], e[1], 0), 0, pi / 2)]; K.at()
        for q in (-.55, -.2, .2, .55): K.tube('p', b, [rot((.02, q * .02)) + (0,), rot((L * .45, q * W * .42)) + (0,), rot((L * .86, q * W * .52)) + (0,)], [.009 * k, .007 * k, .003 * k], 6)
def mothbody(K, k=1., queen=False):
    f = 'qfuzz'; K.ball('p', f, (0, 0, 0), (.15 * k, .16 * k, .15 * k), 22)
    for i, (r, y, z) in enumerate(((.125, -.10, .10), (.108, -.17, .17), (.085, -.23, .225), (.055, -.275, .27))): K.ball('p', 'qmothd' if i % 2 else f, (0, y * k, z * k), (r * k, r * .82 * k, r * k), 18)
    for i in range(16): a = i / 16 * 2 * pi; K.ball('p', 'qcot', (.128 * k * cos(a), (.105 + .02 * (i % 2)) * k, .118 * k * sin(a)), (.045 * k, .040 * k, .045 * k), 9)
    for s in (-1, 1): [K.tube('p', 'qmothd', [(s * .08 * k, -.09 * k, (-.06 + .07 * i) * k), (s * .17 * k, -.13 * k, (-.10 + .08 * i) * k), (s * .15 * k, -.24 * k, (-.12 + .09 * i) * k)], [.014 * k, .011 * k, .006 * k], 7) for i in range(3)]
def mothhead(K, k=1., queen=False):
    K.ball('p', 'qfuzz', (0, .08 * k, 0), (.150 * k, .135 * k, .135 * k), 22); [btn(K, (s * .070 * k, .100 * k, -.118 * k), .056 * k, -s * .42, .10, 'cred' if queen else 'qbtn') for s in (-1, 1)]
    K.tube('p', 'pit', [(-.045 * k, .012 * k, -.118 * k), (0, -.004 * k, -.128 * k), (.045 * k, .012 * k, -.118 * k)], .006 * k, 6); [tooth(K, (s * .022 * k, .002 * k, -.124 * k), .034 * k, .010 * k) for s in (-1, 1)]
    for s in (-1, 1):
        P = [np.array((s * (.06 + .15 * t) * k, (.19 + .20 * t - .05 * t * t) * k, (-.04 - .07 * t) * k)) for t in np.linspace(0, 1, 9)]; K.tube('p', 'qmothd', [tuple(p) for p in P], [.009 * k] * 8 + [.004 * k], 6)
        for i, p in enumerate(P[1:]): [K.tube('p', 'qmothd', [tuple(p), tuple(p + np.array((s * .018 + q * .012, .020 - abs(q) * .004, q * .026)) * k * (1.25 - i * .10))], [.0045 * k, .0018 * k], 5) for q in (-1, 1)]
@mdl
def qmoth_l(K): wing(K, -1)
@mdl
def qmoth_r(K): wing(K, 1)
def arm(K, s, m, L=.24, w=.042, hand=None, claw=0, sag=.35):   # лапа из плеча вниз и наружу
    e = (s * L * .42, -L * .50, -.01); h = (s * L * .52, -L * .98, -.05); K.tube('p', m, [(0, 0, 0), e, h], [w * 1.05, w * .92, w * .85], 12).ball('p', m, (0, 0, 0), w * 1.06, 14).ball('p', hand or m, h, w * 1.22, 14)
    for i in range(claw): a = (i - (claw - 1) / 2) * .5; tooth(K, (h[0] + sin(a) * w, h[1] - w * .7, h[2] - .02), .07, .012, (sin(a) * .5, -1, -.35))
    return h
def slegs(K, s):
    for i, a in enumerate((-.85, -.30, .28, .85)):
        d = np.array((s * cos(a), 0, sin(a))); p = [d * .05, d * .24 + (0, .22, 0), d * .30 + (0, .20, 0), d * .50 + (0, -.29, 0)]; K.tube('p', 'steel', [tuple(q) for q in (p[0], p[1])], [.013, .011], 7).ball('p', 'cred', tuple(p[1]), .020, 10).tube('p', 'steel', [tuple(q) for q in (p[1], p[3])], [.011, .0015], 7)
def scis(K, s):   # половина ножниц: ось винта в нуле, лезвие вниз, кольцо вверх с глазом
    poly(K, 'blade', [(s * -.012, .05), (s * .050, .03), (s * .058, -.10), (s * .030, -.42), (s * .004, -.56), (s * -.010, -.40), (s * -.016, -.08)], .009, .006); K.tube('p', 'steel', [(s * .010, .02, 0), (s * .035, .10, 0), (s * .085, .17, 0)], [.022, .021, .024], 12)
    K.tube('p', 'cred', [(s * .150 + .082 * cos(a), .265 + .098 * sin(a), 0) for a in np.linspace(0, 2 * pi, 29)], .024, 11); eye(K, (s * .150, .262, 0), .068); K.tube('p', 'cred', [(s * .085, .355, -.045), (s * .150, .345, -.072), (s * .220, .385, -.05)], .013, 8); K.tube('p', 'dleatd', ring((s * .036, -.02, 0), .001, 'z', 3), .001, 4)
@mdl
def qscis_l(K): scis(K, -1)
@mdl
def qscis_r(K): scis(K, 1)
@mdl
def qscis_b(K): K.at((0, 0, 0), 0, -pi / 2); K.lathe('p', 'bronze', (0, -.022, 0), [(0, 0), (.032, 0), (.036, .006), (.036, .038), (.030, .046), (0, .046)], 20).box('p', 'pit', (0, .025, 0), (.044, .006, .008), .001); K.at()
def vine(K, s): K.tube('p', 'bark', [(0, 0, 0), (s * .15, .02, -.04), (s * .24, -.14, -.10), (s * .27, -.32, -.16)], [.055, .045, .040, .036], 11); [K.ball('p', 'qmoss', (s * (.05 + .055 * i), .035 - .05 * i * i * .5, -.03 - .02 * i), .055 - .006 * i, 9) for i in range(4)]; [K.tube('p', 'bark', [(s * .27, -.31, -.16), (s * (.27 + .05 * q), -.42, -.20), (s * (.27 + .075 * q), -.47, -.25)], [.020, .014, .003], 6) for q in (-1, 0, 1)]
# ---------- боссы ----------
def crown(K, y, r, k=1., m='gold'):
    K.lathe('p', m, (0, y, 0), [(r * .93, 0), (r, 0), (r * 1.02, .05 * k), (r * .95, .05 * k)], 30)
    for i in range(9): a = i / 9 * 2 * pi; c, s = cos(a), sin(a); K.tube('p', m, [(r * .98 * c, y + .045 * k, r * .98 * s), (r * 1.08 * c, y + .13 * k, r * 1.08 * s)], [.020 * k, .004 * k], 7).ball('p', ('cred', 'cblue', 'cgreen')[i % 3], (r * 1.09 * c, y + .135 * k, r * 1.09 * s), .015 * k, 10).ball('p', ('cblue', 'cred')[i % 2], (r * 1.02 * c, y + .025 * k, r * 1.02 * s), .011 * k, 8)
@mdl
def qqueen_l(K): wing(K, -1, 3.0, 'qmothq', 'velvetp', 'gred')
@mdl
def qqueen_r(K): wing(K, 1, 3.0, 'qmothq', 'velvetp', 'gred')
def cbox(K, c, z, yaw=0., pitch=0., roll=0., tape=True, m='qcard'):   # картонная коробка со скотчем
    K.at(c, yaw, pitch, roll); K.box('p', m, (0, 0, 0), z, .010); x, y, w = z
    if tape: K.box('p', 'qtape', (0, y / 2 + .002, 0), (x * .16, .003, w * .99), .001).box('p', 'qtape', (0, y * .36, -w / 2 - .002), (x * .16, y * .28, .003), .001).box('p', 'qtape', (0, y * .36, w / 2 + .002), (x * .16, y * .28, .003), .001)
    K.at()
def dwing(K, s):
    A = [(0, 0), (s * .55, .55), (s * 1.25, .62), (s * 1.12, .18), (s * .92, .22), (s * .80, -.12), (s * .58, .02), (s * .42, -.26), (s * .22, -.08)]; poly(K, 'qcard', A, .012, .004)
    [K.tube('p', 'cred', [(0, 0, -.016)] + [(x * q, y * q, -.016) for q in (.5, .97)], [.020, .016, .008], 7) for x, y in (A[2], A[3], A[5], A[7])]; K.tube('p', 'dwood', [(0, 0, .02), (s * .55, .55, .02), (s * 1.22, .61, .02)], .018, 8); K.box('p', 'qtape', (s * .55, .53, -.016), (.16, .06, .006), .002)
@mdl
def qdrag_l(K): dwing(K, -1)
@mdl
def qdrag_r(K): dwing(K, 1)

# ---------- жители ----------
def folk(K, fur, belly, vest, trim='gold', apron=None, shoes='dleatd'):   # тело: груша, жилет, пузо, ноги
    [K.tube('p', fur, [(s * .085, .17, 0), (s * .09, .06, 0)], [.068, .058], 12) for s in (-1, 1)]; [shoe(K, s * .092, shoes, 0, 1.08) for s in (-1, 1)]
    K.lathe('p', fur, (0, .12, 0), [(0, 0), (.13, .01), (.195, .09), (.205, .19), (.175, .33), (.125, .45), (0, .50)], 28); K.lathe('p', vest, (0, .12, 0), [(.204, .13), (.215, .20), (.187, .335), (.14, .44), (.125, .455)], 30); K.ball('p', belly, (0, .315, -.150), (.092, .150, .080), 22)
    K.tube('p', trim, [(.208 * cos(a), .252 + .0 * a, .208 * sin(a)) for a in np.linspace(0, 2 * pi, 31)], .010, 6); [K.tube('p', trim, [(s * .050, .565, -.115), (s * .088, .46, -.166), (s * .096, .34, -.194), (s * .080, .255, -.196)], .009, 6) for s in (-1, 1)]
    if apron: K.at((0, .30, -.012)); K.lathe('p', apron, (0, 0, 0), [(.222, -.14), (.226, -.05), (.212, .10)], 24, arc=.42) if 0 else None; K.at(); V = [(sin(a) * r, y, -cos(a) * r) for y, r in ((.13, .205), (.20, .225), (.30, .226), (.40, .205)) for a in np.linspace(-.85, .85, 11)]; K.put('p', apron, V, [[j * 11 + i, j * 11 + i + 1, j * 11 + i + 12, j * 11 + i + 11] for j in range(3) for i in range(10)], True, ref=(0, .3, 0))
def ears(K, fur, inn, kind):
    for s in (-1, 1):
        if kind == 'round': K.ball('p', fur, (s * .125, .235, .01), (.058, .058, .034), 14).ball('p', inn, (s * .125, .235, -.016), (.036, .036, .018), 12)
        elif kind == 'point': K.tube('p', fur, [(s * .10, .19, 0), (s * .125, .27, 0), (s * .135, .335, 0)], [.060, .036, .004], 10).tube('p', inn, [(s * .102, .20, -.034), (s * .124, .27, -.020)], [.030, .010], 8)
        elif kind == 'small': K.ball('p', fur, (s * .135, .17, .02), (.034, .036, .024), 12)
def head(K, fur, r=.165): K.ball('p', fur, (0, .125, 0), (r, r * .93, r * .95), 26)
# ---------- оружие классов: рукоять в нуле, вдоль +Y ----------
@mdl
def qstaff(K): K.tube('p', 'dwood', [(0, -.62, 0), (.012, -.2, 0), (-.010, .2, 0), (0, .50, 0)], [.018, .017, .017, .022], 10); [K.tube('p', 'dwood', [(0, .48, 0), (.075 * cos(a), .60, .075 * sin(a)), (.070 * cos(a), .72, .070 * sin(a)), (.025 * cos(a), .79, .025 * sin(a))], [.016, .013, .010, .004], 8) for a in (0, 2.09, 4.19)]; K.ball('p', 'gblue', (0, .665, 0), .052, 18); [K.tube('p', 'gold', ring((0, y, 0), .023, 'y', 13), .006, 5) for y in (.44, .47, -.58)]
@mdl
def qbow(K):   # лук: дуга в плоскости XY, хват в нуле, тетива со стороны +X
    P = [(.16 * (abs(t) ** 1.6) - .0 + (.05 if abs(t) > .97 else 0), .50 * t, 0) for t in np.linspace(-1, 1, 23)]; K.tube('p', 'ash', P, [.008 + .010 * (1 - abs(t)) for t in np.linspace(-1, 1, 23)], 9); [K.tube('p', 'dleatd', ring((0.002, y, 0), .019, 'y', 11), .005, 5) for y in np.arange(-.05, .055, .011)]; K.tube('p', 'ivory', [(P[0][0], -.49, 0), (P[-1][0], .49, 0)], .0025, 4); [K.tube('p', 'gold', ring((P[i][0], P[i][1], 0), .014, 'y', 11), .004, 5) for i in (3, 19)]
@mdl
def qarrow(K): K.tube('p', 'ash', [(0, -.30, 0), (0, .30, 0)], .006, 6).lathe('p', 'steel', (0, .29, 0), [(.014, 0), (.004, .05), (0, .055)], 6); [poly(K, 'cred', [(.004, -.30), (.030, -.32), (.030, -.25), (.004, -.21)], .002, .0008) for a in (0, 2.09, 4.19) if K.at((0, 0, 0), a)]; K.at()
@mdl
def qhammer(K): K.tube('p', 'ash', [(0, -.20, 0), (0, .50, 0)], .016, 10); wrap(K, -.12, .06, .018); K.box('p', 'steel', (0, .52, 0), (.13, .15, .27), .024); [K.box('p', 'gold', (0, .52, s * .125), (.142, .162, .030), .010) for s in (-1, 1)]; K.box('p', 'gold', (.067, .52, 0), (.008, .10, .03), .003).box('p', 'gold', (-.067, .52, 0), (.008, .10, .03), .003); K.ball('p', 'gold', (0, -.21, 0), .024, 12)
@mdl
def qbell(K): K.tube('p', 'dwood', [(0, -.10, 0), (0, .12, 0)], .016, 10); K.lathe('p', 'gold', (0, .12, 0), [(0, .16), (.03, .155), (.055, .12), (.062, .05), (.090, 0), (.082, 0), (.05, .05), (0, .13)], 26); K.ball('p', 'gold', (0, .11, 0), .022, 10); K.ball('p', 'gwarm', (0, .30, 0), .020, 10)
@mdl
def qlute(K):   # лютня: гриф вдоль +Y, корпус ниже нуля
    K.ball('p', 'wood', (0, -.17, .02), (.145, .185, .085), 26); K.at((0, -.17, -.030), 0, -pi / 2); K.lathe('p', 'woodlight', (0, 0, 0), [(0, 0), (.150, 0), (.150, .012), (0, .012)], 30, squash=1.24); K.lathe('p', 'pit', (0, .0125, .02), [(0, 0), (.042, 0), (0, .002)], 20); K.at(); K.tube('p', 'gold', ring((0, -.15, -.044), .044, 'z', 23), .005, 5); K.box('p', 'dwood', (0, .15, -.026), (.042, .34, .026), .008).box('p', 'dwood', (0, .36, -.002), (.060, .12, .024), .008); [K.box('p', 'dwood', (0, -.27, -.046), (.09, .014, .012), .004) for _ in (0,)]
    [K.tube('p', 'ivory', [((i - 1.5) * .010, -.27, -.054), ((i - 1.5) * .007, .32, -.042)], .0018, 4) for i in range(4)]; [K.ball('p', 'gold', (s * .040, .33 + .03 * i, -.002), .011, 8) for s in (-1, 1) for i in range(2)]
@mdl
def qflask(K): K.lathe('p', 'ggreen', (0, -.09, 0), [(0, 0), (.055, .004), (.070, .04), (.060, .085), (.024, .115), (0, .115)], 22); K.lathe('p', 'glass', (0, -.095, 0), [(0, 0), (.062, .0), (.078, .042), (.068, .092), (.030, .125), (.026, .18), (.034, .186), (.034, .194), (0, .194)], 24) if 0 else K.lathe('p', 'copper', (0, .025, 0), [(.027, 0), (.027, .06), (.034, .066), (.034, .074), (.0, .074)], 16); K.lathe('p', 'cork' if 0 else 'coir', (0, .095, 0), [(0, 0), (.021, 0), (.024, .035), (0, .036)], 12); K.tube('p', 'copper', ring((0, -.045, 0), .071, 'y', 23), .005, 5)

# wild_kit.py: предметы, сокровища и механизмы «Дикой потасовки». Предмет висит на своей середине, механизм стоит на полу, метры
from mess_kit import *

g = 'p'; rs = np.random.default_rng(31)
C = lambda r, n=25, a0=0., a1=2 * pi: [(r * cos(t), r * sin(t)) for t in np.linspace(a0, a1, n)]
def pillow(K):
    K.at(); n = 13; V = []; F = []
    for s in (1, -1):
        b = len(V)
        for i in range(n):
            for j in range(n):
                u, v = i / (n - 1) * 2 - 1, j / (n - 1) * 2 - 1; q = 1 - .10 * (1 - u * u) if 0 else 1; e = 1 - .13 * (1 - abs(v) ** 2) * abs(u) ** 6; w = 1 - .13 * (1 - abs(u) ** 2) * abs(v) ** 6; V.append((u * .42 * e, s * .155 * ((1 - u ** 4) * (1 - v ** 4)) ** .5, v * .32 * w))
        F += [[b + i * n + j, b + i * n + j + 1, b + (i + 1) * n + j + 1, b + (i + 1) * n + j][::s] for i in range(n - 1) for j in range(n - 1)]
    K.put(g, 'w_quilt', V, F, True); K.tube(g, 'bonegold', [(u * .42 * (1 - .13 * (1 - v * v) * abs(u) ** 6), 0, v * .32 * (1 - .13 * (1 - u * u) * abs(v) ** 6)) for u, v in [(cos(t) / max(abs(cos(t)), abs(sin(t))), sin(t) / max(abs(cos(t)), abs(sin(t)))) for t in np.linspace(0, 2 * pi, 49)]], .014, 6)
    for x in (-1, 1):
        for z in (-1, 1): K.ball(g, 'bonegold', (x * .43, 0, z * .33), .032, 8); [K.tube(g, 'bonegold', [(x * .43, 0, z * .33), (x * (.47 + .02 * k), -.03 - .02 * k, z * (.40 - .03 * k)), (x * (.49 + .02 * k), -.10, z * (.42 - .04 * k))], .009, 5) for k in range(3)]
def mallet(K):   # молот силомера: рукоять вдоль X, боёк справа
    K.at(); K.tube(g, 'woodlight', [(-.72, 0, 0), (-.2, 0, 0), (.62, 0, 0)], [.040, .034, .042], 12); K.tube(g, 'dleat', [(-.70, 0, 0), (-.38, 0, 0)], .046, 12); K.ball(g, 'brass', (-.74, 0, 0), .052, 12)
    K.at((.60, -.27, 0)); K.lathe(g, 'n_red', (0, 0, 0), [(0, 0), (.185, 0), (.21, .03), (.19, .09), (.175, .27), (.19, .45), (.21, .51), (.185, .54), (0, .54)], 26); [K.lathe(g, 'bonegold', (0, y, 0), [(.19, 0), (.205, .012), (.205, .038), (.19, .05)], 26) for y in (.09, .40)]; [K.slab(g, 'n_cream', [(.075 * (1 if i % 2 == 0 else .45) * sin(i * pi / 5), .27 + .075 * (1 if i % 2 == 0 else .45) * cos(i * pi / 5)) for i in range(10)], s * .172 - .008, s * .172 + .012, .003) for s in (-1, 1)]; K.at()
def bat(K):   # весло или бита: доска с ручкой
    K.at(); K.tube(g, 'woodlight', [(-.60, 0, 0), (-.10, 0, 0), (.25, 0, 0), (.58, 0, 0)], [.030, .036, .062, .070], 14); K.tube(g, 'n_blue', [(-.58, 0, 0), (-.34, 0, 0)], .037, 12); K.ball(g, 'woodlight', (-.60, 0, 0), .046, 10).ball(g, 'woodlight', (.58, 0, 0), .070, 12); K.tube(g, 'n_red', [(.20, 0, 0), (.24, 0, 0)], .064, 14).tube(g, 'n_red', [(.30, 0, 0), (.34, 0, 0)], .070, 14)
def beach(K):
    K.at(); r = .42
    for i in range(6): t = np.linspace(i / 6 * 2 * pi, (i + 1) / 6 * 2 * pi, 5); h = np.linspace(-pi / 2, pi / 2, 13); V = [(r * cos(b) * cos(a), r * sin(b), r * cos(b) * sin(a)) for b in h for a in t]; K.put(g, ('cred', 'ccream', 'cblue', 'ccream', 'cyel', 'ccream')[i], V, [[k * 5 + j, (k + 1) * 5 + j, (k + 1) * 5 + j + 1, k * 5 + j + 1] for k in range(12) for j in range(4)], True)
    [K.ball(g, 'cred', (0, s * r, 0), (.05, .014, .05), 12) for s in (-1, 1)]
def snowb(K): K.at(); K.ball(g, 'qsnow', (0, 0, 0), .24, 14); [K.ball(g, 'qsnow', tuple(.15 * v / np.linalg.norm(v)), rs.uniform(.09, .13), 8) for v in rs.normal(0, 1, (7, 3))]
def fish(K):   # сельдь-богатырь: голова справа
    K.at(); X = np.linspace(-.42, .46, 12); pr = [.05, .075, .11, .14, .165, .175, .175, .165, .15, .125, .085, .02]; n = 14; V = [(x, p * sin(t) * 1.15, p * .62 * cos(t)) for x, p in zip(X, pr) for t in np.arange(n) / n * 2 * pi]; K.put(g, 'tin', V, [[i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j] for i in range(11) for j in range(n)], True)
    for q, z in (([(-.40, .0), (-.62, .20), (-.68, .17), (-.60, 0), (-.68, -.19), (-.62, -.22)], .012), ([(-.12, .17), (.02, .30), (.14, .27), (.18, .17)], .010), ([(-.10, -.16), (-.14, -.26), (.02, -.17)], .010)): K.slab(g, 'steel', q, -z, z, .004)
    for s in (-1, 1): K.ball(g, 'white', (.32, .05, s * .080), (.034, .034, .018), 10).ball(g, 'black', (.325, .05, s * .094), (.017, .017, .010), 8); K.at((.12, -.03, s * .105), 0, 0, 0); K.slab(g, 'steel', [(0, 0), (-.14, .05), (-.17, -.05)], -.008, .008, .003); K.at()
    K.tube(g, 'cpink', [(.44, -.02, -.03), (.465, -.005, 0), (.44, -.02, .03)], .014, 8)
def chair(K):
    K.at(); K.box(g, 'dwood', (0, 0, 0), (.50, .05, .48), .015); K.box(g, 'velvetr', (0, .045, 0), (.44, .06, .42), .028); [K.tube(g, 'dwood', [(x * .20, 0, z * .19), (x * .215, -.22, z * .205), (x * .23, -.44, z * .22)], [.030, .024, .030], 9) for x in (-1, 1) for z in (-1, 1)]; [K.tube(g, 'dwood', [(s * .20, 0, .21), (s * .205, .30, .235), (s * .19, .56, .27)], .026, 9) for s in (-1, 1)]; K.box(g, 'velvetr', (0, .34, .235), (.30, .30, .05), .022)
    K.tube(g, 'dwood', [(-.21, .55, .268), (-.10, .62, .28), (0, .60, .28), (.10, .62, .28), (.21, .55, .268)], .030, 9); K.ball(g, 'bonegold', (0, .645, .28), .034, 10); K.box(g, 'dwood', (0, -.26, 0), (.36, .03, .03), .008)
def candela(K):   # канделябр вдоль X, свечи справа
    K.at((0, 0, 0), 0, 0, -pi / 2); K.lathe(g, 'bonegold', (0, -.52, 0), [(0, 0), (.15, 0), (.16, .02), (.12, .05), (.04, .09), (.03, .16), (.055, .20), (.028, .26), (.026, .66), (.05, .70), (.03, .74), (.03, .84), (0, .85)], 18)
    for a in np.arange(4) / 4 * 2 * pi: K.tube(g, 'bonegold', [(.02 * cos(a), .20, .02 * sin(a)), (.14 * cos(a), .13, .14 * sin(a)), (.21 * cos(a), .22, .21 * sin(a)), (.21 * cos(a), .30, .21 * sin(a))], .017, 8).lathe(g, 'bonegold', (.21 * cos(a), .29, .21 * sin(a)), [(0, 0), (.055, .02), (.06, .03), (0, .03)], 12).lathe(g, 'wax', (.21 * cos(a), .31, .21 * sin(a)), [(0, 0), (.026, 0), (.024, .15), (0, .16)], 10)
    K.lathe(g, 'wax', (0, .32, 0), [(0, 0), (.03, 0), (.028, .18), (0, .19)], 10); K.at()
def cball(K): K.at(); K.ball(g, 'cast', (0, 0, 0), .24, 20); K.tube(g, 'steel', [(.24 * cos(t), .0, .24 * sin(t)) for t in np.linspace(0, 2 * pi, 25)], .008, 6)
def gift(K):   # подарок Хохотуна: взрывается конфетти
    K.at(); K.box(g, 'n_viol', (0, -.04, 0), (.50, .42, .50), .02).box(g, 'n_pink', (0, .19, 0), (.55, .10, .55), .018); [K.box(g, 'bonegold', (0, .0, 0), z, .004) for z in ((.558, .50, .09), (.09, .50, .558))]
    for s in (-1, 1): K.tube(g, 'bonegold', [(0, .25, 0), (s * .12, .40, .02), (s * .24, .38, 0), (s * .18, .27, -.02), (0, .25, 0)], .024, 8)
    [K.ball(g, 'black', (x, .04, -.262), (.026, .040, .010), 9) for x in (-.09, .09)]; K.tube(g, 'black', [(-.11, -.08, -.258), (-.05, -.12, -.262), (.05, -.12, -.262), (.11, -.08, -.258)], .010, 6)
# ---------- сокровища
def coins(K):
    K.at(); K.ball(g, 'sackc', (0, -.04, 0), (.19, .19, .17), 16).lathe(g, 'sackc', (0, .10, 0), [(.10, 0), (.055, .06), (.10, .15), (.085, .15), (.03, .07)], 14); K.tube(g, 'coir', [(.064 * cos(t), .165, .064 * sin(t)) for t in np.linspace(0, 2 * pi, 15)], .015, 7); K.lathe(g, 'gold', (0, .20, 0), [(0, 0), (.055, 0), (.055, .02), (0, .02)], 14)
    for i, (x, y, r) in enumerate(((.05, .24, .5), (-.04, .235, -.4))): K.at((x, y, .01), i, r, .5); K.lathe(g, 'gold', (0, 0, 0), [(0, 0), (.05, 0), (.052, .008), (.05, .016), (0, .016)], 14)
    K.at((0, -.03, -.166), 0, -pi / 2, 0); K.lathe(g, 'bonegold', (0, 0, 0), [(0, 0), (.075, 0), (.075, .010), (.06, .014), (0, .014)], 18); K.at()
def crown(K):
    K.at(); K.lathe(g, 'gold', (0, -.12, 0), [(.19, 0), (.21, .01), (.21, .06), (.20, .07), (.19, .07)], 28); n = 8; t = np.linspace(0, 2 * pi, n * 4 + 1); V = []
    for a in t: h = .10 + .13 * abs(cos(a * n / 2)) ** 1.6; V += [(.198 * cos(a), -.055, .198 * sin(a)), ((.198 + .03) * cos(a), -.055 + h, (.198 + .03) * sin(a))]
    F = [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(len(t) - 1)]; K.put(g, 'gold', V, F, False).put(g, 'gold', V, [f[::-1] for f in F], False); [K.ball(g, ('jgreen', 'n_red', 'jblue', 'n_red')[i % 4], (.212 * cos(a), -.085, .212 * sin(a)), .024, 9).ball(g, 'ivory', (.232 * cos(a), .185, .232 * sin(a)), .026, 9) for i, a in enumerate(np.arange(n) / n * 2 * pi)]; K.ball(g, 'velvetr', (0, -.03, 0), (.175, .11, .175), 16)
def gem(K):
    K.at(); n = 8; R = [(.0, -.24), (.20, .02), (.21, .06), (.13, .15), (0, .152)]; K.lathe(g, 'mirg', (0, 0, 0), R, n, False); K.lathe(g, 'gblue', (0, 0, 0), [(a * 1.002, b * 1.002) for a, b in R], n, False)
def idol(K):   # каменно-золотой Хохотун, тяжёлый
    K.at(); K.box(g, 'basalt', (0, -.42, 0), (.56, .16, .50), .03); K.lathe(g, 'gold', (0, -.34, 0), [(0, 0), (.20, 0), (.24, .08), (.25, .22), (.20, .36), (.12, .42), (0, .42)], 20); K.ball(g, 'gold', (0, .20, 0), (.21, .20, .19), 20).ball(g, 'n_red', (0, .18, -.19), .045, 12)
    [K.ball(g, 'jgreen', (s * .08, .24, -.165), (.034, .042, .02), 10).tube(g, 'gold', [(s * .20, -.05, 0), (s * .33, .02, -.05), (s * .30, .14, -.10)], .045, 9).ball(g, 'bonegold', (s * .24, .28, .02), (.10, .10, .09), 12) for s in (-1, 1)]; K.tube(g, 'dark', [(-.11, .13, -.16), (-.05, .08, -.185), (.05, .08, -.185), (.11, .13, -.16)], .014, 7); K.lathe(g, 'gold', (0, .36, 0), [(.12, 0), (.14, .02), (.02, .20), (0, .21)], 16); K.ball(g, 'jgreen', (0, .57, 0), .04, 10)
def chest(K):
    K.at(); K.box(g, 'beam', (0, -.10, 0), (.78, .36, .50), .015); K.at((0, .08, 0), pi / 2, 0, 0); q = [(.25 * cos(t), .20 * sin(t)) for t in np.linspace(0, pi, 13)]; K.slab(g, 'beam', q, -.39, .39, .01); [K.slab(g, 'bonegold', [(a * 1.05, b * 1.06) for a, b in q], x - .035, x + .035, .004) for x in (-.36, -.12, .12, .36)]; K.at(); [K.box(g, 'bonegold', (x, -.10, 0), (.07, .37, .525), .006) for x in (-.36, -.12, .12, .36)]; K.box(g, 'bonegold', (0, .075, 0), (.80, .035, .52), .006); K.box(g, 'gold', (0, .04, -.262), (.13, .15, .03), .01).box(g, 'black', (0, .03, -.279), (.022, .05, .004), .001); [K.tube(g, 'cast', [(s * .39, -.02, -.09), (s * .45, -.06, -.06), (s * .45, -.06, .06), (s * .39, -.02, .09)], .014, 7) for s in (-1, 1)]
# ---------- большие вещи
def chaos(K, r=.85):   # мяч хаоса: лоскутный, с рожей хозяина
    K.at(); n = 8
    for i in range(n): t = np.linspace(i / n * 2 * pi, (i + 1) / n * 2 * pi, 5); h = np.linspace(-pi / 2, pi / 2, 17); V = [(r * cos(b) * cos(a), r * sin(b), r * cos(b) * sin(a)) for b in h for a in t]; K.put(g, ('cred', 'ccream')[i % 2], V, [[k * 5 + j, (k + 1) * 5 + j, (k + 1) * 5 + j + 1, k * 5 + j + 1] for k in range(16) for j in range(4)], True)
    K.lathe(g, 'cblue', (0, -.17, 0), [(r * .978, 0), (r * 1.012, .02), (r * 1.018, .17), (r * 1.012, .32), (r * .978, .34)], 48)
    for a in np.arange(10) / 10 * 2 * pi: K.at((r * 1.018 * cos(a), 0, r * 1.018 * sin(a)), pi / 2 - a, 0, 0); K.slab(g, 'bonegold', [(.10 * (1 if i % 2 == 0 else .45) * sin(i * pi / 5), .10 * (1 if i % 2 == 0 else .45) * cos(i * pi / 5)) for i in range(10)], -.012, .016, .004)
    K.at(); [K.ball(g, 'bonegold', (0, s * r, 0), (.13, .035, .13), 16) for s in (-1, 1)]
def goal(K, w=3.4, h=2.1):   # ворота: полосатая дуга, сетка, шляпа наверху. Открыты на -Z
    K.at(); P = [(-w / 2, 0, 0), (-w / 2, h * .62, 0)] + [(w / 2 * cos(t), h * .62 + h * .38 * sin(t), 0) for t in np.linspace(pi, 0, 15)][1:-1] + [(w / 2, h * .62, 0), (w / 2, 0, 0)]; P = np.array(P); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; at_ = lambda u: tuple(np.interp(u, d, P[:, i]) for i in range(3)); L_ = d[-1]; n = 22
    for i in range(n): K.tube(g, 'n_cream' if i % 2 else 'n_red', [at_(L_ * (i + k / 3) / n) for k in range(4)], .10, 12, False)
    [K.lathe(g, 'cast', (s * w / 2, 0, 0), [(0, 0), (.22, 0), (.24, .03), (.20, .10), (.12, .14), (.11, .22)], 18).ball(g, 'bonegold', (s * w / 2, .24, 0), (.13, .05, .13), 14) for s in (-1, 1)]
    dp = 1.1; back = lambda u: (at_(u)[0] * .86, at_(u)[1] * .80, dp); U = np.linspace(0, L_, 19)
    [K.tube(g, 'coir', [at_(u), tuple((np.array(at_(u)) + back(u)) / 2 + [0, -.04, 0]), back(u)], .010, 5) for u in U]; [K.tube(g, 'coir', [tuple(np.array(at_(u)) * (1 - f) + np.array(back(u)) * f) for u in np.linspace(0, L_, 25)], .010, 5) for f in (.33, .66, 1.)]
    [K.tube(g, 'coir', [(x, 0, dp), (x, .80 * (h * .62 + h * .38 * max(0, 1 - (x / (w * .43)) ** 2) ** .5), dp)], .010, 5) for x in np.linspace(-w * .40, w * .40, 11)]; [K.tube(g, 'coir', [(-w * .43 * min(1, (1 - max(0, (y / .8 - h * .62) / (h * .38)) ** 2)) ** .5, y, dp), (w * .43 * min(1, (1 - max(0, (y / .8 - h * .62) / (h * .38)) ** 2)) ** .5, y, dp)], .010, 5) for y in np.arange(.2, h * .76, .24)]
    K.at((0, h + .06, 0)); K.lathe(g, 'n_viol', (0, 0, 0), [(0, 0), (.42, 0), (.44, .02), (.42, .05), (.25, .06), (.23, .42), (.24, .46), (0, .47)], 24); K.lathe(g, 'bonegold', (0, .06, 0), [(.25, 0), (.258, .01), (.254, .08), (.245, .09)], 24); K.at()
def bank(K):   # тележка-копилка: сюда носят сокровища
    K.at(); [K.box(g, 'n_red' if s > 0 else 'n_red', (0, .52, s * .52), (1.60, .52, .07), .02) for s in (-1, 1)]; [K.box(g, 'n_red', (s * .77, .52, 0), (.07, .52, 1.0), .02) for s in (-1, 1)]; K.box(g, 'beam', (0, .30, 0), (1.52, .08, 1.0), .015); [K.box(g, 'bonegold', (0, y, s * .53), (1.66, .06, .09), .012) for s in (-1, 1) for y in (.28, .79)]; [K.box(g, 'bonegold', (s * .80, y, 0), (.09, .06, 1.12), .012) for s in (-1, 1) for y in (.28, .79)]
    for x in (-.52, .52):
        for s in (-1, 1): K.at((x, .24, s * .62), 0, pi / 2, 0); K.lathe(g, 'cast', (0, -.04, 0), [(0, 0), (.20, 0), (.24, .015), (.24, .065), (.20, .08), (0, .08)], 22).lathe(g, 'bonegold', (0, -.055, 0), [(0, 0), (.07, 0), (.08, .11), (0, .11)], 12)
    K.at(); K.lathe(g, 'gold', (0, .34, 0), [(.46, 0), (.40, .14), (.22, .26), (0, .28)], 14); r = np.random.default_rng(3)
    for _ in range(34): a, q = r.uniform(0, 6.28), r.uniform(.05, .62); K.at((q * cos(a) * 1.02, .62 - .26 * q, q * sin(a) * .66), r.uniform(0, 6), r.uniform(-.6, .6), r.uniform(-.6, .6)); K.lathe(g, 'gold', (0, 0, 0), [(0, 0), (.075, 0), (.078, .01), (.075, .02), (0, .02)], 12)
    K.at()
# ---------- механизмы карт
def plat(K, m='f_cor', rim='f_haz', w=2.4, d=2.4):   # железная площадка
    K.at(); K.box(g, m, (0, -.04, 0), (w - .16, .08, d - .16), .008); [K.box(g, rim, (s * (w / 2 - .05), -.06, 0), (.10, .14, d), .010).box(g, rim, (0, -.06, s * (d / 2 - .05)), (w - .2, .14, .10), .010) for s in (-1, 1)]; [K.box(g, 'cast', (x, -.14, 0), (.10, .10, d - .2), .008) for x in (-w * .3, 0, w * .3)]; bolts(K, 'steel', [(sx * (w / 2 - .05), .012, sz * (d / 2 - .05)) for sx in (-1, 1) for sz in (-1, 1)], .026)
def tilew(K, m='wood', b='dwood'):   # щит пола 2 на 2, проваливается
    K.at(); [K.box(g, m, (-.875 + i * .25, -.04, 0), (.243, .075, 1.98), .010) for i in range(8)]; [K.box(g, b, (0, -.115, z), (1.96, .08, .12), .01) for z in (-.8, 0, .8)]; bolts(K, 'cast', [(-.875 + i * .25, .0, z) for i in range(8) for z in (-.8, .8)], .013)
def grate(K): plat(K, 'f_cor', 'rusty', 2., 2.)
def chand(K):   # люстра: подвес сверху в нуле, чаша внизу на -1.4
    K.at(); K.tube(g, 'bonegold', [(0, 0, 0), (0, -.7, 0)], .018, 8); K.lathe(g, 'bonegold', (0, -1.42, 0), [(0, 0), (.05, .02), (.16, .12), (.20, .20), (.07, .30), (.05, .44), (.11, .52), (.04, .62), (.03, .74), (0, .75)], 20); hoop(K, 'bonegold', (0, -1.18, 0), .86, .028, 'y', 32)
    for i, a in enumerate(np.arange(12) / 12 * 2 * pi): c, s = cos(a), sin(a); K.tube(g, 'bonegold', [(.12 * c, -1.24, .12 * s), (.5 * c, -1.34, .5 * s), (.86 * c, -1.18, .86 * s)], .016, 7).lathe(g, 'bonegold', (.86 * c, -1.17, .86 * s), [(0, 0), (.07, .02), (.075, .03), (0, .03)], 12).lathe(g, 'wax', (.86 * c, -1.15, .86 * s), [(0, 0), (.028, 0), (.026, .17), (0, .18)], 9).ball(g, 'bulb', (.86 * c, -.94, .86 * s), (.022, .045, .022), 8); [K.ball(g, 'crystal', (r_ * c, y, r_ * s), (.022, .038, .022), 6) for r_, y in ((.86, -1.27), (.62, -1.40), (.40, -1.38))]
    [K.tube(g, 'bonegold', [(0, -.62, 0), (.86 * cos(a), -1.17, .86 * sin(a))], .008, 5) for a in np.arange(6) / 6 * 2 * pi]
def disc(K, r=3.2):   # карусельный круг
    K.at(); n = 24
    K.at((0, 0, 0), 0, -pi / 2, 0)
    for i in range(n): a, b = i / n * 2 * pi, (i + 1) / n * 2 * pi; K.slab(g, ('n_red', 'n_cream', 'n_blue', 'n_cream')[i % 4], [(.5 * cos(a), .5 * sin(a)), ((r - .12) * cos(a), (r - .12) * sin(a)), ((r - .12) * cos((a + b) / 2), (r - .12) * sin((a + b) / 2)), ((r - .12) * cos(b), (r - .12) * sin(b)), (.5 * cos(b), .5 * sin(b))], -.10, 0, .003)
    K.at(); hoop(K, 'bonegold', (0, -.05, 0), r - .06, .075, 'y', 56); K.lathe(g, 'bonegold', (0, -.05, 0), [(.0, 0), (.55, 0), (.55, .06), (.45, .09), (.18, .16), (0, .18)], 28).lathe(g, 'cast', (0, -.55, 0), [(0, 0), (.5, 0), (.9, .42), (0, .42)], 24); [K.ball(g, 'bulb', ((r + .005) * cos(a), -.08, (r + .005) * sin(a)), .035, 7) for a in np.arange(28) / 28 * 2 * pi]
def bopper(K, h=2.3):   # надувной клоун-неваляшка, ось качания в нуле
    K.at(); K.lathe(g, 'cred', (0, 0, 0), [(0, 0), (.42, .02), (.58, .14), (.60, .32), (.52, .55)], 28).lathe(g, 'ccream', (0, .55, 0), [(.52, 0), (.44, .30), (.38, .62), (.36, .75)], 28).ball(g, 'white', (0, h * .76, 0), (.40, .42, .38), 24).ball(g, 'cred', (0, h * .74, -.40), .10, 14); [K.ball(g, 'cred', (s * .36, h * .84, .04), (.17, .17, .16), 14).ball(g, 'black', (s * .14, h * .82, -.345), (.045, .075, .02), 10).ball(g, 'cpink', (s * .22, h * .70, -.31), (.07, .05, .03), 10) for s in (-1, 1)]
    K.tube(g, 'cred', [(-.17, h * .67, -.32), (-.08, h * .615, -.37), (.08, h * .615, -.37), (.17, h * .67, -.32)], .024, 8); K.lathe(g, 'cblue', (0, h * .91, 0), [(.28, 0), (.30, .02), (.16, .25), (.02, .48), (0, .49)], 20); K.ball(g, 'bonegold', (0, h * .91 + .50, 0), .07, 12); [K.ball(g, 'bonegold', (0, y, -z), .055, 10) for y, z in ((.72, .485), (.95, .435), (1.18, .385))]
def glove(K):   # боксёрская перчатка на пружине, бьёт в -Z, стена в нуле
    K.at((0, 0, 0), 0, -pi / 2, 0); K.lathe(g, 'cast', (0, -.02, 0), [(0, 0), (.32, 0), (.34, .02), (.30, .09), (0, .10)], 22); K.at(); K.ball(g, 'cred', (0, 0, -.78), (.30, .27, .34), 22).ball(g, 'cred', (.24, .06, -.70), (.12, .11, .20), 14); K.at((0, 0, -.44), 0, -pi / 2, 0); K.lathe(g, 'ccream', (0, -.05, 0), [(.0, 0), (.19, 0), (.21, .02), (.21, .13), (.19, .15), (0, .15)], 20); K.at()
def tramp(K, r=1.05):   # батут
    K.at(); hoop(K, 'cblue', (0, .30, 0), r, .085, 'y', 36); K.lathe(g, 'rubber', (0, .27, 0), [(0, 0), (r * .84, .02), (r * .84, .035), (0, .02)], 32); [K.tube(g, 'steel', [(r * .84 * cos(a), .30, r * .84 * sin(a)), (r * .96 * cos(a), .30, r * .96 * sin(a))], .014, 5) for a in np.arange(28) / 28 * 2 * pi]; [K.tube(g, 'cast', [(r * cos(a), .28, r * sin(a)), (r * 1.04 * cos(a), 0, r * 1.04 * sin(a))], .04, 8).ball(g, 'rubber', (r * 1.04 * cos(a), .02, r * 1.04 * sin(a)), .055, 8) for a in np.arange(6) / 6 * 2 * pi]; K.lathe(g, 'cred', (0, .312, 0), [(r * .30, 0), (r * .38, .004)], 28).lathe(g, 'bonegold', (0, .312, 0), [(0, .0), (r * .14, .004)], 20)
def stairs(K, n=8, w=1.8, up=2.4, l=3.2):   # подвижная лестница: низ в нуле, вверх на +X
    K.at(); [K.box(g, 'dwood', (l * (i + .5) / n, up * (i + 1) / n - .05, 0), (l / n + .05, .07, w - .1), .012).box(g, 'wood', (l * i / n + .03, up * (i + .5) / n, 0), (.03, up / n, w - .16), .004).box(g, 'carpet', (l * (i + .5) / n, up * (i + 1) / n - .010, 0), (l / n + .055, .016, w * .5), .004) for i in range(n)]
    K.at(); [K.slab(g, 'dwood', [(0, -.12), (.32, -.12), (l, up - .30), (l, up + .02), (l - .1, up + .02), (0, .18)], s * w / 2 - .04, s * w / 2 + .04, .008) for s in (-1, 1)]
def mast(K, l=5.6):   # гик: балка с парусом, вращается вокруг нуля, вдоль X
    K.at(); K.tube(g, 'woodlight', [(-.5, 0, 0), (l * .5, 0, 0), (l, 0, 0)], [.13, .14, .09], 14); [K.tube(g, 'coir', [(x + dx, .142 * cos(t), .142 * sin(t)) for t in np.linspace(0, 2 * pi, 13)], .02, 6) for x in (.2, 1.6, 3.2, 4.8) for dx in (-.04, 0, .04)]; K.tube(g, 'cast', [(0, -.22, 0), (0, .22, 0)], .24, 16); n = 11
    V = [(.5 + (l - .9) * u, .16 + .34 * sin(pi * u) * (.5 + .5 * (i % 2)), (i - 1) * .16) for u in np.linspace(0, 1, n) for i in range(3)]; F = [[a * 3 + b, (a + 1) * 3 + b, (a + 1) * 3 + b + 1, a * 3 + b + 1] for a in range(n - 1) for b in range(2)]; K.put(g, 'sail', V, F, True, ref='keep').put(g, 'sail', V, [f[::-1] for f in F], True, ref='keep')
def gsnow(K, r=1.1):   # снежный ком-великан
    K.at(); K.ball(g, 'qsnow', (0, 0, 0), r, 22); [K.ball(g, 'qsnow', tuple(r * .68 * v / np.linalg.norm(v)), rs.uniform(.40, .46), 12) for v in rs.normal(0, 1, (22, 3))]; [K.tube(g, 'bark', [tuple(r * .8 * v), tuple(r * 1.25 * v), tuple(r * 1.35 * v + [.1, .12, 0])], [.04, .02, .01], 6) for v in (lambda q: q / np.linalg.norm(q, axis=1)[:, None])(rs.normal(0, 1, (4, 3)))]
def berg(K, r=1.7):   # плавучая льдина
    q = np.random.default_rng(8); n = 11; rr = r * q.uniform(.86, 1.08, n); t = np.arange(n) / n * 2 * pi; V = []; prof = [(0, .0), (.93, .0), (1., -.07), (.86, -.45), (.45, -1.0), (0, -1.2)]
    for a, b in prof: V += [(a * rr[j] * cos(t[j]), b, a * rr[j] * sin(t[j])) for j in range(n)]
    F = [[k * n + j, (k + 1) * n + j, (k + 1) * n + (j + 1) % n, k * n + (j + 1) % n] for k in range(len(prof) - 1) for j in range(n)]; F = [f[::-1] for f in F]; K.at(); K.put(g, 'm4top', V, F[:2 * n], True, ref='keep').put(g, 'm4ice', V, F[2 * n:], False, ref='keep')
def icic(K):   # глыба, падающая с карниза
    K.at(); K.lathe(g, 'm4ice', (0, -1.0, 0), [(0, 0), (.13, .35), (.28, .85), (.40, 1.15), (0, 1.2)], 7, False); [K.lathe(g, 'm4ice', (x, y, z), [(0, 0), (.09, .3), (.16, .6), (0, .62)], 6, False) for x, y, z in ((.28, -.45, .06), (-.24, -.40, -.12), (.02, -.38, .27))]
def hook(K, l=4.0):   # кран: цепь сверху в нуле, груз внизу
    K.at(); [hoop(K, 'cast', (0, -.09 - i * .15, 0), .06, .018, 'x' if i % 2 else 'z', 10) for i in range(int((l - .8) / .15))]; K.ball(g, 'cast', (0, -l + .15, 0), .56, 22); K.lathe(g, 'cast', (0, -l + .62, 0), [(.20, 0), (.16, .10), (.06, .16), (0, .17)], 16); [K.at((0, -l + .15, 0), a, 0, pi / 2) and None or K.lathe(g, 'steel', (0, .50, 0), [(.12, 0), (.10, .08), (0, .24)], 10) for a in np.arange(6) / 6 * 2 * pi]; K.at()
def shelfd(K, w=2.0, h=2.6):   # книжный шкаф-дверь, ось слева в нуле
    K.at(); [K.box(g, 'dwood', (x, h / 2, 0), (.09, h, .42), .012) for x in (.045, w - .045)]; [K.box(g, 'dwood', (w / 2, y, 0), (w - .1, .07, .40), .008) for y in (.06, .66, 1.26, 1.86, h - .04)]; K.box(g, 'wood', (w / 2, h / 2, .02), (w - .1, h - .1, .04), .004); r = np.random.default_rng(6)
    for y in (.10, .70, 1.30, 1.90):
        for s in (-1, 1):
            x = .12
            while x < w - .2: t = r.uniform(.045, .10); hh = r.uniform(.30, .47); K.box(g, str(r.choice(['n_red', 'n_blue', 'teal', 'w_plum', 'bonegold', 'n_viol', 'dleat'])), (x + t / 2, y + hh / 2, s * .115), (t - .008, hh, .15), .006); x += t + (.10 if r.random() < .12 else 0)
def ringz(K):   # помост «Царя горы» на 3.2 м в ширину
    K.at(); K.lathe(g, 'n_viol', (0, 0, 0), [(0, .0), (0, .10), (1.42, .10), (1.42, .0)], 48); K.lathe(g, 'bonegold', (0, 0, 0), [(1.40, .10), (1.45, .13), (1.56, .10), (1.60, 0)], 48); K.at((0, .104, 0), 0, -pi / 2, 0); [K.slab(g, 'gold', q, 0, .012, .003) for q in ([(-.62, -.40), (-.62, -.10), (.62, -.10), (.62, -.40)], [(-.62, -.10), (-.80, .34), (-.24, -.10)], [(-.32, -.10), (0, .54), (.32, -.10)], [(.24, -.10), (.80, .34), (.62, -.10)])]; K.at()
def icep(K):   # плита льда 2 на 2, край колотый
    q = np.random.default_rng(4); P = [(x + q.uniform(-.05, .03) * np.sign(x), z + q.uniform(-.05, .03) * np.sign(z)) for x, z in ((-1, -1), (-.3, -1), (.4, -1), (1, -1), (1, -.2), (1, .5), (1, 1), (.3, 1), (-.4, 1), (-1, 1), (-1, .3), (-1, -.4))]; n = 12; V = [(0, 0, 0)]
    for f, y in ((.93, 0), (1., -.05), (.97, -.30), (.6, -.42)): V += [(x * f, y, z * f) for x, z in P]
    K.at(); K.put(g, 'm4ice', V, [[0, 1 + (j + 1) % n, 1 + j] for j in range(n)], False, ref='keep').put(g, 'm4top', V, [[1 + j, 1 + (j + 1) % n, 1 + n + (j + 1) % n, 1 + n + j] for j in range(n)], False, ref='keep').put(g, 'm4ice', V, [[1 + k * n + j, 1 + k * n + (j + 1) % n, 1 + (k + 1) * n + (j + 1) % n, 1 + (k + 1) * n + j] for k in (1, 2) for j in range(n)], False, ref='keep')
def gond(K, w=2.4):   # площадка колеса обозрения с дугой и бортиком
    K.at(); [K.box(g, 'floorwood', (-w / 2 + .15 + i * .30, -.04, 0), (.29, .08, w - .1), .008) for i in range(8)]; K.box(g, 'n_blue', (0, -.16, 0), (w, .18, w), .05); [K.box(g, 'bonegold', (0, -.03, s * (w / 2 - .03)), (w + .06, .10, .10), .02).box(g, 'bonegold', (s * (w / 2 - .03), -.03, 0), (.10, .10, w), .02).tube(g, 'n_red', [(s * (w / 2 - .06), 0, 0), (s * (w / 2 - .06), 1.9, 0), (s * .7, 2.5, 0), (0, 2.65, 0)], .055, 8) for s in (-1, 1)]; K.lathe(g, 'n_red', (0, 2.45, 0), [(1.25, 0), (1.28, .05), (.6, .42), (0, .55)], 20, False); [K.ball(g, 'bulb', (1.27 * cos(u), 2.47, 1.27 * sin(u)), .045, 7) for u in np.arange(12) / 12 * 2 * pi]
def rimw(K, r=4.):   # обод колеса обозрения, ось вдоль X
    K.at(); G = lambda x, r_, n: [(x, r_ * cos(t), r_ * sin(t)) for t in np.linspace(0, 2 * pi, n)]
    for s in (-1, 1): K.tube(g, 'n_red', G(s * 1.45, r, 49), .075, 8).tube(g, 'n_cream', G(s * 1.45, r * .55, 37), .05, 7); [K.tube(g, 'n_cream' if i % 2 else 'n_red', [(s * 1.75, 0, 0), (s * 1.45, r * cos(t), r * sin(t))], .045, 6) for i, t in enumerate(np.arange(12) / 12 * 2 * pi)]; [K.ball(g, 'bulb', (s * 1.53, r * cos(t), r * sin(t)), .075, 7) for t in np.arange(24) / 24 * 2 * pi]; K.at((s * 1.75, 0, 0), 0, 0, s * pi / 2); K.lathe(g, 'bonegold', (0, 0, 0), [(.42, 0), (.40, .1), (.15, .28), (0, .3)], 18); K.at()
    K.tube(g, 'cast', [(-2.2, 0, 0), (2.2, 0, 0)], .14, 10); [K.tube(g, 'cast', [(-1.45, r * cos(t), r * sin(t)), (1.45, r * cos(t), r * sin(t))], .05, 7) for t in np.arange(6) / 6 * 2 * pi]
# ---------- «Новогодний переполох»
def swall(K):   # стенка из снежных кирпичей, стоит на полу
    r = np.random.default_rng(12); K.at()
    for j in range(4):
        n = 4; [K.box(g, 'qsnow', (-.95 + (i + .5 + (.25 if j % 2 else 0)) * 1.9 / (n + .25), .14 + j * .28, r.uniform(-.02, .02)), (1.9 / (n + .25) - .012, .272, .46), .06) for i in range(n)]
    [K.box(g, 'm4top', (-.95 + (i + .5) * .475, 1.20, 0), (.34, .20, .42), .07) for i in range(4)]
def rocket(K, m='cred', t='ccream', r=.055, l=.34, nose='bonegold', fins=3):   # летит вдоль -Z
    K.at((0, 0, 0), 0, -pi / 2, 0); K.lathe(g, m, (0, -l * .5, 0), [(0, 0), (r * .8, 0), (r, .02), (r, l * .72)], 18); K.lathe(g, nose, (0, l * .22, 0), [(r * 1.18, 0), (r * 1.1, .02), (r * .6, l * .20), (0, l * .34)], 18); [K.lathe(g, t, (0, -l * .5 + l * q, 0), [(r * 1.01, 0), (r * 1.03, .006), (r * 1.03, .024), (r * 1.01, .03)], 18) for q in (.12, .34, .56)]
    for i in range(fins): a = i * 2 * pi / fins; K.at((0, 0, 0), 0, -pi / 2, 0); K.tube(g, nose, [(r * cos(a), -l * .28, r * sin(a)), (r * 2.1 * cos(a), -l * .52, r * 2.1 * sin(a)), (r * cos(a), -l * .48, r * sin(a))], r * .16, 6)
    K.at(); K.tube(g, 'woodlight', [(r * 1.1, 0, -l * .1), (r * 1.1, 0, l * 1.5)], r * .13, 6)
def rk1(K): rocket(K)
def rk2(K): rocket(K, 'n_viol', 'bonegold', .06, .36, 'n_pink'); K.at(); [K.ball(g, 'white', (s * .034, .035, -.13), .024, 9).ball(g, 'black', (s * .036, .038, -.150), .012, 7) for s in (-1, 1)]   # самонаводящаяся смотрит, куда летит
def rk3(K): K.at(); rocket(K, 'cblue', 'ccream', .075, .26, 'cred', 4); K.at(); [K.lathe(g, 'rubber', (0, -.012, 0), [(0, 0), (.10, 0), (.115, .012), (.10, .024), (0, .024)], 20)]
def rk4(K): rocket(K, 'n_blue', 'bonegold', .19, 1.15, 'n_red', 4)
def petard(K):   # связка петард
    K.at(); [K.at((x, 0, z), 0, 0, 0) and K.lathe(g, m, (0, -.13, 0), [(0, 0), (.042, 0), (.046, .01), (.046, .25), (.040, .26), (0, .26)], 14).lathe(g, 'bonegold', (0, -.05, 0), [(.0465, 0), (.049, .01), (.049, .05), (.0465, .06)], 14) for x, z, m in ((-.048, -.03, 'n_red'), (.048, -.03, 'n_blue'), (0, .053, 'n_teal'))]; K.at(); K.tube(g, 'coir', [(0, .13, 0), (.02, .19, .01), (-.01, .23, .03), (.03, .27, .02)], .009, 6).ball(g, 'bulb', (.03, .28, .02), .022, 8)
def fount(K):   # фонтан искр: конус на блюдце, стоит на полу
    K.at(); K.lathe(g, 'cast', (0, 0, 0), [(0, 0), (.24, 0), (.26, .02), (.24, .04), (0, .04)], 24); [K.lathe(g, m, (0, y, 0), [(a, 0), (b, h)], 24) for m, y, a, b, h in (('n_viol', .04, .19, .145, .13), ('bonegold', .17, .150, .135, .04), ('n_red', .21, .132, .085, .13), ('bonegold', .34, .088, .072, .04), ('n_teal', .38, .070, .035, .09))]; K.ball(g, 'bulb', (0, .48, 0), .03, 8)
def salvo(K):   # короб с двенадцатью стволами, стоит на полу
    K.at(); K.box(g, 'n_red', (0, .17, 0), (.62, .34, .48), .02); [K.box(g, 'bonegold', (0, y, 0), (.64, .035, .50), .01) for y in (.03, .32)]; [K.lathe(g, 'n_cream', (-.21 + i * .14, .30, -.14 + j * .14), [(.050, 0), (.050, .10), (.036, .10), (.036, .02)], 14).ball(g, ('n_blue', 'cred', 'n_teal')[(i + j) % 3], (-.21 + i * .14, .385, -.14 + j * .14), .034, 8) for i in range(4) for j in range(3)]
    K.at((0, .17, .241)); K.slab(g, 'bonegold', [(.11 * (1 if i % 2 == 0 else .45) * sin(i * pi / 5), .11 * (1 if i % 2 == 0 else .45) * cos(i * pi / 5)) for i in range(10)], 0, .012, .003); K.at()
def presentz(K, m, r, z):   # подарок с бантом, на своей середине
    K.at(); h = z * .92; K.box(g, m, (0, 0, 0), (z, h, z), z * .05); K.box(g, m, (0, h * .40, 0), (z * 1.06, h * .24, z * 1.06), z * .04); K.box(g, r, (0, 0, 0), (z * 1.012, h * 1.01, z * .17), .004).box(g, r, (0, 0, 0), (z * .17, h * 1.01, z * 1.012), .004); K.box(g, r, (0, h * .40, 0), (z * 1.072, h * .25, z * .18), .004).box(g, r, (0, h * .40, 0), (z * .18, h * .25, z * 1.072), .004)
    for s in (-1, 1): K.tube(g, r, [(0, h * .52, 0), (s * z * .16, h * .80, z * .05), (s * z * .36, h * .74, 0), (s * z * .22, h * .56, -z * .04), (0, h * .53, 0)], z * .055, 9); K.tube(g, r, [(0, h * .53, 0), (s * z * .20, h * .56, z * .28), (s * z * .26, h * .50, z * .46)], z * .035, 7)
    K.ball(g, r, (0, h * .56, 0), z * .08, 12)
def pres(K): presentz(K, 'cblue', 'ccream', .46)
def pres2(K): presentz(K, 'cred', 'bonegold', .46)
def presb(K): presentz(K, 'w_plum', 'bonegold', .95)
def presg(K): presentz(K, 'gold', 'cred', .50); K.at(); [K.ball(g, 'bulb', (x * .22, y * .20, z * .22), .024, 7) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
def ornament(K, m, k=0):   # ёлочный шар: пояс, крышечка, петля
    r = .20; K.at(); K.ball(g, m, (0, 0, 0), r, 26); K.lathe(g, 'bonegold', (0, r * .93, 0), [(.062, 0), (.066, .01), (.058, .05), (0, .055)], 16); K.tube(g, 'bonegold', [(.028 * cos(t), r + .075 + .028 * sin(t), 0) for t in np.linspace(0, 2 * pi, 13)], .007, 6)
    if k == 0: [K.lathe(g, 'bonegold', (0, y, 0), [((r * r - y * y) ** .5 * 1.004, -.008), ((r * r - y * y) ** .5 * 1.03, 0), ((r * r - y * y) ** .5 * 1.004, .008)], 36) for y in (-.05, .05)]
    elif k == 1: [K.ball(g, 'ccream', tuple(r * .98 * np.array((cos(a) * cos(b), sin(b), sin(a) * cos(b)))), .024, 7) for i in range(10) for a, b in ((i * 2 * pi / 10, .35 * (-1) ** i),)]
    else: [K.tube(g, 'cred', [tuple(r * 1.005 * np.array((cos(a + t * .9) * cos(t), sin(t), sin(a + t * .9) * cos(t)))) for t in np.linspace(-1.35, 1.35, 13)], .009, 5) for a in np.arange(6) / 6 * 2 * pi]
def orn1(K): ornament(K, 'cred', 0)
def orn2(K): ornament(K, 'cblue', 1)
def orn3(K): ornament(K, 'cyel', 2)
def orng(K):   # золотая звезда, редкая
    K.at(); P = lambda r: [(r * (1 if i % 2 == 0 else .44) * sin(i * pi / 5), r * (1 if i % 2 == 0 else .44) * cos(i * pi / 5)) for i in range(10)]; K.slab(g, 'gold', P(.27), 0, .06, .03).slab(g, 'gold', P(.27), 0, -.06, .03).slab(g, 'bulb', P(.12), .058, .072, .006).slab(g, 'bulb', P(.12), -.058, -.072, .006)
def wbox(K):   # парящий короб с сюрпризом: ледяной куб в лентах, внутри звезда
    K.at(); z = .5; [K.box(g, 'm4ice', (0, 0, 0), (z, z, z), .06)]; [K.tube(g, 'bonegold', [(a * z / 2, b * z / 2, -z / 2), (a * z / 2, b * z / 2, z / 2)], .022, 8).tube(g, 'bonegold', [(a * z / 2, -z / 2, b * z / 2), (a * z / 2, z / 2, b * z / 2)], .022, 8).tube(g, 'bonegold', [(-z / 2, a * z / 2, b * z / 2), (z / 2, a * z / 2, b * z / 2)], .022, 8) for a in (-1, 1) for b in (-1, 1)]
    for y in (0, pi / 2, pi, -pi / 2): K.at((0, 0, 0), y); K.slab(g, 'bulb', [(.15 * (1 if i % 2 == 0 else .45) * sin(i * pi / 5), .15 * (1 if i % 2 == 0 else .45) * cos(i * pi / 5)) for i in range(10)], z / 2, z / 2 + .016, .004)
    K.at(); [K.tube(g, 'cred', [(0, z / 2, 0), (s * .13, z / 2 + .18, 0), (s * .22, z / 2 + .08, 0), (0, z / 2 + .01, 0)], .03, 7) for s in (-1, 1)]
def trapw(K):   # ловушка: сугроб с торчащими ветками и красной верёвкой, на полу
    r = np.random.default_rng(6); K.at(); K.ball(g, 'qsnow', (0, -.04, 0), (.72, .16, .72), 20); [K.ball(g, 'qsnow', (.5 * cos(a), .0, .5 * sin(a)), (.2, .11, .2), 9) for a in np.arange(7) / 7 * 2 * pi]; K.tube(g, 'cred', [(.60 * cos(t), .075 + .02 * sin(t * 5), .60 * sin(t)) for t in np.linspace(0, 2 * pi, 33)], .018, 6); [K.tube(g, 'bark', [(.3 * cos(a), .05, .3 * sin(a)), (.4 * cos(a), .24, .4 * sin(a)), (.5 * cos(a + .2), .33, .5 * sin(a + .2))], [.018, .014, .007], 6) for a in r.uniform(0, 6.28, 5)]
def sman1(K): K.at(); K.ball(g, 'qsnow', (0, .40, 0), .47, 22)
def sman2(K): sman1(K); K.ball(g, 'qsnow', (0, 1.03, 0), .34, 20); [K.ball(g, 'black', (0, y, -z), .03, 8) for y, z in ((1.15, .32), (1.0, .34), (.86, .31))]
def sman3(K):   # готовый снеговик, лицо в -Z
    sman2(K); K.ball(g, 'qsnow', (0, 1.52, 0), .25, 20); [K.ball(g, 'black', (s * .09, 1.58, -.225), .032, 8) for s in (-1, 1)]; K.tube(g, 'f_corg', [(0, 1.51, -.22), (0, 1.49, -.48)], [.045, .008], 9); [K.ball(g, 'black', (.10 * cos(t), 1.47 + .07 * sin(t), -.232), .013, 6) for t in np.linspace(pi * 1.12, pi * 1.88, 6)]
    K.tube(g, 'cred', [(.25 * cos(t), 1.29, .25 * sin(t)) for t in np.linspace(0, 2 * pi, 21)], .062, 8).tube(g, 'cred', [(.12, 1.28, -.25), (.17, 1.05, -.33), (.15, .84, -.37)], .05, 7); [K.tube(g, 'bark', [(q * .28, 1.08, 0), (q * .60, 1.30, -.05), (q * .80, 1.52, -.02)], [.03, .024, .012], 6).tube(g, 'bark', [(q * .64, 1.33, -.05), (q * .77, 1.32, -.12)], .012, 5) for q in (-1, 1)]
    K.lathe(g, 'n_viol', (0, 1.70, 0), [(0, 0), (.31, 0), (.31, .03), (.20, .04), (.185, .34), (0, .35)], 24).lathe(g, 'bonegold', (0, 1.74, 0), [(.200, 0), (.197, .07)], 24)
N_ = dict(rimw=rimw, icep=icep, gond=gond, pillow=pillow, mallet=mallet, bat=bat, beach=beach, snowb=snowb, fish=fish, chair=chair, candela=candela, cball=cball, gift=gift, coins=coins, crown=crown, gem=gem, idol=idol, chest=chest, chaos=chaos, goal=goal, bank=bank, plat=plat, tilew=tilew, grate=grate, chand=chand, disc=disc, bopper=bopper, glove=glove, tramp=tramp, stairs=stairs, mast=mast, gsnow=gsnow, berg=berg, icic=icic, hook=hook, shelfd=shelfd, ringz=ringz, swall=swall, rk1=rk1, rk2=rk2, rk3=rk3, rk4=rk4, petard=petard, fount=fount, salvo=salvo, pres=pres, pres2=pres2, presb=presb, presg=presg, orn1=orn1, orn2=orn2, orn3=orn3, orng=orng, wbox=wbox, trapw=trapw, sman1=sman1, sman2=sman2, sman3=sman3)
for k_, f_ in N_.items(): M['v_' + k_] = f_

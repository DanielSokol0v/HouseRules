# wear_kit.py: костюмы профессий «Приключения». Оси стоящего зверя, лицо в -Z, каждая часть висит на своей кости:
# qtop торс и плащ, qhem пояс и полы, qslv плечо, qcuf предплечье, qbot сапог (l это +X), qhat шапка (ноль на макушке), qmail купленная броня поверх
from quest_kit import *
PF = [(.300, .143), (.345, .147), (.39, .154), (.45, .160), (.50, .155), (.535, .136), (.556, .114)]; SQ = .84; FR = -pi / 2
def rad(y): return np.interp(y, [q[0] for q in PF], [q[1] for q in PF])
def tp(t, y, o=0.): r = rad(y) + o; return np.array((r * cos(t), y, r * SQ * sin(t)))   # точка на торсе: угол, высота, отступ наружу
def sheet(K, a, b, f, nu, nv, out, th=.005, rim=None):   # лоскут f(u, v): лицо a смотрит ОТ точки out, изнанка b, край обшит
    G = np.array([[f(u, v) for u in np.linspace(0, 1, nu + 1)] for v in np.linspace(0, 1, nv + 1)], float); du = np.gradient(G, axis=1); dv = np.gradient(G, axis=0); n = np.cross(du, dv); n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-9
    n *= np.where(((G - np.array(out)) * n).sum(2, keepdims=True) < 0, -1, 1); B = G - n * th; q = K.sc.get(a, 1.); W = nu + 1; F = [[j * W + i, j * W + i + 1, j * W + W + i + 1, j * W + W + i] for j in range(nv) for i in range(nu)]
    U = np.cumsum(np.r_[0, np.linalg.norm(np.diff(G, axis=1), axis=2).mean(0)]); Vv = np.cumsum(np.r_[0, np.linalg.norm(np.diff(G, axis=0), axis=2).mean(1)]); uv = [((x - U[-1] / 2) / q, y / q) for y in Vv for x in U]
    o4 = (*out, 1.); far = tuple(np.array(out) + (G.reshape(-1, 3).mean(0) - np.array(out)) * 40); K.put('p', a, G.reshape(-1, 3), F, True, uv, ref=o4); K.put('p', b, B.reshape(-1, 3), F, True, uv, ref=(*far, 1.))
    E = np.r_[G[0], G[1:, -1], G[-1, ::-1][1:], G[::-1, 0][1:-1]]; e = np.r_[B[0], B[1:, -1], B[-1, ::-1][1:], B[::-1, 0][1:-1]]; m = len(E); K.put('p', rim or a, np.r_[E, e], [[i, (i + 1) % m, m + (i + 1) % m, m + i] for i in range(m)], False, ref=(*G.reshape(-1, 3).mean(0), 1.)); return K
def line(K, m, P, r, n=6): return K.tube('p', m, [tuple(p) for p in P], r, n)
def dash(K, m, P, r=.0022, gap=.016):   # строчка: короткие стежки вдоль кривой
    P = np.array([tuple(p) for p in P], float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; at_ = lambda d: tuple(np.interp(d, L, P[:, i]) for i in range(3)); [K.tube('p', m, [at_(d), at_(d + gap * .6)], r, 4) for d in np.arange(gap * .2, L[-1] - gap * .6, gap)]; return K
def stud(K, m, p, r, d): K.ball('p', m, tuple(np.array(p) + norm(d) * r * .25), r, 8)
def tunic(K, a, b, col=None, y0=.335, y1=.548, o=0., collar=.0):   # рубаха вокруг торса с воротом
    Y = np.linspace(y0, y1, 11); K.lathe('p', a, (0, 0, 0), [(rad(y) + o, y) for y in Y], 36, squash=SQ); K.lathe('p', b, (0, 0, 0), [(rad(y) + o - .006, y) for y in Y][::-1], 36, squash=SQ)
    if col: line(K, col, [tp(t, y1, o) for t in np.linspace(0, 2 * pi, 37)], .0115, 8)
    if collar: sheet(K, col or a, b, lambda u, v: tp(FR + .32 + u * (2 * pi - .64), y1 + v * collar, o + .004 + v * .022), 34, 3, (0, .55, 0), .006)
def band(K, m, y0, y1, o, t0=0, t1=2 * pi, edge=None, n=36, b=None):   # лента по торсу
    sheet(K, m, b or m, lambda u, v: tp(t0 + (t1 - t0) * u, y0 + (y1 - y0) * v, o), n, 2, (0, (y0 + y1) / 2, 0), .005)
    if edge: [line(K, edge, [tp(t, y, o + .001) for t in np.linspace(t0, t1, n + 1)], .0038, 6) for y in (y0, y1)]
def strap(K, m, P, w=.024, o=.006, edge=None):   # ремень по торсу через точки (угол, высота)
    P = np.array(P, float); s = np.linspace(0, 1, len(P)); c = lambda u: np.array([np.interp(u, s, P[:, i]) for i in (0, 1)])
    def f(u, v): p = c(u); d = c(min(1, u + .02)) - c(max(0, u - .02)); d = np.array((d[0] * .15, d[1])); d /= np.linalg.norm(d) + 1e-9; q = p + np.array((-d[1] / .15, d[0])) * (v - .5) * w; return tp(q[0], q[1], o)
    sheet(K, m, m, f, 26, 2, (0, .43, 0), .005); (dash(K, edge, [f(u, .12) * 1.012 for u in np.linspace(0, 1, 40)], .0016, .011), dash(K, edge, [f(u, .88) * 1.012 for u in np.linspace(0, 1, 40)], .0016, .011)) if edge else 0; return f
def belt(K, m, buckle, y=.338, w=.034, r=.156, stitch=None, big=1.):   # пояс с настоящей пряжкой
    K.lathe('p', m, (0, y, 0), [(r - .008, -w / 2), (r, -w / 2 + .003), (r + .002, 0), (r, w / 2 - .003), (r - .008, w / 2)], 36, squash=.88); z = -r * .88 - .004; h = w * .72 * big
    line(K, buckle, [(h * 1.05 * cos(a) * (1 if abs(cos(a)) < .72 else .98), y + h * .92 * sin(a), z - .004) for a in np.linspace(0, 2 * pi, 25)], .0062 * big, 8); line(K, buckle, [(-h * .95, y, z - .006), (h * .7, y, z - .011)], .0042 * big, 6)
    if stitch: [dash(K, stitch, [(r * 1.022 * cos(t), y + s * w * .34, r * .902 * sin(t)) for t in np.linspace(FR + .2, FR + 2 * pi - .2, 90)], .0017, .013) for s in (-1, 1)]
def pouch(K, m, t, y, s=1., r=.158, flap=None, bt='gold'): x, z = r * cos(t), r * .88 * sin(t); K.at((x * 1.06, y, z * 1.06), np.arctan2(-x, -z)); K.box('p', m, (0, -.024 * s, -.012 * s), (.050 * s, .052 * s, .034 * s), .010 * s, smooth=True); K.box('p', flap or m, (0, -.008 * s, -.016 * s), (.054 * s, .026 * s, .036 * s), .008 * s, smooth=True); K.ball('p', bt, (0, -.019 * s, -.036 * s), .0055 * s, 8); K.at()
def skirt(K, a, b, segs, r0=.150, fl=.34, y0=.350, nf=15, amp=.007, sway=.13, trim=None, tw=.16, edge=None, o=0., wob=0., m0=.0):   # полы: (от, до, длина) по углам, у каждой свои складки и качание
    for i, (t0, t1, L) in enumerate(segs):
        tc = (t0 + t1) / 2; pv = np.array((r0 * cos(tc), y0, r0 * .88 * sin(tc))); K.sway(sway, tuple(pv), i * .23 + m0)
        def f(u, v, e=0.):
            t = t0 + (t1 - t0) * u; l = L * (1 + wob * cos(u * pi * 6)); r = r0 + o + v * L * fl + amp * v ** .7 * cos(nf * t + i) + e; return (r * cos(t), y0 - v * l, r * .90 * sin(t))
        nu = max(8, round((t1 - t0) * 9)); sheet(K, a, b, f, nu, 7, (0, y0 - L / 2, 0), .005)
        if trim: sheet(K, trim, trim, lambda u, v: f(u, 1 - tw + v * (tw + .012), .0035), nu, 2, (0, y0 - L / 2, 0), .004)
        if edge: line(K, edge, [f(u, 1.0, .002) for u in np.linspace(0, 1, nu + 1)], .0052, 6); [line(K, edge, [f(u, v, .002) for v in np.linspace(.0, 1, 7)], .0042, 6) for u in (0, 1)]
    K.sway(0)
def cape(K, a, b, L=.40, w0=.105, w1=.19, y0=.535, z0=.135, trim=None, clasp='gold', nf=5, notch=0., sway=.16, cord='gold'):   # плащ за спиной: сверху присобран, внизу волны
    K.sway(sway, (0, y0, z0), .3)
    def f(u, v, e=0.): q = u * 2 - 1; w = w0 + (w1 - w0) * v ** .8; l = L * (1 + notch * (abs(cos(q * pi * 2)) - .5)); return (q * w, y0 - v * l + .012 * (1 - v) * (1 - q * q), z0 + .030 * v - .055 * q * q * (1 - .35 * v) + .013 * v ** .6 * cos(q * pi * nf / 2 * 2) + e)
    sheet(K, a, b, f, 34, 12, (0, .35, -2.), .006)
    if trim: sheet(K, trim, trim, lambda u, v: f(u, .90 + v * .105, .004), 34, 2, (0, .35, -2.), .005); [sheet(K, trim, trim, lambda u, v, s=s: f(u * .07 if s else 1 - u * .07, v, .004), 2, 12, (0, .35, -2.), .005) for s in (0, 1)]
    K.sway(0)
    for s in (-1, 1): p = tp(FR + s * .62, .520, .012); sheet(K, a, b, lambda u, v: np.array(tp(FR + s * (.62 + u * 1.75), .512 + .030 * sin(u * pi) + v * (.034 - .008 * u), .013 + .006 * v)), 14, 3, (0, .50, 0), .006); K.ball('p', clasp, tuple(p * np.array((1.03, 1, 1.05))), (.019, .019, .010), 14)
    if cord: line(K, cord, [tp(FR + q * .62, .516 - .030 * (1 - q * q), .018) for q in np.linspace(-1, 1, 11)], .0048, 6)
def tuft(K, m, c, r, d, n=5, seed=0, L=1.):   # клок меха: мягкие зубцы вниз по d
    g = np.random.default_rng(seed); d = norm(d); [K.tube('p', m, [tuple(np.array(c) + (q := (g.random(3) - .5) * r * 1.1)), tuple(np.array(c) + q * 1.3 + d * r * L), tuple(np.array(c) + q * 1.5 + d * r * 1.9 * L)], [r * .62, r * .46, r * .06], 7) for _ in range(n)]
def fur(K, m, P, r, out=(0, .5, 0), n=1, seed=0, L=1., down=.8):   # меховая опушка вдоль кривой
    P = np.array([tuple(p) for p in P], float); K.tube('p', m, [tuple(p) for p in P], r * .85, 9)
    for i, p in enumerate(P): tuft(K, m, p, r, norm(p - np.array(out)) + np.array((0, -down, 0)), 2 * n + 1, seed + i, L)
# ---------- рукав, манжета, сапог ----------
def arm_at(K, s): K.at((s * .150, .497, 0), roll=s * -.62)
def fore_at(K, s): K.at((s * .235, .43, 0), roll=np.arctan2(-s * .10, -.07))
def sleeve(K, m, b, s, puff=1., trim=None, seams=None): arm_at(K, s); K.lathe('p', m, (0, 0, 0), [(0, .066), (.032, .063), (.058 * puff, .044), (.073 * puff, .012), (.074 * puff, -.020), (.066, -.056), (.060, -.104)], 26); (K.tube('p', trim, ring((0, -.100, 0), .0605, 'y', 25), .0068, 7) if trim else 0); (dash(K, seams, [(.071 * cos(t), .030, .071 * sin(t)) for t in np.linspace(0, 2 * pi, 40)], .0018, .012) if seams else 0)
def cuff(K, m, s, flare=0., trim=None, b=None, y0=-.022, y1=.060): fore_at(K, s); r = .053; K.lathe('p', m, (0, 0, 0), [(r - .006, y0), (r + .001, y0 + .008), (r + .002 + flare * .25, .025), (r - .002 + flare, y1), (r - .008 + flare, y1), (r - .006, .020)], 24); (K.tube('p', trim, ring((0, y1 - .002, 0), r - .003 + flare, 'y', 27), .0055, 7) if trim else 0)
def boot(K, m, sole, s, shaft=.185, top=None, tr=.071, toe=0., cap_=None, fold=None, strap_=None, low=False):   # сапог: подошва, головка, голенище
    x = s * .082; K.ball('p', m, (x, .054, -.028), (.070, .056, .102), 22); K.lathe('p', sole, (x, .0, -.027), [(0, 0), (.070, .0), (.075, .006), (.075, .024), (.069, .028), (0, .028)], 26, squash=1.42); K.box('p', sole, (x, .008, .055), (.092, .030, .060), .010)
    if not low: K.lathe('p', m, (x * .985, 0, 0), [(.058, .045), (.057, .075), (.055, .105), (.058, .145), (.064, shaft), (.057, shaft), (.050, .12)], 24)
    if toe: K.tube('p', m, [(x, .055, -.105), (x, .062, -.148), (x, .098, -.170), (x, .118, -.150)], [.040, .030, .019, .010], 10); K.ball('p', top or 'gold', (x, .122, -.146), .014, 10)
    if cap_: sheet(K, cap_, cap_, lambda u, v: (x + .0725 * sin((u - .5) * 2.5) * (1 - .0 * v), .054 + .0585 * sin(-.62 + v * 1.9), -.028 - .1045 * cos((u - .5) * 2.5) * max(.02, cos(-.62 + v * 1.9))), 12, 7, (x, .054, -.028), .004)
    if fold: K.lathe('p', fold, (x * .985, 0, 0), [(.062, shaft + .004), (tr, shaft), (tr + .004, shaft - .020), (tr + .002, shaft - .042), (tr - .004, shaft - .044), (.060, shaft - .010)], 24)
    if top and not toe: K.tube('p', top, ring((x * .985, shaft - (.043 if fold else 0), 0), tr + .001 if fold else .0625, 'y', 25), .005, 6)
    if strap_: [K.tube('p', strap_[0], ring((x * .985, y, 0), .0585 + .0012 * i, 'y', 25), .0058, 6).box('p', strap_[1], (x * .985 + s * .058, y, -.012), (.010, .019, .022), .003) for i, y in enumerate((.090, .125))]
def feet(c, f):
    for s_, q_ in ((1, 'l'), (-1, 'r')): M[f'qbot{q_}_{c}'] = lambda K, s=s_: f(K, s)
def arms(c, up, fo):
    for s_, q_ in ((1, 'l'), (-1, 'r')): M[f'qslv{q_}_{c}'] = lambda K, s=s_: (up(K, s), K.at()); M[f'qcuf{q_}_{c}'] = lambda K, s=s_: (fo(K, s), K.at())
def star(K, m, p, r, yaw=0., pitch=0., k=5, inn=.42, z=.004): K.at(tuple(p), yaw, pitch); poly(K, m, [((r if q % 2 == 0 else r * inn) * sin(q * pi / k), (r if q % 2 == 0 else r * inn) * cos(q * pi / k)) for q in range(2 * k)], z, .0012); K.at()
def on(K, t, y, o=0.): p = tp(t, y, o); K.at(tuple(p), np.arctan2(-cos(t), -sin(t) / SQ)); return p   # встать на торс лицом наружу
# ---------- воин: стёганка, пластины на ремнях, меховой ворот, один тяжёлый наплечник ----------
@mdl
def qtop_warrior(K):
    tunic(K, 'w_brick', 'w_tand')
    for r_, y in enumerate((.365, .403, .441, .479)):   # ламеллярный нагрудник: пластины внахлёст
        n = 9; T0, T1 = FR - 1.02, FR + 1.02; band(K, 'dleatd', y - .017, y + .016, .006, T0, T1, n=20)
        for i in range(n): t = T0 + (i + .5) / n * (T1 - T0); on(K, t, y, .013); K.at(K.T, np.arctan2(-cos(t), -sin(t) / SQ), -.16); poly(K, 'w_steel', [(-.0165, .020), (.0165, .020), (.0165, -.014), (.009, -.024), (-.009, -.024), (-.0165, -.014)], .006, .002); K.ball('p', 'bronze', (0, .010, -.006), .0036, 7); K.at()
    strap(K, 'w_tand', [(FR + 1.5, .40), (FR + .75, .455), (FR + .1, .505), (FR - .55, .535)], .030, .022, 'w_furl'); p = tp(FR + .32, .487, .030); on(K, FR + .32, .487, .030); K.ball('p', 'bronze', (0, 0, 0), (.020, .020, .009), 16); K.at()
    fur(K, 'w_fur', [tp(t, .535 + .012 * sin(t), .012) for t in np.linspace(FR + .42, FR + 2 * pi - .42, 23)], .026, (0, .56, 0), 1, 5, .9)
@mdl
def qhem_warrior(K):
    skirt(K, 'w_brick', 'w_tand', [(FR + .12 + i * 1.02, FR + 1.22 + i * 1.02, .118) for i in range(6)], fl=.42, nf=12, amp=.004, trim='w_tand', tw=.20)
    for i, t in enumerate(np.linspace(0, 2 * pi, 9)[:-1] + FR):   # кожаные птеруги с заклёпками
        x, z = .160 * cos(t), .141 * sin(t); K.sway(.14, (x, .345, z), i * .31); K.at((x, .345, z), np.arctan2(-cos(t), -sin(t) / .88), -.36); poly(K, 'w_tan', [(-.026, .0), (.026, 0), (.030, -.078), (.015, -.100), (0, -.106), (-.015, -.100), (-.030, -.078)], .008, .003); [K.ball('p', 'bronze', (0, y, -.009), .0056, 8) for y in (-.028, -.054, -.080)]; K.at()
    K.sway(0); belt(K, 'dleatd', 'bronze', .345, .042, .163, 'w_furl', 1.15); pouch(K, 'w_tan', FR + 1.25, .335, 1.0, .163, 'w_tand', 'bronze')
def _a(K, s):
    sleeve(K, 'w_brick', 'w_tand', s, 1.0, 'w_tand')
    if s > 0: [K.lathe('p', 'w_steel', (0, -.030 * i, 0), [(0, .078), (.036, .074), (.064, .054), (.079, .020), (.082, .004), (.077, .004)] if i == 0 else [(.070, .026), (.081, .006), (.084, -.004), (.078, -.004)], 26).tube('p', 'bronze', ring((0, -.030 * i + (.004 if i == 0 else -.004), 0), .083 + .002 * (i > 0), 'y', 29), .0052, 7) for i in range(3)]; [K.ball('p', 'bronze', (.072 * cos(a), .034, .072 * sin(a)), .0065, 8) for a in np.arange(7) / 7 * 2 * pi]; K.lathe('p', 'bronze', (0, .074, 0), [(0, 0), (.018, 0), (.013, .010), (.006, .030), (0, .036)], 14)
    else: K.lathe('p', 'w_tan', (0, 0, 0), [(0, .074), (.036, .070), (.062, .050), (.077, .016), (.079, -.006), (.072, -.006)], 24); dash(K, 'w_furl', [(.080 * cos(t), .002, .080 * sin(t)) for t in np.linspace(0, 2 * pi, 44)], .0019, .013)
def _f(K, s): cuff(K, 'w_tan', s); [K.box('p', 'w_steel', (.054 * cos(a), .016, .054 * sin(a)), (.012, .058, .012), .004) for a in np.arange(8) / 8 * 2 * pi]; [K.tube('p', 'dleatd', ring((0, y, 0), .0605, 'y', 23), .0045, 6) for y in (-.004, .038)]
arms('warrior', _a, _f)
feet('warrior', lambda K, s: (boot(K, 'w_tand', 'dark', s, .175, 'bronze', .072, cap_='w_steel', fold='w_fur'), tuft(K, 'w_fur', (s * .081, .168, -.055), .020, (0, -1, -.3), 5, 2)))
@mdl
def qhat_warrior(K):   # шлем с нащёчниками и щёткой гребня от лба до затылка
    K.lathe('p', 'w_steel', (0, -.10, 0), [(.206, 0), (.212, .012), (.207, .080), (.178, .142), (.110, .192), (0, .212)], 36); K.lathe('p', 'dleatd', (0, -.10, 0), [(.199, .070), (.200, .0)], 30); K.lathe('p', 'bronze', (0, -.10, 0), [(.206, -.010), (.218, -.008), (.220, .014), (.210, .018)], 36)
    [K.ball('p', 'w_steel', (.219 * cos(t), -.096, .219 * sin(t)), .0065, 7) for t in np.arange(16) / 16 * 2 * pi]; Z = np.linspace(-1.30, 1.42, 17); hp = lambda a, r=0.: ((0, -.10 + (.212 + r) * cos(a) if abs(a) < 1.3 else -.10 + (.212 + r) * cos(a), (.212 + r) * sin(a))); K.tube('p', 'bronze', [hp(a, .002) for a in Z], .017, 8)
    for i, a in enumerate(np.linspace(-1.02, 1.36, 21)): d = np.array((0, cos(a), sin(a))); b = np.array(hp(a, .010)); h = .070 + .034 * sin((i + 2) / 22 * pi); [K.tube('p', 'w_wine' if (i + q) % 5 else 'w_brick', [tuple(b + np.array((q * .006, 0, 0))), tuple(b + d * h * .6 + np.array((q * .013, 0, .010))), tuple(b + d * h + np.array((q * .017, -.004, .026)))], [.013, .0145, .004], 7) for q in (-1, 0, 1)]
    for s in (-1, 1): sheet(K, 'w_steel', 'dleatd', lambda u, v: (lambda y, z: (s * (.226 * np.sqrt(1 - ((y + .164) / .25) ** 2 - (z / .222) ** 2) + .006), y, z))(-.085 - v * (.140 - .040 * (u * 2 - 1) ** 2), -.045 + (u - .5) * (.115 - .040 * v)), 8, 8, (0, -.15, 0), .008, 'bronze'); K.ball('p', 'bronze', (s * .223, -.096, -.045), .014, 10)
    K.box('p', 'bronze', (0, -.104, -.216), (.030, .044, .014), .005)
@mdl
def qsword(K):   # широкий меч: дол, гарда с завитками, пуговица в навершии
    blade(K, .055, .62, .040, .031, .0125, .11, .5); K.tube('p', 'bronze', [(-.105, .070, 0), (-.080, .046, 0), (0, .042, 0), (.080, .046, 0), (.105, .070, 0)], [.011, .014, .018, .014, .011], 10); [K.ball('p', 'bronze', (s * .107, .074, 0), .016, 10) for s in (-1, 1)]; wrap(K, -.085, .036, .0165, 'w_wine'); btn(K, (0, -.112, -.012), .030, 0, 0, 'cred'); K.ball('p', 'bronze', (0, -.112, .004), (.031, .031, .014), 16)
@mdl
def qshield(K):   # круглый деревянный щит: доски, железный обод, вместо умбона большая пуговица
    R = .255
    for i in range(6): x0, x1 = -R + i * R / 3 + .003, -R + (i + 1) * R / 3 - .003; X_ = np.linspace(x0, x1, 5); h = lambda x: np.sqrt(max(0, .247 ** 2 - x * x)); poly(K, 'wood' if i % 2 else 'floorwood', [(x, h(x)) for x in X_] + [(x, -h(x)) for x in X_[::-1]], .016, .003)
    K.at((0, 0, .006), 0, pi / 2); K.lathe('p', 'dleatd', (0, 0, 0), [(0, 0), (.246, 0), (.246, .004), (0, .004)], 36); K.at(); K.tube('p', 'w_steel', ring((0, 0, -.006), R - .004, 'z', 45), .0145, 9); [K.ball('p', 'bronze', (.250 * cos(a), .250 * sin(a), -.021), .0088, 9) for a in np.arange(14) / 14 * 2 * pi]
    [K.box('p', 'w_brick', (0, 0, -.018), (.052, .470, .004), .0015) if q else K.box('p', 'w_brick', (0, 0, -.0185), (.470, .052, .004), .0015) for q in (0, 1)]; K.at((0, 0, -.018), 0, -pi / 2); K.lathe('p', 'w_steel', (0, 0, 0), [(.088, 0), (.088, .006), (.074, .010), (0, .010)], 30); K.at(); btn(K, (0, 0, -.036), .062, 0, 0, 'cred'); K.tube('p', 'dleatd', [(-.07, 0, .012), (0, 0, .045), (.07, 0, .012)], .010, 7)
# ---------- маг: мантия с палантином, пелерина с месяцами ----------
@mdl
def qtop_mage(K):
    tunic(K, 'w_night', 'w_moon'); [sheet(K, 'w_moon', 'w_moon', lambda u, v: tp(FR + s * (.20 + u * .20), .340 + v * .20, .008), 4, 10, (0, .44, 0), .004) for s in (-1, 1)]; [dash(K, 'w_plum', [tp(FR + s * q, y, .013) for y in np.linspace(.345, .535, 20)], .0019, .012) for s in (-1, 1) for q in (.225, .375)]
    f = lambda u, v, e=0.: (lambda t, r: (r * cos(t), .556 - v * (.112 + .016 * abs(sin(t * 4))), r * .90 * sin(t)))(FR + .20 + u * (2 * pi - .40), .114 + .078 * v ** .75 + .005 * v * cos(18 * u * 2 * pi) + e); sheet(K, 'w_plum', 'w_moon', f, 60, 8, (0, .50, 0), .006); line(K, 'gold', [f(u, 1., .001) for u in np.linspace(0, 1, 61)], .0062, 7); [line(K, 'gold', [f(u, v, .001) for v in np.linspace(0, 1, 9)], .0055, 6) for u in (0, 1)]
    for i in range(9): u = (i + .5) / 9; p = np.array(f(u, .60, .010)); t = FR + .20 + u * (2 * pi - .40); star(K, 'gold', p, .018 if i % 2 else .013, np.arctan2(-cos(t), -sin(t)), .62, 5 if i % 2 else 8, .45)
    sheet(K, 'w_plum', 'w_moon', lambda u, v: tp(FR + .42 + u * (2 * pi - .84), .545 + v * .044, .006 + v * .030), 34, 4, (0, .55, 0), .006); K.at((0, .520, -.128), 0, .15); poly(K, 'gold', [(.030 * cos(a), .030 * sin(a)) for a in np.linspace(.9, 2 * pi - .9, 17)] + [(.012 + .021 * cos(a), .021 * sin(a)) for a in np.linspace(2 * pi - 1.15, 1.15, 13)], .009, .003); K.ball('p', 'gblue', (.012, 0, -.006), .011, 12); K.at()
@mdl
def qhem_mage(K):
    skirt(K, 'w_night', 'w_moon', [(FR + .10, FR + 1.75, .215), (FR + 1.62, FR + 3.25, .220), (FR + 3.05, FR + 4.66, .220), (FR + 4.53, FR + 2 * pi - .10, .215)], fl=.36, nf=14, amp=.008, trim='w_plum', tw=.17, edge='gold', sway=.11); skirt(K, 'w_moon', 'w_nightp', [(FR - .30, FR + .30, .190)], fl=.30, nf=8, amp=.003, o=-.004, sway=.10)
    belt(K, 'w_plum', 'gold', .345, .040, .160, 'w_moon', 1.1); line(K, 'gold', [(.145, .335, -.075), (.165, .285, -.080), (.172, .245, -.070)], .0045, 6); K.at((.180, .225, -.075), -.5, 0, .1); K.box('p', 'w_wine', (0, 0, 0), (.066, .084, .030), .006).box('p', 'ivory', (.003, 0, 0), (.066, .076, .022), .002); [K.box('p', 'gold', (sx * .030, sy * .038, 0), (.012, .012, .033), .003) for sx in (-1, 1) for sy in (-1, 1)]; K.ball('p', 'gblue', (0, 0, -.017), (.013, .013, .006), 12); K.at()
arms('mage', lambda K, s: sleeve(K, 'w_night', 'w_moon', s, 1.0), lambda K, s: (cuff(K, 'w_night', s, .034, 'gold', y0=-.030, y1=.058), K.lathe('p', 'w_moon', (0, 0, 0), [(.040, .010), (.080, .056)], 24), K.tube('p', 'w_plum', ring((0, .042, 0), .079, 'y', 27), .0062, 6)))
feet('mage', lambda K, s: boot(K, 'w_plum', 'dleatd', s, .150, 'gold', .070, toe=1.))
@mdl
def qhat_mage(K):   # колпак с заломом, мятые поля, пряжка-месяц
    K.at((0, -.045, 0), 0, .07); f = lambda u, v, e=0.: (lambda t, r: (r * cos(t), .016 + .022 * sin(2 * t + .6) * v * v - .046 * v + e, r * 1.0 * sin(t)))(u * 2 * pi, .165 + .145 * v); sheet(K, 'w_night', 'w_moon', f, 48, 6, (0, -3., 0), .008); line(K, 'gold', [f(u, 1.) for u in np.linspace(0, 1, 49)], .0072, 7)
    C = np.array([(0, .0, 0), (0, .07, .002), (.004, .15, .010), (.012, .225, .022), (.030, .285, .045), (.070, .325, .075), (.120, .325, .098), (.158, .290, .110)]); R_ = [.198, .172, .138, .104, .078, .055, .036, .012]; K.tube('p', 'w_night', C, R_, 28); [K.tube('p', 'w_nightp', [tuple(C[i] + np.array((R_[i] * cos(a) * 1.0, 0, R_[i] * sin(a)))) for a in np.linspace(a0, a0 + 2.2, 12)], .0065, 6) for i, a0 in ((2, -2.6), (3, .4), (4, -2.2))]
    K.lathe('p', 'w_plum', (0, 0, 0), [(.199, .004), (.200, .012), (.186, .050), (.182, .054)], 34); [K.tube('p', 'gold', ring((0, y, 0), r, 'y', 37), .005, 6) for y, r in ((.010, .200), (.052, .185))]; K.at((0, -.010, -.196), 0, .20); poly(K, 'gold', [(.040 * cos(a), .040 * sin(a)) for a in np.linspace(.9, 2 * pi - .9, 17)] + [(.016 + .028 * cos(a), .028 * sin(a)) for a in np.linspace(2 * pi - 1.15, 1.15, 13)], .012, .003); K.at()
    K.ball('p', 'gwarm', (.166, .238, .125), .020, 12); [star(K, 'gold', (r * cos(a), y, r * sin(a)), z, np.arctan2(-cos(a), -sin(a)), .32, k, .42) for a, y, r, z, k in ((-1.05, .085, .150, .020, 5), (-2.2, .115, .137, .016, 5), (.5, .07, .160, .018, 5), (2.2, .09, .150, .020, 5), (-1.65, .165, .112, .015, 8), (1.4, .16, .125, .015, 5), (3.1, .06, .160, .015, 8))]
# ---------- лучник: замшевый колет, накидка из листьев, колчан ----------
def leaf(K, m, p, yaw, pitch, L, w, roll=0., cur=.25):   # лист: две половинки с прожилкой, остриём вниз
    K.at(tuple(p), yaw, pitch, roll); sheet(K, m, m, lambda u, v: ((u * 2 - 1) * w * sin(pi * min(1, v * .86 + .14)) ** .8, -v * L, -.010 * abs(u * 2 - 1) * -1 - cur * L * v * v * .5 - .004), 4, 7, (0, -L / 2, 2.), .003); line(K, 'w_mossd', [(0, -v * L * .96, -.007 - cur * L * v * v * .5) for v in np.linspace(0, 1, 6)], .0024, 5); K.at()
@mdl
def qtop_archer(K):
    tunic(K, 'w_moss', 'w_mossd', None); sheet(K, 'w_tan', 'w_tand', lambda u, v: tp(FR + .13 + u * (2 * pi - .26), .335 + v * .172, .008), 40, 8, (0, .42, 0), .007, 'w_tand'); dash(K, 'w_furl', [tp(t, .497, .014) for t in np.linspace(FR + .18, FR + 2 * pi - .18, 90)], .0019, .013)
    for y in (.365, .405, .445, .485): [K.ball('p', 'bronze', tuple(tp(FR + s * .17, y, .012)), .0062, 8) for s in (-1, 1)]; line(K, 'w_furl', [tp(FR - .17, y, .015), tp(FR, y - .012, .010), tp(FR + .17, y - .024, .015)], .0036, 5); line(K, 'w_furl', [tp(FR + .17, y, .015), tp(FR, y - .012, .012), tp(FR - .17, y - .024, .015)], .0036, 5)
    n = 13
    for row, (y, L, o) in enumerate(((.505, .098, .010), (.548, .082, .012))):   # воротник из двух рядов листвы
        for i in range(n): t = FR + .45 + (i + .5 * row) / (n - 1) * (2 * pi - .90); p = tp(t, y, o); leaf(K, ('w_leaf', 'w_leafd', 'w_leaf', 'w_leafo', 'w_leafd')[(i * 2 + row) % 5], p, np.arctan2(-cos(t), -sin(t)), .55 + .10 * row, L, .034, .12 * ((i * 7) % 3 - 1), -.3)
    K.ball('p', 'wood', tuple(tp(FR, .530, .020)), (.022, .026, .016), 14); K.lathe('p', 'w_tand', tuple(tp(FR, .540, .020)), [(0, .014), (.020, .008), (.025, -.002), (.018, -.004)], 14)
    strap(K, 'w_tand', [(FR - 1.3, .500), (FR - .5, .462), (FR + .35, .395), (FR + 1.35, .345)], .022, .016, 'w_furl')
    K.at((-.055, .44, .190), 0, .10, .42); K.lathe('p', 'w_tand', (0, 0, 0), [(0, -.145), (.034, -.145), (.040, -.130), (.047, .095), (.040, .095)], 22); [K.tube('p', m, ring((0, y, 0), r, 'y', 23), .0058, 6) for y, r, m in ((.092, .047, 'bronze'), (.030, .0455, 'w_furl'), (-.120, .041, 'bronze'))]; leaf(K, 'w_leafd', (0, 0, 0), 0, 0, .01, .004); K.at((-.055, .44, .190), 0, .10, .42)
    for i in range(6):
        x, z = .024 * cos(i * 1.05), .024 * sin(i * 1.05); K.tube('p', 'ash', [(x, .0, z), (x * 1.3, .165 + .012 * (i % 3), z * 1.3)], .0036, 6); m = ('cred', 'ivory', 'w_lemon')[i % 3]; yy = .160 + .012 * (i % 3); [K.box('p', m, (x * 1.3 + (.0085 if q else 0), yy, z * 1.3 + (0 if q else .0085)), (.017 if q else .0022, .044, .0022 if q else .017), .0008) for q in (0, 1)]
    K.at()
@mdl
def qhem_archer(K):
    skirt(K, 'w_moss', 'w_mossd', [(FR + .16 + i * 1.19, FR + 1.42 + i * 1.19, .118 + .016 * (i % 2)) for i in range(5)], fl=.40, nf=13, amp=.005, edge='w_furl', wob=.05); skirt(K, 'w_tan', 'w_tand', [(FR + .28, FR + 1.45, .078), (FR + 2.2, FR + 4.1, .078), (FR + 4.83, FR + 6.0, .078)], fl=.44, nf=6, amp=.002, o=.007); belt(K, 'w_tand', 'bronze', .343, .034, .161, 'w_furl'); pouch(K, 'w_tan', FR + .95, .335, .95, .161, 'w_tand', 'bronze'); pouch(K, 'w_leafd', FR - 1.15, .335, .85, .161, 'w_mossd', 'bronze')
arms('archer', lambda K, s: (sleeve(K, 'w_moss', 'w_mossd', s, .98, 'w_tan'), K.at(), [leaf(K, m, (s * (.158 + .012 * i), .556 - .022 * i, z), -s * pi / 2, .75, .085, .032, 0, -.3) for i, (m, z) in enumerate((('w_leafd', .034), ('w_leafo', -.034), ('w_leaf', .0)))]), lambda K, s: (cuff(K, 'w_tan', s, 0, None, y0=-.030), [line(K, 'w_furl', [(.056 * cos(a), y, .056 * sin(a)), (.057 * cos(a + .35), y + .014, .057 * sin(a + .35))], .003, 5) for y in (-.012, .008, .028) for a in (FR - .2, FR + .1)], K.tube('p', 'w_tand', ring((0, -.026, 0), .054, 'y', 25), .0055, 6), K.tube('p', 'w_tand', ring((0, .054, 0), .053, 'y', 25), .0055, 6)))
feet('archer', lambda K, s: (boot(K, 'w_tan', 'dleatd', s, .180, None, .071, fold='w_tand', toe=0), leaf(K, 'w_leaf', (s * .146, .172, -.012), -s * pi / 2, .1, .050, .018), dash(K, 'w_furl', [(s * .082 + .050 * sin(a), .098 - .012 * abs(a), -.028 - .075 * cos(a)) for a in np.linspace(-1.1, 1.1, 24)], .0021, .013)))
@mdl
def qhat_archer(K):   # фетровая шляпа с острым козырьком, перья и листья
    K.at((0, -.055, 0), 0, -.05); f = lambda u, v, e=0.: (lambda t: (lambda fr, r: (r * cos(t) * (1 - .12 * fr * v), .004 + .070 * v * (1 - fr) - .020 * v * fr + e, r * sin(t) - .075 * v * fr))(max(0, -sin(t)) ** 2.2, .200 + .050 * v))(u * 2 * pi); sheet(K, 'w_moss', 'w_mossd', f, 48, 5, (0, -3., 0), .008); line(K, 'w_furl', [f(u, 1.) for u in np.linspace(0, 1, 49)], .0048, 6)
    K.lathe('p', 'w_moss', (0, 0, 0), [(.202, -.004), (.200, .040), (.176, .100), (.120, .150), (.05, .168), (0, .165)], 34, squash=1.04); line(K, 'w_mossd', [(0, .163, -.05), (0, .150, .02), (0, .160, .07)], .012, 8); K.lathe('p', 'w_tand', (0, 0, 0), [(.204, .008), (.206, .012), (.203, .034), (.200, .036)], 34, squash=1.04); dash(K, 'w_furl', [(.2065 * cos(t), .022, .2145 * sin(t)) for t in np.linspace(0, 2 * pi, 80)], .0022, .017)
    for i, (m, L, a) in enumerate((('cred', .27, .0), ('w_lemon', .21, .22), ('ivory', .17, -.2))):   # перо: стержень и опахало
        P = [np.array((.192 + .02 * v + .015 * sin(v * 3), .03 + L * v * (1 - .25 * v), .035 + .10 * v + (a + .55 * v) * L * v * .8)) for v in np.linspace(0, 1, 9)]; line(K, 'ivory', P, .0035, 5); sheet(K, m, m, lambda u, v: tuple(np.array([np.interp(v, np.linspace(0, 1, 9), [p[k] for p in P]) for k in range(3)]) + np.array((.004 * (u * 2 - 1), -(u * 2 - 1) * .026 * sin(pi * min(1, .12 + v * .85)) * .5, (u * 2 - 1) * .026 * sin(pi * min(1, .12 + v * .85))))), 4, 12, (-2., .1, .1), .003)
    leaf(K, 'w_leaf', (.200, .050, -.01), -pi / 2, .1, .07, .024, .7); leaf(K, 'w_leafo', (.203, .050, .05), -pi / 2, .1, .065, .022, -.6); K.ball('p', 'cred', (.212, .040, .022), .014, 10).ball('p', 'cred', (.210, .026, .040), .012, 10); K.at()
# ---------- разбойник: капюшон, шарф, ремни с ножами, рваная полупелерина ----------
@mdl
def qtop_rogue(K):
    tunic(K, 'w_coal', 'w_coald'); sheet(K, 'w_ink', 'w_ink', lambda u, v: tp(FR - 1.0 + u * 2.0, .335 + v * (.150 - .030 * abs(u * 2 - 1)), .008), 22, 8, (0, .42, 0), .007); [dash(K, 'w_wine', [tp(FR + q, y, .014) for y in np.linspace(.342, .470, 16)], .0021, .013) for q in (-.55, .55)]
    strap(K, 'dleatd', [(FR + 1.45, .500), (FR + .6, .470), (FR - .3, .405), (FR - 1.3, .345)], .030, .018, 'w_furl')
    for i in range(3): t = FR + .42 - i * .36; y = .462 - i * .028; on(K, t, y, .028); K.at(K.T, np.arctan2(-cos(t), -sin(t) / SQ), 0, .55); K.box('p', 'dleatd', (0, .004, 0), (.022, .050, .010), .003).box('p', 'w_steel', (0, -.026, -.001), (.013, .016, .005), .002).tube('p', 'w_wine', [(0, .030, -.002), (0, .056, -.002)], .0062, 7).ball('p', 'w_steel', (0, .061, -.002), .008, 9); K.at()
    fr = [tp(t, .533 + .010 * cos(3 * t), .016 + .005 * sin(5 * t)) for t in np.linspace(0, 2 * pi, 37)]; line(K, 'w_wine', fr, .026, 10); line(K, 'w_wine', [p * np.array((1.02, 1, 1.02)) - np.array((0, .030, 0)) for p in fr], .021, 10); K.ball('p', 'w_wine', tuple(tp(FR + .75, .512, .034)), .030, 14)
    for j, (dx, L) in enumerate(((0, .165), (.040, .125))): p = tp(FR + .75, .505, .040); K.sway(.35, tuple(p), .4 * j); sheet(K, 'w_wine', 'w_wine', lambda u, v: (p[0] + dx * v + (u - .5) * (.036 + .026 * v), p[1] - v * (L + .012 * cos(u * 9)), p[2] - .012 - .010 * sin(v * 5 + j)), 6, 8, (p[0], .42, 2.), .005); K.sway(0)
    cape(K, 'w_coald', 'w_wine', .30, .115, .175, .528, .140, None, 'w_steel', 5, .22, .18, None)
@mdl
def qhem_rogue(K):
    skirt(K, 'w_coal', 'w_coald', [(FR + .34, FR + 1.75, .150), (FR + 1.60, FR + 3.18, .125), (FR + 3.10, FR + 4.68, .125), (FR + 4.53, FR + 5.94, .150)], fl=.36, nf=11, amp=.006, edge='w_wine', wob=.06); belt(K, 'dleatd', 'w_steel', .345, .034, .160, 'w_wine'); line(K, 'dleatd', [(.168 * cos(t), .318 + .018 * sin(t + 1.2), .148 * sin(t)) for t in np.linspace(0, 2 * pi, 37)], .0085, 7)
    [pouch(K, m, FR + a, .328, z, .164, 'dleatd', 'w_steel') for a, m, z in ((.85, 'w_ink', 1.), (1.35, 'w_wine', .85), (-1.0, 'w_ink', 1.05))]; K.tube('p', 'w_steel', ring((-.075, .285, -.142), .020, 'z', 17), .004, 6); [K.tube('p', 'gold' if i else 'w_steel', [(-.075 + d, .268, -.144), (-.075 + 2.2 * d, .222, -.148)], .0042, 6).box('p', 'gold' if i else 'w_steel', (-.075 + 2.1 * d + .007, .226, -.148), (.014, .014, .005), .001) for i, d in enumerate((-.010, .010))]
arms('rogue', lambda K, s: (sleeve(K, 'w_coal', 'w_coald', s, .94), [K.tube('p', 'dleatd', ring((0, y, 0), r, 'y', 25), .0060, 6) for y, r in ((-.030, .073), (-.070, .0655))], K.lathe('p', 'w_ink', (0, 0, 0), [(0, .074), (.034, .070), (.060, .050), (.074, .018), (.070, .014)], 24) if s > 0 else 0), lambda K, s: (cuff(K, 'w_ink', s, 0, None, y0=-.034), [K.tube('p', 'w_wine', [(.0575 * cos(a), y + .004 * sin(2 * a), .0575 * sin(a)) for a in np.linspace(0, 2 * pi, 25)], .0052, 6) for y in (-.020, -.002, .016, .034, .050)]))
feet('rogue', lambda K, s: boot(K, 'w_ink', 'dleatd', s, .182, 'w_wine', strap_=('dleatd', 'w_steel'), toe=0))
@mdl
def qhat_rogue(K):   # глубокий капюшон с острым затылком: вырез под лицо, кант
    n, m = 41, 19; C_ = np.array((0, -.195, .004)); V = []
    for j in range(m):
        u = j / (m - 1) * 2.40 + .02; w = 1.02 * min(1, max(0, (u - .56) / .42)) ** .55 * (1 - .22 * max(0, (u - 1.75) / .7)); r = .240 if u < 1.75 else .240 * (1 + .10 * ((u - 1.75) / .65) ** 2)
        for i in range(n): a = -pi / 2 + w + i / (n - 1) * (2 * pi - 2 * w); q = np.array((r * sin(u) * cos(a), r * cos(u) * 1.03, r * sin(u) * sin(a) * 1.04)); bk = max(0, sin(a)) * max(0, sin(u)) ** 2 * max(0, cos(u - .75)) ** 4; q += np.array((0, .060 * bk, .125 * bk)); q *= 1 + .012 * cos(9 * a) * max(0, u - 1.2); V.append(tuple(C_ + q))
    F = [[j * n + i, j * n + i + 1, j * n + n + i + 1, j * n + n + i] for j in range(m - 1) for i in range(n - 1)]; q_ = K.sc.get('w_coal', 1.); uv = [(i / (n - 1) * 1.4 / q_, j / (m - 1) * .56 / q_) for j in range(m) for i in range(n)]; K.put('p', 'w_coal', V, F, True, uv, ref=(*C_, 1.)); K.put('p', 'w_wine', [tuple(C_ + (np.array(v) - C_) * .972) for v in V], F, True, uv, ref=tuple(C_))
    E = [V[j * n] for j in range(4, m)][::-1] + [V[j * n + n - 1] for j in range(4, m)]; line(K, 'w_ink', E, .0135, 9); dash(K, 'w_wine', [C_ + (np.array(p) - C_) * 1.050 for p in E], .0026, .018); line(K, 'w_ink', [V[(m - 1) * n + i] for i in range(n)], .010, 7); line(K, 'w_coald', [C_ + np.array((0, .243 * cos(a) * 1.03, .250 * sin(a))) for a in np.linspace(-.40, .55, 12)], .005, 6)
@mdl
def qknife(K):   # кривой кинжал: широкое лезвие, кольцо в навершии
    f = [(.0 + .010, .04), (.026, .10), (.030, .18), (.018, .27), (-.022, .345), (-.012, .26), (-.014, .16), (-.018, .04)]; K.at((0, 0, .004)); poly(K, 'w_steel', f, .008, .0035); K.at(); K.tube('p', 'bronze', [(-.046, .052, 0), (-.022, .036, 0), (.022, .036, 0), (.046, .020, 0)], [.008, .011, .011, .008], 9); wrap(K, -.060, .030, .0135, 'w_wine'); K.tube('p', 'bronze', ring((0, -.083, 0), .017, 'z', 21), .0052, 7); K.box('p', 'dark', (.006, .150, -.0055), (.004, .10, .002), .0006)
# ---------- паладин: белые латы с золотом, лазурный табард и плащ, солнце ----------
def sun(K, p, r, yaw=0., pitch=0., m='gold'): star(K, m, p, r, yaw, pitch, 10, .60, .007); K.at(tuple(p), yaw, pitch); K.ball('p', 'gwarm', (0, 0, -.007), (r * .40, r * .40, r * .22), 14); K.tube('p', m, ring((0, 0, -.007), r * .44, 'z', 21), r * .075, 6); K.at()
@mdl
def qtop_paladin(K):
    tunic(K, 'w_azured', 'w_azured', 'gold', y1=.545); Y = np.linspace(.350, .535, 12); K.lathe('p', 'w_white', (0, 0, 0), [(rad(y) + .010 + .010 * np.exp(-((y - .468) / .045) ** 2), y) for y in Y], 40, squash=SQ); [line(K, 'gold', [tp(t, y, .013) for t in np.linspace(0, 2 * pi, 41)], .0062, 7) for y in (.352, .533)]; line(K, 'gold', [tp(FR, y, .022 + .004 * sin((y - .35) * 17)) for y in (.36, .40, .43)], .0055, 6)
    [line(K, 'gold', [tp(FR + s * a, y, .021 if y > .41 else .014) for a, y in ((.0, .425), (.35, .438), (.75, .462), (1.15, .505), (1.35, .530))], .0050, 6) for s in (-1, 1)]; sun(K, tp(FR, .480, .026), .042, 0, -.05); [stud(K, 'gold', tp(FR + s * a, .372, .014), .0062, tp(FR + s * a, 0)) for s in (-1, 1) for a in (.35, .7, 1.05, 1.4, 1.8, 2.3, 2.8)]
    K.lathe('p', 'w_white', (0, 0, 0), [(.118, .540), (.132, .556), (.142, .582), (.135, .582), (.116, .552)], 34, squash=.92); K.tube('p', 'gold', [(.139 * cos(t), .583, .128 * sin(t)) for t in np.linspace(0, 2 * pi, 37)], .0052, 6); cape(K, 'w_azure', 'w_azured', .425, .115, .205, .540, .150, 'w_moon', 'gold', 5)
@mdl
def qhem_paladin(K):
    skirt(K, 'w_azured', 'w_azured', [(FR + .1 + i * 1.02, FR + 1.22 + i * 1.02, .120) for i in range(6)], fl=.36, nf=14, amp=.005, edge='gold'); skirt(K, 'w_azure', 'w_moon', [(FR - .34, FR + .34, .190)], fl=.36, nf=6, amp=.003, o=.017, edge='gold', trim='w_moon', tw=.14)
    for s in (-1, 1):   # набедренники тремя пластинами
        for i in range(3): t = FR + s * 1.02; L = .044; sheet(K, 'w_white', 'w_steel', lambda u, v: (lambda tt, r: (r * cos(tt), .338 - i * .034 - v * L * (1 + .25 * cos((u - .5) * pi)), r * .90 * sin(tt)))(t + (u - .5) * 1.02, (.176 + .015 * i + .014 * v)), 12, 3, (0, .3, 0), .006, 'gold')
    belt(K, 'w_tan', 'gold', .345, .036, .163, 'w_moon', 1.0); p = (0, .345, -.158); sun(K, p, .030)
def _a(K, s):
    sleeve(K, 'w_mail', 'w_dark', s, .93); K.lathe('p', 'w_white', (0, 0, 0), [(0, .084), (.040, .080), (.070, .058), (.088, .018), (.092, -.006), (.086, -.006)], 28).tube('p', 'gold', ring((0, -.004, 0), .091, 'y', 31), .0068, 7).lathe('p', 'w_white', (0, -.030, 0), [(.078, .024), (.086, .004), (.088, -.008), (.080, -.008)], 28).tube('p', 'gold', ring((0, -.038, 0), .087, 'y', 31), .0052, 7); K.tube('p', 'gold', [(.0, .087, -.030), (0, .060, -.071), (0, .018, -.091)], .0055, 6).tube('p', 'gold', [(.0, .087, .030), (0, .060, .071), (0, .018, .091)], .0055, 6); K.ball('p', 'gold', (0, .086, 0), (.022, .012, .022), 14)
arms('paladin', _a, lambda K, s: (cuff(K, 'w_white', s, .010, 'gold', y0=-.036), K.tube('p', 'gold', ring((0, -.032, 0), .053, 'y', 25), .0052, 6)))
feet('paladin', lambda K, s: (boot(K, 'w_steel', 'dark', s, .182, 'gold', cap_='w_white'), sheet(K, 'w_white', 'w_steel', lambda u, v: (s * .081 + (.0645 + .004 * v) * cos(FR + (u - .5) * 2.4), .070 + v * .120 + .014 * v * cos((u - .5) * pi), (.0645 + .004 * v) * sin(FR + (u - .5) * 2.4)), 12, 6, (s * .081, .12, 0), .006, 'gold'), K.ball('p', 'gold', (s * .081, .192, -.068), (.015, .015, .009), 12)))
@mdl
def qhat_paladin(K):   # открытый шлем: белая эмаль, золотой обруч с лучами, крылышки
    K.lathe('p', 'w_white', (0, -.10, 0), [(.206, 0), (.212, .012), (.208, .085), (.178, .148), (.108, .196), (0, .214)], 38); K.lathe('p', 'w_azured', (0, -.10, 0), [(.199, .07), (.200, 0)], 30); K.lathe('p', 'gold', (0, -.10, 0), [(.207, -.008), (.219, -.004), (.221, .030), (.211, .034)], 38); K.tube('p', 'gold', [(0, -.10 + .214 * cos(a), .214 * sin(a)) for a in np.linspace(-1.25, 1.45, 15)], .0125, 8)
    [K.tube('p', 'gold', [(.214 * cos(t), -.070, .214 * sin(t)), ((.222 - .004 * (i % 2)) * cos(t), -.035, .222 * sin(t)), (.224 * cos(t), .012 + (.052 if i == 4 else .030 if i % 2 == 0 else .0), .224 * sin(t))], [.012, .010, .002], 7) for i, t in enumerate(np.linspace(FR - 1.15, FR + 1.15, 9))]; sun(K, (0, -.052, -.226), .036)
# ---------- жрец: ряса, стола с вышивкой, пяльцы вместо нимба, игольница и катушка ----------
@mdl
def qtop_cleric(K):
    tunic(K, 'w_milk', 'w_milk'); f = lambda u, v, e=0.: (lambda t, r: (r * cos(t), .554 - v * (.085 + .030 * max(0, -sin(t)) ** 3), r * .90 * sin(t)))(u * 2 * pi + FR, .116 + .068 * v ** .8 + e); sheet(K, 'w_milkb', 'w_ruby', f, 48, 6, (0, .50, 0), .006); line(K, 'gold', [f(u, 1., .001) for u in np.linspace(0, 1, 49)], .0062, 7); line(K, 'w_ruby', [tp(t, .552, .006) for t in np.linspace(0, 2 * pi, 37)], .013, 8)
    for s in (-1, 1): P = [(FR + s * 1.9, .558, .020), (FR + s * 1.0, .545, .034), (FR + s * .52, .500, .040), (FR + s * .34, .440, .030), (FR + s * .32, .375, .020)]; g = lambda u, v: tp(np.interp(v, np.linspace(0, 1, 5), [p[0] for p in P]) + (u - .5) * .30 * (1 - .3 * (v < .3)), np.interp(v, np.linspace(0, 1, 5), [p[1] for p in P]), np.interp(v, np.linspace(0, 1, 5), [p[2] for p in P])); sheet(K, 'w_ruby', 'w_ruby', g, 5, 18, (0, .45, 0), .005); [line(K, 'gold', [g(u, v) for v in np.linspace(0, 1, 19)], .0040, 6) for u in (0, 1)]
    btn(K, tuple(tp(FR, .497, .036)), .026, 0, .15, 'gold', 'cred')
@mdl
def qhem_cleric(K):
    skirt(K, 'w_milk', 'w_milk', [(FR + i * 1.571 - .85, FR + i * 1.571 + .85, .222) for i in range(4)], fl=.34, nf=13, amp=.008, trim='w_ruby', tw=.13, edge='gold', sway=.10); skirt(K, 'w_ruby', 'w_ruby', [(FR + s * .335 - .16, FR + s * .335 + .16, .185) for s in (-1, 1)], fl=.40, nf=4, amp=.002, o=.012, edge='gold', sway=.13)
    for s in (-1, 1): t = FR + s * .335; r = .150 + .012 + .130 * .40; K.sway(.13, (.16 * cos(t), .35, .14 * sin(t)), .3); star(K, 'gold', ((r + .006) * cos(t), .220, (r + .008) * .90 * sin(t)), .020, np.arctan2(-cos(t), -sin(t)), .35, 4, .42); [line(K, 'gold', [((.150 + .012 + .185 * .40) * cos(t + q * .045), .166, (.150 + .012 + .185 * .40) * .9 * sin(t + q * .045)), ((.234) * cos(t + q * .045), .142, .234 * .9 * sin(t + q * .045))], .0036, 5) for q in (-3, -2, -1, 0, 1, 2, 3)]
    K.sway(0); line(K, 'gold', [(.161 * cos(t), .345 + .003 * sin(9 * t), .142 * sin(t)) for t in np.linspace(0, 2 * pi, 49)], .0095, 8); line(K, 'gold', [(.160 * cos(t), .333 + .003 * sin(9 * t + 2), .141 * sin(t)) for t in np.linspace(0, 2 * pi, 49)], .0085, 8)
    K.at((-.158, .305, -.082)); K.lathe('p', 'cred', (0, 0, 0), [(0, -.028), (.026, -.022), (.037, 0), (.028, .020), (0, .026)], 20); [K.tube('p', 'cgreen', [(0, .026, 0), (.028 * cos(a), .017, .028 * sin(a))], [.006, .002], 5) for a in np.arange(5) / 5 * 2 * pi]; [K.tube('p', 'steel', [(0, 0, 0), (.055 * cos(a) * cos(b), .055 * sin(b), .055 * sin(a) * cos(b))], .0014, 4).ball('p', m, (.055 * cos(a) * cos(b), .055 * sin(b), .055 * sin(a) * cos(b)), .0055, 8) for a, b, m in ((-2.2, .5, 'w_lemon'), (-1.4, .2, 'ivory'), (-1.9, -.2, 'cblue'), (-2.9, .1, 'gold'))]; K.at()
arms('cleric', lambda K, s: sleeve(K, 'w_milk', 'w_milk', s, 1.02), lambda K, s: (cuff(K, 'w_milk', s, .036, 'gold', y0=-.030, y1=.054), K.lathe('p', 'w_ruby', (0, 0, 0), [(.038, .010), (.082, .052)], 24), K.lathe('p', 'w_ruby', (0, 0, 0), [(.0725, .032), (.0885, .050), (.0885, .054)], 26)))
feet('cleric', lambda K, s: (boot(K, 'w_milk', 'w_tand', s, .150, 'gold'), line(K, 'w_ruby', [(s * .082 - .060, .070, -.050), (s * .082, .108, -.070), (s * .082 + .060, .070, -.050)], .010, 8), btn(K, (s * .082, .110, -.086), .017, 0, .9, 'gold', 'cred')))
@mdl
def qhat_cleric(K):   # шапочка-камилавка, а за головой пяльцы с вышитым солнцем, они же нимб
    K.lathe('p', 'w_milkb', (0, -.10, .004), [(.204, 0), (.210, .010), (.208, .075), (.190, .120), (.130, .150), (0, .160)], 36); K.lathe('p', 'w_ruby', (0, -.10, .004), [(.206, -.006), (.216, -.002), (.217, .036), (.208, .040)], 36); [K.tube('p', 'gold', ring((0, y, .004), r, 'y', 41), .0056, 7) for y, r in ((-.104, .215), (-.061, .2165))]; [star(K, 'gold', (.2195 * cos(t), -.083, .004 + .2195 * sin(t)), .013, np.arctan2(-cos(t), -sin(t)), 0, 4, .40, .003) for t in np.arange(14) / 14 * 2 * pi + FR]
    [line(K, 'gold', [(.05 * cos(a), .058, .004 + .05 * sin(a)), (.135 * cos(a), .046, .004 + .135 * sin(a)), (.205 * cos(a), -.010, .004 + .205 * sin(a))], .0045, 6) for a in np.arange(6) / 6 * 2 * pi]; K.ball('p', 'gold', (0, .066, .004), (.020, .014, .020), 14)
    Z = .235; K.at((0, .02, Z), 0, -.10); [K.tube('p', m, ring((0, 0, z), r, 'z', 49), w, 9) for m, z, r, w in (('woodlight', 0, .275, .0125), ('gold', -.012, .258, .0058))]; K.box('p', 'gold', (0, .290, 0), (.030, .026, .030), .006).tube('p', 'gold', [(0, .295, 0), (0, .335, 0)], .007, 8).ball('p', 'gold', (0, .340, 0), .013, 10)
    for i in range(24): a = i / 24 * 2 * pi; L = .150 if i % 2 else .200; [K.tube('p', 'gwarm' if i % 2 == 0 else 'w_lemon', [(.262 * cos(a), .262 * sin(a), -.004), ((.262 - .262 + L) * cos(a), L * sin(a), -.006)], .0040, 5)]
    K.tube('p', 'gwarm', ring((0, 0, -.006), .150, 'z', 41), .0055, 6); K.at(); K.tube('p', 'gold', [(0, -.06, .205), (0, -.05, .250)], .010, 8)
# ---------- бард: дублет с прорезями, жабо, полуплащ на одном плече ----------
@mdl
def qtop_bard(K):
    tunic(K, 'w_rose', 'w_rosed'); [sheet(K, 'w_lemon', 'w_lemon', lambda u, v: tp(FR + s * a + (u - .5) * .11 * sin(pi * v) , .352 + v * .150, .003 + .010 * sin(pi * v) * sin(pi * u)), 4, 8, (0, .42, 0), .004) for s in (-1, 1) for a in (.36, .72, 1.10)]; [line(K, 'gold', [tp(FR + s * a + q * .062 * sin(pi * v), .352 + v * .150, .009) for v in np.linspace(0, 1, 9)], .0032, 5) for s in (-1, 1) for a in (.36, .72, 1.10) for q in (-1, 1)]
    sheet(K, 'w_rosed', 'w_rosed', lambda u, v: tp(FR + (u - .5) * .24, .336 + v * .195, .006), 4, 10, (0, .42, 0), .004); [btn(K, tuple(tp(FR, y, .013)), .0135, 0, 0, 'gold', 'cred') for y in (.360, .398, .436, .474)]
    for r_, (y, o) in enumerate(((.553, .050), (.540, .062))): sheet(K, 'w_milk', 'w_milk', lambda u, v: (lambda t: (lambda r: (r * cos(t), y + .013 * sin(26 * t + r_ * 2) * v ** .5 - .006 * v, r * .94 * sin(t)))(.108 + o * v))(u * 2 * pi), 156, 3, (0, -2. if r_ else 3., 0), .003)
    K.sway(.15, (.10, .53, .10), .3); q_ = lambda u, v, e=0.: (lambda t: (lambda r: (r * cos(t), .546 - v * (.265 + .02 * cos(t * 3)), r * .95 * sin(t)))(.128 + .075 * v ** .7 + .009 * v * cos(12 * t) + e))(-.75 + u * 2.7); sheet(K, 'w_rosed', 'w_lemon', q_, 34, 9, (0, .42, 0), .006); sheet(K, 'gold', 'gold', lambda u, v: q_(u, .93 + .075 * v, .0035), 34, 2, (0, .3, 0), .004); K.sway(0); line(K, 'gold', [tp(FR + q, .528 - .035 * (1 - (q / .9) ** 2), .020) for q in np.linspace(-.9, .8, 14)], .0055, 6); K.ball('p', 'gold', tuple(tp(FR + .82, .530, .024)), (.019, .019, .012), 14)
@mdl
def qhem_bard(K):
    skirt(K, 'w_rose', 'w_lemon', [(FR + .10 + i * .87, FR + 1.03 + i * .87, .105) for i in range(7)], fl=.50, nf=8, amp=.004, edge='gold', trim='w_rosed', tw=.24); belt(K, 'w_rosed', 'gold', .345, .030, .158, 'w_lemon'); [(K.tube('p', 'gold', [(.160 * cos(t), .328, .141 * sin(t)), (.176 * cos(t), .300, .157 * sin(t))], .0035, 5), K.ball('p', 'gold', (.180 * cos(t), .290, .160 * sin(t)), .0125, 10)) for t in np.arange(7) / 7 * 2 * pi + FR + .45]
    K.at((.160, .320, -.050), -.9, 0, .15); K.tube('p', 'ivory', [(0, .02, -.012), (0, -.085, -.018)], [.015, .015], 12); [K.tube('p', 'cred', ring((0, y, -.015), .016, 'y', 13), .0035, 5) for y in (-.01, -.06)]; K.at()
arms('bard', lambda K, s: (sleeve(K, 'w_rose', 'w_rosed', s, 1.20), [sheet(K, 'w_lemon', 'w_lemon', lambda u, v: (lambda a, y: (lambda r: (r * cos(a), y, r * sin(a)))(np.interp(y, (-.056, -.020, .012, .044), (.070, .0905, .0895, .073)) + .005 * sin(pi * v)))(t + (u - .5) * .34 * sin(pi * v), .044 - v * .098), 4, 7, (0, 0, 0), .004) for t in np.arange(6) / 6 * 2 * pi], K.tube('p', 'gold', ring((0, -.064, 0), .069, 'y', 25), .0068, 7)), lambda K, s: (cuff(K, 'w_rosed', s, .0, 'gold', y0=-.030, y1=.040), sheet(K, 'w_milk', 'w_milk', lambda u, v: (lambda a: ((.050 + .034 * v) * cos(a), .036 + .022 * v + .008 * sin(14 * a) * v, (.050 + .034 * v) * sin(a)))(u * 2 * pi), 84, 3, (0, -2., 0), .003)))
def _b(K, s): x = s * .082; boot(K, 'w_rosed', 'dleatd', s, .172, 'gold', fold='w_lemon'); [K.ball('p', 'w_lemon', (x + q * .030, .098, -.092), (.030, .018, .016), 14) for q in (-1, 1)]; K.ball('p', 'gold', (x, .098, -.102), .013, 10)
feet('bard', _b)
@mdl
def qhat_bard(K):   # широкий берет набекрень, страусиное перо, брошь-лютня
    K.at((.030, -.040, 0), 0, 0, -.17); V = lambda t, r: r * (1 + .022 * cos(11 * t)); f = lambda u, v: (lambda t: (lambda r, y: (V(t, r) * cos(t), y, V(t, r) * sin(t)))(np.interp(v, (0, .25, .5, .75, 1), (.190, .272, .284, .200, .0)), np.interp(v, (0, .25, .5, .75, 1), (.0, .026, .062, .108, .122))))(u * 2 * pi); sheet(K, 'w_rose', 'w_rosed', f, 66, 12, (0, .04, 0), .006); K.lathe('p', 'w_rosed', (0, -.034, 0), [(.196, 0), (.206, .004), (.206, .034), (.192, .040)], 36); [K.tube('p', 'gold', ring((0, y, 0), .206, 'y', 41), .0050, 6) for y in (-.030, .002)]
    K.ball('p', 'gold', (0, .124, 0), (.018, .012, .018), 12); P = np.array([(.205, .02, -.05), (.262, .115, -.010), (.285, .215, .060), (.262, .300, .150), (.200, .345, .245), (.130, .335, .320)]); s_ = np.linspace(0, 1, len(P)); c = lambda v: np.array([np.interp(v, s_, P[:, k]) for k in range(3)]); line(K, 'ivory', [c(v) for v in np.linspace(0, 1, 6)], [.007, .006, .005, .004, .003, .002], 7)
    for i in range(30):   # перо: каждая бородка отдельно, пышное
        v = .06 + .94 * i / 29; b = c(v); L = .070 * sin(pi * (.18 + .78 * v)) + .014
        for s in (-1, 1): K.sway(.08, (.205, .02, -.05), .2); K.tube('p', 'w_azure' if i % 3 else 'w_white', [tuple(b), tuple(b + np.array((s * L * .55, .010, .012))), tuple(b + np.array((s * L * .95, -.018, .040)))], [.0085, .0100, .0025], 6)
    K.sway(0); K.ball('p', 'gold', (.196, .005, -.075), (.016, .024, .024), 14).ball('p', 'cred', (.208, .005, -.078), .011, 10); K.at()
# ---------- алхимик: рабочий плащ, прожжённый фартук, перчатки, медный бак за спиной ----------
@mdl
def qtop_alchemist(K):
    tunic(K, 'w_must', 'w_mustd', None, collar=.040); g = lambda u, v, e=0.: tp(FR + (u - .5) * (1.75 - .75 * max(0, v - .55) / .45), .335 + v * .175, .009 + e); sheet(K, 'w_apron', 'dleatd', g, 16, 9, (0, .42, 0), .007); dash(K, 'w_furl', [g(.05, v, .006) for v in np.linspace(.03, .96, 26)] + [g(u, .955, .006) for u in np.linspace(.08, .92, 18)] + [g(.95, v, .006) for v in np.linspace(.96, .03, 26)], .0022, .014); [strap(K, 'w_apron', [(FR + s * .48, .505), (FR + s * .75, .535), (FR + s * 1.4, .545)], .022, .013) for s in (-1, 1)]; [K.ball('p', 'copper', tuple(tp(FR + s * .46, .497, .020)), .0105, 10) for s in (-1, 1)]
    sheet(K, 'w_apron', 'dleatd', lambda u, v: tp(FR + (u - .5) * .92, .352 + v * .062, .018 + .006 * sin(pi * u)), 10, 4, (0, .4, 0), .005)
    for x, m, h in ((-.30, 'ggreen', .0), (-.02, 'gviolet', .008), (.27, 'gred', -.004)): p = tp(FR + x, .398 + h, .022); K.lathe('p', m, tuple(p), [(0, -.022), (.0125, -.022), (.0135, .012), (.007, .024), (.007, .032), (0, .032)], 14); K.lathe('p', 'coir', tuple(p + np.array((0, .032, 0))), [(0, 0), (.0072, 0), (.0082, .012), (0, .013)], 10)
    [K.ball('p', 'pit', tuple(tp(FR + a, y, .0085)), (r, r * .8, .0035), 10) for a, y, r in ((.42, .458, .011), (.30, .474, .006), (-.38, .468, .008))]
    K.at((0, .420, .185)); K.lathe('p', 'copper', (0, -.085, 0), [(0, 0), (.040, .004), (.062, .022), (.066, .050), (.066, .115), (.058, .145), (.030, .162), (.018, .166), (.018, .180), (0, .180)], 30); [K.tube('p', 'bronze', ring((0, y, 0), .0668, 'y', 33), .0058, 7) for y in (-.040, .028)]; [K.ball('p', 'bronze', (.0685 * cos(a), y, .0685 * sin(a)), .0046, 7) for y in (-.040, .028) for a in np.arange(12) / 12 * 2 * pi]
    K.ball('p', 'bronze', (.0, -.006, .060), (.026, .026, .012), 18).ball('p', 'ggreen', (0, -.006, .066), (.019, .019, .010), 16); K.tube('p', 'glass', [(.028, .085, .0), (.060, .150, .0), (.105, .140, -.030), (.120, .075, -.080)], .0100, 10); K.tube('p', 'ggreen', [(.028, .085, .0), (.060, .150, .0), (.105, .140, -.030), (.120, .075, -.080)], .0060, 8); K.lathe('p', 'copper', (-.030, .062, .010), [(0, 0), (.013, 0), (.011, .085), (.018, .092), (.018, .098), (0, .098)], 14); K.at()
@mdl
def qhem_alchemist(K):
    skirt(K, 'w_must', 'w_mustd', [(FR + .62, FR + 2.05, .195), (FR + 1.95, FR + 3.18, .200), (FR + 3.10, FR + 4.33, .200), (FR + 4.23, FR + 5.66, .195)], fl=.32, nf=11, amp=.007, edge='w_mustd', sway=.12); skirt(K, 'w_apron', 'dleatd', [(FR - .68, FR + .68, .165)], fl=.36, nf=5, amp=.003, o=.006, edge='dleatd'); belt(K, 'dleatd', 'copper', .345, .034, .162, 'w_furl')
    for a, m in ((.95, 'gviolet'), (1.30, 'ggreen'), (-1.1, 'gred')): t = FR + a; K.at((.176 * cos(t), .318, .157 * sin(t))); K.lathe('p', m, (0, -.030, 0), [(0, 0), (.018, .002), (.023, .014), (.018, .030), (.0085, .038), (.0085, .048), (0, .048)], 16).tube('p', 'dleatd', ring((0, -.006, 0), .0195, 'y', 17), .0042, 6); K.lathe('p', 'coir', (0, .018, 0), [(0, 0), (.0088, 0), (.010, .013), (0, .014)], 10); K.at()
arms('alchemist', lambda K, s: (sleeve(K, 'w_must', 'w_mustd', s, 1.0), K.lathe('p', 'w_mustd', (0, 0, 0), [(.062, -.070), (.071, -.072), (.073, -.090), (.068, -.108), (.060, -.106)], 24)), lambda K, s: (fore_at(K, s), K.lathe('p', 'w_glove', (0, 0, 0), [(.052, -.040), (.066, -.040), (.068, -.030), (.056, -.008), (.0535, .030), (.052, .062), (.044, .066)], 24), K.tube('p', 'dleatd', ring((0, .016, 0), .0555, 'y', 23), .0052, 6), K.box('p', 'copper', (0, .016, -.057), (.020, .018, .008), .003)))
feet('alchemist', lambda K, s: (boot(K, 'w_glove', 'dark', s, .186, None, .071, cap_='w_apron'), K.tube('p', 'w_glove', ring((s * .081, .184, 0), .0625, 'y', 25), .0085, 8)))
@mdl
def qhat_alchemist(K):   # кожаный шлем лаборанта, очки-гогглы, медный клапан с паром
    K.lathe('p', 'w_apron', (0, -.10, 0), [(.204, 0), (.211, .010), (.207, .080), (.178, .142), (.110, .186), (0, .204)], 36); [dash(K, 'w_furl', [(.2095 * sin(a) * cos(t), -.10 + .207 * cos(a), .2095 * sin(a) * sin(t)) for a in np.linspace(.12, 1.52, 24)], .0026, .017) for t in np.arange(6) / 6 * 2 * pi]; K.lathe('p', 'dleatd', (0, -.10, 0), [(.206, .012), (.217, .014), (.217, .046), (.208, .050)], 36); K.tube('p', 'w_furl', [(.209 * cos(t), -.102, .209 * sin(t)) for t in np.linspace(0, 2 * pi, 41)], .013, 8)
    for s in (-1, 1): d = np.array((s * .080, -.060, -.196)); K.at(tuple(d), -s * .36, -pi / 2 + .22); K.lathe('p', 'copper', (0, 0, 0), [(.050, -.014), (.068, -.014), (.070, .016), (.066, .030), (.056, .034), (.050, .020)], 28).lathe('p', 'ggreen', (0, .016, 0), [(0, .008), (.030, .006), (.052, 0), (.052, -.006), (0, -.006)], 24); [K.ball('p', 'bronze', (.062 * cos(a), .033, .062 * sin(a)), .0050, 7) for a in np.arange(8) / 8 * 2 * pi]; K.at()
    K.tube('p', 'copper', [(-.018, -.052, -.222), (0, -.048, -.228), (.018, -.052, -.222)], .0095, 8); K.at((.085, .070, .040), 0, .12, -.34); K.lathe('p', 'copper', (0, 0, 0), [(.038, -.012), (.038, .006), (.024, .012), (.022, .075), (.032, .084), (.032, .096), (.020, .098), (0, .092)], 20); K.tube('p', 'bronze', ring((0, .040, 0), .024, 'y', 17), .005, 6); K.at((-.080, .072, .030), 0, .1, .30); K.lathe('p', 'gviolet', (0, 0, 0), [(0, 0), (.024, 0), (.028, .024), (.014, .048), (.014, .064), (0, .064)], 16).lathe('p', 'coir', (0, .064, 0), [(0, 0), (.0145, 0), (.017, .018), (0, .019)], 10); K.tube('p', 'dleatd', ring((0, .014, 0), .028, 'y', 19), .006, 6); K.at()
# ---------- купленная броня: надевается поверх своего костюма ----------
@mdl
def qmail_quilt(K):   # стёганка из одеяла: заплатки и большие пуговицы
    sheet(K, 'w_quilt', 'w_sand', lambda u, v: tp(FR + .10 + u * (2 * pi - .20), .325 + v * .195, .026 + .006 * sin(v * pi)), 40, 9, (0, .42, 0), .012, 'w_wine'); [btn(K, tuple(tp(FR, y, .040)), .019, 0, 0, 'cyel', 'cred') for y in (.360, .410, .460)]; [(on(K, FR + a, y, .034), patch(K, tuple(tp(FR + a, y, .035)), np.arctan2(-cos(FR + a), -sin(FR + a) / SQ), 0, .050, m, .2)) for a, y, m in ((.75, .385, 'w_brick'), (-.80, .455, 'w_leaf'), (2.6, .43, 'w_lemon'))]
@mdl
def qmail_clips(K):   # кольчуга из скрепок: сетка и настоящие скрепки по подолу
    Y = np.linspace(.312, .528, 10); K.lathe('p', 'w_mail', (0, 0, 0), [(rad(y) + .026, y) for y in Y], 40, squash=SQ); [line(K, 'w_dark', [tp(t, y, .028) for t in np.linspace(0, 2 * pi, 41)], .0062, 7) for y in (.528,)]
    for i in range(18): t = i / 18 * 2 * pi; m = ('w_steel', 'w_steel', 'cred', 'w_steel', 'cblue')[i % 5]; on(K, t, .318, .030); [line(K, m, q, .0026, 5) for q in ([(-.008, -.004, 0), (-.008, .022, 0), (0, .030, 0), (.008, .022, 0), (.008, -.020, 0), (.001, -.027, 0), (-.005, -.020, 0), (-.005, .012, 0)],)]; K.at()
    for s in (-1, 1): line(K, 'w_steel', [tp(FR + s * .10, .500, .032), tp(FR + s * .10, .44, .034), tp(FR + s * .02, .425, .036)], .004, 6)
@mdl
def qmail_lids(K):   # латы из крышек от банок
    for r_, (y, n) in enumerate(((.362, 9), (.418, 9), (.474, 9))):
        for i in range(n): t = FR + (i + .5 * (r_ % 2)) / n * 2 * pi; on(K, t, y, .030 - .004 * r_); K.at(K.T, np.arctan2(-cos(t), -sin(t) / SQ), -pi / 2 - .18); m = ('w_steel', 'gold', 'w_steel', 'cred', 'w_steel', 'copper', 'cgreen')[(i * 3 + r_ * 2) % 7]; K.lathe('p', m, (0, 0, 0), [(0, .006), (.028, .006), (.030, .009), (.042, .009), (.046, .005), (.046, -.006), (.040, -.006)], 26); K.tube('p', 'w_steel', ring((0, .008, 0), .020, 'y', 19), .0022, 5); K.at()
    band(K, 'dleatd', .500, .522, .022, edge='w_steel')
@mdl
def qmail_curtain(K):   # занавеска с бахромой и кольцами от карниза
    cape(K, 'w_curt', 'w_moon', .43, .125, .215, .545, .172, None, 'gold', 7, 0., .16); K.sway(.16, (0, .545, .172), .3); [K.tube('p', 'gold', [(x, .112 + .0 * x, .205 - .9 * x * x), (x, .088, .207 - .9 * x * x)], [.006, .003], 5) for x in np.linspace(-.205, .205, 28)]; K.sway(0); [K.at((x, .560, .150 - 1.6 * x * x), 0, 0) and K.tube('p', 'gold', ring((0, 0, 0), .016, 'z', 17), .0036, 6) for x in np.linspace(-.10, .10, 5)]; K.at()
# ---------- жители деревни ----------
@mdl
def qhat_straw(K):   # соломенная шляпа: плетёные кольца, лента, выбившиеся соломинки
    for i in range(17): u = i / 16; r = .205 + .125 * u; line(K, 'qhay', [(r * cos(t), .012 - .030 * u ** 2 + .010 * sin(t * 2 + .6) * u, r * sin(t)) for t in np.linspace(0, 2 * pi, 41)], .0066, 5)
    for i in range(15): u = i / 14; r = .206 * np.sqrt(max(0, 1 - (u * .985) ** 2.6)) + .004; line(K, 'qhay', [(r * cos(t), .014 + .135 * u, r * sin(t)) for t in np.linspace(0, 2 * pi, 33)], .0072, 5)
    K.lathe('p', 'cred', (0, 0, 0), [(.208, .016), (.216, .020), (.214, .048), (.206, .052)], 34); K.box('p', 'cred', (.10, .034, .195), (.075, .040, .014), .006); g = np.random.default_rng(4)
    [line(K, 'qhay', [(r * cos(t), -.018, r * sin(t)), ((r + .035) * cos(t + d), -.026 + e, (r + .035) * sin(t + d))], .0035, 4) for t, r, d, e in ((g.uniform(0, 6.28), .322, g.uniform(-.05, .05), g.uniform(-.012, .02)) for _ in range(16))]
@mdl
def qhat_kerch(K):   # косынка с узлом на затылке
    f = lambda u, v: (lambda t, r: (r * cos(t), .128 * cos(v * 1.62) + .012 - .055 * v * v * max(0, sin(t)), r * sin(t)))(u * 2 * pi, .216 * sin(min(1.57, v * 1.62)) + .002)
    sheet(K, 'cred', 'cred', f, 40, 9, (0, 0, 0), .006); line(K, 'ivory', [f(u, 1) for u in np.linspace(0, 1, 41)], .007, 6); K.ball('p', 'cred', (0, -.040, .235), .032, 10)
    [sheet(K, 'cred', 'cred', lambda u, v: (s * (.012 + .055 * v) + (u - .5) * (.024 + .035 * v), -.045 - .085 * v, .240 + .030 * v), 4, 5, (0, -.08, 0), .005) for s in (-1, 1)]
    [K.ball('p', 'ivory', tuple(np.array(f(u, v)) * (1.012, 1.02, 1.012)), (.011, .009, .011), 8) for v, n in ((.35, 6), (.62, 10), (.86, 13)) for u in (np.arange(n) + v) / n]
@mdl
def qbask(K):   # корзина с яблоками
    for i in range(9): line(K, 'qhay', [((.095 + .006 * i) * cos(t), .010 + .016 * i + .004 * sin(t * 10 + i * pi), (.075 + .005 * i) * sin(t)) for t in np.linspace(0, 2 * pi, 41)], .010, 6)
    K.lathe('p', 'qhay', (0, 0, 0), [(0, .012), (.09, .012), (.09, 0), (0, 0)], 20, squash=.8); line(K, 'woodlight', [(.140 * cos(t), .14 + .17 * sin(t), 0) for t in np.linspace(0, pi, 17)], .010, 8)
    [K.ball('p', m, p, .042, 12) for m, p in (('cred', (.05, .14, .03)), ('w_lemon', (-.05, .14, .03)), ('cred', (-.01, .15, -.04)), ('cgreen', (.075, .13, -.035)), ('cred', (-.085, .13, -.03)))]; [K.tube('p', 'bark', [(x, .18, z), (x + .008, .205, z)], .004, 5) for x, z in ((.05, .03), (-.05, .03), (-.01, -.04))]
@mdl
def qbroom(K):   # метла: ось хвата посередине черенка
    line(K, 'woodlight', [(0, .42, 0), (0, -.34, 0)], .014, 10); K.lathe('p', 'coir', (0, -.36, 0), [(.018, .06), (.030, .045), (.032, 0), (.024, -.01)], 14); g = np.random.default_rng(2)
    [line(K, 'qhay', [(.016 * cos(t), -.35, .012 * sin(t)), (r * .6 * cos(t), -.45, r * .4 * sin(t)), (r * cos(t), -.56 + g.uniform(-.02, .02), r * .5 * sin(t))], .0055, 4) for t, r in ((g.uniform(0, 6.28), .085 * np.sqrt(g.uniform(0, 1))) for _ in range(46))]

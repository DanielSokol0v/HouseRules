# лайнер «Безумного казино»: главный зал, бар с танцполом, ложа для своих, коридор с кассой, прогулочная палуба и корма под штормом. Выполняется внутри wild_map.py
INFO.update(tab=[], npc=[], path=[], use=[], swing=[], win=[], lost=[], tip=[])
def wside(a, l, h, wall, low, holes, y0=0., gold='gold'):   # одна сторона стены: панели понизу, ткань поверху, золотые рейки. Лицо в +Z своих осей, низ в нуле; holes: (от, до, низ, верх)
    n = max(1, round(l / .8)); X = np.linspace(-l / 2, l / 2, n + 1); Y = sorted({0., .95, h, *[q for o in holes for q in o[2:] if 0 < q < h], *np.arange(1.75, h - .3, .8)}); X = sorted({*X, *[q for o in holes for q in o[:2] if -l / 2 < q < l / 2]}); a()
    for x0, x1 in zip(X, X[1:]):
        for v0, v1 in zip(Y, Y[1:]):
            if x1 - x0 < .01 or v1 - v0 < .01 or any(o[0] - .01 <= (x0 + x1) / 2 <= o[1] + .01 and o[2] <= (v0 + v1) / 2 <= o[3] for o in holes): continue
            K.put(a.g, low if v1 <= .951 else wall, [(x0, v0, 0), (x1, v0, 0), (x1, v1, 0), (x0, v1, 0)], [[0, 1, 2, 3]], False, None, 'keep')
            if v1 <= .951 and v1 - v0 > .8 and x1 - x0 > .45: a.box(low, ((x0 + x1) / 2, .50, .012), (x1 - x0 - .16, .58, .05), .02)
    for y, t in ((.97, .07), (h - .10, .16), (.07, .14)):
        for x0, x1 in zip(X, X[1:]):
            if not any(o[0] - .01 <= (x0 + x1) / 2 <= o[1] + .01 and o[2] <= y <= o[3] for o in holes): a.box(gold if y > .5 else 'dwood', ((x0 + x1) / 2, y, .03), (x1 - x0 + .002, t, .07), .012)
def wallx(p, q, h, m1, m2, low1='wood', low2='wood', holes=(), t=.24, y=0.):   # стена от p до q, у каждой стороны свой вид; рамы проёмов и твёрдое
    p, q = np.array(p, float), np.array(q, float); d = q - p; l = np.hypot(*d); yaw = float(np.arctan2(-d[1], d[0])); c = (p + q) / 2; hs = [(u0 - l / 2, u1 - l / 2, v0, v1, k) for u0, u1, v0, v1, k in holes]; a = At((c[0], y, c[1]), yaw)
    A1 = At(tuple(a.w((0, 0, t / 2))), yaw); A2 = At(tuple(a.w((0, 0, -t / 2))), yaw + pi)
    wside(A1, l, h, m1, low1, [o[:4] for o in hs]); wside(A2, l, h, m2, low2, [(-o[1], -o[0], o[2], o[3]) for o in hs]); a()
    for u0, u1, v0, v1, k in hs:
        w = u1 - u0; m = (u0 + u1) / 2; [a.box('gold' if k != 'sea' else 'brass', (u, (v0 + v1) / 2, 0), (.12, v1 - v0 + .12, t + .12), .02) for u in (u0, u1)]; a.box('gold' if k != 'sea' else 'brass', (m, v1, 0), (w + .12, .14, t + .14), .02)
        if v0 > .1: a.box('marblew', (m, v0, 0), (w + .2, .10, t + .30), .02)
        if k == 'sea':
            [a.box('brass', (u0 + w * i / 3, (v0 + v1) / 2, 0), (.045, v1 - v0, .05), .008) for i in (1, 2)]; a.box('brass', (m, v1 - .55, 0), (w, .045, .05), .008); INFO['win'].append([*r3(a.w((m, (v0 + v1) / 2, 0))), round(yaw, 3), round(w, 2), round(v1 - v0, 2)]); hardr(a, (m, (v0 + v1) / 2, 0), (w, v1 - v0, .10)); a()
            inn = -1 if m1 == 'white' else 1   # шторы только изнутри
            for s in (-1, 1): curtain(At(tuple(a.w((m + s * (w / 2 + .10), v1 + .16, inn * (t / 2 + .06)))), yaw if inn > 0 else yaw + pi), .42, v1 - v0 + .35)
            a()
    U = sorted({-l / 2, l / 2, *[x for o in hs for x in o[:2]]})
    for u0, u1 in zip(U, U[1:]):
        o = [o for o in hs if o[0] - .01 <= (u0 + u1) / 2 <= o[1] + .01]
        if not o: hardr(a, ((u0 + u1) / 2, h / 2, 0), (u1 - u0, h, t))
        else:
            if o[0][2] > .05: hardr(a, ((u0 + u1) / 2, o[0][2] / 2, 0), (u1 - u0, o[0][2], t))
            hardr(a, ((u0 + u1) / 2, (o[0][3] + h) / 2, 0), (u1 - u0, h - o[0][3], t))
def curtain(a, w, h, m='velvetr'):   # штора складками, подхвачена шнуром
    n = 13; R_ = [(0., 1.), (.3, .95), (.62, .55), (.72, .62), (1., .85)]; V = [((x / (n - 1) - .5) * w * k, -h * v, .035 * cos(x * pi / 1.5)) for v, k in R_ for x in range(n)]; a(); K.put(a.g, m, V, [[j * n + i, (j + 1) * n + i, (j + 1) * n + i + 1, j * n + i + 1] for j in range(4) for i in range(n - 1)], True, None, 'keep'); a.tube('gold', [(-w * .30, -h * .63, .05), (0, -h * .655, .08), (w * .30, -h * .63, .05)], .022, 6).ball('gold', (0, -h * .69, .08), .035, 8); a.tube('brass', [(-w * .6, .02, .02), (w * .6, .02, .02)], .022, 7)
def floor(x0, x1, z0, z1, kind, y=0.):   # пол: ковёр, шахматный мрамор, паркет, палуба
    if kind == 'deck':
        n = round((z1 - z0) / .30)
        for i in range(n):
            z = z0 + (i + .5) * (z1 - z0) / n; xs = np.arange(x0, x1 + .01, 2.); xs = xs if i % 2 else np.r_[x0, xs[:-1] + 1., x1]
            [At(((a + b) / 2, y, z), 0)().box(pick('woodlight', 'attic', 'woodlight'), (0, -.05, 0), (b - a - .012, .10, (z1 - z0) / n - .014), .008) for a, b in zip(xs, xs[1:]) if b - a > .1]
    else:
        s = dict(carpet=1.1, marble=.9, parquet=.6)[kind]; nx, nz = round((x1 - x0) / s), round((z1 - z0) / s); dx, dz = (x1 - x0) / nx, (z1 - z0) / nz
        for i in range(nx):
            for j in range(nz):
                m = dict(carpet='carpet', marble=('marblew', 'c_blk')[(i + j) % 2], parquet=pick('floorwood', 'gunwood', 'ash'))[kind]; At((x0 + (i + .5) * dx, y, z0 + (j + .5) * dz), 0)().box(m, (0, -.05, 0), (dx - (.0 if kind == 'carpet' else .012), .10, dz - (.0 if kind == 'carpet' else .012)), .0 if kind == 'carpet' else .010)
    hard(((x0 + x1) / 2, y - .25, (z0 + z1) / 2), (x1 - x0, .5, z1 - z0))
def ceiling(x0, x1, z0, z1, y, m='ceil', st=3.):   # потолок с балками и золотыми кессонами
    a = At((0, 0, 0), 0); nx, nz = round((x1 - x0) / st), round((z1 - z0) / st)
    for i in range(nx):
        for j in range(nz):
            a0, a1, b0, b1 = x0 + (x1 - x0) * i / nx, x0 + (x1 - x0) * (i + 1) / nx, z0 + (z1 - z0) * j / nz, z0 + (z1 - z0) * (j + 1) / nz; b = At(((a0 + a1) / 2, y, (b0 + b1) / 2), 0)(); w, d = a1 - a0, b1 - b0
            sheet(b, m, (-w / 2, 0, -d / 2), (w, 0, 0), (0, 0, d), .8); b(); [b.box('wood', (0, -.09, s * d / 2), (w, .18, .16), .02).box('gold', (0, -.05, s * (d / 2 - .14)), (w - .28, .05, .05), .01) for s in (-1, 1)]; [b.box('wood', (s * w / 2, -.09, 0), (.16, .18, d), .02).box('gold', (s * (w / 2 - .14), -.05, 0), (.05, .05, d - .28), .01) for s in (-1, 1)]
def column(x, z, h, y=0.):   # мраморная колонна с золотой базой и листьями
    a = At((x, y, z), 0)(); a.lathe('bonegold', (0, 0, 0), [(.40, 0), (.40, .12), (.33, .18), (.35, .26), (.29, .32)], 20); H = np.linspace(.32, h - .62, 7); a.lathe('marblew', (0, 0, 0), [(.27 - .03 * i / 6, q) for i, q in enumerate(H)], 20)
    a.lathe('bonegold', (0, h - .62, 0), [(.24, 0), (.29, .05), (.27, .12), (.40, .42), (.46, .48), (.46, .62)], 20); [a.tube('bonegold', [(.27 * cos(t), h - .52, .27 * sin(t)), (.38 * cos(t), h - .30, .38 * sin(t)), (.47 * cos(t), h - .26, .47 * sin(t))], [.05, .045, .02], 6) for t in T_(8)[:-1]]; hard((x, y + h / 2, z), (.62, h, .62))
def chand(x, y, z, r=.9, e=1.6, drop=1.1):   # люстра: качается вместе с кораблём, поэтому отдельной вещью; здесь только свет
    INFO['swing'].append([*r3((x, y, z)), round(r / .9, 2)]); lamp((x, y - drop + .1, z), e)
def sconce(a, y=2.35):   # бра: латунная рука, два плафона
    a(); a.lathe('brass', (0, y, .02), [(0, -.10), (.07, -.08), (.09, 0), (.07, .08), (0, .10)], 12); [a.tube('brass', [(0, y - .03, .04), (s * .13, y - .10, .14), (s * .17, y + .03, .17)], .016, 6).lathe('w_lit', (s * .17, y + .05, .17), [(.035, 0), (.075, .08), (.055, .17)], 12, False) for s in (-1, 1)]; lamp(tuple(a.w((0, y + .42, .55))), .42)
def palmpot(x, z, s=1., y=0.):
    a = At((x, y, z), rnd(0, 6))(); a.lathe('brass', (0, 0, 0), [(.20 * s, 0), (.27 * s, .18 * s), (.25 * s, .40 * s), (.29 * s, .44 * s), (.24 * s, .44 * s), (.0, .40 * s)], 18); a.tube('bark', [(0, .4 * s, 0), (.03, .9 * s, .02), (0, 1.25 * s, 0)], [.05 * s, .045 * s, .03 * s], 7)
    for t in T_(9)[:-1]: q = rnd(.75, 1.05) * s; K.put(a.g, 'leaf', [(u * q * cos(t) + v * .09 * s * sin(pi * min(1, u * 1.1)) * -sin(t), 1.25 * s + .42 * s * sin(u * 2.5) - .30 * u * u * s - abs(v) * .04, u * q * sin(t) + v * .09 * s * sin(pi * min(1, u * 1.1)) * cos(t)) for u in np.linspace(.02, 1, 7) for v in (-1, 0, 1)], [[i * 3 + j, i * 3 + j + 1, (i + 1) * 3 + j + 1, (i + 1) * 3 + j] for i in range(6) for j in (0, 1)], True, None, 'keep'); a()
    hard((x, y + .4 * s, z), (.5 * s, .8 * s, .5 * s))
def sofa(x, z, yaw, w=1.8, m='velvetr', y=0.):
    a = At((x, y, z), yaw)(); a.box(m, (0, .20, 0), (w, .24, .66), .08).box(m, (0, .50, -.28), (w, .52, .18), .08); [a.box(m, (s * (w / 2 - .02), .36, .02), (.18, .34, .66), .08).ball('bonegold', (s * (w / 2 - .02), .38, .35), .05, 8).lathe('wood', (s * (w / 2 - .12), -.0, .24), [(.03, 0), (.045, .09)], 8) for s in (-1, 1)]; [a.ball('bonegold', (u, .56 + .1 * (i % 2), -.185), .022, 7) for i, u in enumerate(np.linspace(-w / 2 + .2, w / 2 - .2, round(w / .2)))]; hardr(a, (0, .22, 0), (w, .36, .66)); hardr(a, (0, .5, -.28), (w, .6, .2)); INFO['use'].append(['sofa', *r3(a.w((0, .33, .08))), round(yaw, 3)])
def pic(a, y, w=1.1, h=.8):   # картина в золотой раме: море, парус, луна
    a(); a.box('bonegold', (0, y, .03), (w + .16, h + .16, .06), .02).box('navy', (0, y, .055), (w, h, .02), 0); a.box('teal', (0, y - h * .32, .068), (w - .02, h * .34, .01), 0).ball('gold', (w * .22, y + h * .2, .066), (.09, .09, .012), 12); a.slab('cream', [(-.22, y - .10), (.06, y - .10), (-.02, y + .26)], .068, .078).box('wood', (-.09, y - .13, .075), (.34, .05, .012), .004)
def liner():
    CX = 'velvetr'; H = 5.6; HW, HZ = 12., 9.; doors = lambda u, w=1.9, h=2.75: (u - w / 2, u + w / 2, 0., h, 'door'); sea = lambda u, w=2.0: (u - w / 2, u + w / 2, .95, 3.5, 'sea')
    # полы
    floor(-12, 12, -9, 9, 'carpet'); floor(12, 22, -9, 9, 'parquet'); floor(-22, -12, -9, 0, 'carpet'); floor(-22, -12, 0, 9, 'marble'); floor(-22, 22, 9.24, 12.8, 'deck'); floor(22.24, 36, -9, 12.8, 'deck')
    for x0, x1 in ((-12, 12), (-22, -12), (12, 22)): ceiling(x0, x1, -9, 9, H, st=3. if x0 == -12 else 10 / 3)
    # мраморная дорожка крестом и медальон посреди зала
    a = At((0, 0, 0), 0)(); a.lathe('marblew', (0, .002, 0), [(2.3, 0), (2.3, .012), (0, .012)], 40, False).lathe('c_blk', (0, .010, 0), [(2.0, 0), (2.0, .010), (0, .010)], 40, False).lathe('bonegold', (0, .016, 0), [(1.72, 0), (1.72, .010), (0, .010)], 40, False).lathe('navy', (0, .022, 0), [(1.64, 0), (1.64, .010), (0, .010)], 40, False)
    for i in range(8): t = i * pi / 4; r1 = 1.5 if i % 2 == 0 else 1.05; a.g and K.put(a.g, 'bonegold' if i % 2 == 0 else 'marblew', [(0, .036, 0), (.30 * cos(t + .4), .036, .30 * sin(t + .4)), (r1 * cos(t), .036, r1 * sin(t)), (.30 * cos(t - .4), .036, .30 * sin(t - .4))], [[0, 1, 2, 3]], False, None, 'keep')
    # стены: вдоль X низ списка p->q смотрит в +Z
    W1, W2 = 'w_ruby', 'w_plum'
    wallx((-22, -9), (-12, -9), H, 'w_plum', 'white', low2='n_cream', holes=[sea(3.0), sea(7.0)]); wallx((-12, -9), (12, -9), H, W1, 'white', low2='n_cream', holes=[sea(u) for u in (3., 8., 12., 16., 21.)]); wallx((12, -9), (22, -9), H, 'w_azure', 'white', low2='n_cream')
    wallx((-22, 9.12), (-12, 9.12), H, 'white', 'w_milkb', low1='n_cream', holes=[sea(3.2), sea(7.2)]); wallx((-12, 9.12), (12, 9.12), H, 'white', W1, low1='n_cream', holes=[sea(3.), sea(7.6), doors(12., 2.4, 2.9), sea(16.4), sea(21.)]); wallx((12, 9.12), (22, 9.12), H, 'white', 'w_azure', low1='n_cream', holes=[sea(3.), sea(7.)])
    wallx((-22, 9), (-22, -9), H, 'w_milkb', 'white', low2='n_cream', holes=[sea(4.5), sea(13.5)]); wallx((22.12, 9), (22.12, -9), H, 'white', 'w_azure', low1='n_cream', holes=[sea(4.), doors(9., 2.4, 2.9), sea(14.)])
    wallx((-12, 9), (-12, -9), H, W1, W2, holes=[doors(4.6), doors(13.4, 1.6)]); wallx((12, 9), (12, -9), H, 'w_azure', W1, holes=[(5.6, 12.4, 0., 3.6, 'arch')]); wallx((-22, 0), (-12, 0), H, 'w_milkb', W2)
    [column(x, z, H) for x in (-8, 0, 8) for z in (-5.2, 5.2) if x]; [column(x, z, H) for x in (-3.4, 3.4) for z in (-5.2, 5.2)]
    # люстры и бра
    chand(0, H, 0, 1.5, 4.6, 1.9); [chand(x, H, z, .9, 2.7, 1.5) for x in (-7.5, 7.5) for z in (-3, 3.4)]; [chand(x, H, z, .8, 2.1, 1.4) for x, z in ((-17, -4.5), (17, -3), (17, 4.5), (-17, 4.5))]
    for x in (-10.4, -6.4, -2., 2., 6.4, 10.4): sconce(At((x, 0, -8.86), 0)) if x not in (-6.4,) else None
    for x in (-10.8, -6.7, -2.2, 2.2, 6.5, 10.8): sconce(At((x, 0, 8.98), pi))
    for z in (-7.2, -2., 2., 7.4): sconce(At((-11.86, 0, z), pi / 2)); sconce(At((-12.14, 0, z), -pi / 2)) if z != -2. else None
    for z in (-7., 7.): sconce(At((11.86, 0, z), -pi / 2)); sconce(At((12.14, 0, z), pi / 2))
    for z in (-6.5, -2.4, 2.5, 6.6): sconce(At((-21.86, 0, z), pi / 2))
    for z in (-6.8, -2.6, 2.6, 7.2): sconce(At((21.98, 0, z), -pi / 2))
    [pic(At((x, 0, -.14 if s < 0 else .14), pi if s < 0 else 0), 2.6) for x, s in ((-19.5, -1), (-14.6, -1), (-17.0, 1))]; pic(At((11.86, 0, -8.0), -pi / 2), 2.9, 1.2, .9)
    # столы главного зала: рулетка, кости, очко, покер; лицом к игрокам +Z своих осей
    tab = lambda k, x, z, yaw, **q: INFO['tab'].append(dict(k=k, p=r3((x, 0, z)), yaw=round(yaw, 4), **q))
    tab('roul', -4.6, 1.2, 0.); tab('craps', 4.6, 1.2, 0.); tab('jack', -7.6, -5.9 + .4, 0.); tab('jack', 7.6, -5.5, 0.); tab('poker', 0, -5.3, 0.)
    for i, (x, sk) in enumerate(((-10.6, 'fruit'), (-9.5, 'sea'), (-8.4, 'ghost'), (8.4, 'ghost'), (9.5, 'fruit'), (10.6, 'sea'))): tab('slot', x, 8.45 if True else 0, pi, skin=sk)
    for i, sk in enumerate(('fruit', 'ghost', 'sea')): tab('slot', -11.45, -2.4 + i * 1.1 - 1.1, pi / 2, skin=sk)
    tab('roul', -17.6, -5.6, 0., vip=True); tab('jack', -14.6, -2.7, -pi / 2 * 0 + pi, vip=True); tab('slot', -21.4, -2.0, pi / 2, skin='ghost', vip=True); tab('slot', -21.4, -3.2, pi / 2, skin='sea', vip=True)
    # Вегас: два островка автоматов спина к спине, ряд у дальней стены, фонтан посреди зала
    for s in (-1, 1):
        for i, x in enumerate((4.1, 5.2, 6.3)): tab('slot', s * x, 6.40, 0., skin=('ghost', 'fruit', 'sea')[i]); tab('slot', s * x, 5.80, pi, skin=('sea', 'ghost', 'fruit')[i])
        At((s * 5.2, 0, 6.1), 0)().box('gold', (0, .03, 0), (3.5, .06, 1.35), .02).box('dwood', (0, 1.95, 0), (3.4, .10, .30), .03); [At((s * 5.2 + q * 1.68, 0, 6.1), 0)().tube('gold', [(0, 0, 0), (0, 1.95, 0)], .045, 8) for q in (-1, 1)]
    for i, sk in enumerate(('sea', 'fruit', 'ghost')): tab('slot', 11.45, -4.7 - i * 1.1, -pi / 2, skin=sk)
    a = At((0, 0, 0), 0)(); a.lathe('marblew', (0, 0, 0), [(1.34, .02), (1.34, .10), (1.24, .14), (1.22, .36), (1.34, .42), (1.34, .50), (1.14, .50), (1.12, .16), (0, .16)], 40).lathe('gold', (0, 0, 0), [(1.355, .43), (1.355, .47)], 40, False).lathe('marblew', (0, .16, 0), [(.22, 0), (.16, .10), (.12, .50), (.16, .60), (.52, .72), (.56, .80), (.48, .78), (.0, .68)], 28); [hard((0, .25, 0), z) for z in ((2.6, .5, 1.1), (1.1, .5, 2.6), (1.95, .5, 1.95))]
    # касса и лавка в коридоре, кухня с подносами
    a = At((-19.8, 0, 2.2), 0)(); a.box('wood', (0, .48, 0), (3.2, .96, .7), .04).box('marblew', (0, .99, .02), (3.4, .08, .86), .03); [a.box('gold', (u, .50, .36), (.70, .60, .03), .01).box('dwood', (u, .50, .37), (.60, .50, .03), .01) for u in (-1.1, 0, 1.1)]; [a.tube('brass', [(u, 1.03, 0), (u, 2.2, 0)], .02, 6) for u in np.linspace(-1.6, 1.6, 17)]; a.box('brass', (0, 2.24, 0), (3.4, .12, .16), .02).box('d_casino', (0, 2.55, 0), (1.9, .5, .10), .03); hardr(a, (0, 1.2, 0), (3.3, 2.4, .7)); INFO['use'].append(['cash', *r3((-19.8, 0, 3.1)), 0.]); INFO['npc'].append(['cash', *r3((-19.8, 0, 1.3)), 0.])
    a = At((-14.2, 0, 1.0), 0)(); a.box('wood', (0, .46, .3), (3.0, .92, .6), .04).box('crystal2' if 0 else 'marblew', (0, .95, .3), (3.1, .07, .72), .02); hardr(a, (0, .5, .3), (3.0, 1., .6)); [a.box('wood', (0, y, -.62), (3.2, .06, .36), .01) for y in (1.3, 1.9, 2.5)]; [a.lathe(pick('red', 'cream', 'dark', 'navy', 'velvetp'), (u, y + .03, -.60), [(.17, 0), (.17, .02), (.10, .03), (.09, .17), (0, .18)], 14) for y in (1.3, 1.9, 2.5) for u in np.linspace(-1.25, 1.25, 5)]; INFO['use'].append(['shop', *r3((-14.2, 0, 2.3)), 0.]); INFO['npc'].append(['maid', *r3((-14.2, 0, .85)), 0.])
    a = At((-20.6, 0, 8.2), pi)(); [a.box('tin', (0, y, 0), (2.4, .05, .8), .01) for y in (.45, .85, 1.35)]; [a.tube('steel', [(sx * 1.15, 0, sz * .36), (sx * 1.15, 1.4, sz * .36)], .03, 6) for sx in (-1, 1) for sz in (-1, 1)]; [a.lathe('china', (u, .88, rnd(-.2, .2)), [(0, 0), (.09, .0), (.14, .03)], 14) for u in np.linspace(-1., 1., 7)]; hardr(a, (0, .7, 0), (2.4, 1.4, .8)); palmpot(-12.8, 8.2); sofa(-16.6, 8.3, pi, 2.0, 'green')
    # канаты у ложи
    for z in (3.4 - 9.0 + 1.2,): [At((-11.3, 0, z + s * 1.3), 0)().lathe('bonegold', (0, 0, 0), [(.16, 0), (.16, .03), (.04, .06), (.035, .85), (.07, .90), (0, .97)], 14) for s in (-1, 1)]
    # бар: стойка, полки с бутылками, зеркало; напротив танцпол и сцена
    a = At((17, 0, -7.0), 0)(); n = 12; [a.box('wood', (-3.6 + (i + .5) * .6, .46, 0), (.58, .92, .62), .02).box('dwood', (-3.6 + (i + .5) * .6, .48, .32), (.42, .60, .04), .02) for i in range(n)]; [a.box('marblew', (-3.6 + (i + .5) * .6, .97, .04), (.60, .09, .86), .02) for i in range(n)]; a.tube('brass', [(-3.6, .16, .48), (3.6, .16, .48)], .03, 8); hardr(a, (0, .5, 0), (7.2, 1.0, .7))
    a = At((17, 0, -8.7), 0)(); [a.box('mirror', (-3.0 + i * 1.0, 2.0, .02), (.94, 2.0, .03), .01) for i in range(7)]; [a.box('wood', (0, y, .22), (7.2, .06, .40), .01) for y in (1.0, 1.65, 2.3)]; [a.box('wood', (s * 3.65, 1.7, .2), (.18, 3.4, .5), .03) for s in (-1, 0, 1)]; a.box('gold', (0, 3.4, .22), (7.6, .16, .5), .03)
    for y in (1.03, 1.68, 2.33):
        for u in np.arange(-3.4, 3.5, .21):
            if abs(u) < .15 or rnd(0, 1) < .10: continue
            m = pick('cgreen', 'cred', 'w_ink', 'cyel', 'cblue', 'teal', 'copper', 'w_lit'); r = rnd(.045, .065); h = rnd(.20, .32); a.lathe(m, (u, y, .24), [(r, 0), (r, h * .6), (r * .35, h * .8), (r * .35, h)], 10).ball('gold', (u, y + h, .24), .022, 6)
    lamp((15, 2.9, -7.9), .7); lamp((19, 2.9, -7.9), .7); [At((14.2 + i * 1.1, 0, -6.05), 0)().lathe('brass', (0, 0, 0), [(.20, 0), (.20, .03), (.04, .06), (.035, .52), (.17, .56)], 16).lathe('velvetr', (0, .56, 0), [(.19, 0), (.20, .06), (.15, .11), (0, .12)], 16) for i in range(6)]
    INFO['use'].append(['bar', *r3((17, 0, -6.0)), pi]); INFO['use'].append(['tray', *r3((13.4, 0, -6.4)), pi]); INFO['npc'].append(['barm', *r3((17, 0, -7.8)), 0.])
    a = At((17, 0, 2.6), 0)()
    for i in range(6):
        for j in range(6): a.box(('gpink', 'gblue', 'gwarm', 'gviolet')[(i + 2 * j) % 4] if (i + j) % 2 else 'ivory', (-2.5 + i, .015, -2.5 + j), (.97, .05, .97), .015)
    [a.box('brass', (s * 3.06, .02, 0), (.10, .07, 6.2), .02).box('brass', (0, .02, s * 3.06), (6.2, .07, .10), .02) for s in (-1, 1)]; INFO['use'].append(['dance', *r3((17, 0, 2.6)), 0.]); INFO['floor'] = r3((17, 2.6, 3.0))
    fl(19.0 - 5.2, 19.0 + 1.2, 6.9, 8.95, .45, ('floorwood', 'wood'), 'wood', .45, .8, trim='gold'); curtain(At((14.1, 3.9, 8.86), pi), 1.6, 3.4); curtain(At((19.9, 3.9, 8.86), pi), 1.6, 3.4); [a_.lathe('brass', (0, 0, 0), [(.07, 0), (.10, .10), (.08, .12)], 10).ball('bulb', (0, .10, .02), .06, 8) for a_ in [At((13.9 + i * .78, .46, 7.0), 0)() for i in range(9)]]; lamp((15.4, 1.6, 6.4), .8); lamp((18.6, 1.6, 6.4), .8); INFO['band'] = r3((17, .45, 8.0)); steps(20.9, 6.2 - .3, 0, .45, 1.2, 0, 'wood', 2, .5)
    sofa(-3.5 + 4.4, 7.2 + 1.2, pi, 2.2); sofa(-4.4, 8.4, pi, 1.8); sofa(4.9, 8.4, pi, 1.8); sofa(21.4, -4.3, -pi / 2, 1.8, 'blue'); sofa(-14.4, -8.4, 0, 2., 'velvetp'); [palmpot(x, z) for x, z in ((-11.2, 5.6), (11.2, 4.4), (-6.4, -8.3), (6.6 - .8, -8.3), (12.9, 8.2), (21.3, -8.2), (-21.3, -8.2), (-12.8, -8.3))]
    # палуба: релинг, шлюпки, трубы, якорный шпиль, спасательные круги
    rail((-22, 0, 12.7), (36, 0, 12.7), 'brass', .85, 1.2); rail((36, 0, 12.7), (36, 0, 1.0), 'brass', .85, 1.2); rail((36, 0, -1.0), (36, 0, -9), 'brass', .85, 1.2); rail((36, 0, -9), (22.3, 0, -9), 'brass', .85, 1.2); rail((-22, 0, 9.3), (-22, 0, 12.7), 'brass', .85, 1.2)
    [hard(c, z) for c, z in (((7, 1.6, 12.85), (58.4, 3.2, .1)), ((36.15, 1.6, 7), (.1, 3.2, 12)), ((36.15, 1.6, -5.2), (.1, 3.2, 8.2)), ((29, 1.6, -9.15), (14, 3.2, .1)), ((-22.1, 1.6, 11), (.1, 3.2, 3.6)))]
    for x, z in ((26.5, 10.4), (31.5, -7.0)):
        b = At((x, .55, z), pi / 2); n = 21; f = lambda t: (max(0., 1 - abs(2 * t - 1) ** 2.6)) ** .55; Q = [(-1, .62, 1.), (-1, .42, .96), (-1, .22, .80), (-1, .06, .50), (-1, 0, .0), (1, 0, .0), (1, .06, .50), (1, .22, .80), (1, .42, .96), (1, .62, 1.)]; m_ = len(Q); T0 = np.linspace(0, 1, n); b()
        K.put(b.g, 'white', [(-1.95 + 3.9 * t, y + .10 * (2 * t - 1) ** 4, s * k * .66 * f(t)) for t in T0 for s, y, k in Q], [[i * m_ + j, i * m_ + j + 1, (i + 1) * m_ + j + 1, (i + 1) * m_ + j] for i in range(n - 1) for j in range(m_ - 1)], True, None, None); [b.tube('cred', [(-1.95 + 3.9 * t, .64 + .10 * (2 * t - 1) ** 4, s * .67 * f(t)) for t in T0], .035, 7) for s in (-1, 1)]
        K.put(b.g, 'sail', [(-1.9 + 3.8 * t, .66 + .10 * (2 * t - 1) ** 4 + .20 * (1 - v * v) * f(t), v * .66 * f(t)) for t in T0 for v in np.linspace(-1, 1, 7)], [[i * 7 + j, i * 7 + j + 1, (i + 1) * 7 + j + 1, (i + 1) * 7 + j] for i in range(n - 1) for j in range(6)], True, None, 'keep'); [b.box('dwood', (s * 1.1, -.28, 0), (.16, .55, 1.0), .03) for s in (-1, 1)]; hard((x, .6, z), (1.2, 1.2, 3.8))
    for x in (-10., 6.): a = At((x, H + .3, 0), 0)(); a.lathe('cred', (0, 0, 0), [(1.5, 0), (1.42, 1.4), (1.36, 2.8)], 28).lathe('black', (0, 2.8, 0), [(1.38, 0), (1.34, .9), (1.2, .9), (1.15, .2), (0, .2)], 28).lathe('white', (0, 1.6, 0), [(1.44, 0), (1.41, .5)], 28, False); INFO['tip'].append(r3((x, H + 4.1, 0)))
    for x0, x1, z0, z1 in ((-22.2, 22.3, -9.2, 9.3),): a = At((0, 0, 0), 0)(); [At((x0 + 2.2 + i * 4.05, H + .2, z), 0)().box('ivory', (0, 0, 0), (4.05, .3, 4.65), .02) for i in range(11) for z in (-6.95, -2.3, 2.35, 7.)]; [rail((x0, H + .35, z), (x1, H + .35, z), 'white', .6, 1.6, col=False) for z in (z0 + .1, z1 - .1)]
    for x, z, yw in ((-17, 9.28, 0), (4.6, 9.28, 0), (22.3, 6.7, pi / 2), (22.3, -3., pi / 2)): a = At((x, 2.0 if z == 9.28 else 1.9, z), yw)(); [a.tube('cred' if i % 2 else 'white', [(.34 * cos(t), .34 * sin(t), .08) for t in np.linspace(i * pi / 4, (i + 1) * pi / 4, 5)], .085, 9) for i in range(8)]
    a = At((33.2, 0, 4.6), 0)(); a.lathe('cast', (0, 0, 0), [(.55, 0), (.55, .10), (.30, .16), (.26, .6), (.42, .70), (.42, .86), (0, .90)], 20); hard((33.2, .45, 4.6), (.9, .9, .9)); [At((x, 0, z), rnd(0, 1))().box('woodlight', (0, .32, 0), (.7, .62, .7), .02).box('beam', (0, .60, 0), (.74, .06, .74), .01) for x, z in ((24.0, -7.9), (24.9, -8.1))]; hard((24.4, .35, -8), (1.7, .7, .8)); [lamp((x, 3.0, z), 1.) for x, z in ((24, 9.9), (30, 11.6), (34.6, -7.6), (28, 0), (-6, 11.2), (8, 11.2), (-18, 11.2))]
    for x, z in ((24, 9.9), (30, 12.3), (35.4, -8.4), (28, .8), (-6, 12.4), (8, 12.4), (-18, 12.4)): At((x, 0, z), 0)().tube('white', [(0, 0, 0), (0, 2.9, 0)], .055, 8).lathe('brass', (0, 2.9, 0), [(.16, 0), (.18, .04), (.03, .10)], 10).ball('w_lit', (0, 2.80, 0), .12, 10); hard((x, 1.4, z), (.16, 2.8, .16))
    # брус над водой с рындой: рискованное дело
    a = At((36, 0, 0), 0)(); [a.box('wood', (.5 + i, -.06, 0), (.985, .16, .46), .03) for i in range(8)]; a.tube('beam', [(0, -2.8, 0), (6.8, -.2, 0)], .12, 9); hard((40, -.06, 0), (8.2, .16, .46)); a.tube('brass', [(7.8, 0, 0), (7.8, 1.3, 0), (7.45, 1.45, 0)], .04, 8).lathe('bonegold', (7.45, 1.05, 0), [(.0, .36), (.07, .34), (.11, .14), (.17, .0), (.13, .02)], 16); INFO['use'].append(['bell', *r3((43.2, 0, 0)), pi / 2]); INFO['use'].append(['dare', *r3((34.9, 0, 1.6)), pi / 2]); INFO['npc'].append(['capt', *r3((34.6, 0, 2.6)), pi])
    # борт
    for z, s in ((-9.3, -1), (12.95, 1)):
        for i in range(29): x = -21. + i * 2.; [At((x, 0, z), 0 if s > 0 else pi)().box(m, (0, y, -.14), (1.99, h, .28), .01) for m, y, h in (('white', -.55, .9), ('cred', -1.12, .24), ('n_dark', -2.3, 2.1), ('n_dark', -4.4, 2.1), ('n_dark', -6.5, 2.1))]
    [At((36.05, 0, -8.2 + i * 2.1), pi / 2)().box(m, (0, y, 0), (2.1, h, .28), .01) for i in range(11) for m, y, h in (('white', -.55, .9), ('cred', -1.12, .24), ('n_dark', -2.3, 2.1), ('n_dark', -4.4, 2.1), ('n_dark', -6.5, 2.1))]
    # где кто ходит: круги гостей, потерянные вещи, запасные места
    INFO['path'] = [[r3((x, 0, z)) for x, z in P] for P in (((-10.2, 2.9), (-6.2, 3.6), (0, 3.4), (1.7, 7.3), (-1.7, 7.3), (-1.9, 3.9), (-9.6, 3.9)), ((10, 3.2), (6., 3.6), (1.9, 3.2), (2.1, -1.9), (3.0, -2.6), (9.6, -2.2)), ((13.2, -2.2), (17, -4.6), (20.4, -2.4), (17, -1.6), (11., -.6), (13.4, 1.8)), ((-10.6, -2.4 + .6), (-5.4, -2.3), (-1.9, -2.2), (-2.0, 2.7), (-7., 3.3)), ((24, 0), (29, 4), (33, 7.8), (28.5, 8), (24.5, 5)), ((-17, 11), (-8, 10.6), (0, 11.2), (10, 10.8), (20, 11), (4, 10.5)), ((-13.4, 4.8), (-17., 5.6), (-19.6, 4.4), (-20.6, 6.4), (-15.2, 6.4)))]
    INFO['lost'] = [r3(p) for p in ((33.6, .0, -6.), (25.4, 0., -7.2), (-20.8, 0., 11.6), (30.4, 0., 9.9), (-21., 0., 7.1), (21.2, 0., 5.2), (-10.9, 0., -7.9), (11.1, 0., 7.1))]
    spots(.05, *[(x, z) for x, z in ((-1.4, 5.6), (1.4, 5.6), (-.6, 6.9), (.6, 6.9 - .4), (-2.4, 4.4), (2.4, 4.4), (0, 4.4), (-1.6, 3.4), (1.6, 3.4), (0, 7.4 - .2), (2.5, 6.8), (-2.5, 6.9))]); items(.4, (30, 2), (27, 6), (33, -4), (0, 11), (-12, 11))
    return dict(low=-6.4, sea=-5.0, air=dict(sun=['8aa0d8', .30], dir=[-.4, .7, .55], sky=['070b1c', '26324e', '0a1020'], fog=['1c2740', .012], exp=1.22, amb=['8c88a8', .55]), bake=L.AIR('1a2444', '2c3c60', .55, ([-.4, .7, .55], '8aa0d8', .25), 'ffc27a'), name='ЛАЙНЕР «БОЛЬШОЙ КУШ»', bits='rain')

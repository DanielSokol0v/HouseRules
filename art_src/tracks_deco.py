# расстановка вещей вдоль трасс: модель -> [[x, y, z, поворот, размер]]. Лицо вещи (+Z) к дороге
import numpy as np
pi = np.pi; sin_ = np.sin
def place(n, tr, near, sc, main, paths, S, M=None):
    out = {}; G = tr['ground']
    def add(m, x, y, z, yaw=0., s=1.): out.setdefault(m, []).append([round(float(q), 2) for q in (x, y, z, yaw, s)])
    def by(m, u, side, off, s=1., turn=0., dy=0., snap=True, new=False):   # у края дороги; side -1 слева, 1 справа. new: место на новом участке, без сдвига
        i = main.at(u if new else tr['sh'](u)); w = main.ow[0 if side < 0 else 1][i] + off; p = main.P[i] + main.R[i] * side * w; r = -side * main.R[i]; add(m, p[0], (G(p[0], p[2]) if snap else p[1]) + dy, p[2], np.arctan2(r[0], r[2]) + turn, s)
    def over(m, u, s=1., dy=0., wi=0, new=False):   # поперёк дороги, вещь смотрит вдоль неё
        P = paths[wi]; i = P.at(u if new else tr['sh'](u)) if wi == 0 else int(u * (P.n - 1)); t = P.T[i]; add(m, P.P[i][0], P.P[i][1] + dy, P.P[i][2], np.arctan2(t[0], t[2]), s)
    def row(m, a, b, step, off, s=1., sides=(-1, 1), snap=True, dy=0., turn=0.):
        q = 0; k = 0
        while q < main.L:
            i = int(q / main.ds); u = main.u[i]
            if a <= u <= b and not main.gp[i] and not main.br[i]:
                sd = sides[k % len(sides)]; p = main.P[i] + main.R[i] * sd * (main.ow[0 if sd < 0 else 1][i] + off)
                if near(p[0], p[2])[0] > off * .6: by(m, u, sd, off, s, turn, dy, snap, True)
                k += 1
            q += step
    def along(m, a, b, step, s=1., dy=0., alt=None):   # звенья тоннеля одно за другим
        i, e = main.at(a), main.at(b); k = 0
        while i < e: t = main.T[i]; add(alt if alt and k % 5 in (2, 3) else m, main.P[i][0], main.P[i][1] + dy, main.P[i][2], np.arctan2(t[0], t[2]), s); i += max(1, int(round(step / main.ds))); k += 1
    def mix(d): [out.setdefault(k, []).extend(v) for k, v in d.items()]
    w0 = max(main.ow[0][0], main.ow[1][0]); over('p_start' if n not in ('frost', 'yule', 'glacier') else 'p_arcw', 0, (w0 + 1.3) / 9.2 if n != 'moon' else .80)
    if n == 'frost':
        row('p_lampw', 0, 23, 30, .7, 1.1); [by('p_sman', u, s, 2.4, 1.1) for u, s in ((1.3, -1), (4.4, 1), (8.3, -1), (11.2, 1), (18.2, 1), (22.2, -1))]; [by('p_icec', u, s, 3., 1.2) for u, s in ((5.6, 1), (6.4, -1), (7.1, 1), (7.4, -1), (20.2, 1))]; over('p_arcw', 15.2, (main.ow[0][main.at(15.2)] + 1.3) / 9.2); [by('p_cane', u, s, 1.2, 1.3) for u in (.35, 22.6, 15.05) for s in (-1, 1)]
        mix(sc([('p_housew', 5, 9, 40, 1.1, 1.4, 7, 'face'), ('p_firw', 520, 2, 60, 1.1, 2.6, 1.7), ('p_seracs', 14, 14, 58, 1.0, 1.8, 4.5), ('p_sman', 16, 1.4, 16, .8, 1.2, 1.2, 'face'), ('p_icec', 26, 5, 40, .8, 1.6, 2.)]))
    if n == 'yule':
        row('p_lampw', 0, 20, 21, .6, 1.15); [over('p_arcw', u, (max(main.ow[0][main.at(u)], main.ow[1][main.at(u)]) + 1.3) / 9.2) for u in (4.2, 12.2, 15.2, 18.2)]; [by('p_xtree', u, s, 9, 1.15) for u, s in ((3.4, 1), (18.6, -1))]
        [by(('p_housew', 'p_shopw')[k % 2], u, s, 7.2, 1.25) for k, (u, s) in enumerate([(u, s) for u in np.r_[np.arange(.4, 8.2, .42), np.arange(12.1, 20, .42)] for s in (-1, 1)]) if near(*(lambda q: (q[0], q[2]))(main.P[main.at(u)] + main.R[main.at(u)] * s * (main.ow[0 if s < 0 else 1][main.at(u)] + 7.2)))[0] > 5.6 and not (abs(u - 3.4) < .3 and s > 0 or abs(u - 18.6) < .3 and s < 0)]
        [by('p_gifts', u, s, 1.9, 1.15) for u, s in ((.9, 1), (2.2, -1), (5.6, 1), (7.0, -1), (12.8, 1), (14.5, -1), (16.3, 1), (17.4, -1), (19.4, 1))]; [by('p_cane', u, s, 1.0, 1.2) for u in (.25, 6.1, 13.3, 16.9) for s in (-1, 1)]
        mix(sc([('p_housew', 26, 22, 62, 1.1, 1.5, 6.5, 'face'), ('p_shopw', 20, 22, 62, 1.1, 1.5, 6.5, 'face'), ('p_firw', 260, 12, 64, 1.0, 2.2, 1.8), ('p_sman', 24, 1.4, 14, .8, 1.2, 1.2, 'face'), ('p_gifts', 26, 1.4, 14, .8, 1.3, 1.6)]))
    if n == 'glacier':
        row('p_lampw', 0, 3, 28, .7, 1.1); row('p_icec', 3, 26, 26, 1.8, 1.25); [over('p_icearch', u, (max(main.ow[0][main.at(u)], main.ow[1][main.at(u)]) + 1.9) / 9.2, -.2) for u in (3.6, 4.6, 5.6, 6.2, 11.8, 12.4, 16.7, 17.4, 18.0)]; [by('p_cane', u, s, 1.2, 1.3) for u in (.35, 25.4) for s in (-1, 1)]; [over('p_icearch', k, .52, -.2, 1) for k in (.35, .5, .65)]
        mix(sc([('p_seracs', 120, 5, 58, 1.0, 2.8, 4.2), ('p_icec', 130, 3, 40, 1.0, 2.6, 2.), ('p_firw', 60, 6, 40, .9, 1.6, 1.8), ('p_sman', 10, 1.4, 12, .8, 1.1, 1.2, 'face')]))
    if n == 'grave':
        P = paths[1]; i = P.n // 2; t = P.T[i]; add('p_crypt', P.P[i][0], P.P[i][1] - 1.0, P.P[i][2], np.arctan2(t[0], t[2]), .9); row('p_lamp', 0, 19, 27, .9, 1.25)
        [by('p_angel', u, s, 2.2, 1.7) for u, s in ((3.6, 1), (5.0, -1), (8.0, 1), (12.2, 1), (15.4, -1), (18.4, 1))]
        mix(sc([('house', 1, 34, 56, 1.0, 1.0, 14, 'face'), ('p_crypt', 3, 9, 32, .55, .7, 9, 'face'), ('p_deadtree', 70, 2, 50, 1.0, 1.9, 1.6), ('tree1', 110, 14, 60, 1.0, 1.7, 2.2), ('fir', 170, 20, 60, 1.0, 2.0, 2.0), ('p_tomb0', 220, 1.2, 26, 1.0, 1.6, .8, 'face'), ('p_tomb1', 130, 1.2, 26, 1.0, 1.6, .8, 'face'), ('p_tomb2', 34, 2, 26, 1.0, 1.7, .9, 'face'), ('p_tomb3', 60, 1.2, 26, 1.0, 1.5, .9, 'face'), ('jack', 46, .8, 12, .8, 1.5, .8, 'face'), ('p_candles', 60, .6, 9, 1.2, 1.9, .5)]))
        over('p_facade', 13.75, 1.15, -.3, new=True); along('p_bay', 13.95, 15.9, 11.2, 1.15, -.25, 'p_bayb'); [by('p_angel', u, sd, 4.5, 5.2, 0, -.5, True, True) for u in (16.85, 20.6) for sd in (-1, 1)]; row('p_lamp', 17.2, 20.2, 15, .1, 1.0, (-1, 1), False, .7)
        row('jack', 10.6, 13.2, 5, 2.4, 2.0); row('p_deadtree', 10.6, 13.2, 21, 5, 2.4)
    if n == 'swamp':
        along('p_hollow', 20.1, 22.3, 11.6, 1.05, -.8); [by('p_stilt', u, sd, 7.5, 1.25, 0, -1.6, False, True) for u, sd in ((17.3, 1), (17.75, -1), (18.25, 1), (18.7, -1), (19.15, 1))]; by('p_frog', 19.75, 1, 8, 1.9, 0, -.5, True, True); by('p_frog', 4.9, -1, 7, 1.5, 0, -.5); by('p_frog', 23.6, 1, 8, 1.3, 0, -.4, True, True); row('p_cauldron', 22.6, 25, 26, 2.2, 2.2)
        over('p_hut', 9.4, 1.0, 0) if False else None; row('p_pole', 0, 20, 21, .5, 1.1, dy=0.)
        mix(sc([('p_hut', 3, 7, 26, 1.2, 1.6, 5, 'face'), ('p_stump', 12, 4, 40, .9, 1.8, 3.2), ('p_mangrove', 150, 3.0, 50, 1.0, 2.0, 2.6), ('p_shroom', 130, .9, 20, .9, 2.6, .9), ('p_cauldron', 10, 1.6, 12, 1.0, 1.7, 1.3), ('p_reeds', 150, .8, 22, .9, 1.6, .7), ('p_lily', 110, .8, 26, .9, 2.0, 1.2, 'wet'), ('jack', 20, 1.0, 10, .7, 1.2, .8, 'dry', 'face')]))
    if n == 'kitchen':
        T = 25.75; C = 12.75; F = -.25; X = 230; r = np.random.default_rng(5)
        SIZE = dict(p_tankard=3.6, p_loaf=7, p_wheel=6.6, p_carrot=5, p_chopped=5, p_cabbage=3.2, p_onion=3, p_apple=3.4, p_jugc=4.4, p_bowl=6.2, p_wspoon=6, p_candleg=4.4, p_roast=8.8, p_barrel=6.5, p_sackg=4.8, p_bucketg=4.8, p_pie=6.3, p_trapg=4.5, jack=1.0, p_stoolg=11)
        def fit(m, x, y, z, a=0., s=1.):   # не ставим на дорогу
            q = [np.hypot(o.P[:, 0] - x, o.P[:, 2] - z)[np.abs(o.P[:, 1] - y) < 9] - np.maximum(*o.ow)[np.abs(o.P[:, 1] - y) < 9] for o in paths]; d = min([v.min() for v in q if len(v)] or [99])
            if d < SIZE.get(m, 3) * s + .3: print('  мешает дороге', m, x, z, round(float(d - SIZE.get(m, 3) * s), 1)); return
            add(m, x, y, z, a, s)
        for q in (('p_candleg', 22, -26, .4, 1.2), ('p_tankard', 52, -20, 2.4, 1.1), ('p_bowl', 6, -34, 0, 1.0), ('p_loaf', 44, -38, .5, 1.0), ('p_wheel', -18, -40, 2.2, 1.0), ('p_apple', 66, -26, 0, .9), ('p_jugc', 112, -36, 2.0, 1.15), ('p_candleg', 104, -24, 0, 1.), ('p_pie', 60, 18, 0, .95), ('p_tankard', 86, 17, .3, .95), ('p_jugc', -2, 17, 1.4, .95), ('p_apple', -36, 14, 1., .85), ('p_onion', -22, 16, 0, .8), ('p_wspoon', 114, 11, .4, .9), ('p_bowl', 138, 12, 0, 1.1), ('p_candleg', 140, 48, 0, 1.2), ('p_cabbage', -70, 44, 0, 1.0), ('p_trapg', 112, 50, .3, 1.1), ('p_loaf', 20, 49, 3.0, .6), ('p_wheel', -30, 49, .3, .75), ('p_onion', 60, 50, 0, .9),
                  ('p_cabbage', 92, -86, 0, 1.5), ('p_cabbage', 101, -87, 1.5, 1.2), ('p_carrot', 60, -50, 2.8, .9), ('p_carrot', 30, -46, .2, .9), ('p_chopped', 42, -48, 1., .9), ('p_cabbage', 82, -50, .4, 1.), ('p_apple', -8, -88, 0, 1.1), ('p_sackg', 134, -80, .4, 1.3), ('p_jugc', 146, -60, .4, 1.2), ('p_candleg', -31, -86, 0, 1.3), ('p_tankard', 146, -20, 2.6, 1.1)): fit(q[0], q[1], T, q[2], q[3], q[4])
        for q in (('p_jugc', -146, -62, 0, 2.2), ('p_barrel', -150, -20, .5, 1.3), ('p_tankard', -80, -80, 1., 1.5), ('p_candleg', -90, -74, 0, 1.4), ('p_sackg', -130, -80, .3, 2.0), ('p_wheel', -138, -40, 1.2, 1.4), ('p_pie', -74, -38, 0, 1.0), ('p_candleg', -140, 2, 0, 1.7), ('p_onion', -90, -26, 0, .8), ('p_roast', -160, -46, .6, 1.3)): fit(q[0], q[1], C, q[2], q[3], q[4])
        for q in (('p_stoolg', -40, 108, .4, 1.3), ('p_barrel', 74, 124, 0, 2.2), ('p_barrel', 104, 128, .6, 2.0), ('p_barrel', 89, 126, .3, 1.7), ('p_sackg', 130, 126, .3, 2.6), ('p_sackg', 148, 116, 1.3, 2.2), ('p_bucketg', 60, 106, .5, 1.8), ('p_barrel', 206, 128, .3, 2.6), ('p_bucketg', 190, 118, 1.2, 2.0), ('p_sackg', -120, 116, .3, 2.6), ('p_cabbage', -96, 106, 0, 1.8), ('p_cabbage', -86, 114, 1., 1.5), ('p_trapg', 24, 96, .5, 1.3), ('p_wheel', 132, 56, .7, 1.2), ('p_onion', 0, 48, .4, 1.5), ('p_apple', 30, 50, 1.4, 1.5), ('p_carrot', 60, 48, .3, 1.7), ('p_loaf', -70, 90, 2., 1.1), ('p_chopped', 80, 60, 0, 1.2), ('p_barrel', 206, 40, .3, 2.4), ('p_barrel', 208, -50, 1., 2.6), ('p_sackg', 204, -84, .3, 2.8), ('p_stoolg', 176, -60, .2, 1.6), ('p_barrel', -40, -150, .3, 2.4), ('p_barrel', -70, -160, .3, 2.6), ('p_sackg', 130, -170, .3, 3.0)): fit(q[0], q[1], F, q[2], q[3], q[4])
        [add('p_leg', x, F, z, 0, 1.02) for x in (-66, 140) for z in (46,)]; [add('p_leg', x, F, -86, 0, 1.02) for x in (-28, 140)]; add('p_leg', 40, F, 50, 0, 1.02)
        add('p_hearth', 0, F, 148, pi, 1.05); add('p_kettle', 0, 19, 138, .2, .75)
        for z, a, x_ in ((-200, 0., (-150, -96, -20, 150, 206)), (150, pi, (-160, -100, 74, 150))): [add('p_windowg', x, 46, z, a, 1.25) for x in x_]
        for z, a, x_ in ((-200, 0., (-124, -58, 116, 180)), (150, pi, (-130, -60, 60, 112, 190))): [add('p_postg', x, F, z, a, 1.1) for x in x_]; [add('p_torchg', x, 44, z + (8.5 if a == 0 else -8.5), a, 1.) for x in x_]
        [add('p_trussg', x, 121, -25, 0, 1.) for x in (-124, -60, 0, 60, 116, 180)]; [add('p_postg', X, F, z, -pi / 2, 1.1) for z in (-160, -110, -50, 52, 128)]; [add('p_windowg', X, 46, z, -pi / 2, 1.25) for z in (-135, -80)]; [add('p_bannerg', X - .5, 88, z, -pi / 2, 1.1) for z in (-22, 88)]
        [add('p_windowg', -190, 50, z, pi / 2, 1.25) for z in (-150, 60, 110)]; [add('p_postg', -190, F, z, pi / 2, 1.1) for z in (-120, 34, 86)]; add('p_shelfg', -190, 52, -62, pi / 2, 1.1); add('p_shelfg', -190, 70, -62, pi / 2, 1.1); add('p_shelfg', 60, 74, -200, 0, 1.3); add('p_shelfg', 60, 96, -200, 0, 1.3); [add('p_bannerg', x, 96, -199.5, 0, 1.2) for x in (-58, 178)]; [add('p_bannerg', x, 98, 149.5, pi, 1.2) for x in (-60, 60)]; add('p_bigclock', -189, 100, -110, pi / 2, 1.4)
        [add('p_herbs', x, 98, z, a, 1.3) for x, z, a in ((-100, -40, 0), (90, 10, .3), (10, 90, 1.5), (150, -30, 1.2))]; [add('p_trussg', 0, 100, z, pi / 2, .9) for z in ()]
        [add('p_gateg', X - .4, F, 88, -pi / 2, 1.), add('p_gateg', X + 8.4, F, 88, pi / 2, 1.), add('p_gateg', X - .4, 55, 15.5, -pi / 2, 1.), add('p_gateg', X + 8.4, 55, 15.5, pi / 2, 1.)]
        # двор
        [add('p_towerg', x, -2, z, a, 1.) for x, z, a in ((246, -214, 0), (246, 166, 1.))]; Y = [q for q in ((258, 112), (252, 66), (300, 122), (364, 100), (380, 50), (366, 10), (258, 40), (290, 134), (344, 118), (270, 128))]
        [add('p_sunfl', x, -.4, z, r.uniform(-.6, .6) - (pi / 2 if x > 330 else 0), r.uniform(.9, 1.5)) for x, z in Y]; [add('p_fenceg', 262 + i * 14.6, -.3, 74 if i < 1 else 116 + 3 * sin_(i), .05 * i, 1.) for i in range(8)]
        for m, cnt, s0, s1, d0, d1 in (('fir', 130, 3.0, 6.0, 70, 330), ('tree1', 60, 2.4, 4.5, 50, 300), ('p_shroom', 26, 2.0, 5.5, 10, 70), ('p_cabbage', 16, 1.2, 2.2, 8, 40), ('p_deadtree', 8, 2.0, 3.0, 60, 200), ('jack', 26, 2.0, 5.0, 8, 60)):
            k = 0
            while k < cnt:
                x, z = r.uniform(262, 690), r.uniform(-380, 480); d = np.hypot(main.P[:, 0] - x, main.P[:, 2] - z)[main.P[:, 1] < 40].min() - 8
                if d < d0 or d > d1 or np.hypot(x - 312, z - 62) < 44: continue
                y = tr['yard'](x, z); add(m, x, y - .2, z, r.uniform(0, 6.28), r.uniform(s0, s1)); k += 1
        # стебель: листья на побегах и стволе, стручки
        for i, (x, y, z, a) in enumerate(M.brace): add('p_leafg', x, y - .2, z, np.arctan2(x - 312, z - 62), r.uniform(.42, .62))
        for y in np.arange(8, 190, 5.5):
            a = y * .9 + r.uniform(-.3, .3); R_ = float(np.interp(y, [0, 20, 205], [9.5, 6.8, 4.6])); s_ = r.uniform(.45, .75) if y < 78 else r.uniform(.9, 1.7); add('p_leafg', 312 + R_ * np.sin(a), y, 62 + R_ * np.cos(a), a, s_)
            if y > 14 and r.random() < .5: b_ = a + 1.6; add('p_pod', 312 + (R_ + .6) * np.sin(b_), y, 62 + (R_ + .6) * np.cos(b_), b_, r.uniform(.6, 1.))
        # облака под дорогой и вокруг, на них замок, арфа и гусыня
        q = main.at(32.3)
        while main.u[q] < 38.7:
            for sd in (-1, 0, 1): p_ = main.P[q] + main.R[q] * sd * (main.hw[q] + 3.4 + r.uniform(0, 2.5)); add('p_cloud', p_[0], p_[1] - (4.6 + r.uniform(0, .8) if sd == 0 else r.uniform(2.6, 3.4)), p_[2], r.uniform(0, 6.28), r.uniform(1.3, 1.7))
            q += 3
        for cx, cz, y, R_, k in ((372, -70, 71, 30, 26), (300, -22, 68, 10, 9), (296, -128, 74, 34, 28), (392, 30, 66, 26, 18), (312, 62, 128, 34, 22)):
            for i in range(k): a = i * 2.4; q_ = R_ * np.sqrt((i + .5) / k); add('p_cloud', cx + q_ * np.cos(a), y - .5 - r.uniform(0, 2.5), cz + q_ * np.sin(a), r.uniform(0, 6.28), r.uniform(2.6, 4.4) * (.7 if R_ < 12 else 1))
        for m, x, y, z, a, s_ in (('p_harp', 366, 74, -64, -1.2, 1.3), ('p_goose', 300, 71, -22, .9, 1.15), ('p_eggg', 292, 71.5, -14, 0, 1.0), ('p_eggg', 310, 71.5, -10, 1, .8), ('p_towerg', 306, 62, -148, 0, .5), ('p_towerg', 272, 62, -134, 1, .38), ('p_towerg', 332, 62, -130, 2, .42), ('p_goose', 392, 70, 28, -1.6, 1.4), ('p_eggg', 384, 70.5, 40, 0, 1.3)): add(m, x, y, z, a, s_)
        for i in range(90):
            a = r.uniform(0, 6.28); q_ = r.uniform(90, 420); x, z = 330 + q_ * np.cos(a), -10 + q_ * np.sin(a)
            if x > 262: add('p_cloud', x, r.uniform(50, 110), z, r.uniform(0, 6.28), r.uniform(4, 10))
        [add('p_star', x, 100 + r.uniform(-14, 30), z, r.uniform(0, 6), r.uniform(1.5, 3)) for x, z in zip(r.uniform(270, 460, 30), r.uniform(-190, 120, 30))]
    if n == 'carnival':
        P = paths[1]; i = P.n // 2; row('p_bulbpole', 0, 22, 19, .7, 1.0); over('p_clownhead', 6.95, 1.0, -.1); [over('p_bulbarch', u, (max(main.ow[0][main.at(u)], main.ow[1][main.at(u)]) + .8) / 8.8, -.1) for u in (3.4, 5.3, 9.0, 16.9, 19.0, 20.7)]; [over('p_bulbarch', q, .52, -.1, 1) for q in (.35, .5, .65)]
        mix(sc([('p_ferris', 1, 14, 40, 1.35, 1.35, 11, 'face'), ('p_bigtop', 5, 6, 50, 1.0, 1.4, 17, 'face'), ('p_carousel', 3, 4, 26, 1.2, 1.5, 6.5), ('p_tent', 26, 2, 40, 1.0, 1.6, 4.4), ('p_tentb', 26, 2, 40, 1.0, 1.6, 4.0), ('p_booth', 46, 1.6, 12, 1.1, 1.4, 2.6, 'face'), ('p_popcorn', 14, 1.2, 9, 1.0, 1.4, 1.2, 'face'), ('p_balloons', 60, 1.0, 14, 1.0, 1.7, .8), ('jack', 20, .8, 9, .9, 1.4, .8, 'face'), ('tree0', 40, 34, 68, 1.2, 1.9, 2.4)]))
        [add('p_loop', x, G(x, z) + .2, z, a, s_) for x, z, a, s_ in ((-158, -14, .5, 1.25), (-90, -128, 1.3, 1.3), (150, 20, .3, 1.5))]; row('p_lollip', 0, 17.5, 46, 2.6, 1.0); row('p_lollip', 26.6, 31, 24, 2.6, 1.15); [over('p_bulbarch', u, .86, -.1, new=True) for u in (18.6, 19.4, 20.4, 21.4, 22.4, 23.4, 24.6, 25.6)]
    if n == 'moon':
        along('p_geode', 14.75, 17.2, 10.4, 1.0, -.2); along('p_ringg', 18.9, 21.6, 17, 1.0, .5); [add('p_island', x, y, z, .3, s_) or add('p_observ', x, y + .55 * s_, z, a, s_ * .62) for x, y, z, s_, a in ((-282, 42, -62, 4.2, .4), (-352, 50, -128, 3.4, 1.2), (-226, 34, 60, 4.0, 2.8), (150, 40, 30, 4.4, -2.2))]
        [over('p_halo', u, 1.0, 2.2) for u in (2.4, 5.4, 9.8, 15.2, 23.6)]; r = np.random.default_rng(8); add('p_bigclock', -20, 72, -170, .1, 3.4); add('p_bigclock', 40, 62, 70, pi - .2, 1.6)
        for m, cnt, lo, hi, d0, s0, s1, rad in (('p_island', 26, -26, 14, 4, .9, 2.4, 6), ('p_cloud', 70, -34, -9, 0, 1.2, 4.0, 5), ('p_crystal', 0, 0, 0, 0, 1, 1, 1), ('p_gear', 18, -6, 26, 7, 1.0, 2.6, 5), ('p_star', 60, -6, 34, 4, .7, 2.2, 2), ('p_cloud', 14, 10, 30, 20, 1.5, 3.0, 8)):
            k = 0; b = tr['box']
            while k < cnt:
                x, z = r.uniform(b[0], b[1]), r.uniform(b[2], b[3]); s = r.uniform(s0, s1); d, i, f = near(x, z)
                if d < d0 + rad * s and lo > -30 or d < 2: continue
                add(m, x, main.P[i % main.n][1] + r.uniform(lo, hi), z, f if m in ('p_star', 'p_gear') else r.uniform(0, 2 * pi), s); k += 1
    if n == 'mad':
        r = np.random.default_rng(12); W = lambda a, b, u: a <= u <= b
        def wall(m, us, side, dy=0., s=1., off=.02): [by(m, u, sd, off, s, 0., dy, False) for u, sd in zip(us, side)]
        q = np.arange(9., main.L - 9, 11.0); k = 0
        for d_ in np.arange(main.at(17.8) * main.ds, main.at(24.3) * main.ds, 7.4):   # библиотека: шкафы стеной, накрытые столы на потолке
            for sd in (-1, 1): by('p_mshelf', main.u[int(d_ / main.ds)], sd, .10, 1.05, 0., -.1, False, True)
        [over('p_mtable', u, 1.0, 9.9, new=True) for u in (18.1, 18.6, 19.2, 19.9, 20.4, 21.2, 21.9, 22.6, 23.1, 23.8)]
        for d_ in q:
            i = int(d_ / main.ds); u = main.u[i]
            if W(7.0, 11.7, u) or W(17.7, 24.4, u) or main.gp[i]: continue
            for sd in (-1, 1):
                if main.opn[0 if sd < 0 else 1][[(i + z) % main.n for z in range(-3, 4)]].any(): continue
                p = main.P[i] + main.R[i] * sd * (main.ow[0 if sd < 0 else 1][i] + 1.2)
                if min(np.hypot(o.P[:, 0] - p[0], o.P[:, 2] - p[2]).min() - o.hw.min() for o in paths[1:]) < 5.5: continue
                t = (k * 5 + (sd > 0) * 2) % 7; k += 1
                if t in (0, 4): by('p_mdoor', u, sd, .10, 1.45, 0., 0., False, True)
                elif t in (1, 5): by('p_frame', u, sd, .16, r.uniform(1.3, 1.9), 0., 4.6 + r.uniform(-.5, .8), False, True)
                elif t == 2: by('p_mclock', u, sd, .0, 1.5, 0., 0., False, True)
                elif t == 3: by('p_sconce', u, sd, .10, 1.6, 0., 3.6, False, True)
                else: by('p_frame', u, sd, .16, 1.1, 0., 3.6, False, True); by('p_frame', u + .05, sd, .16, .9, 0., 6.2, False, True)
        [over('p_chand', u, 1.5, 6.6) for u in (.6, 1.9, 5.0, 12.9, 15.1, 18.2, 19.6, 21.6)]
        b = tr['box']; P0 = main.P[main.dk]; c0 = P0.mean(0)   # обломки дома в пустоте вокруг провала
        for m, cnt, s0, s1, rad in (('p_mdoor', 14, 1.4, 3.6, 3), ('p_frame', 16, 1.6, 4.5, 3), ('p_mchair', 16, 1.6, 4.0, 3), ('p_mclock', 8, 1.6, 4.0, 3), ('p_eyeball', 16, 1.2, 6.0, 2.2), ('p_books', 22, 1.5, 4.0, 1.5), ('p_chand', 6, 2.0, 3.0, 3), ('p_shard', 26, 1.5, 5.0, 3)):
            c = 0
            while c < cnt:
                x, z = c0[0] + r.normal(0, 62), c0[2] + r.normal(0, 48); s_ = r.uniform(s0, s1); d, i, f = near(x, z); j = min(i, main.n - 1) if i < main.n else 0
                if d < 2.5 + rad * s_ or (z > -40 and abs(x) < 130) : continue
                y = 12 + r.uniform(-22, 26); out.setdefault(m, []).append([round(float(v), 2) for v in (x, y, z, f + r.normal(0, .5), s_, r.uniform(-.7, .7), r.uniform(-.7, .7))]); c += 1
    if 'terrain' in tr and n not in ('frost', 'yule', 'glacier'):   # трава кустиками вдоль дороги
        r = np.random.default_rng(21); L = []; k = {'grave': 2600, 'swamp': 2200, 'carnival': 1300}[n]
        while len(L) < k:
            p = paths[0]; i = r.integers(0, p.n); q = r.integers(0, 2); off = p.hw[i] + .7 + abs(r.normal(0, 9)); pt = p.P[i] + p.R[i] * (-1 if q == 0 else 1) * off
            if p.br[i] or p.dk[i] or near(pt[0], pt[2])[0] < -(p.ow[q][i] - p.hw[i]) + .5 or min(np.hypot(o.P[:, 0] - pt[0], o.P[:, 2] - pt[2]).min() - o.hw.min() for o in paths) < .6: continue
            L.append((pt[0], pt[2], off < p.ow[q][i], pt[1], r.uniform(0, 6.28), r.uniform(.8, 1.9)))
        A = np.array(L); H = np.concatenate([tr['height'](a[:, 0], a[:, 1]) for a in np.array_split(A, 20)]); y = np.where(A[:, 2] > 0, A[:, 3] - .08, H - .03); out['p_tuft'] = [[round(float(v), 2) for v in (a[0], h, a[1], a[4], a[5])] for a, h in zip(A, y) if h > tr.get('water', -99) + .15]
    return out

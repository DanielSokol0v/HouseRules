# blender -b --factory-startup -P girls.py -- art_src luna|vega : взрослые девушки-призраки, дают старт гонкам. Сборка, кости и запись как у fiends.py, фигура, лицо и одежда свои. Лицо в -Z
import os, sys
H_ = os.path.dirname(os.path.abspath(__file__)); S_ = open(H_ + '/fiends.py', encoding='utf8').read()
def cut(a, b, new):
    global S_; i = S_.index(a); j = S_.index(b, i); S_ = S_[:i] + new + S_[j:]
cut('J = dict(', "f3 = ", "J = dict(hip=.985, sp=1.10, hd=(1.475, .005), sh=(.150, 1.375, .015), el=(.262, 1.150, .025), wr=(.345, .945, -.030), kn=(.088, .515, -.012), lg=(.080, .915, 0), ft=.085)\nVX = .0062\n")
cut("if WHO == 'hunter':", 'TG = np.array(b.tags)', '''
SK, LIP, INK = 'd9e2ec', 'c2264e', '14121c'; LU = WHO == 'luna'
HR, CO, PA, BO, TR = ('8fd6ee', '16323c', '20222c', '14141a', 'f2f0e8') if LU else ('ff5f8a', 'b8182c', 'ece8de', '1a181e', '16161c')
MATS.update(skin=('doll', SK), lip=('gloss', LIP), ink=('gloss', INK), hair=('locks', HR), jak=('jacket', CO), stripe=('gloss', TR), pants=('denim' if LU else 'race', PA), boot=('jacket', BO), gold=('iron', 'd0a04a'), glove=('jacket', INK), tee=('cloth', 'f0ece0'), glass=('glass', '28d0d8'))
# тело под курткой
for q in (tor, b.t('jak')):
    q.ell((0, 1.075, .0), (.112, .10, .084), CO, 'spine', .05).ell((0, 1.225, .012), (.136, .130, .100), CO, 'spine', .07).ell((0, 1.355, .015), (.142, .052, .076), CO, 'spine', .05).ell((.050, 1.245, -.052), (.062, .062, .052), CO, 'spine', .05, both=True)
b.cap(SH, EL, .049, .043, CO, 'armL', .035, True).cap(EL, (.330, .985, -.022), .046, .041, CO, 'foreL', .02, True).ell((.146, 1.370, .015), (.046, .044, .047), CO, 'armL', .03, both=True)
b.t('jak').add(band(1.030, 1.075, .012, .012), CO, 'spine', .004).add(lambda p: np.maximum(np.abs(np.hypot(p[..., 0], (p[..., 2] - .008) * 1.05) - .066 - .25 * (p[..., 1] - 1.40)) - .010, np.abs(p[..., 1] - 1.420) - .030 + .20 * np.clip(-p[..., 2], 0, .1)), CO, 'spine', .008)
b.t('pants').ell((0, 1.000, .002), (.116, .075, .088), PA, 'hips', .04).ell((0, .925, .006), (.146, .090, .108), PA, 'hips', .05).cap(LG, KN, .080, .054, PA, 'legL', .035, True).cap(KN, (.092, .30, .012), .053, .050, PA, 'footL', .02, True)
b.t('glove').add(lambda p: np.maximum(np.abs(np.hypot(p[..., 0] / 1.28, p[..., 2] - .001) - .104) - .011, np.abs(p[..., 1] - 1.008) - .017), INK, 'hips', .002); b.t('gold').ell((0, 1.008, -.106), (.026, .021, .008), 'd0a04a', 'hips', .002)
# сапоги выше икры на каблуке
b.t('boot').cap((.090, .435, .004), (.093, .27, .014), .066, .058, BO, 'footL', .01, True).cap((.093, .27, .014), (.094, .12, .012), .057, .041, BO, 'footL', .02, True).ell((.090, .440, .004), (.071, .014, .071), BO, 'footL', .006, both=True).ell((.096, .062, -.075), (.040, .034, .078), BO, 'toeL', .03, both=True).ell((.095, .095, .005), (.040, .044, .048), BO, 'toeL', .03, both=True).cap((.095, .075, .038), (.095, .012, .046), .023, .015, BO, 'toeL', .012, True).ell((.096, .022, -.082), (.043, .015, .082), INK, 'toeL', .006, both=True)
hand(INK, 'glove', .68); b.t('glove').cap((.334, .975, -.025), WR, .044, .034, INK, 'foreL', .006, True)
# шея и лицо
b.t('skin').cap((0, 1.36, .018), (0, 1.505, .006), .043, .040, SK, 'spine', .025).ell((0, 1.618, .002), (.088, .104, .098), SK, 'head', .03).ell((0, 1.560, -.030), (.066, .062, .064), SK, 'head', .04).ell((0, 1.512, -.058), (.026, .020, .024), SK, 'head', .035).ell((.043, 1.570, -.058), (.032, .026, .028), SK, 'head', .025, both=True).cap((0, 1.602, -.088), (0, 1.573, -.105), .008, .0105, SK, 'head', .012).ell((.0085, 1.568, -.098), (.008, .006, .008), SK, 'head', .006, both=True)
b.ell((.0085, 1.5435, -.0875), (.0125, .0055, .0085), SK, 'head', .006, -.16, both=True).ell((0, 1.5325, -.0865), (.0165, .0072, .0095), SK, 'head', .007)
EYES += [((s * .0405, 1.6040, -.0905), (.0275, .0235, .0065)) for s in (-1, 1)]
# волосы: шапка с открытым лицом
b.t('hair').add(lambda p: np.maximum(ell(p, (0, 1.638, .012), (.101, .104, .110), 0, 0), np.minimum(-.036 - p[..., 2], 1.672 + .10 * p[..., 0] - p[..., 1])), HR, 'head', .012)
g = np.random.default_rng(5)
if LU:   # высокий хвост и длинные пряди у лица
    b.path([(-.030, 1.700, -.070), (.030, 1.690, -.094), (.074, 1.645, -.078), (.088, 1.585, -.050), (.082, 1.520, -.050)], [.020, .024, .020, .014, .003], HR, 'head', .012).path([(-.030, 1.700, -.070), (-.070, 1.665, -.078), (-.090, 1.600, -.052), (-.086, 1.500, -.050), (-.078, 1.420, -.066)], [.018, .019, .016, .012, .003], HR, 'head', .012)
    b.path([(0, 1.690, .080), (0, 1.755, .135)], [.042, .034], HR, 'head', .02); b.t('gold').add(torus((0, 1.752, .130), .036, .010), 'd0a04a', 'head', .003); b.t('hair')
    for i in range(16):
        a = i * 2.4; r_ = .040 * np.sqrt((i + .5) / 16); dx, dy = r_ * np.cos(a), r_ * np.sin(a); L_ = g.uniform(.72, 1.); w = g.uniform(-.035, .035); b.path([(dx * .5, 1.755 + dy * .3, .135), (dx * 1.3, 1.780 + dy, .200 + dy), (dx * 1.8 + w * .4, 1.640 + dy * .4, .262 + dy), (dx * 1.7 + w, 1.640 - .34 * L_, .262 + dy * .8), (dx * .9 + w * 1.5, 1.640 - .66 * L_, .205 + dy * .4)], [.024, .026, .025, .020, .003], HR, 'knotL' if i % 2 else 'knotR', .010)
else:   # пышное каре и гоночные очки на лбу
    for i in range(34):
        a = pi + (i / 33 - .5) * 4.5; o = np.array((np.sin(a), 0, -np.cos(a))); c0 = np.array((0, 1.690, .012)) + o * (.074, 0, .080); L_ = g.uniform(.19, .245); w = g.uniform(-.014, .014); t_ = np.array((np.cos(a), 0, np.sin(a))) * w; b.path([c0, c0 + o * .036 + (0, -.070, 0), c0 + o * .046 + t_ + (0, -L_ * .72, 0), c0 + o * .012 + t_ * 2 + (0, -L_, -.006)], [.026, .027, .023, .005], HR, 'knotL' if o[0] > .5 else 'knotR' if o[0] < -.5 else 'head', .010)
    for x0, x1 in ((-.045, -.020), (-.015, .018), (.018, .048), (.045, .074)): b.path([(x0 * .8, 1.715, -.070), (x0, 1.690, -.096), (x1, 1.656, -.099)], [.018, .019, .004], HR, 'head', .008)
    b.t('glove').add(lambda p: np.maximum(np.abs(ell(p, (0, 1.638, .012), (.113, .116, .122), 0, 0)) - .006, np.abs(p[..., 1] - 1.712 + .22 * (p[..., 2] + .06)) - .011), INK, 'head', .003)
    for s in (-1, 1): b.t('gold').add(disc((s * .038, 1.722, -.106), (s * .28, .42, -1), .032, .012), 'd0a04a', 'head', .004); b.t('glass').ell((s * .0395, 1.727, -.119), (.0245, .0245, .008), '28d0d8', 'head', .002, rot=0.)
LO, HI = (-.47, -.02, -.24), (.47, 1.92, .37)
''')
S_ = S_.replace("    F = dict(cloth=cloth,", '''    def doll(q):   # кожа и макияж краской: губы, тени, стрелки, брови, румянец
        o = list(m_skin(p[q], n[q], base[q])); X, Y, Z = ax[q], y[q], z[q]; f_ = 1. * (Z < -.03); o[1] = o[1] * .35; e = np.hypot((X - .041) / .036, (Y - 1.615) / .024); o[0] = ov(o[0], '2a86b4' if LU else '8a2aa0', f_ * ss(1.15, .45, e) * .70); o[0] = ov(o[0], 'ff86a4', f_ * ss(1.1, .2, np.hypot((X - .054) / .024, (Y - 1.566) / .016)) * .38)
        o[0] = ov(o[0], '15141f', f_ * ss(1.12, .96, np.hypot((X - .0405) / .0265, (Y - 1.6035) / .0185)) * .22); u = np.clip((X - .015) / .056, 0, 1); by = 1.6385 + .013 * np.sin(np.pi * np.clip(u * .85 + .12, 0, 1)) - .006 * u; o[0] = ov(o[0], '2f6f88' if LU else '9a2450', f_ * (X > .014) * (X < .072) * ss(.0042 * (1 - .7 * u) + .0008, .0030 * (1 - .7 * u), np.abs(Y - by)) * .95)
        w_ = .0235; k_ = np.clip(X / w_, 0, 1); Yy = Y - 1.5385 - 5.0 * X * X; up = .0088 * (1 - k_ ** 1.6) * (1 - .34 * np.exp(-(X / .0045) ** 2)); lo = .0112 * (1 - k_ ** 2.2); lips = f_ * (X < w_) * ss(-.0008, .0006, up - Yy) * ss(-.0008, .0006, Yy + lo); o[0] = ov(o[0], LIP, lips * .95); o[0] = ov(o[0], 'ff9ab0', lips * ss(.0045, .0, np.hypot(X * .45, Yy + .0058)) * .35); o[0] = ov(o[0], '4a0c1e', f_ * (X < w_ + .001) * ss(.0013, .0004, np.abs(Yy + .0004 * np.cos(X * 300))) * .9); o[2] = np.where(lips > .5, .18, .42); return o
    def jacket(q):   # гладкая кожа с редкими складками, полосы на рукавах, молния
        f, g1 = fbm(p[q] * (1, .55, 1), 16, 3), val(p[q], 420); o = [base[q] * (.80 + .30 * f + .05 * g1)[:, None], .0035 * f + .0002 * g1, .30 + .16 * f]; J_ = tag[q] == 'jak'; X, Y, Z = ax[q], y[q], z[q]; a_ = np.array(SH); d_ = np.array(EL) - a_; t = ((np.stack([X, Y, Z], -1) - a_) @ d_) / (d_ @ d_); arm = J_ * (X > .165); o[0] = ov(o[0], 'f2f0e8', arm * np.maximum(ss(.050, .040, np.abs(t - .42)), ss(.050, .040, np.abs(t - .60))))
        ch = J_ * (X < .150) * ss(.0075, .0060, np.abs(Y - 1.300 + .28 * X)); o[0] = ov(o[0], 'f2f0e8', ch); zp = J_ * (Z < 0) * (Y < 1.415); k = (np.floor(Y / .006) % 2); o[0] = ov(o[0], '0c0c12', zp * ss(.0085, .0070, X)); o[0] = ov(o[0], 'e0b050', zp * ss(.0042, .0034, X) * (.55 + .45 * k)); return o
    def locks(q):   # волосы: длинные шелковистые пряди
        P_ = p[q] * (1., .07, 1.); f, g1, w = fbm(P_, 90, 3), val(P_, 330), fbm(p[q] * (1, .3, 1), 12, 2); s_ = ss(.30, .70, .6 * f + .4 * g1); o = [base[q] * (.74 + .34 * s_ + .12 * w)[:, None], .0030 * s_ + .0010 * g1, .34 + .2 * (1 - s_)]; o[0] = ov(o[0], 'ffffff', ss(.72, .95, s_) * .25); return o
    def race(q):   # белый комбинезон: шашечки по бокам
        o = cloth(q); u = ang[q]; X, Y = x[q], y[q]; side = ss(.030, .040, ax[q] - np.where(Y > .90, .075, KN[0] - .012)); k = (np.floor(Y / .034) + np.floor((z[q] + 1) / .034)) % 2; o[0] = ov(o[0], '16161c', side * k); o[2] = np.full(len(q), .55); return o
    gloss = lambda q: (base[q], np.zeros(len(q)), np.full(len(q), .22))
    F = dict(doll=doll, jacket=jacket, locks=locks, race=race, gloss=gloss, cloth=cloth,''')
S_ = S_.replace("b.t('tail1')", "b.t('tail1')").replace("'fiends.py'", "'girls.py'").replace("print('МАНЬЯК'", "print('ДЕВУШКА'")
S_ = S_.replace('int(os.environ.get(\'SIZE\', 2048))', "int(os.environ.get('SIZE', 2048))").replace('32000)', '60000)', 1)
a_ = "V3.append(q * r_ + c_)"; assert a_ in S_; S_ = S_.replace(a_, "w_ = np.sign(c_[0]) * .38; R_ = np.array([[np.cos(w_), 0, np.sin(w_)], [0, 1, 0], [-np.sin(w_), 0, np.cos(w_)]]); UVE.append(q[:, :2] * (np.sign(c_[0]), -1) * .5 + .5); V3.append((q * r_) @ R_ + c_)").replace("V3 = []; TT = []", "UVE = []; V3 = []; TT = []").replace("np.zeros((len(pe), 2)), we, te)", "np.concatenate(UVE), we, te)")
exec(compile(S_, 'girls_fiends', 'exec'))

# tact_lay.py: чертежи карт «ТАКТИКИ» без Blender. python tact_lay.py [карта] -> art/tact/<карта>.json (твёрдое, точки, сетка ходов) и план <карта>_map.png
# x на восток, z на юг, y вверх. Всё, что не вырезано, стена. Масштаб зверей: рост 1.1 м, бег 4.9 м/с
import numpy as np, json, os, sys, heapq
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); G = .25; RUN = 4.9
class Lay:
    def __init__(s, id, name, x0, z0, x1, z1, top=4.6, wall='plaster', floor='sand'):
        s.id, s.name, s.b = id, name, (x0, z0, x1, z1); s.n = (round((x1 - x0) / G), round((z1 - z0) / G)); s.Y = np.full(s.n, np.nan); s.C = np.full(s.n, np.nan); s.R = np.full(s.n, -1); s.top = np.full(s.n, top, float); s.D = np.full(s.n, np.nan); s.DT = np.full(s.n, np.nan); s.FM = np.full(s.n, floor, object); s.WM = np.full(s.n, wall, object)
        s.ramps, s.decks, s.items, s.walls, s.regs, s.rails, s.lamps = [], [], [], [], [], [], []; s.spawn = {'a': [], 'd': []}; s.site = {}; s.buy = {}; s.holds = {'a': [], 'd': []}; s.looks = []; s.wall0, s.floor0 = wall, floor
    def ix(s, x0, z0, x1, z1): f = lambda v, o, n: int(np.clip(round((v - o) / G), 0, n)); return slice(f(x0, s.b[0], s.n[0]), f(x1, s.b[0], s.n[0])), slice(f(z0, s.b[1], s.n[1]), f(z1, s.b[1], s.n[1]))
    def cut(s, name, x0, z0, x1, z1, y=0., ceil=None, fm=None, wm=None):   # улица, двор или комната (ceil: высота потолка над полом)
        i = s.ix(x0, z0, x1, z1); s.Y[i] = y; s.C[i] = np.nan if ceil is None else y + ceil; s.R[i] = -1; s.FM[i] = fm or s.floor0; s.WM[i] = wm or s.wall0
        if name: s.regs.append([name, x0, z0, x1, z1, y])
        return s
    def ramp(s, x0, z0, x1, z1, ya, yb, ax='z', stairs=False, ceil=None, fm=None, wm=None):   # ya у меньшей координаты, yb у большей
        i = s.ix(x0, z0, x1, z1); a, b = (x0, x1) if ax == 'x' else (z0, z1); o = s.b[0] if ax == 'x' else s.b[1]; sl = i[0] if ax == 'x' else i[1]; v = ya + (yb - ya) * ((np.arange(sl.start, sl.stop) + .5) * G + o - a) / (b - a); s.Y[i] = v[:, None] if ax == 'x' else v[None, :]; s.C[i] = np.nan if ceil is None else max(ya, yb) + ceil; s.R[i] = len(s.ramps); s.FM[i] = fm or s.floor0; s.WM[i] = wm or s.wall0
        s.ramps.append(dict(r=[x0, z0, x1, z1], ya=ya, yb=yb, ax=ax, stairs=stairs, layer=0)); return s
    def fill(s, x0, z0, x1, z1, top=None): i = s.ix(x0, z0, x1, z1); s.Y[i] = np.nan; s.C[i] = np.nan; s.R[i] = -1; (s.top.__setitem__(i, top) if top else None); return s
    def mass(s, x0, z0, x1, z1, h): s.top[s.ix(x0, z0, x1, z1)] = h; return s   # высота домов
    def deck(s, name, x0, z0, x1, z1, y, th=.16, rail='', mat='metal'):   # мостик или галерея второго яруса; rail: стороны n s w e
        i = s.ix(x0, z0, x1, z1); s.D[i] = y; s.DT[i] = th; s.decks.append(dict(r=[x0, z0, x1, z1], y=y, th=th, mat=mat)); (s.regs.append([name, x0, z0, x1, z1, y]) if name else None)
        for c in rail: s.rail(*dict(n=(x0, z0, x1, z0), s=(x0, z1, x1, z1), w=(x0, z0, x0, z1), e=(x1, z0, x1, z1))[c], y)
        return s
    def dramp(s, x0, z0, x1, z1, ya, yb, ax='z', rail='', mat='metal'):   # лестница на второй ярус поверх пола
        i = s.ix(x0, z0, x1, z1); a, b = (x0, x1) if ax == 'x' else (z0, z1); o = s.b[0] if ax == 'x' else s.b[1]; sl = i[0] if ax == 'x' else i[1]; v = ya + (yb - ya) * ((np.arange(sl.start, sl.stop) + .5) * G + o - a) / (b - a); s.D[i] = v[:, None] if ax == 'x' else v[None, :]; s.DT[i] = 9.; s.ramps.append(dict(r=[x0, z0, x1, z1], ya=ya, yb=yb, ax=ax, stairs=True, layer=1, mat=mat)); return s
    def rail(s, x0, z0, x1, z1, y, h=.62): s.rails.append([x0, z0, x1, z1, y, h]); return s
    def wall(s, x0, z0, x1, z1, y0, y1, mat='wood', th=.16, kind='wall'): s.walls.append(dict(a=[x0, z0], b=[x1, z1], y=[y0, y1], mat=mat, th=th, kind=kind)); return s   # тонкая перегородка: доски и жесть простреливаются
    def door(s, x, z, w, ax, y=0., h=1.9, full=2.6, mat='wood', gap=1.7, span=None):   # перегородка с проёмом: поперёк улицы, ax куда тянется стена, w ширина улицы
        a, b = x - w / 2, x + w / 2; g0, g1 = x - gap / 2, x + gap / 2; f = lambda u0, u1, y0, y1: s.wall(*((u0, z, u1, z) if ax == 'x' else (z, u0, z, u1)), y0, y1, mat)
        if span: g0, g1 = span
        (f(a, g0, y, y + full) if g0 - a > .05 else None); (f(g1, b, y, y + full) if b - g1 > .05 else None); f(g0, g1, y + h, y + full); return s
    def put(s, kind, x, z, w, h, d, mat='wood', yaw=0., y=None): s.items.append(dict(k=kind, p=[x, (s.at(x, z) if y is None else y), z], s=[w, h, d], yaw=yaw, m=mat)); return s
    def at(s, x, z): i, j = int((x - s.b[0]) / G), int((z - s.b[1]) / G); return float(np.nan_to_num(s.Y[i, j]))
    def spawns(s, t, x0, z0, x1, z1, yaw, n=(3, 2)): xs, zs = np.linspace(x0, x1, n[0]), np.linspace(z0, z1, n[1]); s.spawn[t] = [[float(x), s.at(x, z) + .05, float(z), yaw] for z in zs for x in xs]; return s
    # ---------- твёрдое
    @staticmethod
    def rects(M):   # жадно режем маску на прямоугольники
        M = M.copy(); o = []
        for i in range(M.shape[0]):
            j = 0
            while j < M.shape[1]:
                if not M[i, j]: j += 1; continue
                e = j
                while e < M.shape[1] and M[i, e]: e += 1
                k = i + 1
                while k < M.shape[0] and M[k, j:e].all() and not (j > 0 and M[k, j - 1] and False): k += 1
                M[i:k, j:e] = False; o.append((i, j, k, e)); j = e
        return o
    def solid(s):
        B = []; X, Z = s.b[:2]
        def bx(x0, y0, z0, x1, y1, z1, m): B.append([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, x1 - x0, 0, 0, 0, y1 - y0, 0, 0, 0, z1 - z0, m])
        E = np.isnan(s.Y); E = np.pad(E, 4, constant_values=True); T = np.pad(s.top, 4, mode='edge')
        near = np.zeros_like(E)   # стена нужна только рядом с вырезанным: внутрь домов глубже метра твёрдое не тянем
        c = ~E
        for _ in range(4): c = c | np.roll(c, 1, 0) | np.roll(c, -1, 0) | np.roll(c, 1, 1) | np.roll(c, -1, 1)
        for i, j, k, e in s.rects(E & c): bx(X + (i - 4) * G, -3, Z + (j - 4) * G, X + (k - 4) * G, 12, Z + (e - 4) * G, 's')
        F = {'sand': 'd', 'wood': 'w', 'floorwood': 'w', 'metal': 'm', 'grass': 'd', 'ground': 'd'}
        fl = ~np.isnan(s.Y) & (s.R < 0); lo = np.nanmin(s.Y) - 1
        for y in np.unique(s.Y[fl]):
            for fm in {v for v in s.FM[fl & (s.Y == y)]}: [bx(X + i * G, lo, Z + j * G, X + k * G, y, Z + e * G, F.get(fm, 's')) for i, j, k, e in s.rects(fl & (s.Y == y) & (s.FM == fm))]
        for r in s.ramps:
            x0, z0, x1, z1 = r['r']; L = (x1 - x0) if r['ax'] == 'x' else (z1 - z0); a = np.arctan2(r['yb'] - r['ya'], L); l = np.hypot(L, r['yb'] - r['ya']); th = .8 if r['layer'] == 0 else .16; c, n = np.cos(a), np.sin(a); ym = (r['ya'] + r['yb']) / 2
            u, up = (np.array([c, n, 0]), np.array([-n, c, 0])) if r['ax'] == 'x' else (np.array([0, n, c]), np.array([0, c, -n])); w = np.array([0, 0, z1 - z0]) if r['ax'] == 'x' else np.array([x1 - x0, 0, 0]); p = np.array([(x0 + x1) / 2, ym, (z0 + z1) / 2]) - up * th / 2; e1, e3 = (u * l, w) if r['ax'] == 'x' else (w, u * l); B.append([*p, *e1, *(up * th), *e3, 'm' if r.get('mat') == 'metal' else 's' if r['layer'] == 0 else 'w'])
        cl = ~np.isnan(s.C)
        for y in np.unique(s.C[cl]): [bx(X + i * G, y, Z + j * G, X + k * G, y + .4, Z + e * G, 's') for i, j, k, e in s.rects(cl & (s.C == y))]
        for d in s.decks: x0, z0, x1, z1 = d['r']; bx(x0, d['y'] - d['th'], z0, x1, d['y'], z1, dict(metal='m', wood='w').get(d['mat'], 's'))
        for x0, z0, x1, z1, y, h in s.rails: bx(min(x0, x1) - .04, y, min(z0, z1) - .04, max(x0, x1) + .04, y + h, max(z0, z1) + .04, 'r')
        for w in s.walls: (x0, z0), (x1, z1) = w['a'], w['b']; t = w['th'] / 2; ox, oz = (0, t) if abs(x1 - x0) > abs(z1 - z0) else (t, 0); bx(min(x0, x1) - ox, w['y'][0], min(z0, z1) - oz, max(x0, x1) + ox, w['y'][1], max(z0, z1) + oz, dict(wood='w', metal='m', cloth='c').get(w['mat'], 's'))
        for t in s.items:
            if t['m'] == 'none': continue
            c, n = np.cos(t['yaw']), np.sin(t['yaw']); w, h, d = t['s']; B.append([t['p'][0], t['p'][1] + h / 2, t['p'][2], c * w, 0, -n * w, 0, h, 0, n * d, 0, c * d, dict(wood='w', metal='m', cloth='c', sand='d').get(t['m'], 's')])
        return B
    # ---------- сетка ходов для ботов и проверки времени
    def nav(s, st=.5, rad=.34):
        N = {}; nx, nz = int((s.b[2] - s.b[0]) / st), int((s.b[3] - s.b[1]) / st); obs = []
        for t in s.items:
            if t['m'] != 'none': obs.append((t['p'][0], t['p'][2], t['s'][0] / 2, t['s'][2] / 2, t['yaw'], t['p'][1], t['p'][1] + t['s'][1]))
        for w in s.walls: (x0, z0), (x1, z1) = w['a'], w['b']; obs.append(((x0 + x1) / 2, (z0 + z1) / 2, abs(x1 - x0) / 2 + .08, abs(z1 - z0) / 2 + .08, 0, *w['y']))
        for x0, z0, x1, z1, y, h in s.rails: obs.append(((x0 + x1) / 2, (z0 + z1) / 2, abs(x1 - x0) / 2 + .04, abs(z1 - z0) / 2 + .04, 0, y, y + h))
        k = int(np.ceil(rad / G))
        for a in range(nx):
            for b in range(nz):
                x, z = s.b[0] + (a + .5) * st, s.b[1] + (b + .5) * st; i, j = int((x - s.b[0]) / G), int((z - s.b[1]) / G); i0, i1, j0, j1 = i - k, i + k, j - k, j + k   # центр узла лежит на стыке клеток
                if i0 < 0 or j0 < 0 or i1 > s.n[0] or j1 > s.n[1]: continue
                for lay, A in ((0, s.Y), (1, s.D)):
                    y = A[i, j]
                    if np.isnan(y): continue
                    q = A[i0:i1, j0:j1]
                    if lay == 0 and (np.isnan(q).any() or (q - y > .5).any()): continue
                    if lay == 1:
                        o = s.Y[i0:i1, j0:j1]
                        if np.isnan(o).any(): continue
                    if lay == 0 and not np.isnan(s.D[i, j]) and s.D[i, j] - (s.DT[i, j] if s.DT[i, j] < 5 else .2) - y < 1.2: continue
                    bad = False
                    for ox, oz, hw, hd, yaw, y0, y1 in obs:
                        if y1 < y + .30 or y0 > y + 1.1: continue
                        dx, dz = x - ox, z - oz; c, n = np.cos(yaw), np.sin(yaw); u, v = abs(dx * c - dz * n), abs(dx * n + dz * c)
                        if np.hypot(max(0, u - hw), max(0, v - hd)) < rad - .02: bad = True; break
                    if not bad: N[a, b, lay] = (x, float(y), z)
        id = {k: i for i, k in enumerate(N)}; L = []
        def clear(p, q):   # между соседями нет тонкой стены или перил
            for ox, oz, hw, hd, yaw, y0, y1 in obs:
                y = max(p[1], q[1])
                if y1 < y + .30 or y0 > y + 1.1 or yaw: continue
                for t in (.25, .5, .75):
                    if abs(p[0] + (q[0] - p[0]) * t - ox) < hw + .1 and abs(p[2] + (q[2] - p[2]) * t - oz) < hd + .1: return False
            return True
        def even(p, q, l):   # подъём без уступа: сбоку на лестницу не зайти
            A = (s.Y, s.D)[l]; h = [p[1]]
            for t in (.17, .5, .83): h.append(A[int((p[0] + (q[0] - p[0]) * t - s.b[0]) / G), int((p[2] + (q[2] - p[2]) * t - s.b[1]) / G)])
            h.append(q[1]); return not any(b_ - a_ > .165 for a_, b_ in zip(h, h[1:]))
        for (a, b, l), p in N.items():
            for da in (-1, 0, 1):
                for db in (-1, 0, 1):
                    if not (da or db): continue
                    if da and db and not all(any((q in N and abs(N[q][1] - p[1]) < .5) for q in ((a + c, b + d, 0), (a + c, b + d, 1))) for c, d in ((da, 0), (0, db))): continue
                    for m in (0, 1):
                        q = (a + da, b + db, m)
                        if da and db and q in N and abs(N[q][1] - p[1]) > .12: continue   # на ступени только прямо
                        if q in N and m == l and not even(p, N[q], l): continue
                        if q in N and l == 1 and m == 0 and p[1] - N[q][1] > .3 and not np.isnan(s.D[int((N[q][0] - s.b[0]) / G), int((N[q][2] - s.b[1]) / G)]): continue   # сквозь помост не проваливаемся
                        if q in N and l == 0 and m == 1 and N[q][1] - p[1] > .3: continue   # сбоку на сходни не залезть
                        if q in N and -1.9 < N[q][1] - p[1] < .48 and clear(p, N[q]): L.append((id[a, b, l], id[q]))
        return list(N.values()), L
    def path(s, P, L, a, b):
        P_ = np.array(P); f = lambda q: int((((P_ - np.array(q)) * (1, 2, 1)) ** 2).sum(1).argmin()); i, j = f(a), f(b)
        if not hasattr(s, '_adj'): s._adj = {}; [s._adj.setdefault(u, []).append(v) for u, v in L]
        D = {i: 0.}; H = [(0., i)]; pr = {}
        while H:
            d, u = heapq.heappop(H)
            if u == j: break
            if d > D[u]: continue
            for v in s._adj.get(u, []):
                e = d + float(np.linalg.norm(P_[u] - P_[v]))
                if e < D.get(v, 1e9): D[v] = e; pr[v] = u; heapq.heappush(H, (e, v))
        if j not in D: return None, []
        o = [j]
        while o[-1] in pr: o.append(pr[o[-1]])
        return D[j], [P[k] for k in o[::-1]]
    def save(s, pts=()):
        P, L = s.nav(); B = s.solid(); r = lambda q: [round(float(v), 3) if not isinstance(v, str) else v for v in q]; o = f'{HERE}/../art/tact'; os.makedirs(o, exist_ok=True)
        for q in s.site.values(): q[:] = r(q)
        J = dict(id=s.id, name=s.name, box=list(map(float, s.b)), solid=[r(b) for b in B], spawn=s.spawn, site=s.site, buy=s.buy, regs=s.regs, nav=[r(p) for p in P], link=[list(q) for q in L], holds=s.holds, items=s.items, walls=s.walls, rails=s.rails, decks=s.decks, ramps=s.ramps, lamps=s.lamps, looks=s.looks); json.dump(J, open(f'{o}/{s.id}.json', 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':'))
        np.savez_compressed(f'{HERE}/tact_{s.id}.npz', Y=s.Y, C=s.C, R=s.R, T=s.top, D=s.D, F=s.FM.astype('U12'), W=s.WM.astype('U12'))   # для tact_map.py
        k = 12; im = Image.new('RGB', (s.n[0] * 4, s.n[1] * 4), (18, 16, 22)); px = np.zeros((s.n[1], s.n[0], 3), np.uint8); px[:] = (18, 16, 22); Y = s.Y.T; ok = ~np.isnan(Y); h = np.nan_to_num(Y); lo, hi = np.nanmin(s.Y), max(np.nanmax(s.Y), np.nanmin(s.Y) + 1); t = (h - lo) / (hi - lo); inn = ~np.isnan(s.C.T); px[ok] = np.stack([90 + 110 * t, 84 + 100 * t, 78 + 80 * t], -1)[ok]; px[ok & inn] = (px[ok & inn] * .7).astype(np.uint8); dk = ~np.isnan(s.D.T); px[dk] = (120, 150, 190); im = Image.fromarray(px).resize((s.n[0] * 4, s.n[1] * 4), 0); d = ImageDraw.Draw(im); c = lambda x, z: ((x - s.b[0]) / G * 4, (z - s.b[1]) / G * 4)
        for p in P: x, y = c(p[0], p[2]); d.point((x, y), (255, 255, 255))
        for w in s.walls: d.line([c(*w['a']), c(*w['b'])], (230, 150, 60) if w['y'][0] - s.at(*w['a']) < .5 or True else (90, 90, 90), 3)
        for x0, z0, x1, z1, y, h_ in s.rails: d.line([c(x0, z0), c(x1, z1)], (160, 220, 255), 2)
        for q in s.items:
            w, h_, dd = q['s']; C_, N_ = np.cos(q['yaw']), np.sin(q['yaw']); d.polygon([c(q['p'][0] + a * w / 2 * C_ + b * dd / 2 * N_, q['p'][2] - a * w / 2 * N_ + b * dd / 2 * C_) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], (200, 90, 50) if q['m'] != 'none' else (90, 60, 50))
        for n, q in s.site.items(): d.rectangle([c(q[0], q[1]), c(q[2], q[3])], outline=(255, 220, 60), width=3); d.text(c(q[0] + .5, q[1] + .5), n, (255, 220, 60))
        for t_, cl in (('a', (255, 60, 60)), ('d', (80, 140, 255))):
            for q in s.spawn[t_]: x, y = c(q[0], q[2]); d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=cl)
            for q in s.holds[t_]: x, y = c(q[0], q[2]); d.ellipse([x - 3, y - 3, x + 3, y + 3], outline=cl)
        for q in s.regs: d.text(c(q[1] + .3, q[2] + .3), q[0], (255, 255, 255))
        A, Dd = np.mean(np.array(s.spawn['a'])[:, :3], 0), np.mean(np.array(s.spawn['d'])[:, :3], 0); print(f'== {s.id}: твёрдых {len(B)}, узлов {len(P)}, связей {len(L)}')
        for n, a, b in [('нападение до ' + n, A, ((q[0] + q[2]) / 2, q[4], (q[1] + q[3]) / 2)) for n, q in s.site.items()] + [('защита до ' + n, Dd, ((q[0] + q[2]) / 2, q[4], (q[1] + q[3]) / 2)) for n, q in s.site.items()] + ([('между точками', *[((q[0] + q[2]) / 2, q[4], (q[1] + q[3]) / 2) for q in s.site.values()])] if len(s.site) == 2 else []) + [(n, dict(a=A, d=Dd).get(a, a), b) for n, a, b in pts]:
            l, w = s.path(P, L, a, b); print(f'  {n}: ' + (f'{l:.0f} м, {l / RUN:.1f} с' if l else 'НЕТ ПУТИ')); (d.line([c(p[0], p[2]) for p in w], (90, 255, 120), 1) if len(w) > 1 else None)
        iso = {i for i in range(len(P))} - {v for q in L for v in q}; print('  одиноких узлов', len(iso)); im.save(f'{os.environ.get("PREV", o)}/{s.id}_plan.png')
        m = np.zeros((s.n[1], s.n[0], 4), np.uint8); m[ok] = (214, 200, 176, 255); m[ok, :3] = (np.array([120, 112, 104]) + np.array([100, 92, 76]) * t[..., None])[ok].astype(np.uint8); m[ok & inn, :3] = (m[ok & inn, :3] * .72).astype(np.uint8); m[dk] = (150, 170, 200, 255); mi = Image.fromarray(m).resize((s.n[0] * 2, s.n[1] * 2), 0); d = ImageDraw.Draw(mi); c = lambda x, z: ((x - s.b[0]) / G * 2, (z - s.b[1]) / G * 2)
        for w in s.walls:
            if w['y'][0] - s.at((w['a'][0] + w['b'][0]) / 2, (w['a'][1] + w['b'][1]) / 2) < .9: d.line([c(*w['a']), c(*w['b'])], (60, 48, 44, 255), 2)
        for q in s.items:
            if q['m'] != 'none': w, h_, dd = q['s']; C_, N_ = np.cos(q['yaw']), np.sin(q['yaw']); d.polygon([c(q['p'][0] + a * w / 2 * C_ + b * dd / 2 * N_, q['p'][2] - a * w / 2 * N_ + b * dd / 2 * C_) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], (92, 74, 62, 255))
        mi.save(f'{o}/{s.id}_map.png'); return s
MAPS = {}
def reg(f): MAPS[f.__name__.strip("_")] = f; return f
@reg
def range_():   # Оружейная: лобби режима. Стойка, тир с мишенями, стена с гербами
    s = Lay('range', 'Оружейная', -10, -16, 10, 8, 3.6, 'bstone', 'stone')
    s.cut('Оружейная', -7, -2.5, 7, 6, 0, 3.4, 'floorwood').cut('Тир', -5, -15, 5, -2.5, 0, 3.0, 'stone')
    s.put('counter', 0, -2.4, 9.6, .72, .5, 'wood'); s.put('crate', -5.9, 4.9, 1.2, 1.0, 1.2); s.put('crate', 5.9, 4.8, 1.2, 1.0, 1.2); s.put('rack', -6.75, 1.4, .4, 1.9, 3.2); s.put('rack', 6.75, 1.4, .4, 1.9, 3.2); s.put('sacks', -3.6, -8.2, 1.9, .62, .7, 'sand'); s.put('sacks', 3.4, -10.4, 1.9, .62, .7, 'sand')
    s.spawns('a', -3, 1.2, 3, 4.2, 0., (4, 3)).spawns('d', -3, 1.2, 3, 4.2, 0., (4, 3)); s.lamps = [[-3.5, 2.7, 1.5, 1.3], [3.5, 2.7, 1.5, 1.3], [0, 2.6, -6, 1.0], [0, 2.6, -12, 1.2]]; s.looks = [[0, 1.6, 5.4, 0, 1., -6], [-5, 1.6, 4, 4, 1., -3]]
    return s.save()
@reg
def ash():   # Пепельный перевал: торговый город в пустыне. Длинный путь справа, короткий через мост, тоннели слева
    s = Lay('ash', 'Пепельный перевал', -34, -32, 34, 32)
    s.cut('Лагерь Гильдии', -9, 20, 10, 30, 1.2).ramp(10, 22, 14, 27, 1.2, .6, 'x').cut('К длинной', 14, 21, 31, 27, .6).ramp(24, 17.5, 30, 21, 0, .6).cut('Ворота', 24, 10.5, 30, 17.5, 0, 2.7, 'stone')
    s.cut('Длинная', 23, -15, 31, 10.5).ramp(27.5, 2, 31, 5, 0, -.9).cut('Яма', 27.5, 5, 31, 10.5, -.9)
    s.cut('Точка А', 13, -30, 31, -15).cut(None, 14.5, -28.5, 23.5, -20.5, .9, fm='stone').ramp(23.5, -25.5, 26, -22.5, .9, 0, 'x', True)
    s.ramp(-3.5, 12, 4, 20, 0, 1.2).cut('Центр', -3.5, -10.5, 4, 12).ramp(4, 2.5, 7, 6, 0, 1.3, 'x', True).cut('Мост', 7, -8, 10.5, 6.5, 1.3, fm='stone').cut('Короткая', 7, -11.5, 15.5, -8, 1.3, fm='stone').cut(None, 12, -16.5, 15.5, -11.5, 1.3, fm='stone').ramp(12, -20.5, 14.5, -16.5, .9, 1.3).cut(None, 12, -22.5, 14.5, -20.5, .9, fm='stone')
    s.cut('За воротами', -3.5, -21, 4, -10.5).cut('Застава Ордена', -6, -30, 7, -21).cut('Переулок', 7, -30, 13, -26)
    s.cut('Рынок', -25, 20, -9, 27, 1.2).cut('Тоннель', -25, 6, -20, 20, 1.2, 2.5, 'stone', 'bstone').cut('Подземелье', -25, -1, -13, 6, 1.2, 2.5, 'stone', 'bstone').ramp(-13, 1, -9.5, 4.5, 1.2, 0, 'x', True, 2.4, 'stone', 'bstone').cut('Нижний ход', -9.5, 0, -3.5, 4.5, 0, 2.5, 'stone', 'bstone').ramp(-25, -5, -21, -1, .3, 1.2, 'z', True, 2.4, 'stone', 'bstone')
    s.cut('Точка Б', -32, -28, -14, -8).ramp(-25, -8, -21, -5, 0, .3).cut(None, -31, -27, -23, -20.5, .6, fm='stone').ramp(-23, -25.5, -21, -22.5, .6, 0, 'x', True)
    s.cut('Дверь Б', -14, -24.5, -6, -21).cut('Окно', -14, -14.5, -3.5, -11.5, .75, 2.5, 'stone', 'bstone').ramp(-6, -14.5, -3.5, -11.5, .75, 0, 'x', True, 2.4, 'stone', 'bstone')
    # перегородки: двери длинной вразбежку, ворота центра, двери Б
    s.door(27, 17.4, 6, 'x', 0, gap=1.9, span=(24.3, 26.3)).door(27, 10.6, 6, 'x', 0, span=(27.6, 29.6)).door(.25, -10.5, 7.5, 'x', 0, gap=2.4, span=(-.9, 1.5)).door(-22.75, -14.1, 3.5, 'z', 0, gap=1.9, span=(-23.7, -21.8), full=2.6)
    P = s.put; c = 'crate'
    P(c, 1.9, 14, 1.1, 1.1, 1.1, yaw=.1); P(c, -2.6, 5.6, 1.2, 1.2, 1.2); P('cart', 2.6, -3.5, 2.2, 1.0, 1.1, yaw=1.45); P(c, -1.0, -16.8, 1.2, 1.2, 1.2, yaw=.2); P('barrel', -2.8, -12, .7, .9, .7); P(c, 3.2, -19.6, 1.1, .7, 1.1)
    P(c, 24, -3.2, 1.3, 1.3, 1.3); P('cart', 29.6, -9.6, 1.3, 1.1, 2.6, yaw=.12); P('barrel', 30.3, -2.6, .7, .9, .7); P('barrel', 30.3, -1.7, .7, .9, .7); P(c, 23.7, 6.2, 1.1, .7, 1.1); P('sacks', 26.8, -13.2, 1.9, .62, .7, 'sand')
    P(c, 17.0, -26.9, 1.4, 1.4, 1.4); P(c, 18.4, -26.9, 1.3, .75, 1.3); P(c, 21.6, -22.4, 1.3, 1.3, 1.3, yaw=.15); P('barrel', 15.2, -21.4, .7, .9, .7); P(c, 29.9, -28.8, 1.5, 1.5, 1.5); P(c, 27.0, -28.9, 1.3, .7, 1.3); P('stall', 28.8, -20.2, 2.4, 1.0, 1.0, yaw=1.57); P('well', 25.8, -17.9, 1.5, .75, 1.5, 'stone')
    P(c, -28.6, -24.6, 1.4, 1.4, 1.4); P(c, -25.2, -26.0, 1.2, 1.2, 1.2); P(c, -30.2, -21.3, 1.1, .7, 1.1); P('cart', -17.5, -26.0, 2.4, 1.1, 1.3, yaw=.3); P(c, -30.8, -10.2, 1.5, 1.5, 1.5); P(c, -29.4, -10, 1.2, .7, 1.2); P('barrel', -15, -17.4, .7, .9, .7); P(c, -18.2, -15.6, 1.3, 1.3, 1.3, yaw=.2); P('sacks', -25.2, -15.4, 1.9, .62, .7, 'sand'); P('barrel', -15, -9.0, .7, .9, .7)
    P(c, -23.9, 9.5, 1.1, 1.1, 1.1); P('barrel', -20.6, 15.8, .7, .9, .7); P(c, -14.4, -.3, 1.1, 1.1, 1.1); P('barrel', -24.4, 5.3, .7, .9, .7); P('stall', -16, 25.9, 2.6, 1.0, 1.0); P('stall', -21, 26, 2.4, 1.0, 1.0); P(c, -8, 21, 1.2, 1.2, 1.2); P('cart', 7, 28.6, 2.4, 1.1, 1.3, yaw=-.2); P(c, 21, 26.2, 1.2, 1.2, 1.2); P('barrel', 30.4, 21.6, .7, .9, .7); P(c, 12.6, -12.4 + 1.1, .9, .7, .9); P(c, 9.9, -2.4, .9, .62, .9); P(c, -5.2, -28.8, 1.3, 1.3, 1.3); P('barrel', 6.4, -22, .7, .9, .7); P(c, 29.2, 9.4, 1.1, .7, 1.1)
    s.site = dict(A=[15, -28, 23, -21, .9], B=[-30.5, -26.5, -21.5, -17, 0]); s.spawns('a', -4, 25, 4, 27.5, 0.).spawns('d', -3, -28, 4, -26, 3.1416); s.buy = dict(a=[-9, 20, 10, 30], d=[-6, -30, 7, -21])
    s.mass(-9, 30, 10, 34, 6).mass(10, -8, 23, 20, 5.6).mass(-20, 6, -4, 20, 5.4).mass(-34, -8, -25, 27, 6.2).mass(-14, -11, -4, 0, 5.2).mass(4, -21, 12, -11, 5.).mass(31, -32, 34, 32, 6.4).mass(-34, -32, 34, -30, 6.6)
    s.holds = dict(d=[[29.8, 0, -16.5], [16, .9, -25], [21.7, .9, -27.8], [13.5, .9, -21.7], [-29.6, .6, -23], [-16, 0, -19.5], [-24, .6, -21.6], [-1.5, 0, -18.4], [24, 0, -13], [-13, .75, -13]], a=[[23.9, 0, 8], [-2.6, 0, 8], [8.6, 1.3, -6], [-22.5, 1.2, 1], [-9, 0, 2]])
    s.lamps = [[27, 2.3, 14, 1.], [-22.5, 3.3, 13, 1.], [-19, 3.3, 2.5, 1.2], [-6.5, 2.1, 2.2, .8], [-9.5, 2.9, -13, .8]]
    s.looks = [[0, 2.6, 26, 0, 1.0, 0], [29, 1.0, 5, 27, .8, -16], [28, 2.4, -16, 18, 1.0, -25], [-16, 2.0, -9, -28, .8, -24], [-1, 1., 10, 0, .9, -10], [-22.5, 2., 18, -22.5, 1.9, 4]]
    return s.save([('нападение до А по длинной', 'a', (27, 0, -14)), ('защита до длинной', 'd', (27, 0, -10)), ('нападение до центра', 'a', (0, 0, 4)), ('защита до центра', 'd', (0, 0, -9)), ('нападение до короткой', 'a', (9, 1.3, -6)), ('защита до короткой', 'd', (13.5, 1.3, -14)), ('нападение до тоннеля Б', 'a', (-23, .6, -4)), ('защита до тоннеля Б', 'd', (-22, 0, -10)), ('нижний ход', (0, 0, 2), (-17, 1.2, 2))])
@reg
def plague():   # Чумной квартал: узкие улицы, арка, дом лекаря со вторым уровнем, площадь с фонтаном
    s = Lay('plague', 'Чумной квартал', -34, -32, 34, 32, 5.2, 'brick', 'road')
    s.cut('Кладбище', -8, 20, 8, 28, fm='ground').cut('Набережная', -24, 21, -8, 25).cut('Кривая улица', -24, 4, -19.5, 21).cut(None, -28.5, 0, -19.5, 4).cut('Сточный ряд', -28.5, -12, -24, 0).cut('Точка Б', -29, -26.5, -12, -12)
    s.cut('Фонарная', -3, 6, 3, 20).cut('Площадь', -8.5, -6.5, 8.5, 6).cut('Ратушная', -2.5, -20, 2.5, -6.5).cut('Арка', -16, -2, -8.5, 1.5, 0, 2.7).cut('Чёрный ход', -16, -12, -12.5, -2)
    s.ramp(8.5, -1, 12, 2.5, 0, 1.2, 'x', True, 2.5, 'floorwood', 'plaster').cut('Дом лекаря', 12, -5, 20, 2.5, 1.2, 2.5, 'floorwood', 'plaster').cut('Балкон', 12.5, -10, 16.5, -5, 1.2, fm='floorwood').ramp(12.5, -14, 14.5, -10, 0, 1.2, 'z', True).ramp(20, -1, 23, 1.5, 1.2, 0, 'x', True, 2.5, 'floorwood', 'plaster').cut(None, 23, -1, 25, 1.5)
    s.cut('Восточная', 8, 21, 25, 25).cut('Под стеной', 20.5, 6, 25, 21).cut('Кузнечный', 25, -10, 29.5, 10).cut('Точка А', 12.5, -27, 30, -14).cut(None, 14.5, -14, 30, -10).cut(None, 16, -25.5, 23.5, -19.5, .6, fm='stone').ramp(23.5, -24, 25, -21, .6, 0, 'x', True)
    s.cut('Ратуша', -7, -29, 7, -20).cut('К аптеке', -12, -26, -7, -22.5).cut('К церкви', 7, -26, 12.5, -22.5)
    s.door(-21.75, 11, 4.5, 'x', 0, gap=1.9, span=(-23.7, -21.6)).door(-26.25, -12, 4.5, 'x', 0, gap=2., mat='stone').door(0, 13, 6, 'x', 0, span=(-.4, 1.8)).door(27.25, 2.4, 4.5, 'x', 0, span=(27, 29.2)).door(0, -12.6, 5, 'x', 0, gap=2.1).door(-14.25, -11.9, 3.5, 'x', 0, gap=1.8)
    P = s.put; c, b = 'crate', 'barrel'
    P('fountain', 0, 0, 3.4, .9, 3.4, 'stone'); P('pcart', -5.6, 3.2, 2.4, 1.1, 1.3, yaw=.4); P(c, 6.6, 4.4, 1.2, 1.2, 1.2); P(b, 7.6, -5.4, .7, .9, .7); P(c, -7.2, -5.2, 1.2, 1.2, 1.2); P('coffin', 4.8, -4.4, 2., .7, .8, yaw=.3)
    P('tomb', -5.5, 22, .9, 1., .4, 'stone'); P('tomb', -3.6, 21.6, .9, 1., .4, 'stone'); P('tomb', 4, 21.8, .9, 1., .4, 'stone'); P('tomb', 6, 23.4, .9, 1., .4, 'stone'); P('coffin', -6.4, 26.6, 2., .7, .8)
    P(c, -14, 21.8, 1.2, 1.2, 1.2); P(b, -20.2, 18.4, .7, .9, .7); P(c, -23.2, 7.6, 1.2, 1.2, 1.2); P('pcart', -26.6, 2, 2.4, 1.1, 1.3, yaw=.1); P(b, -28, -4.6, .7, .9, .7); P(c, -24.8, -7.4, 1.1, .7, 1.1); P(b, 2.3, 17.4, .7, .9, .7); P(c, -2.2, 9.2, 1.1, 1.1, 1.1)
    P('still', -21, -20.6, 1.8, 1.7, 1.8, 'metal'); P(c, -27.6, -24.6, 1.4, 1.4, 1.4); P(c, -26.2, -24.8, 1.2, .7, 1.2); P('coffin', -17, -16, 2., .7, .8, yaw=1.2); P(c, -24.6, -15.2, 1.3, 1.3, 1.3, yaw=.2); P('herbs', -14, -19.6, 2.4, 1., 1., yaw=1.57); P(b, -28.2, -13.4, .7, .9, .7); P(c, -18.4, -25.2, 1.2, 1.2, 1.2); P(b, -13, -13, .7, .9, .7)
    P('altar', 19.8, -23.4, 2.2, 1., 1.1, 'stone'); P(c, 27.6, -25.4, 1.4, 1.4, 1.4); P(c, 28.9, -24, 1.1, .7, 1.1); P('pcart', 25.6, -17.2, 2.4, 1.1, 1.3, yaw=.9); P(c, 18.4, -16.4, 1.3, 1.3, 1.3, yaw=.15); P(b, 13.3, -26.2, .7, .9, .7); P(c, 29, -12.4, 1.2, 1.2, 1.2); P('coffin', 21.6, -12, 2., .7, .8, yaw=.2)
    P('herbs', 15.2, -3.8, 2.4, 1., .9, y=1.2); P(c, 19.2, 1.7, 1.1, 1.1, 1.1); P('pcart', 27.6, 7, 2.4, 1.1, 1.3, yaw=1.5); P(b, 25.8, -3.6, .7, .9, .7); P(c, 28.8, -6.4, 1.2, 1.2, 1.2); P(c, 21.4, 13.6, 1.2, 1.2, 1.2); P(b, 24.3, 9.4, .7, .9, .7); P(c, 15.4, 22, 1.2, 1.2, 1.2)
    P(c, -5.8, -27.6, 1.3, 1.3, 1.3); P(b, 6.2, -21, .7, .9, .7); P(c, 1.8, -17.6, 1.1, 1.1, 1.1); P(c, -1.9, -9.2, 1.1, .7, 1.1)
    s.site = dict(A=[16.5, -25.5, 26, -17, .3], B=[-26, -24, -16, -15.5, 0]); s.spawns('a', -5, 24, 5, 26.6, 0.).spawns('d', -4, -27, 4, -24.6, 3.1416); s.buy = dict(a=[-8, 20, 8, 28], d=[-7, -29, 7, -20])
    s.mass(-34, -32, 34, -29, 7).mass(-19.5, 1.5, -8.5, 21, 6.4).mass(8.5, 2.5, 20.5, 21, 6).mass(-24, -12, -16, 0, 5.8).mass(2.5, -20, 12.5, -6.5, 6.4).mass(-12.5, -20, -2.5, -6.5, 5.6).mass(30, -32, 34, 32, 7).mass(-34, -32, -28.5, 32, 6.6)
    s.holds = dict(d=[[28.6, 0, -20.6], [17.2, .6, -24.6], [14.2, 0, -19], [22.6, 0, -15.4], [-27.8, 0, -22.8], [-14, 0, -21.6], [-19.4, 0, -24], [-17, 0, -18.4], [-1.8, 0, -16], [13.6, 1.2, -7.6]], a=[[27, 0, 5], [22.6, 0, 11.4], [-1.8, 0, 10.8], [-26.6, 0, -2], [-14.2, 0, -.2], [17, 1.2, .8]])
    s.lamps = [[-12.2, 2.4, -.2, 1.], [16, 3.4, -1.2, 1.2], [21.6, 2.6, .2, .7]]; s.looks = [[0, 2.8, 26, 0, 1., 0], [7.5, 2.4, 5, -6, .8, -5], [29, 2.4, -11, 17, .8, -24], [-13, 2.2, -13, -27, .8, -24], [-22, 1.2, 19, -22, 1., 4], [26.5, 1.2, 9, 27, 1., -10]]
    return s.save([('нападение до А востоком', 'a', (27, 0, -9)), ('нападение до площади', 'a', (0, 0, 4)), ('защита до площади', 'd', (0, 0, -5.4)), ('дом лекаря', (6, 0, 1), (14, 1.2, -8)), ('нападение до Б западом', 'a', (-26, 0, -10)), ('защита до входа Б', 'd', (-26, 0, -14))])
@reg
def citadel():   # Чёрная цитадель: ворота, двор с галереями, крепостная стена верхом, подземный ход
    s = Lay('citadel', 'Чёрная цитадель', -34, -34, 34, 32, 6.4, 'bstone', 'stone')
    s.cut('Осадный лагерь', -9, 21, 9, 30, fm='ground').cut('Ворота', -3.5, 12, 3.5, 21).ramp(-3.5, 8, 3.5, 12, .9, 0).cut('Большой двор', -9.5, -6, 9.5, 8, .9).cut('Знамённый ход', -2.5, -21, 2.5, -6, .9)
    s.deck('Западная галерея', -9.5, -6, -7, 8, 2.9, rail='', mat='wood').dramp(-7, 5.6, -3, 7.8, 2.9, .9, 'x', mat='wood').rail(-7, -6, -7, 5.6, 2.9).cut(None, -17, -2.5, -9.5, .5, 2.9, 2.5, 'floorwood').cut('Башня', -17, -10, -14, -2.5, 2.9, fm='floorwood').ramp(-17, -14.5, -14, -10, .9, 2.9, 'z', True).rail(-17, -10, -17, -6, 2.9)
    s.cut('Ров', -26, 22, -9, 27, fm='ground').cut('Подкоп', -30, 8, -25.5, 27, fm='ground').ramp(-30, 3, -25.5, 8, .9, 0, ceil=2.6, fm='ground').cut('Подземный ход', -30, -6, -25.5, 3, .9, 2.6).cut('Точка Б', -30, -27, -14, -14.5, .9).cut(None, -30, -14.5, -17, -6, .9)
    s.cut('Осыпь', 9, 22, 28, 27, fm='ground').ramp(24, 13, 28, 22, 2.9, 0, fm='ground').cut('Крепостная стена', 24, 0, 28, 13, 2.9).ramp(24, -6, 28, 0, .9, 2.9, 'z', True).cut('Точка А', 13, -29, 30.5, -6, .9).cut(None, 15, -27.5, 23, -21, 1.65).ramp(23, -26, 25.5, -22.5, 1.65, .9, 'x', True)
    s.cut('Колоннада', 9.5, -4.5, 17, -1.5, .9, 2.6).cut(None, 13.5, -6, 17, -4.5, .9, 2.6).ramp(9.5, 3.5, 15, 6.5, .9, 2.9, 'x', True, 2.6).cut('Лестница на стену', 15, 3.5, 24, 6.5, 2.9, 2.6)
    s.cut('Тронный зал', -8, -31, 8, -21, .9, 4.2).cut('К арсеналу', -14, -28, -8, -24.5, .9).cut('К башне короля', 8, -28, 13, -24.5, .9)
    s.door(0, 16.5, 7, 'x', 0, gap=2.4, mat='metal').door(-27.75, -6, 4.5, 'x', .9, gap=2., mat='metal').door(0, -13.4, 5, 'x', .9, span=(-2, .2)).door(24.5, -24, 5, 'z', 0, span=(24.6, 26.6)).door(26, 10.2, 4, 'x', 2.9, gap=2.2, mat='stone')
    P = s.put; c, b = 'crate', 'barrel'
    P('statue', 0, 1, 1.7, 2.8, 1.7, 'stone'); P(c, -4.6, -4, 1.2, 1.2, 1.2); P('cannon', 5.4, 4.4, 1.3, 1., 2.4, 'metal', .7); P(c, 7.6, -3.6, 1.2, 1.2, 1.2); P(b, 3.4, -5.2, .7, .9, .7); P(c, -2.2, 5.6, 1.1, .7, 1.1); P('brazier', 8.6, 7.2, .7, 1., .7, 'metal')
    P('siege', -6.4, 28, 2.6, 1.5, 1.8); P(c, 7, 22.4, 1.3, 1.3, 1.3); P('sacks', -5, 21.8, 1.9, .62, .7, 'sand'); P(b, 2.9, 19.4, .7, .9, .7); P(c, -2.8, 13.4, 1.1, 1.1, 1.1)
    P(c, -15.6, 25.6, 1.2, 1.2, 1.2); P('sacks', -27.4, 18.4, 1.9, .62, .7, 'sand'); P(b, -29.3, 13, .7, .9, .7); P(c, -26.2, 9.4, 1.1, 1.1, 1.1); P(b, -26.2, -.6, .7, .9, .7); P(c, -29.2, -3.6, 1.1, .7, 1.1)
    P('cannon', -23.6, -20.8, 1.3, 1., 2.4, 'metal', 1.1); P(c, -28.6, -25.6, 1.4, 1.4, 1.4); P(c, -27.2, -25.8, 1.2, .7, 1.2); P('rackw', -20.4, -26.2, 2.6, 1.6, .7); P(c, -18.8, -17.2, 1.3, 1.3, 1.3, yaw=.2); P(b, -29.2, -12.4, .7, .9, .7); P(c, -24.6, -12.2, 1.3, 1.3, 1.3); P('shot', -15.4, -22.2, 1.2, .8, 1.2, 'metal'); P('brazier', -14.8, -16, .7, 1., .7, 'metal'); P(c, -20.6, -8, 1.2, 1.2, 1.2)
    P('throne', 18.4, -26.4, 1.8, 2.2, 1.4, 'stone'); P('pillar', 16.6, -17, 1.3, 4.6, 1.3, 'stone'); P('pillar', 24.4, -17, 1.3, 4.6, 1.3, 'stone'); P('pillar', 16.6, -10.6, 1.3, 4.6, 1.3, 'stone'); P(c, 28.8, -27.4, 1.4, 1.4, 1.4); P(c, 27.4, -27.6, 1.2, .7, 1.2); P('cannon', 28.4, -19, 1.3, 1., 2.4, 'metal', -.5); P(c, 21, -13, 1.3, 1.3, 1.3, yaw=.3); P(b, 13.8, -22, .7, .9, .7); P(c, 29.4, -10.6, 1.3, 1.3, 1.3); P('sacks', 20.4, -19, 1.9, .62, .7, 'sand'); P('brazier', 29.8, -23, .7, 1., .7, 'metal')
    P('merlon', 24.4, 8, .8, .9, 1.6, 'stone'); P(c, 27.3, 4.6, 1.1, 1.1, 1.1); P(b, 24.6, 1.4, .7, .9, .7); P('siege', 17, 25.6, 2.6, 1.5, 1.8); P(c, 26.8, 25.8, 1.2, 1.2, 1.2); P(c, 18.6, 5.8, .9, .7, .9); P(c, -15.2, -.2, .9, .7, .9)
    P('pillar', -5.4, -23.6, 1.1, 4.2, 1.1, 'stone'); P('pillar', 5.4, -23.6, 1.1, 4.2, 1.1, 'stone'); P(c, 1.7, -17.6, 1.1, 1.1, 1.1); P(b, -1.9, -9, .7, .9, .7); P('rackw', 0, -30.4, 2.6, 1.6, .7)
    s.site = dict(A=[15.5, -27, 27, -19.5, 1.2], B=[-27.5, -25, -16.5, -17, .9]); s.spawns('a', -5.4, 24.4, 5.4, 26.8, 0.).spawns('d', -4, -28.6, 4, -26, 3.1416); s.buy = dict(a=[-9, 21, 9, 30], d=[-8, -31, 8, -21])
    s.mass(-9, -21, -2.5, -6, 7.6).mass(2.5, -21, 9, -6, 7.6).mass(-34, -34, 34, -31, 8).mass(3.5, 8, 9, 21, 7).mass(-9, 8, -3.5, 21, 7).mass(-25.5, -6, -17, 22, 6).mass(28, -6, 34, 32, 4.4).mass(9.5, 6.5, 24, 22, 5.2)
    s.holds = dict(d=[[29.6, .9, -16], [16, 1.65, -25.2], [22, 1.65, -26.6], [14.2, .9, -13], [26, .9, -21], [-29, .9, -21], [-15.2, .9, -24.4], [-19.4, .9, -23], [-15.6, 2.9, -8.4], [1.9, .9, -10.6]], a=[[25.4, 2.9, 5], [16, 2.9, 5], [-7.6, .9, 2], [-28, .9, 0], [-12, 2.9, -1], [11.6, .9, -3]])
    s.lamps = [[-27.7, 2.9, -1, 1.1], [-27.7, 2.3, 5.4, .9], [-13, 4.7, -1, 1.], [13, 2.9, -3, 1.], [19.6, 4.7, 5, 1.], [-4, 4.2, -26, 1.4], [4, 4.2, -26, 1.4]]; s.looks = [[0, 2.8, 29, 0, 1.6, 6], [8.5, 4.6, 7, -6, 1.6, -4], [29, 3.6, -8, 16, 1.4, -26], [-16, 4.4, -8, -26, 1.2, -24], [26, 4., 12, 26, 2.6, -8], [0, 2.4, -22.5, 0, 1.6, -31]]
    return s.save([('нападение до А стеной', 'a', (26, .9, -7)), ('нападение до двора', 'a', (0, .9, 5)), ('защита до двора', 'd', (0, .9, -5)), ('двор до башни Б', (0, .9, 5), (-15.5, 2.9, -8)), ('двор до стены', (0, .9, 5), (26, 2.9, 5)), ('нападение до Б подкопом', 'a', (-28, .9, -7)), ('защита до ворот Б', 'd', (-27, .9, -9)), ('защита до А', 'd', (26, .9, -8))])
@reg
def factory():   # Заброшенная фабрика: цех с конвейером и мостиками, рельсы под небом, литейная
    s = Lay('factory', 'Заброшенная фабрика', -34, -32, 34, 32, 6., 'brick', 'conc')
    s.cut('Погрузка', -10, 20, 10, 28).cut('Проход', -2.5, 14, 2.5, 20, 0, 2.8).cut('Конвейерный цех', -8, -8, 8, 14, 0, 5.2).cut('Коридор', -3, -20, 3, -8, 0, 2.8)
    s.deck('Мостик', -8, -8, -6, 8, 2.3).dramp(-8, 8, -6, 12.6, 2.3, 0, 'z').deck(None, -6, -.5, 8, 1.5, 2.3).rail(-6, -8, -6, -.5, 2.3).rail(-6, 1.5, -6, 8, 2.3).rail(-6, -.5, 6.6, -.5, 2.3).rail(-6, 1.5, 6.6, 1.5, 2.3)
    s.cut('Верхний ход', 8, -1, 14.5, 2, 2.3, 2.6, 'metal').cut(None, 11.5, -4.5, 14.5, -1, 2.3, 2.6, 'metal').cut('Помост', 11.5, -9.5, 16, -4.5, 2.3, fm='metal').ramp(16, -9.5, 20.5, -7, 2.3, 0, 'x', True, fm='metal').rail(16, -7, 16, -4.5, 2.3)
    s.cut('Склад', -28, 17, -10, 26, 0, 4.2).cut('Сборочная', -28, -1, -20.5, 17, 0, 4.2).cut('Бытовка', -20.5, 3, -8, 6, 0, 2.6).cut('Точка Б', -30, -25, -13.5, -4).cut(None, -28, -4, -20.5, -1, 0, 4.2).cut('Вентиляция', -13.5, -7, -8, -4, 0, 2.4)
    s.cut('Рельсы', 10, 21.5, 28, 27, fm='ground').cut('Тупик', 22, 2, 28.5, 21.5, fm='ground').cut(None, 22, -4.5, 28.5, 2, fm='ground').cut('Точка А', 11.5, -26, 30, -9.5).cut(None, 16, -9.5, 30, -4.5).cut('Кабельный ход', 3, -15.5, 11.5, -12.5, 0, 2.5)
    s.cut('Проходная', -8, -29, 8, -20).cut('К литейной', -13.5, -26, -8, -22.5, 0, 2.8).cut('К котлам', 8, -26, 11.5, -22.5, 0, 2.8)
    s.door(0, 14, 5, 'x', 0, gap=2.4, mat='metal').door(-24.25, 9, 7.5, 'x', 0, span=(-23, -21), full=4.2, mat='metal').door(-24.25, -1, 7.5, 'x', 0, span=(-27.4, -24.8), full=4.2, mat='metal').door(25.25, 2, 6.5, 'x', 0, span=(26, 28.2), mat='metal').door(0, -8, 6, 'x', 0, gap=2.2, mat='metal').door(21.5, -10.6, 9, 'z', 0, span=(21.6, 24.4), full=4.2, mat='metal')
    P = s.put; c, b = 'crate', 'drum'
    P('conveyor', 1.6, 5.4, 1.6, .8, 9.6, 'metal'); P('conveyor', 1.6, -4.9, 1.6, .8, 4.2, 'metal'); P('press', -2.6, -3.6, 1.9, 2.0, 1.9, 'metal'); P(c, 6.6, 8.6, 1.3, 1.3, 1.3); P(c, 6.8, -5.6, 1.2, 1.2, 1.2); P(b, -3.4, 9.6, .7, .95, .7, 'metal'); P('toolcab', 7.5, 3.6, .8, 1.5, 1.8, 'metal'); P(c, -3.4, 3.4, 1.2, 1.2, 1.2)
    P('lorry', -5.6, 25.4, 2.2, 1.7, 3.6, 'metal', .2); P(c, 7.4, 21.6, 1.3, 1.3, 1.3); P('pallets', 4.6, 27, 1.5, .8, 1.2); P(c, 1.8, 17.2, 1., 1., 1.)
    P('shelf', -17, 18.4, 3.6, 2.4, 1., 'metal'); P('shelf', -20.4, 23.2, 1., 2.4, 3.6, 'metal'); P(c, -26.8, 24.6, 1.4, 1.4, 1.4); P('pallets', -13.4, 25, 1.5, .8, 1.2); P(c, -26.8, 13.2, 1.3, 1.3, 1.3); P(b, -21.2, 12, .7, .95, .7, 'metal'); P('press', -26.4, 4.4, 1.9, 2.0, 1.9, 'metal'); P(c, -21.4, 1.2, 1.2, 1.2, 1.2); P(c, -14, 5.5, .8, .8, .8)
    P('furnace', -22.8, -15.6, 2.6, 2.6, 2.6, 'metal'); P('ladle', -17.4, -11.4, 1.5, 1.3, 1.5, 'metal'); P(c, -28.6, -23.6, 1.4, 1.4, 1.4); P(c, -27.2, -23.8, 1.2, .7, 1.2); P('pallets', -28.8, -8, 1.5, .8, 1.2, yaw=1.57); P(c, -16, -19.2, 1.3, 1.3, 1.3, yaw=.2); P(b, -14.3, -10, .7, .95, .7, 'metal'); P(b, -14.3, -10.9, .7, .95, .7, 'metal'); P('spool', -22, -22.6, 1.6, 1.2, 1.6); P(c, -23.6, -7.4, 1.2, 1.2, 1.2)
    P('boiler', 20.6, -17.4, 4.2, 2.1, 1.9, 'metal'); P(c, 28.4, -24.6, 1.4, 1.4, 1.4); P(c, 27, -24.8, 1.2, .7, 1.2); P('spool', 25.6, -12.6, 1.6, 1.2, 1.6); P(b, 12.4, -11, .7, .95, .7, 'metal'); P(c, 15.4, -21.6, 1.3, 1.3, 1.3); P('pallets', 28.8, -15.6, 1.5, .8, 1.2, yaw=1.57); P('gears', 21.4, -23.8, 1.8, 1.1, 1.2, 'metal'); P(c, 21.6, -6, 1.2, 1.2, 1.2); P(b, 13, -20, .7, .95, .7, 'metal')
    P('wagon', 25.6, 12.6, 2.3, 1.9, 4.6, 'metal'); P(c, 27.6, 5.6, 1.2, 1.2, 1.2); P(b, 22.8, 6.4, .7, .95, .7, 'metal'); P('spool', 15.6, 25.2, 1.6, 1.2, 1.6); P(c, 23, -1.6, 1.2, .7, 1.2); P(c, 12.9, .6, .8, .8, .8)
    P(c, -6.8, -27.6, 1.3, 1.3, 1.3); P(b, 7, -21.2, .7, .95, .7, 'metal'); P(c, 2.2, -17.8, 1., 1., 1.); P('toolcab', -2.6, -11.2, .7, 1.5, 1.5, 'metal')
    s.site = dict(A=[14.5, -24.5, 27, -14, 0], B=[-27.5, -22, -16, -9.5, 0]); s.spawns('a', -3, 23, 7, 25.4, 0.).spawns('d', -4, -27, 4, -24.6, 3.1416); s.buy = dict(a=[-10, 20, 10, 28], d=[-8, -29, 8, -20])
    s.mass(-10, -20, 10, 20, 7.2).mass(-34, -4, -10, 32, 6.4).mass(-34, -32, 34, -29, 7).mass(8, 2, 22, 21.5, 6.6).mass(28.5, -32, 34, 32, 5.2).mass(-34, -32, -30, 32, 7.4)
    s.holds = dict(d=[[28.6, 0, -20], [13.4, 0, -23.4], [24.4, 0, -22.6], [14, 2.3, -7], [18.4, 0, -12], [-28.8, 0, -18], [-15, 0, -23], [-20, 0, -19.4], [-25, 0, -20.4], [2.2, 0, -10.4]], a=[[25, 0, 7], [23.2, 0, 3.4], [-7, 2.3, 2], [10, 2.3, .5], [-22, 0, 7], [-12, 0, 4.5]])
    s.lamps = [[0, 2.5, 17, .9], [3.6, 4.8, 9, 1.3], [-3, 4.8, -4, 1.3], [4, 4.8, -4, 1.], [0, 2.5, -14, 1.], [11, 4.6, .5, .9], [-24, 3.9, 21, 1.3], [-15, 3.9, 21.5, 1.3], [-24, 3.9, 13, 1.1], [-24, 3.9, 4, 1.2], [-14, 2.3, 4.5, .8], [7.5, 2.2, -14, .8], [-10.8, 2.5, -24.2, .7]]; s.looks = [[4, 2.6, 26, -2, 1., 12], [7, 3.8, 13, -4, .8, -6], [29, 2.6, -8, 14, .8, -23], [-15, 2.4, -5.4, -26, .8, -22], [27.5, 1.2, 20, 25, 1., 0], [-22, 1.4, 16, -25, 1., 0]]
    return s.save([('нападение до А рельсами', 'a', (25, 0, -5.5)), ('нападение до цеха', 'a', (0, 0, 12)), ('защита до цеха', 'd', (0, 0, -7)), ('верхом до А', (0, 0, 12), (14, 2.3, -7)), ('нападение до Б', 'a', (-26, 0, -5)), ('защита до Б южного', 'd', (-25, 0, -6)), ('цех до Б', (0, 0, 0), (-15, 0, -8))])
@reg
def carnival():   # Карнавал мертвецов: карусель, комната зеркал, кукольный театр, шатёр
    s = Lay('carnival', 'Карнавал мертвецов', -34, -32, 34, 32, 4.4, 'planks', 'ground')
    s.cut('Входная арка', -9, 20, 9, 28.5).cut('Аллея', -3, 9.5, 3, 20).cut('Карусель', -10.5, -7, 10.5, 9.5).cut('Кассовый ряд', -2.5, -20, 2.5, -7)
    s.cut('Ряды', -27, 20.5, -9, 26).cut('Сладкая улица', -27, 7, -21, 20.5).cut('Комната зеркал', -29, -6.5, -18, 7, 0, 2.9, 'marble', 'velvetw').cut('Точка Б', -30, -26, -12.5, -6.5).cut(None, -29, -25, -20, -18.5, .75, fm='floorwood').ramp(-20, -23.6, -18, -20, .75, 0, 'x', True, fm='floorwood')
    s.cut('За кулисами', -18, -1.5, -10.5, 1.5, 0, 2.7, 'floorwood').cut(None, -8.5, -12.5, -5.5, -7).cut('Кукольный ряд', -12.5, -12.5, -5.5, -9.5)
    s.cut('Зверинец', 9, 21, 27, 26).cut('Малый шатёр', 13.5, 11, 27.5, 21, 0, 4.4, 'sand', 'sail').cut('Колесо', 22, -8, 27.5, 11).cut('Точка А', 12, -27, 30, -8).cut(None, 15.5, -24, 23.5, -16.5, .5, fm='sand').ramp(23.5, -22, 25, -18.5, .5, 0, 'x').ramp(17.5, -16.5, 21, -15, .5, 0, 'z')
    s.cut('Тир с утками', 10.5, -5, 17.5, -1.5, 0, 2.7, 'floorwood').cut(None, 14, -8, 17.5, -5, 0, 2.7, 'floorwood').ramp(10.5, 3, 14, 6.2, 0, 1.2, 'x', True, fm='floorwood').cut('Горка', 14, 3, 18.5, 6.2, 1.2, fm='floorwood').ramp(18.5, 3, 22, 6.2, 1.2, 0, 'x', fm='floorwood')
    s.cut('Контора', -7, -29, 7, -20).cut('К театру', -12.5, -26, -7, -22.5).cut('К арене', 7, -26, 12, -22.5)
    s.door(0, 14.6, 6, 'x', 0, span=(-1.8, .4)).door(-24, 12.4, 6, 'x', 0, span=(-23.6, -21.4)).door(-23.5, 6.9, 11, 'x', 0, gap=2.2, full=2.9).door(-23.5, -6.4, 11, 'x', 0, gap=2.2, full=2.9).door(20.5, 11, 14, 'x', 0, span=(23.6, 26), full=4.4, mat='cloth').door(16, 21, 14, 'x', 0, span=(20, 22.6), full=4.4, mat='cloth').door(24.75, -3, 5.5, 'x', 0, span=(22.4, 24.6)).door(0, -13, 5, 'x', 0, span=(-.2, 2))
    s.wall(-26, 2.6, -21.8, 2.6, 0, 2.3, 'glass', .14, 'mirror').wall(-21, -3, -21, 2, 0, 2.3, 'glass', .14, 'mirror').wall(-26.4, -3.4, -23, -3.4, 0, 2.3, 'glass', .14, 'mirror')
    P = s.put; c, b = 'gift', 'barrel'
    P('carousel', 0, 1.2, 5.4, 3.2, 5.4); P('stand', -8.2, -4.4, 1.6, 1.9, 1.3); P(c, 8.2, 7.2, 1.3, 1.3, 1.3); P('bench', 5.6, -5.2, 2., .8, .8, yaw=.2); P(c, -7.8, 6.6, 1.2, 1.2, 1.2); P(b, 9.4, -5.8, .7, .9, .7); P('bigtop', 6.4, 1.6, 1., 1.1, 1.)
    P('stand', -6.4, 21.8, 1.6, 1.9, 1.3); P(c, 6.4, 21.6, 1.3, 1.3, 1.3); P('jack', 2.4, 16.8, 1., 1.1, 1.); P('ticket', -1.2, 27.6, 1.8, 2.1, 1.); P(c, -2.3, 11.4, 1., 1., 1.)
    P('tent1', -14, 25, 2.6, 1.1, 1.1); P('tent1', -19, 25, 2.6, 1.1, 1.1); P(c, -11.6, 21.4, 1.2, 1.2, 1.2); P('candy', -26.2, 16.4, 1.1, 1.8, 1.8); P(b, -21.8, 15.4, .7, .9, .7); P(c, -26.2, 9.4, 1.2, 1.2, 1.2); P('jack', -28, 4.2, 1., 1.1, 1.); P('jack', -19, -5, 1., 1.1, 1.)
    P('puppet', -24.6, -23.4, 2.6, 1.3, 1.1, y=.75); P(c, -18.6, -15, 1.3, 1.3, 1.3, yaw=.2); P('bench', -23, -14.6, 2.2, .8, .8); P('bench', -23, -11.6, 2.2, .8, .8); P('bench', -27.4, -13.2, 2.2, .8, .8); P(c, -28.8, -8, 1.3, 1.3, 1.3); P(b, -13.4, -8, .7, .9, .7); P('drumbig', -15.4, -20.4, 1.5, 1.2, 1.5); P(c, -13.6, -17, 1.1, .7, 1.1); P('jack', -16.4, -25, 1., 1.1, 1.)
    P('cannon2', 19.4, -20.4, 1.5, 1.2, 2.6, 'metal', .6); P(c, 28.4, -25.4, 1.4, 1.4, 1.4); P(c, 27, -25.6, 1.2, .7, 1.2); P('ringbox', 14, -14.2, 1.4, .9, 1.4); P('cage', 27.8, -15.6, 1.8, 1.7, 2.4, 'metal'); P(c, 21.8, -11.4, 1.3, 1.3, 1.3, yaw=.2); P(b, 12.8, -20.8, .7, .9, .7); P('drumbig', 25.4, -22.8, 1.5, 1.2, 1.5); P(c, 18, -25.6, 1.2, 1.2, 1.2); P('bench', 28.6, -10, 2., .8, .8)
    P('cage', 17, 24.8, 2.6, 1.7, 1.6, 'metal'); P(c, 25.8, 24.8, 1.2, 1.2, 1.2); P('ringbox', 16.4, 14.4, 1.4, .9, 1.4); P(c, 20, 18.6, 1.3, 1.3, 1.3); P('jack', 25.6, 13.4, 1., 1.1, 1.); P(b, 26.8, 8, .7, .9, .7); P(c, 23, -.6, 1.1, 1.1, 1.1); P(c, 26.6, -5.8, 1.2, .7, 1.2); P(c, 16.8, -2.2, .8, .8, .8)
    P(c, -5.8, -27.6, 1.3, 1.3, 1.3); P(b, 6.2, -21, .7, .9, .7); P(c, -1.8, -17.4, 1.1, 1.1, 1.1); P('jack', 1.8, -9.4, 1., 1.1, 1.)
    s.site = dict(A=[14.5, -25, 26.5, -14, .2], B=[-28.5, -24.5, -16, -12.6, .3]); s.spawns('a', -5, 23.6, 5, 25.8, 0.).spawns('d', -4, -27, 4, -24.6, 3.1416); s.buy = dict(a=[-9, 20, 9, 28.5], d=[-7, -29, 7, -20])
    s.mass(-34, -32, 34, -29, 5.6).mass(-21, 9.5, -3, 20.5, 5.).mass(3, 9.5, 13.5, 20, 5.2).mass(30, -32, 34, 32, 5.4).mass(-34, -32, -30, 32, 5.4).mass(2.5, -20, 12, -7, 4.8).mass(-18, 1.5, -10.5, 9.5, 5.)
    s.holds = dict(d=[[28.8, 0, -20.6], [16.4, .5, -22.8], [13.2, 0, -17.4], [22.6, 0, -25.4], [24, 0, -12.6], [-28, .75, -21], [-21, .75, -24.2], [-14, 0, -21.6], [-14.2, 0, -14], [1.8, 0, -16]], a=[[24.4, 0, 3], [15.8, 1.2, 4.6], [-2, 0, 11.6 + 1.4], [-24, 0, 5], [-14, 0, 0], [12, 0, -3.2]])
    s.lamps = [[-25, 2.6, 4.6, .8], [-23.4, 2.6, -.6, .9], [-14.2, 2.4, 0, .8], [20.5, 4., 16, 1.5], [14, 2.4, -3.2, .8]]; s.looks = [[0, 2.6, 27, 0, 1., 4], [9, 2.6, 8, -5, 1., -4], [29, 2.8, -9, 16, .8, -23], [-13.4, 2.4, -7.6, -27, 1., -23], [-19, 1.4, 6, -27, 1.2, -5], [25, 1.3, 10, 24, 1.1, -10]]
    return s.save([('нападение до А', 'a', (24.5, 0, -7)), ('нападение до карусели', 'a', (0, 0, 8)), ('защита до карусели', 'd', (0, 0, -6)), ('горкой', (8, 0, 4), (24, 0, 4)), ('тиром до А', (8, 0, -4), (16, 0, -10)), ('нападение до Б', 'a', (-24, 0, -8)), ('защита до зеркал', 'd', (-24, 0, -8)), ('карусель до Б', (-7, 0, -6), (-14, 0, -11))])
if __name__ == '__main__': [MAPS[n]() for n in (sys.argv[1:] or MAPS)]

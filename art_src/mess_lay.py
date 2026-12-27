"""«Куча мала»: чертёж горы. Дорога идёт спиралью вокруг пика, уступы разделены препятствиями. Без Blender, чистые числа; mess_map.py лепит по нему вид, игра читает art/mess.json"""
import numpy as np; from numpy import pi, cos, sin
R0, R1, W, RC = 58., 17., 4.4, 6.6   # радиус первого витка, последнего, полуширина уступа, вершина
ZN = ['Свалка потерянных вещей', 'Механический город', 'Небесная свалка', 'Замёрзшая вершина', 'Последний подъём']
# препятствия: вид, длина, подъём; уступ перед ним: длина, подъём
SEC = [(0, 15, 1.2, 'gap', 4.6, .2), (0, 13, 1.6, 'wall', 0., 2.6), (0, 14, 1.4, 'car', 9.0, .4), (0, 15, 1.6, 'crane', 5.0, 4.2),
       (1, 14, 1.2, 'gears', 10., .8), (1, 13, 1.4, 'lift', 5.5, 5.4), (1, 14, 1.2, 'steam', 10.5, 1.4), (1, 15, 1.4, 'draw', 7.5, .6),
       (2, 13, 1.4, 'updraft', 8.5, 5.2), (2, 12, 1.2, 'swing', 13., 1.2), (2, 12, 1.4, 'ship', 14., 2.0), (2, 13, 1.4, 'wind', 9.5, 2.6),
       (3, 13, 2.6, 'crack', 11., 1.0), (3, 13, 1.6, 'floe', 10., 1.6), (3, 13, 1.8, 'icewall', 0., 4.8),
       (4, 13, 1.6, 'pillars', 11., 1.4), (4, 13, 1.6, 'hammer', 0., 4.4), (4, 15, 1.2, 'end', 0., 0.)]
L_ = [a[1] + a[4] for a in SEC]; TOT = sum(L_)
def table(F): f = np.linspace(0, F, 6000); r = R0 - (R0 - R1) * f / F; return f, r, np.r_[0, np.cumsum((r[1:] + r[:-1]) / 2 * np.diff(f))]
lo, hi = 2., 30.
for _ in range(50): F = (lo + hi) / 2; lo, hi = (F, hi) if table(F)[2][-1] < TOT else (lo, F)
FI, RR, SS = table(F); A0 = -pi / 2   # начало с севера
S0 = []; S1 = []; H0 = []; H1 = []; s = h = 0.
for (z, l, up, k, gl, gu) in SEC: S0.append(s); H0.append(h); s += l; h += up; S1.append(s); H1.append(h); s += gl; h += gu
TOP = H1[-1] + 4.6
fi = lambda s: np.interp(s, SS, FI) + np.minimum(0, s) / R0
rad = lambda s: np.interp(s, SS, RR)
def at(s, d=0., y=0.): a = fi(s) + A0; r = rad(s) + d; return np.array([r * cos(a), hs(s) + y, r * sin(a)])
def yaw(s): a = fi(s) + A0; return float(np.arctan2(cos(a), sin(a)))   # ось z вещи смотрит от горы
def hs(s):   # высота дороги; в провале тянется между краями
    for i in range(len(SEC)):
        if s <= S1[i] or i == len(SEC) - 1: u = np.clip((s - S0[i]) / (S1[i] - S0[i]) * 1.5 - .25, 0, 1); return H0[i] + (H1[i] - H0[i]) * u
        if s < S0[i + 1]: return H1[i] + (H0[i + 1] - H1[i]) * (s - S1[i]) / (S0[i + 1] - S1[i])
def sec(s): return next((i for i in range(len(SEC)) if s < (S0[i + 1] if i + 1 < len(SEC) else 1e9)), 0)
if __name__ == '__main__':
    print('виток', round(F / 2 / pi, 2), 'длина', round(TOT), 'верх', round(TOP, 1), 'шаг витков', round((R0 - R1) / (F / 2 / pi), 1))
    for i, q in enumerate(SEC): print(i, q[3], np.round(at(S0[i]), 1), np.round(at(S1[i]), 1))

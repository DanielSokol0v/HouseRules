"""sound.py : музыка и звуки (голос призрака в voice.py) -> ../audio"""
import sys, os, wave, json, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = HERE + '/../audio'; 
SR = 44100; T = 2 * np.pi; g = np.random.default_rng(1); tt = lambda d: np.arange(int(d * SR)) / SR; hz = lambda n: 440 * 2 ** ((n - 69) / 12)
def fil(x, lo=0, hi=1e9, o=2): X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X / np.sqrt(1 + (f / hi) ** (2 * o)) / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * o)), len(x))
nz = lambda d: g.normal(0, 1, int(d * SR)); env = lambda t, a, r: np.minimum(1, t / a) * np.exp(-t * r)
def add(b, t, x, v=1., p=0., wrap=False):
    x = np.array(x, float); n = min(200, len(x) // 4); x[-n:] *= np.linspace(1, 0, n); i = int(t * SR); k = np.arange(i, i + len(x)); m = slice(None)
    if wrap: k %= len(b)
    else: m = k < len(b); k = k[m]
    np.add.at(b, (k, 0), x[m] * v * min(1, 1 - p)); np.add.at(b, (k, 1), x[m] * v * min(1, 1 + p))
def rev(x, w=.25, s=2., loop=False):
    n = int(s * SR); r = np.random.default_rng(2); ir = np.stack([fil(r.normal(0, 1, n), 200, 5000) for _ in '12'], 1) * np.exp(-tt(s) * 5 / s)[:, None]; ir /= np.sqrt((ir ** 2).sum(0)); m = len(x) if loop else len(x) + n; m2 = m if loop else 1 << int(np.ceil(np.log2(m)))
    if loop: q = np.zeros((m, 2)); L = min(n, m); q[:L] = ir[:L]; ir = q
    return x + w * np.fft.irfft(np.fft.rfft(x, m2, axis=0) * np.fft.rfft(ir, m2, axis=0), m2, axis=0)[:len(x)]
def save(n, x, v=.8, st=False, loop=False):
    x = np.asarray(x, float); x = x if x.ndim == 2 or not st else np.stack([x, x], 1)
    if x.ndim == 2 and not st: x = x.mean(1)
    if not loop: k = min(400, len(x) // 5); e = np.ones(len(x)); e[:40] = np.linspace(0, 1, 40); e[-k:] *= np.linspace(1, 0, k); x = x * (e[:, None] if x.ndim == 2 else e)
    x = x / (np.abs(x).max() + 1e-9) * v
    with wave.open(f'{OUT}/{n}.wav', 'wb') as w: w.setnchannels(x.ndim); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
def pluck(n, d=1.2, br=.5): f = hz(n); t = tt(d); return sum(np.sin(T * f * k * t * (1 + 2e-4 * k * k)) * np.exp(-t * (3 + k * 1.6)) / k ** (1.6 - br) for k in range(1, 9)) * np.minimum(1, t / .002)
def box(n, d=2.2): f = hz(n); t = tt(d); return (np.sin(T * f * t) * np.exp(-t * 2.2) + .45 * np.sin(T * f * 2.76 * t) * np.exp(-t * 6) + .22 * np.sin(T * f * 5.4 * t) * np.exp(-t * 12)) * np.minimum(1, t / .001)
def whist(n, d): f = hz(n); t = tt(d); v = 1 + .010 * np.sin(T * 5.5 * t) * np.minimum(1, t * 3); return (np.sin(T * np.cumsum(f * v) / SR) + .04 * fil(nz(d), f * .9, f * 1.1)[:len(t)] * 4) * np.minimum(1, t / .03) * np.minimum(1, (d - t) / .05)
def organ(n, d, w=1.): f = hz(n); t = tt(d); return sum(a * np.sin(T * f * k * t + 1.5 * np.sin(T * 5.8 * t) * .15 * k) for k, a in ((1, 1), (2, .6), (3, .35), (4, .3), (6, .15))) * np.minimum(1, t / .02) * np.minimum(1, (d - t) / .06) * w
kick = lambda: np.sin(T * (52 * tt(.3) + 6 * (1 - np.exp(-tt(.3) * 35)))) * np.exp(-tt(.3) * 11); hat = lambda: fil(nz(.06), 7000) * np.exp(-tt(.06) * 70); brush = lambda: fil(nz(.16), 1500, 9000) * np.exp(-tt(.16) * 26)
def road():   # поездка: укулеле и свист, 116 уд/мин, 16 тактов
    B = 60 / 116; b = np.zeros((int(64 * B * SR), 2)); Ch = [(60, 64, 67, 72), (57, 60, 64, 69), (53, 57, 60, 65), (55, 59, 62, 67)]
    for bar in range(16):
        c = Ch[bar % 4]
        for i, s in enumerate((0, 1, 1.5, 2.5, 3, 3.5)): [add(b, (bar * 4 + s) * B + j * .012, pluck(n, .7, .7), .20 + .06 * (i == 0), -.25, True) for j, n in enumerate(c if i % 2 == 0 else c[::-1])]
        [add(b, (bar * 4 + s) * B, pluck(c[0] - 24 + (7 if s == 2 else 0), .8, .2), .75, 0, True) for s in (0, 2)]; [add(b, (bar * 4 + s) * B, kick(), .5, 0, True) for s in (0, 2)]; [add(b, (bar * 4 + s) * B, brush(), .16, .1, True) for s in (1, 3)]; [add(b, (bar * 4 + s + .5) * B, hat(), .05, .3, True) for s in range(4)]
    M = [(76, 1), (79, .5), (76, .5), (72, 2), (76, 1), (77, .5), (76, .5), (69, 2), (69, 1), (72, .5), (74, .5), (77, 1.5), (76, .5), (74, 1), (71, 1), (74, 2), (76, 1), (79, .5), (76, .5), (84, 2), (81, 1), (79, .5), (76, .5), (72, 2), (77, 1), (76, .5), (74, .5), (72, 1.5), (74, .5), (76, 1), (74, 1), (72, 2)]; t = 0
    for rp in (0, 1):
        for n, d in M: add(b, t * B, whist(n, d * B * .96), .22 if rp == 0 else .18, .2, True); (add(b, t * B, whist(n + (-5 if n % 12 != 11 else -4), d * B * .96), .10, -.3, True) if rp else None); t += d
    save('m_road', rev(b, .14, 1.2, True), .75, True, True)
def hall(evil):   # холл: вальс музыкальной шкатулки с органом, 3/4; evil: тот же вальс ниже и кривее
    B = 60 / 138; b = np.zeros((int(96 * B * SR), 2)); P = [(57, 60, 64), (57, 60, 64), (62, 65, 69), (57, 60, 64), (52, 56, 62), (57, 60, 64), (53, 57, 60), (52, 56, 59)]
    M = [76, 0, 75, 76, 72, 69, 77, 0, 76, 74, 71, 0, 76, 74, 72, 71, 69, 68, 69, 0, 72, 76, 0, 0, 81, 0, 80, 81, 76, 72, 77, 81, 0, 79, 77, 76, 74, 0, 77, 76, 72, 69, 71, 68, 64, 69, 0, 0]
    for bar in range(32):
        c = P[(bar // 1) % 8]; t = bar * 3 * B; add(b, t, pluck(c[0] - 12, 1.4, .1) if not evil else organ(c[0] - 12, B * 2.8), .55 if not evil else .16, 0, True)
        for s in (1, 2): [add(b, t + s * B + .006 * j, organ(n, B * .45), .035, (-.3, .3)[s - 1], True) for j, n in enumerate(c)]; add(b, t + s * B, brush(), .05, .2, True)
    for i in range(96):
        n = M[i % 48]
        if n: q = n + (12 if i >= 48 and not evil else 0); add(b, i * B + (g.normal(0, .012) if evil else 0), box(q) * (1 if not evil else 1), .24, .25 * np.sin(i), True); (add(b, i * B + .03, box(n - 12 + .25), .12, -.4, True) if evil else None)
    t = tt(96 * B); wind = fil(nz(96 * B), 150, 700)[:len(b)] * (.5 + .5 * np.sin(T * t[:len(b)] / (96 * B) * 5)); b += wind[:, None] * (.05 if evil else .012); save('m_hall_dark' if evil else 'm_hall', rev(b, .4 if evil else .25, 2.8, True), .7, True, True)
def creepy():   # приезд к дому: гул, хор, колокольчики
    d = 26; t = tt(d); b = np.zeros((len(t), 2)); q = sum(np.sin(T * hz(n) * t * (1 + c) + np.sin(T * .13 * t + n)) * w for n, c, w in ((33, 0, 1), (33, .004, .7), (40, 0, .4), (45, .002, .3), (46, 0, .12))); b += (fil(q, 0, 600) * np.minimum(1, t / 3) * np.minimum(1, (d - t) / 3) * .20)[:, None]
    for i, n in enumerate((69, 72, 75, 74, 68, 71, 77, 76, 69)): add(b, 1.5 + i * 2.3, box(n + 12, 3), .16, .5 * np.sin(i * 2)); add(b, 1.5 + i * 2.3 + .25, box(n + 11, 3), .05, -.5 * np.sin(i * 2))
    for n, a in ((57, 6), (60, 6.2), (63, 6.4), (68, 14)): v = tt(9); add(b, a, sum(np.sin(T * hz(n) * k * v + 3 * np.sin(T * 5 * v) * .1) / k ** 1.4 for k in range(1, 7)) * np.sin(np.pi * v / 9) ** 1.5, .07, .4 * (-1) ** n)
    save('m_arrive', rev(b, .5, 3.5), .75, True)
def fx():
    t = tt(3.); save('engine', fil(sum(np.sin(T * 38 * k * t * (1 if k != 3 else 1.0) + .3 * np.sin(T * 1 * t)) / k for k in (1, 2, 3, 4, 6)) * (1 + .3 * np.sin(T * 19 * t)) + .25 * fil(nz(3), 60, 300), 30, 900), .6, loop=True)
    d = 8; t = tt(d); w = fil(nz(d), 120, 520) * (.6 + .4 * np.sin(T * t / d * 2)); cr = sum(np.sin(T * f * t) * (np.sin(T * 32 * t) > .2) * (np.sin(T * t * n / d) > .3) * .05 for f, n in ((4200, 6), (4650, 9))); save('night', w * .8 + fil(cr, 3000, 6000), .5, loop=True)
    def creak(d, f0, f1, s): t = tt(d); r = np.random.default_rng(s); ph = np.cumsum(np.interp(t, np.linspace(0, d, 9), r.uniform(f0, f1, 9))) / SR; y = ((ph % 1) < .12).astype(float) - .12; return sum(fil(y, f * .92, f * 1.08, 3) for f in (620, 1130, 1900, 2700)) * np.sin(np.pi * t / d) ** .6
    save('creak', rev(np.stack([creak(2.2, 28, 75, 1)] * 2, 1), .3, 1.5), .8); save('gate', rev(np.stack([creak(3.2, 18, 50, 4) + .4 * creak(3.2, 40, 90, 5)] * 2, 1), .4, 2.2), .8)
    t = tt(1.6); sl = np.sin(T * (46 * t + 5 * (1 - np.exp(-t * 30)))) * np.exp(-t * 5) * 1.4 + fil(nz(1.6), 60, 1800) * np.exp(-t * 16) + .5 * fil(nz(1.6), 300, 900) * np.exp(-np.abs(t - .09) * 60); save('slam', rev(np.stack([np.tanh(sl * 1.6)] * 2, 1), .5, 2.6), .95)
    t = tt(4.5); th = fil(nz(4.5), 25, 260) * np.exp(-t * .9) * (1 + .8 * fil(nz(4.5), 0, 5) * 40) + fil(nz(4.5), 500, 5000) * np.exp(-t * 14) * .7; save('thunder', np.tanh(th * 1.3), .9)
    t = tt(.9); zz = (np.sign(np.sin(T * 100 * t)) * .5 + fil(nz(.9), 2000, 9000)) * (fil(nz(.9), 0, 30) > 0) * np.exp(-t * 1.5); save('zap', fil(zz, 200, 7000), .5)
    def wh(d, a, b, p=2.): t = tt(d); x = nz(d); e = np.sin(np.pi * (t / d) ** .7) ** p; q = np.zeros_like(x); n = 24; [q.__iadd__(fil(x, f * .7, f * 1.3) * np.exp(-((t / d - i / n) * n / 2) ** 2)) for i, f in enumerate(np.geomspace(a, b, n))]; return q * e
    save('whoosh', wh(.8, 300, 2400), .7); save('ghost', rev(np.stack([wh(1.8, 250, 1500, 1.) + .5 * np.sin(T * np.cumsum(420 + 180 * np.sin(T * 3 * tt(1.8))) / SR) * np.sin(np.pi * tt(1.8) / 1.8) ** 2] * 2, 1), .5, 2.), .7)
    t = tt(4.); save('hands', sum(fil(nz(4), f * .9, f * 1.1) * (1 + np.sin(T * r * t)) for f, r in ((300, 1.), (520, 1.5), (840, 2.), (210, .75))) + .3 * fil(nz(4), 30, 90) * 6, .7, loop=True)
    d = 1.8; t = tt(d); f = 170 + 520 * (t / d) ** 2 + 26 * np.sin(T * 8.5 * t); q = np.sin(T * np.cumsum(f) / SR + 2.2 * np.sin(T * np.cumsum(f * .5) / SR)); gr = (np.sin(T * np.cumsum(14 + 34 * t) / SR) > .3) * fil(nz(d), 900, 4200); save('stretch', (q * .5 + gr * .5 * (.3 + t / d)) * np.minimum(1, t / .05) * np.minimum(1, (d - t) / .04), .7)
    d = 1.5; t = tt(d); b = np.zeros((int(d * SR), 2)); r_ = np.random.default_rng(3); [add(b, i * .017 + .01 * r_.random(), fil(nz(.05), 700, 5200) * np.exp(-tt(.05) * 90), .9) for i in range(14)]; add(b, .20, np.sin(T * np.cumsum(140 + 700 * np.exp(-tt(.4) * 28)) / SR) * np.exp(-tt(.4) * 11), 1.3); add(b, .20, fil(nz(.5), 200, 3200) * np.exp(-tt(.5) * 13), 1.); [add(b, .5 + i * .11, box(79 + 5 * i, .3) * np.exp(-tt(.3) * 14), .16) for i in range(5)]; save('rip', rev(b, .15, .8), .85)
    t = tt(.5); save('grab', np.sin(T * np.cumsum(500 * np.exp(-t * 7) + 90) / SR) * np.exp(-t * 6) + fil(nz(.5), 400, 3000) * np.exp(-t * 25) * .7, .8)
    save('step1', fil(nz(.10), 150, 1500) * np.exp(-tt(.10) * 55) + .5 * np.sin(T * 130 * tt(.10)) * np.exp(-tt(.10) * 60), .5); save('step2', fil(nz(.10), 200, 1900) * np.exp(-tt(.10) * 60) + .5 * np.sin(T * 150 * tt(.10)) * np.exp(-tt(.10) * 60), .5)
    t = tt(.22); save('jump', np.sin(T * np.cumsum(260 + 900 * t) / SR) * np.exp(-t * 11) * np.minimum(1, t / .01), .5); save('land', np.sin(T * (90 * t + 3 * (1 - np.exp(-t * 40)))) * np.exp(-t * 22) + .4 * fil(nz(.22), 200, 1200) * np.exp(-t * 40), .6)
    save('click', box(84, .25) * np.exp(-tt(.25) * 12), .5); save('hover', box(91, .12) * np.exp(-tt(.12) * 30), .3); b = np.zeros((int(1.2 * SR), 2)); [add(b, i * .07, box(n, 1.), .4) for i, n in enumerate((76, 81, 88))]; save('yes', rev(b, .3, 1.), .6); b = np.zeros((int(1.2 * SR), 2)); [add(b, i * .10, box(n, 1.), .4) for i, n in enumerate((69, 63))]; save('no', rev(b, .3, 1.), .6); b = np.zeros((int(1.6 * SR), 2)); [add(b, i * .09, box(n, 1.4), .3) for i, n in enumerate((69, 72, 75, 78, 81))]; save('ask', rev(b, .4, 1.5), .7)
    for i in range(8):   # звериный лепет: слоги с формантами, высоту каждому зверю даёт игра
        d = .13 + .05 * (i % 3); t = tt(d); f = 210 * (1 + .25 * np.sin(np.pi * t / d + i)); ph = np.cumsum(f) / SR; s = sum(np.sin(T * ph * k) / k for k in range(1, 26)); F1, F2 = ((760, 1250), (480, 1900), (320, 2300), (520, 950), (660, 1700), (350, 800), (600, 1400), (420, 2100))[i]; y = fil(s, F1 * .85, F1 * 1.15) + .7 * fil(s, F2 * .9, F2 * 1.1) + .15 * fil(s, 2600, 3400); save(f'talk{i}', y * np.sin(np.pi * t / d) ** .6, .6)
    t = tt(.7); f = np.interp(t, (0, .1, .7), (380, 720, 430)); s = sum(np.sin(T * np.cumsum(f) / SR * k + 2 * np.sin(T * 9 * t)) / k for k in range(1, 16)); save('gasp', (fil(s, 600, 2200) + .1 * nz(.7)) * np.sin(np.pi * t / .7) ** .5, .6)
def house():   # окружение: дождь, ветер, камин, часы, скрипы, шёпот, стук, капли, шаги по ковру и дереву
    def loop(x, k=.5): n = int(k * SR); w = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(w) + x[-n:] * np.sqrt(1 - w); return y   # склейка без щелчка
    d = 9.5; x = fil(nz(d), 700, 6500) * .5 + fil(nz(d), 100, 500) * .5; r = np.random.default_rng(8)
    for i in range(420): t0 = r.uniform(0, d - .06); q = tt(.03); i0 = int(t0 * SR); x[i0:i0 + len(q)] += np.sin(T * r.uniform(900, 3800) * q) * np.exp(-q * r.uniform(120, 320)) * r.uniform(.2, 1.1)
    save('rain', loop(x), .5, loop=True)
    d = 14.5; t = tt(d); x = np.zeros(len(t)); n = 14
    for i, f in enumerate(np.geomspace(140, 900, n)): x += fil(nz(d), f * .93, f * 1.07, 3) * np.exp(-((.5 + .32 * np.sin(T * t / 7. + .6) + .15 * np.sin(T * t / 2.8) - i / n) * 5) ** 2)
    save('wind', loop(x + fil(nz(d), 40, 160) * .4, .5), .6, loop=True)
    d = 7.5; x = fil(nz(d), 60, 420) * (.5 + .5 * np.abs(fil(nz(d), 0, 6)) * 40); r = np.random.default_rng(9)
    for i in range(95): q = tt(r.uniform(.004, .03)); i0 = int(r.uniform(0, d - .05) * SR); x[i0:i0 + len(q)] += r.normal(0, 1, len(q)) * np.exp(-q * 300) * r.uniform(.5, 5) ** 1.2
    save('fire', loop(fil(x, 60, 7000)), .7, loop=True)
    b = np.zeros(int(2 * SR)); tk = lambda f: np.sin(T * f * tt(.09)) * np.exp(-tt(.09) * 70) + .5 * np.sin(T * f * 2.7 * tt(.09)) * np.exp(-tt(.09) * 120) + .3 * fil(nz(.09), 1500, 6000) * np.exp(-tt(.09) * 200)
    for t0, f in ((.05, 820), (1.05, 640)): i0 = int(t0 * SR); y = tk(f); b[i0:i0 + len(y)] += y
    save('clock', b, .5, loop=True)
    for k in range(3):
        d = (1.6, 2.3, 1.1)[k]; t = tt(d); r = np.random.default_rng(20 + k); ph = np.cumsum(np.interp(t, np.linspace(0, d, 7), r.uniform(12, 46, 7))) / SR; y = ((ph % 1) < .10).astype(float) - .10; y = sum(fil(y, f * .9, f * 1.1, 3) for f in (310, 720, 1300)); save(f'groan{k}', rev(np.stack([y * np.sin(np.pi * t / d) ** .7] * 2, 1), .4, 1.8), .6)
    d = 2.6; t = tt(d); r = np.random.default_rng(31); x = np.zeros(len(t))
    for i in range(11): q = tt(r.uniform(.12, .24)); i0 = int((.1 + i * .2) * SR); f1, f2 = r.uniform(500, 900), r.uniform(1500, 2600); s = r.normal(0, 1, len(q)); y = (fil(s, f1 * .8, f1 * 1.2) + fil(s, f2 * .85, f2 * 1.15) + .35 * fil(s, 4500, 8000) * (i % 3 == 0)) * np.sin(np.pi * np.arange(len(q)) / len(q)); x[i0:i0 + len(q)] += y[:len(x) - i0]
    save('whisper', rev(np.stack([x, x], 1), .7, 2.4), .5)
    b = np.zeros((int(1.9 * SR), 2)); kn = np.sin(T * 165 * tt(.2)) * np.exp(-tt(.2) * 38) + .6 * fil(nz(.2), 200, 1100) * np.exp(-tt(.2) * 60); [add(b, t0, kn, v) for t0, v in ((.02, .8), (.34, .7), (.66, 1.))]; save('knock', rev(b, .45, 1.6), .6)
    b = np.zeros((int(2.2 * SR), 2)); [add(b, t0, np.sin(T * np.cumsum(f + 900 * tt(.09) / .09) / SR) * np.exp(-tt(.09) * 45), v) for t0, f, v in ((.02, 900, .8), (.95, 1050, .5))]; save('drip', rev(b, .6, 1.8), .4)
    for i in (1, 2):
        q = tt(.13); save(f'soft{i}', fil(nz(.13), 70, 420 + 90 * i) * np.exp(-q * 34) * np.minimum(1, q / .008) + .4 * np.sin(T * (78 + 8 * i) * q) * np.exp(-q * 45), .45)
        q = tt(.18); save(f'wood{i}', np.sin(T * (185 + 24 * i) * q) * np.exp(-q * 36) + .5 * np.sin(T * (430 + 40 * i) * q) * np.exp(-q * 55) + .5 * fil(nz(.18), 200, 1600) * np.exp(-q * 70), .5)
if __name__ == '__main__':
    for f in (sys.argv[1:] or ['road', 'hall0', 'hall1', 'creepy', 'fx', 'house']): {'road': road, 'hall0': lambda: hall(False), 'hall1': lambda: hall(True), 'creepy': creepy, 'fx': fx, 'house': house}[f]()

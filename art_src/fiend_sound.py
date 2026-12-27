"""Звуки и темы погони четырёх маньяков -> ../audio. python fiend_sound.py [имена]"""
from arena_sound import *
from score import *
rng = np.random.default_rng(31)
env = lambda t, a, k: np.minimum(1, t / a) * np.exp(-t * k)
S_ = lambda x, w=.2, s=.8: rev(np.stack([x, x], 1), w, s)
swp = lambda t, *q: np.cumsum(np.interp(t, *zip(*q))) / SR
def fx():
    def metal(d, fs, k): t = tt(d); return sum(np.sin(T * f * t + i) * np.exp(-t * (k + i * 3)) / (1 + i * .3) for i, f in enumerate(fs)) * np.minimum(1, t / .0008)
    b = np.zeros((int(.7 * SR), 2)); add(b, .02, fil(nz(.12), 400, 3000) * env(tt(.12), .005, 30), .4); [add(b, .12 + i * .07, metal(.2, (900 + 60 * i, 1700, 2900), 40), .22 + .03 * i, .1) for i in range(5)]; add(b, .52, metal(.18, (520, 1240, 2100), 34), .6); save('s_trapset', rev(b, .12, .4), .7)
    b = np.zeros((int(1.1 * SR), 2)); add(b, 0, metal(.9, (610, 1130, 1790, 2870, 4100), 9), .8); add(b, 0, fil(nz(.1), 300, 7000) * env(tt(.1), .001, 45), 1.); add(b, .05, metal(.6, (430, 990, 2300), 12), .5); add(b, 0, np.sin(T * 70 * tt(.3)) * env(tt(.3), .002, 14), .7); [add(b, .2 + i * .05, metal(.15, (1800 + 200 * i, 3100), 50), .12) for i in range(4)]; save('s_trapsnap', rev(b, .2, .8), .92)
    b = np.zeros((int(1.4 * SR), 2)); [add(b, a, fil(nz(d), f, f * 3.2) * np.sin(np.pi * tt(d) / d) ** 1.6, v) for a, d, f, v in ((0, .22, 700, .5), (.26, .18, 900, .5), (.50, .2, 800, .6), (.80, .5, 420, .8))]; save('s_sniff', rev(b, .1, .4), .6)
    d = 1.6; t = tt(d); x = sum(np.sin(T * swp(t, (0, f), (d, f * .35)) + 2 * np.sin(T * 5 * t)) for f in (620, 741, 933, 1244)) * np.sin(np.pi * (t / d) ** .5) ** 1.5 * .3 + fil(nz(d), 800, 5000) * (1 - t / d) ** 2 * np.minimum(1, t / .2) * .5; save('s_vanish', S_(x, .5, 1.8), .8)
    d = 1.3; t = tt(d); x = (sum(np.sin(T * swp(t, (0, f * .4), (.5, f), (d, f * .97))) for f in (311, 466, 659, 880)) * .3 + fil(nz(d), 300, 3000) * .6) * (np.clip(t / .5, 0, 1) ** 3) * np.exp(-np.clip(t - .5, 0, 9) * 5); save('s_appear', S_(np.tanh(2 * x), .4, 1.6), .9)
    d = 4.; t = tt(d); x = sum(np.sin(T * f * t) * (1 + .5 * np.sin(T * q * t)) for f, q in ((82.5, .5), (123.5, .75), (165.25, 1.), (247, 1.25))) * .25 + np.sin(T * 494 * t) * .05 * (1 + np.sin(T * 3 * t)); save('s_hum', np.stack([x, np.roll(x, 400)], 1), .6, loop=True)
    b = np.zeros((int(2.2 * SR), 2))
    for i in range(9): d = rng.uniform(.10, .26); t = tt(d); f = rng.uniform(500, 1300); add(b, i * .2 + rng.uniform(0, .08), (fil(nz(d), f, f * 1.5) + .7 * fil(nz(d), f * 2.4, f * 3.2) + .3 * fil(nz(d), 4500, 8000)) * np.sin(np.pi * t / d), .5, rng.uniform(-.8, .8))
    save('s_whisper', rev(b, .45, 1.6), .6)
    d = 2.; t = tt(d); p = swp(t, (0, 300), (.3, 760), (.9, 690), (d, 240)); x = np.tanh(3 * (np.sin(T * p + 3 * np.sin(T * p * .503)) + .5 * np.sin(T * p * 1.51))) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** .6; save('s_ghost', S_(fil(x, 250, 4000) * .6 + fil(nz(d), 1000, 4000) * .25 * (1 - t / d), .55, 2.2), .85)
    def growl(d, f0, f1, rough=27, hi=1500): t = tt(d); f = np.interp(t, (0, d * .25, d), (f0, f1, f0 * .8)) * (1 + .05 * np.sin(T * rough * t)); p = np.cumsum(f) / SR; x = ((p % 1) < .2) * 1. - .2; return np.tanh(2.2 * (fil(x, 200, 520) * 1.5 + fil(x, 700, hi) * .8 + fil(nz(d), 200, 1500) * .35)) * np.sin(np.pi * (t / d) ** .6) ** .7
    save('s_roar', S_(growl(1.25, 58, 96, 23), .3, 1.2), .95); save('s_rage', S_(growl(1.5, 74, 128, 31, 2100), .35, 1.5), .95)
    b = np.zeros((int(1.8 * SR), 2)); t = tt(1.2); add(b, 0, np.sin(T * (38 * t + 5 * (1 - np.exp(-t * 18)))) * env(t, .002, 4.5), 1.2); add(b, 0, fil(nz(.6), 60, 900) * env(tt(.6), .002, 8), 1.); [add(b, .08 + rng.uniform(0, .8), fil(nz(.12), 300, 2600) * env(tt(.12), .002, 40), rng.uniform(.1, .35), rng.uniform(-.7, .7)) for _ in range(22)]; save('s_slam', rev(np.tanh(1.6 * b), .22, 1.), .96)
    b = np.zeros((int(1.6 * SR), 2)); [add(b, max(0, rng.normal(.45, .25)), fil(nz(.22), rng.uniform(80, 200), rng.uniform(700, 1600)) * env(tt(.22), .003, rng.uniform(14, 30)), rng.uniform(.3, .9), rng.uniform(-.6, .6)) for _ in range(26)]; add(b, 0, fil(nz(1.4), 40, 260) * np.sin(np.pi * tt(1.4) / 1.4), 1.); save('s_rock', rev(b, .2, .9), .85)
    d = .9; t = tt(d); x = sum(np.sin(T * f * t) * env(t, .002, k) for f, k in ((1318, 7), (1976, 9), (2637, 12))) + .5 * np.sin(T * 659 * t) * env(t, .1, 5); save('s_mark', S_(x, .4, 1.4), .6)
    b = np.zeros((int(.8 * SR), 2)); [add(b, i * .045, metal(.1, (700 + 40 * i, 1900), 70), .3) for i in range(6)]; d = .6; add(b, .1, fil(saw(1., swp(tt(d), (0, 90), (d, 190))), 100, 900) * np.sin(np.pi * tt(d) / d), .25); save('s_aim', rev(b, .1, .3), .5)
    b = np.zeros((int(.9 * SR), 2)); t = tt(.4); add(b, 0, np.sin(T * (150 * t + 4 * (1 - np.exp(-t * 40)))) * env(t, .001, 16), 1.); add(b, 0, fil(nz(.08), 500, 7000) * env(tt(.08), .0005, 60), 1.1); add(b, .01, sum(np.sin(T * f * tt(.5)) for f in (196, 293, 392)) * env(tt(.5), .001, 14) * .3, .8); add(b, .02, fil(nz(.35), 1200, 6000) * env(tt(.35), .01, 13), .35); save('s_shot', rev(b, .25, 1.), .92)
    b = np.zeros((int(2. * SR), 2)); [add(b, i * .13, metal(.09, (820 + 30 * (i % 3), 1500, 2400), 60), .4) for i in range(11)]; add(b, 1.55, metal(.3, (420, 1080, 2300), 22), .9); save('s_reload', rev(b, .1, .3), .6)
    b = np.zeros((int(.5 * SR), 2)); add(b, 0, np.sin(T * (120 * tt(.3) + 2 * (1 - np.exp(-tt(.3) * 50)))) * env(tt(.3), .001, 22), 1.); add(b, 0, fil(nz(.06), 700, 5000) * env(tt(.06), .0005, 70), .8); add(b, .01, np.sin(T * 310 * tt(.4)) * env(tt(.4), .001, 12) * (1 + .6 * np.sin(T * 38 * tt(.4))), .4); save('s_thunk', rev(b, .15, .5), .85)
    def sw(n, d, lo, hi, w, ex=None): t = tt(d); e = np.sin(np.pi * (t / d) ** .55) ** 3; x = fil(nz(d), lo, hi) * e; x = x + (ex(t, e) if ex else 0); save(n, S_(x, .08, .3), .72)
    sw('s_swing2', .32, 700, 3600, 0, lambda t, e: .18 * np.sin(T * 2300 * t) * e ** 3); sw('s_swing3', .62, 90, 700, 0, lambda t, e: .5 * np.sin(T * 58 * t) * e); sw('s_claw', .4, 1500, 7000, 0, lambda t, e: .22 * sum(np.sin(T * f * t * (1 + .15 * t)) for f in (1870, 2450, 3120)) * e ** 2)
def chase_h():   # охотник: быстрый сухой бег, барабанчики, свисток; ля минор, 138
    s = Song(138, 16); P = [45, 45, 48, 43, 45, 45, 41, 40] * 2; O = (0, 7, 12, 7, 3, 7, 10, 7)
    for b, r in enumerate(P):
        for i in range(16): s.put(b, i / 4, spic(r + 12 + O[i % 8], .13), (.34 if i % 4 == 0 else .19), -.35 + .1 * (i % 8))
        s.put(b, 0, bass(r - 12, s.B * 1.4, .7), .40); s.put(b, 1.5, bass(r - 12, s.B * .9, .7), .30); s.put(b, 2.5, bass(r - 5, s.B * 1.2, .7), .30)
        for q in (.0, .75, 1.5, 2.25, 3., 3.5): s.put(b, q, tom(118 if q % 1.5 else 86), .34, .3 if q % 1.5 else -.2)
    for b0, m in ((4, 'E5:1.5 G5:.5 A5:1 E5:1 D5:1.5 C5:.5 B4:2'), (6, 'C5:1 A4:1 F5:1.5 E5:.5 D#5:3 -:1'), (12, 'A5:1.5 G5:.5 E5:1 C6:1 B5:1.5 A5:.5 E5:2'), (14, 'F5:1 E5:1 D5:1 C5:1 B4:3 -:1')): s.play(b0, mel(m), clar, .15, .3); s.play(b0, mel(m), lambda n, d: ens(n - 12, d), .16, -.3)
    s.drums(range(16), [(kik, 0, [(0, .7), (2, .6), (3.25, .35)]), (hat, .4, [(q / 4, .07) for q in range(16)])]); s.out('m_chase_h', .18, 1.2)
def chase_w():   # призрачный: рваный вальс, стекло и хор, доля сбивается
    s = Song(168, 24, 3); P = [50, 50, 49, 49, 46, 46, 45, 45, 50, 50, 53, 52, 46, 44, 45, 45]
    for b in range(24):
        r = P[b % 16]; s.put(b, 0, bass(r - 12, s.B * 1.8, .5), .48)
        for q in (1, 2): [s.put(b, q, spic(r + 12 + k, .2), .20, -.3 + .3 * j) for j, k in enumerate((0, 3, 6 if b % 4 == 3 else 7))]
        if b % 2 == 0: s.put(b, 0, ens(r + 24 + (3 if b % 4 else 0), s.B * 5.6, 2600, .5), .17, .4); s.put(b, 0, ens(r + 25 + (3 if b % 4 else 0), s.B * 5.6, 2200, 1.4), .07, -.5)
        for i in range(6): s.put(b, i / 2, glass(r + 36 + (0, 3, 7, 11, 7, 3)[i], .5), .09, .6 * np.sin(i + b))
    M = mel('D5:2 F5:1 E5:3 C#5:2 E5:1 D5:3 Bb4:2 D5:1 C#5:2 A4:1 A5:3 G#5:3'); t = 0
    for b0 in (4, 14):
        q = 0
        for n, d in M:
            if n is not None: s.put(b0 + int(q // 3), q % 3, box(n + 12, 1.4), .20, .2); s.put(b0 + int(q // 3), q % 3, ens(n, d * s.B * 1.05), .20, -.2)
            q += d
    s.drums(range(24), [(kik, 0, [(0, .7)]), (lambda: tom(74), -.2, [(2, .3)])]); s.out('m_chase_w', .34, 2.4)
def chase_b():   # громила: тяжёлая поступь, туба и медь, удары скал; до минор, 104
    s = Song(104, 12); P = [36, 36, 39, 36, 34, 32, 31, 31, 36, 39, 41, 31]
    for b, r in enumerate(P):
        for q, k in ((0, 0), (1, 0), (1.5, 1), (2, 0), (3, -1 if b % 2 else 3), (3.5, 0)): s.put(b, q, tuba(r + k, s.B * .55), .85); s.put(b, q, spic(r + 24 + k, .2), .32, .3); s.put(b, q, spic(r + 12 + k, .22), .32, -.3)
        s.put(b, 0, np.sin(T * (40 * tt(.9) + 3 * (1 - np.exp(-tt(.9) * 25)))) * np.exp(-tt(.9) * 5), .9); s.put(b, 2, fil(nz(.4), 80, 1200) * np.exp(-tt(.4) * 11), .45)
    for b0, m in ((2, 'C5:2 Eb5:1 D5:1 C5:1.5 B4:.5 G4:2'), (6, 'G4:1 Ab4:1 B4:1 D5:1 Eb5:3 D5:1'), (8, 'C5:1 G5:2 F#5:1 F5:1.5 Eb5:.5 D5:2')): s.play(b0, mel(m), horn, .34, -.15); s.play(b0, mel(m), lambda n, d: ens(n + 12, d), .14, .35)
    s.drums(range(12), [(kik, 0, [(0, .9), (2, .9)]), (lambda: tom(62), .3, [(1, .6), (3, .6), (3.5, .45)]), (lambda: tom(98), -.3, [(2.75, .3), (3.75, .35)])]); s.out('m_chase_b', .24, 1.6)
def chase_r():   # следопыт: тиканье, пиццикато на прицеле, редкие валторны; ми минор, 126
    s = Song(126, 16); P = [40, 40, 43, 38, 40, 40, 36, 35] * 2; O = (0, 7, 12, 15, 14, 12, 7, 11)
    for b, r in enumerate(P):
        for i in range(8): s.put(b, i / 2, pizz(r + 12 + O[i], .3), .55 if i % 4 == 0 else .36, -.4 + .1 * i); s.put(b, i / 2 + .25, spic(r + 24 + O[(i + 2) % 8], .09), .13, .4)
        s.put(b, 0, bass(r - 12 if r > 38 else r, s.B * 1.8, .8), .42); s.put(b, 2, bass(r - 12 if r > 38 else r, s.B * 1.4, .8), .36); s.put(b, 0, ens(r + 24 + (3 if b % 8 != 6 else 4), s.B * 3.9, 2400, .3), .13, .3)
    for b0, m in ((2, 'B4:3 G4:1 A4:3 F#4:1'), (6, 'E5:2 D5:1 C5:1 D#5:3 -:1'), (10, 'B4:3 E5:1 F#5:3 D5:1'), (14, 'G5:2 F#5:1 E5:1 D#5:3 -:1')): s.play(b0, mel(m), horn, .34, -.2); s.play(b0, mel(m), lambda n, d: glass(n + 12, d), .08, .4)
    s.drums(range(16), [(kik, 0, [(0, .7), (1.5, .4), (2, .6)]), (hat, .4, [(q / 2, .11 if q % 2 else .16) for q in range(8)]), (lambda: tom(108), .3, [(3, .4), (3.5, .3)])]); s.out('m_chase_r', .22, 1.4)
F = dict(fx=fx, chase_h=chase_h, chase_w=chase_w, chase_b=chase_b, chase_r=chase_r)
def go(n): F[n](); return n
if __name__ == '__main__':
    with ProcessPoolExecutor(5) as ex: print(*ex.map(go, sys.argv[1:] or list(F)))

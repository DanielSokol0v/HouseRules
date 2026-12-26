"""voice.py : голос призрака. Фразы читает голос Windows, а высоту, интонацию и тембр перестраивает этот файл (сшивка по периодам, PSOLA).
Весёлый: звонкий, с большим размахом интонации и подпрыгиванием. Страшный: низкий, с хрипом и встречным эхом. -> ../audio/v_*.wav, lines.json"""
import os, sys, json, numpy as np, dsp
from concurrent.futures import ThreadPoolExecutor
SR = dsp.SR; T = 2 * np.pi; OUT = os.path.dirname(os.path.abspath(__file__)) + '/../audio'; STEP = .03
# фраза: (текст, высота, темп, интонация, пауза после). Интонация: up вверх, down вниз, arc горкой, hop вприпрыжку, sly хитро, flat ровно
M, E = 'merry', 'evil'
LINES = [
 ('c1', E, [('Ну наконец-то.', 1., .84, 'flat', .55), ('Гости.', .90, .74, 'down', 0)]),
 ('c2', M, [('Да шучу я, шучу!', 1.18, 1.16, 'hop', .22), ('Добро пожаловать', 1., .98, 'arc', .06), ('в Дом Развлечений!', 1.14, .96, 'up', 0)]),
 ('c3', M, [('Я Хохотун.', 1.10, .94, 'arc', .22), ('Хозяин этого дома.', .98, 1.04, 'arc', .30), ('Я же его и проклял.', .84, .98, 'sly', .38), ('Скучно было!', 1.22, 1.10, 'up', 0)]),
 ('c4', M, [('За каждой дверью своя игра.', 1.02, 1.06, 'arc', .22), ('Прятки,', 1.02, 1.12, 'up', .06), ('гонки,', 1.10, 1.12, 'up', .06), ('загадки,', 1.18, 1.12, 'up', .06), ('перестрелки!', 1.26, 1.08, 'down', .30), ('Выбирайте!', 1.12, 1.02, 'arc', 0)]),
 ('c5', E, [('А в подвале.', 1., .82, 'flat', .60), ('В подвале живёт то,', .95, .84, 'flat', .25), ('чего боюсь даже я.', .86, .74, 'down', 0)]),
 ('c6', M, [('Открыли дверь,', 1.04, 1.10, 'up', .10), ('проголосовали,', 1.10, 1.10, 'up', .10), ('и мои руки вас проводят.', 1., 1.02, 'sly', .32), ('Бежать можно.', 1.12, 1.06, 'arc', .28), ('Убежать нельзя!', .92, .96, 'down', 0)]),
 ('c7', M, [('Выход?', 1.30, 1.04, 'up', .28), ('Будет вам выход!', 1.10, 1.06, 'arc', .30), ('Как только мне станет весело.', .90, .96, 'sly', 0)]),
 ('laugh', M, [("Ха-ха-ха-ха!", 1.30, .92, "giggle", .05), ("Ха-ха-ха!", 1.12, .86, "giggle", 0)]), ('laugh2', E, [('Ха. Ха. Ха. Ха.', .95, .84, 'down', 0)]),
 ('go', M, [('Решено!', 1.18, 1.08, 'up', .20), ('Руки, взять их!', 1.06, 1.06, 'arc', 0)]), ('nogo', M, [('Струсили?', 1.26, 1.04, 'up', .22), ('Ну и ладно!', .96, 1.04, 'sly', 0)]),
 ('soon', M, [('Ой!', 1.40, 1.05, 'down', .26), ('Эта комната ещё не готова.', 1.06, 1.08, 'arc', .22), ('Я тут не прибрался.', .92, 1.04, 'sly', .28), ('Кыш обратно!', 1.24, 1.10, 'hop', 0)]),
 ('soon_horror', E, [('Рано.', .95, .80, 'down', .55), ('Оно ещё не проголодалось.', 1., .82, 'flat', .45), ('Приходите позже.', .90, .78, 'down', 0)]),
 ('exit', M, [('Куда собрались?', 1.24, 1.08, 'up', .24), ('Веселье только начинается!', 1.08, 1.04, 'hop', 0)]),
 ('i1', M, [('Дверь сама себя не откроет.', 1.02, 1.04, 'arc', .28), ('Я проверял.', .88, .96, 'sly', .16), ('Триста лет!', 1.22, 1.04, 'up', 0)]),
 ('i2', M, [('Кто это прошёлся по ковру в ботинках?', 1.10, 1.08, 'up', .34), ('А, все. Ну ладно.', .92, .98, 'sly', 0)]),
 ('i3', M, [('Тише!', 1.24, 1.02, 'down', .32), ('Портреты спят.', .90, .92, 'sly', .40), ('Нет, уже не спят.', 1.06, 1.0, 'arc', 0)]),
 ('i4', M, [('Я бы сыграл с вами,', 1.04, 1.04, 'arc', .14), ('но у меня руки заняты.', .98, 1.02, 'arc', .28), ('Смотрите, как умею!', 1.24, 1.08, 'hop', 0)]),
 ('i5', E, [('Слышите?', 1., .84, 'flat', .55), ('Внизу кто-то проснулся.', .92, .78, 'down', 0)]),
 ('b1', E, [('Добро пожаловать вниз.', 1., .84, 'flat', .50), ('Здесь я не шучу.', .90, .76, 'down', 0)]),
 ('m1', E, [('Один из вас уже не тот, кем был.', 1., .84, 'flat', .45), ('Занавес!', .92, .78, 'down', 0)]),
 ('m1b', E, [('Среди вас подменыши.', 1., .84, 'flat', .45), ('Занавес!', .92, .78, 'down', 0)]),
 ('m2', E, [('Нашли?', 1., .84, 'flat', .45), ('И кто же это сделал?', .92, .80, 'down', 0)]),
 ('m3', M, [('Общее собрание!', 1.18, 1.10, 'up', .22), ('Ругайтесь погромче!', 1.10, 1.06, 'hop', 0)]),
 ('m4', M, [('Решено!', 1.18, 1.08, 'up', .20), ('Уберите артиста со сцены!', 1.06, 1.06, 'arc', 0)]),
 ('m5', M, [('Никого?', 1.26, 1.04, 'up', .22), ('Ну вы и скромные!', .96, 1.04, 'sly', 0)]),
 ('w0', M, [('Тьфу!', 1.30, 1.04, 'down', .26), ('Спектакль спасён.', 1.04, 1.02, 'sly', .24), ('Скукота!', 1.18, 1.08, 'up', 0)]),
 ('w1', E, [('Браво.', 1., .82, 'flat', .50), ('В зале остались только свои.', .90, .78, 'down', 0)]),
 ('r1', M, [('Мотор есть,', 1.08, 1.12, 'up', .06), ('колёса есть.', 1.02, 1.12, 'arc', .20), ('Тормоза?', 1.24, 1.02, 'up', .22), ('Ой, забыл!', .94, 1.04, 'sly', 0)]), ('r2', M, [('Кто приедет последним,', 1.04, 1.10, 'arc', .10), ('тот моет гробы!', 1.16, 1.06, 'hop', 0)]),
 ('r3', M, [('По трупам не ездить!', 1.12, 1.08, 'up', .26), ('Шучу.', .90, .98, 'sly', .16), ('Ездить!', 1.24, 1.04, 'hop', 0)]), ('r4', M, [('Последний круг!', 1.22, 1.10, 'up', .16), ('Пакостим от души!', 1.08, 1.06, 'hop', 0)]),
 ('r5', M, [('Попался!', 1.20, 1.10, 'up', .14), ('Ну кто так водит?', 1.02, 1.08, 'arc', 0)]), ('r6', M, [('Опять ты?', 1.18, 1.06, 'up', .16), ('Дорога вон там!', 1.04, 1.08, 'arc', 0)]), ('r7', M, [('Победа!', 1.24, 1.02, 'up', .16), ('Приз я, конечно, проиграл в карты.', .98, 1.08, 'sly', 0)]),
 ('r8', M, [('Доехал!', 1.14, 1.04, 'up', .16), ('Я уже успел состариться.', .92, 1.04, 'sly', 0)]), ('d1', M, [('Скучная дорога.', .96, .96, 'sly', .30), ('Сейчас я её', 1.10, 1.0, 'up', .04), ('поправлю!', 1.30, .92, 'hop', 0)]), ('d2', E, [('Дорога.', 1., .80, 'flat', .35), ('Дышит.', .90, .74, 'down', 0)]),
 ('d3', M, [('Лево, право,', 1.16, 1.20, 'up', .04), ('какая разница!', 1.28, 1.14, 'hop', .05), ('Ха-ха-ха!', 1.30, .92, 'giggle', 0)]), ('d4', E, [('Вы тоже это слышите?', 1., .84, 'flat', .40), ('Или только я?', .88, .76, 'down', 0)]), ('d5', M, [('Мне хорошо!', 1.28, 1.02, 'up', .12), ('Мне так хорошо!', 1.36, .96, 'hop', .05), ('Ха-ха-ха!', 1.34, .90, 'giggle', 0)])]
def pitch(x):   # высота голоса каждые 10 мс, 0 где её нет
    h, w = SR // 100, SR // 25; n = max(1, (len(x) - w) // h); y = dsp.filt(x, 60, 900); f = np.zeros(n); lo, hi = SR // 320, SR // 60; e = np.sqrt(np.mean(y ** 2)) * .25
    for i in range(n):
        s = y[i * h:i * h + w]
        if np.sqrt(np.mean(s ** 2)) < e: continue
        s = s - s.mean(); X = np.fft.rfft(s, 4 * w); a = np.fft.irfft(np.abs(X) ** 2)[:hi + 1] / (np.arange(w, w - hi - 1, -1) / w); k = lo + int(np.argmax(a[lo:hi])); 
        if a[k] > .42 * a[0]:
            for q in (2, 3):
                if k // q > lo and a[k // q] > .90 * a[k]: k //= q; break
            f[i] = SR / k
    v = f > 0; md = np.median(f[v]) if v.any() else 110.; f[v & ((f > md * 1.8) | (f < md / 1.8))] = 0; g = f.copy()
    for i in range(1, n - 1): g[i] = np.median(f[i - 1:i + 2]) if f[i] else 0
    return g, md
def contour(kind, u, t):   # множитель высоты вдоль фразы, u от 0 до 1
    s = np.sin; pi = np.pi
    return 2 ** (dict(up=-.10 + .42 * u ** 1.6, down=.18 - .46 * u, arc=-.08 + .30 * s(pi * np.minimum(1, u * 1.1)) - .10 * u, hop=.10 + .15 * s(T * 3.1 * t) - .06 * u, sly=.12 - .30 * u + .10 * s(T * 1.7 * t) + .22 * np.clip(u - .82, 0, 1) / .18, flat=.03 * s(T * .7 * t) - .08 * u, giggle=.34 - .60 * u + .10 * s(T * 5.5 * t))[kind])
def psola(x, base, kind, form, wide, rough=0.):
    f, md = pitch(x); n = len(x); h = SR // 100; at = lambda t: f[min(len(f) - 1, max(0, int(t / h) - 2))]; mk, pr = [], []; t = 0
    while t < n - 1:   # метки периодов по пикам
        F = at(t); p = int(SR / F) if F else SR // 105
        if F: a, b = max(0, t - p // 5), min(n, t + p // 5 + 1); t = a + int(np.argmax(x[a:b]))
        if mk and t <= mk[-1]: t = mk[-1] + p // 2
        mk.append(t); pr.append((p, F > 0)); t += p
    mk = np.array(mk); out = np.zeros(n + SR // 10); wsum = np.zeros(n + SR // 10); t = 0; k = 0
    while t < n - 1:
        i = int(np.argmin(np.abs(mk - t))); p, v = pr[i]; u = t / n; F = at(t); q = int(p * .9) if v else p // 2; r = np.arange(-q, q + 1); src = np.clip(mk[i] + r * (form if v else 1. + (form - 1) * .5), 0, n - 1); g = np.interp(src, np.arange(n), x) * np.hanning(2 * q + 1); amp = 1 - rough * (k % 2) if v else 1.
        a = int(t) - q; j0 = max(0, -a); m = slice(a + j0, a + 2 * q + 1); L = len(out[m]); out[m] += g[j0:j0 + L] * amp; wsum[m] += np.hanning(2 * q + 1)[j0:j0 + L]
        t += max(30, SR / (base * contour(kind, u, t / SR) * ((F or md) / md) ** wide)) if v else p // 2; k += 1
    return out / np.maximum(wsum, .55)
def shape(x):   # губы: -1 вытянуты (о, у), 1 растянуты (и, э)
    h = int(SR * STEP); w = h * 2; r = []; x = np.r_[x, np.zeros(w)]
    for i in range(0, len(x) - w, h): S = np.abs(np.fft.rfft(x[i:i + w] * np.hanning(w))) ** 2; q = np.fft.rfftfreq(w, 1 / SR); r.append(np.log((S[(q > 1500) & (q < 3200)].sum() + 1e-6) / (S[(q > 250) & (q < 1100)].sum() + 1e-6)))
    r = np.array(r); return r
def one(L, raw):
    n, k, ph = L; parts = []; sh = []; dry = []
    for (tx, hp, tempo, kind, pause), v in zip(ph, raw):
        v = dsp.norm(v, .12); y = psola(v, (212 if k == M else 74) * hp, kind, 1.17 if k == M else .84, 1.75 if k == M else 1.1, 0. if k == M else .34); y = y[:len(v) + 600]; e = np.ones(len(y)); e[-500:] = np.linspace(1, 0, 500); z = np.zeros(int(pause * SR)); dry.append(np.r_[y * e, z]); sh.append(np.r_[v, np.zeros(len(dry[-1]) - len(v))])
    y = np.concatenate(dry); s = shape(np.concatenate(sh)); e = np.sqrt(np.convolve(y ** 2, np.ones(1200) / 1200, 'same')); dur = len(y) / SR
    if k == M: y = dsp.norm(dsp.filt(y, 150, 12000), .16); y = np.tanh((y + .5 * dsp.filt(y, 2200, 5200)) * 1.5) * .7; gh = dsp.resample(np.r_[y, np.zeros(200)], 1.008)[:, 0]; gh = np.r_[gh, np.zeros(max(0, len(y) - len(gh)))][:len(y)]; y = y + .28 * np.roll(gh, 520); x = dsp.hall(y, 1.1, .11, 6500, .02)
    else:
        y = dsp.norm(dsp.filt(y, 45, 7500), .2); y = np.tanh(y * 2.1) * .55; low = dsp.filt(y, 40, 140); pre = dsp.hall(y[::-1], 1.6, .5, 2600)[::-1]; pre = pre / np.abs(pre).max(); x = dsp.hall(y + .5 * low, 2.6, .30, 3200); m = min(len(x), len(pre)); x[:m] += .16 * pre[-m:] if len(pre) > m else .16 * pre[:m]
    x = x / np.abs(x).max() * .93; x[-2400:] *= np.linspace(1, 0, 2400)[:, None]; dsp.write(f'{OUT}/v_{n}.wav', x.mean(1) if 0 else x); h = int(SR * STEP); a = np.array([e[i:i + h].mean() for i in range(0, len(e), h)]); a = np.clip(a / (np.percentile(a[a > a.max() * .1], 85)), 0, 1.15); a = np.clip((a - .10) / .90, 0, 1); q = s[:len(a)]; q = np.r_[q, np.zeros(len(a) - len(q))]; on = a > .15; c, d = np.median(q[on]), np.std(q[on]) + .1; q = np.clip((q - c) / d / 1.2, -1, 1) * on; q = np.convolve(q, (.25, .5, .25), 'same')
    f0 = pitch(np.concatenate(dry))[0]; f0 = f0[f0 > 0]; print(n, round(dur, 2), 'с; высота', int(np.percentile(f0, 10)), int(np.median(f0)), int(np.percentile(f0, 90)), 'Гц', flush=True)
    return n, dict(text=' '.join(p[0] for p in ph), len=round(dur, 2), kind=k, step=STEP, env=[round(float(v), 2) for v in a], shape=[round(float(v), 2) for v in q])
if __name__ == '__main__':
    if len(sys.argv) > 1: LINES = [q for q in LINES if q[0] in sys.argv[1:]]
    flat = [(tx, tempo, 1. if k == M else .9) for n, k, ph in LINES for tx, hp, tempo, kind, pause in ph]; v = dsp.say(flat); raw = []; i = 0
    for n, k, ph in LINES: raw.append([v[i + j] for j in range(len(ph))]); i += len(ph)
    with ThreadPoolExecutor(6) as ex: L = dict(ex.map(one, LINES, raw))
    t = json.load(open(OUT + '/lines.json', encoding='utf8')) if os.path.exists(OUT + '/lines.json') else {}; json.dump({**t, **L}, open(OUT + '/lines.json', 'w', encoding='utf8'), ensure_ascii=False)

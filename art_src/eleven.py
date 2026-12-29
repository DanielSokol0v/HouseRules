"""eleven.py : голос Хохотуна из ElevenLabs. Весёлые фразы читает «Hahatun Dobri», страшные «Hahatun Zloi».
Запуск Python из Blender: eleven.py c2 r1 m1 (выбранные фразы) или eleven.py all. --dry считает знаки без запросов, --redo читает заново.
Чистые дубли лежат в F:/FunHouse_tmp/eleven и второй раз кредиты не тратят. Ключ берётся из файла вне игры и нигде не печатается."""
from concurrent.futures import ThreadPoolExecutor
import os, sys, json, urllib.request, urllib.error, wave, numpy as np, dsp, voice
RAW = os.environ.get('ELEVEN_RAW', 'F:/FunHouse_tmp/eleven'); OUT = os.environ.get('ELEVEN_OUT', voice.OUT)
KEY = os.path.expanduser('~/Documents/Claude/Проверки/elevenlabs.txt'); API = 'https://api.elevenlabs.io'; MODEL = 'eleven_v3'
WHO = {'merry': 'hahatun dobri', 'evil': 'hahatun zloi', 'girl': 'gost girl'}; STAB = {'merry': .5, 'evil': .5, 'girl': .5}
GIRL = {   # девушки-призраки на старте гонок: g_a перед стартом, g_c счёт, g_go старт, g_l последний круг, g_w победа, g_f финиш, g_x срыв с трассы, g_b быстрый старт, g_d занос, g_t первое место
 'g_a1': 'Привет, гонщики! Соскучились?', 'g_a2': 'Моторы громче! Мёртвые спят, а мы нет.', 'g_a3': 'Кто сегодня самый быстрый? Удиви меня.', 'g_a4': 'Я махала флагом ещё при жизни. Не подведи.', 'g_a5': 'Красивая машина. Жаль будет царапать.', 'g_a6': 'Правил нет. Тормозов, кажется, тоже.',
 'g_a7': 'Смотри на флаг, а не на меня!', 'g_a8': 'Проигравший моет машину. И склеп.', 'g_a9': 'Ночь длинная, дорога короткая. Поехали кататься?', 'g_a10': 'Не бойся меня сбить. Уже пробовали.',
 'g_c1': 'Один!', 'g_c2': 'Два!', 'g_c3': 'Три!', 'g_go1': 'Погнали!', 'g_go2': 'Жми!', 'g_go3': 'Вперёд, мои хорошие!', 'g_go4': 'Газу!', 'g_go5': 'Полетели!',
 'g_l1': 'Последний круг! Не моргай!', 'g_l2': 'Последний круг. Покажи, на что способен!', 'g_l3': 'Ещё один круг, и флаг мой!',
 'g_w1': 'Вот это заезд! У меня аж сердце забилось. Шучу.', 'g_w2': 'Победа! Сегодня ночь твоя.', 'g_w3': 'Быстрее ветра! Я впечатлена.', 'g_w4': 'Первое место! Флаг дарю.',
 'g_f1': 'Неплохо, но я видела и быстрее.', 'g_f2': 'Финиш есть! Уже хорошо.', 'g_f3': 'В следующий раз жми сильнее.', 'g_f4': 'Не грусти. Реванш?',
 'g_x1': 'Ой! Дорога была левее.', 'g_x2': 'Красивый полёт!', 'g_x3': 'Возвращайся, без тебя скучно!', 'g_b1': 'Ух, какой старт!', 'g_b2': 'Вот это рывок!', 'g_t1': 'Ты впереди! Не оглядывайся!', 'g_t2': 'Лидер сменился! Обожаю такое.', 'g_t3': 'Догоняют! Прибавь!',
 'g_a11': 'Шины греем, нервы бережём.', 'g_a12': 'Клоуны, без фокусов! Хотя кого я прошу.', 'g_a13': 'Сегодня луна, туман и ни одного инспектора.', 'g_a14': 'Подмигни фарами, если готов умереть. То есть победить.', 'g_a15': 'Обожаю запах бензина. Жаль, я больше не чувствую запахов.', 'g_a16': 'Девочки, флаги вверх!',
 'g_go6': 'Жги резину!', 'g_go7': 'Рвите!', 'g_l4': 'Финальный круг, мои хорошие!', 'g_w5': 'Да! Да! Да! Вот так это делается!', 'g_w6': 'Чистая победа. Даже призраки ахнули.', 'g_f5': 'Главное, что было красиво.', 'g_f6': 'Машина цела? Значит, ехали слишком медленно.',
 'g_x4': 'Держись! Рука уже летит.', 'g_x5': 'Туда нельзя, там кладбище!', 'g_x6': 'Руль крути, а не головой!', 'g_b3': 'Рано нажал! Мотор обиделся.', 'g_t4': 'Обгон! Вот это по-нашему!', 'g_t5': 'Так держать! Ещё быстрее!',
 'g_d1': 'Какой занос! Ещё!', 'g_d2': 'Красиво идёшь боком!', 'g_d3': 'Искры! Люблю искры!'}
SR, STEP = dsp.SR, voice.STEP
def ask(path, body=None):
    r = urllib.request.Request(API + path, None if body is None else json.dumps(body).encode(), {'xi-api-key': open(KEY, encoding='utf-8-sig').read().strip(), 'Content-Type': 'application/json'})
    try: return urllib.request.urlopen(r, timeout=120).read()
    except urllib.error.HTTPError as e: sys.exit(f'ElevenLabs ответил {e.code}: ' + e.read().decode('utf8', 'replace')[:400])
def ids(need):
    v = json.loads(ask('/v2/voices?page_size=100'))['voices']; r = {k: [q['voice_id'] for q in v if q['name'].strip().lower().startswith(n)] for k, n in WHO.items()}
    if not all(r[k] for k in need): sys.exit('не нашёл голоса, есть: ' + ', '.join(q['name'] for q in v))
    return {k: r[k][0] for k in need}
def get(n, kind, text, who, redo):
    f = f'{RAW}/{n}.wav'
    if redo or not os.path.exists(f):
        b = ask(f'/v1/text-to-speech/{who[kind]}?output_format=pcm_24000', dict(text=text, model_id=MODEL, language_code='ru', voice_settings=dict(stability=STAB[kind])))
        with wave.open(f, 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(24000); w.writeframes(b)
    return dsp.read(f)[:, 0]
def finish(n, kind, text, x):   # тишина по краям, громкость, лёгкий зал, движение рта
    on = np.nonzero(np.abs(x) > .01 * np.abs(x).max())[0]; y = x[max(0, on[0] - 300):on[-1] + 1200].copy(); y[-700:] *= np.linspace(1, 0, 700); y = dsp.norm(dsp.filt(y, 55 if kind == 'evil' else 80, 11500), .16); y = np.tanh(y * 1.15) * .85
    e = np.sqrt(np.convolve(y ** 2, np.ones(1200) / 1200, 'same')); s = voice.shape(y); s = np.clip((s - np.median(s)) / (s.std() + 1e-6) * .5, -1, 1); h = int(SR * STEP)
    x = dsp.hall(y, 1.9, .10, 3800) if kind == 'evil' else dsp.hall(y, .8, .05, 7000, .018); x = x * min(.93 / np.abs(x).max(), (.105 if kind == 'evil' else .125) / np.sqrt((x ** 2).mean())); x[-2400:] *= np.linspace(1, 0, 2400)[:, None]; dsp.write(f'{OUT}/v_{n}.wav', x)
    a = np.array([e[i:i + h].mean() for i in range(0, len(e), h)]); a = np.clip(a / np.percentile(a[a > a.max() * .1], 85), 0, 1.15); a = np.clip((a - .10) / .90, 0, 1); q = np.where(a > .06, np.resize(np.r_[s, np.zeros(len(a))], len(a)), 0)
    return dict(text=text, len=round(len(y) / SR, 2), kind=kind, step=STEP, env=[round(float(v), 2) for v in a], shape=[round(float(v), 2) for v in q])
if __name__ == '__main__':
    L = json.load(open(voice.OUT + '/lines.json', encoding='utf8')); [L.setdefault(k, {}).update(kind='girl', text=t) for k, t in GIRL.items()]; a = [q for q in sys.argv[1:] if q[0] != '-']; do = [k for k, v in L.items() if v['kind'] in WHO and (a == ['all'] or k in a or a == [v['kind']])]
    os.makedirs(RAW, exist_ok=True); redo = '--redo' in sys.argv; new = [k for k in do if redo or not os.path.exists(f'{RAW}/{k}.wav')]; print('фраз', len(do), 'новых', len(new), 'знаков', sum(len(L[k]['text']) for k in new))
    if '--dry' in sys.argv: sys.exit()
    who = ids({L[k]['kind'] for k in new}) if new else {}
    with ThreadPoolExecutor(2) as ex: raw = list(ex.map(lambda k: get(k, L[k]['kind'], L[k]['text'], who, redo), do))   # сначала все дубли, потом замена в игре
    for k, x in zip(do, raw): old = L[k].get('len', 0); L[k] = finish(k, L[k]['kind'], L[k]['text'], x); print(k, old, '->', L[k]['len'], flush=True)
    json.dump(L, open(OUT + '/lines.json', 'w', encoding='utf8'), ensure_ascii=False)

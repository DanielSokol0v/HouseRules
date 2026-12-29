"""eleven.py : голос Хохотуна из ElevenLabs. Весёлые фразы читает «Hahatun Dobri», страшные «Hahatun Zloi».
Запуск Python из Blender: eleven.py c2 r1 m1 (выбранные фразы) или eleven.py all. --dry считает знаки без запросов, --redo читает заново.
Чистые дубли лежат в F:/FunHouse_tmp/eleven и второй раз кредиты не тратят. Ключ берётся из файла вне игры и нигде не печатается."""
from concurrent.futures import ThreadPoolExecutor
import os, sys, json, urllib.request, urllib.error, wave, numpy as np, dsp, voice
RAW = os.environ.get('ELEVEN_RAW', 'F:/FunHouse_tmp/eleven'); OUT = os.environ.get('ELEVEN_OUT', voice.OUT)
KEY = os.path.expanduser('~/Documents/Claude/Проверки/elevenlabs.txt'); API = 'https://api.elevenlabs.io'; MODEL = 'eleven_v3'
WHO = {'merry': 'hahatun dobri', 'evil': 'hahatun zloi'}; STAB = {'merry': .5, 'evil': .5}
SR, STEP = dsp.SR, voice.STEP
def ask(path, body=None):
    r = urllib.request.Request(API + path, None if body is None else json.dumps(body).encode(), {'xi-api-key': open(KEY, encoding='utf-8-sig').read().strip(), 'Content-Type': 'application/json'})
    try: return urllib.request.urlopen(r, timeout=120).read()
    except urllib.error.HTTPError as e: sys.exit(f'ElevenLabs ответил {e.code}: ' + e.read().decode('utf8', 'replace')[:400])
def ids():
    v = json.loads(ask('/v2/voices?page_size=100&search=hahatun'))['voices']; r = {k: [q['voice_id'] for q in v if q['name'].strip().lower().startswith(n)] for k, n in WHO.items()}
    if not all(r.values()): sys.exit('не нашёл голоса, есть: ' + ', '.join(q['name'] for q in v))
    return {k: q[0] for k, q in r.items()}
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
    L = json.load(open(voice.OUT + '/lines.json', encoding='utf8')); a = [q for q in sys.argv[1:] if q[0] != '-']; do = [k for k, v in L.items() if v['kind'] in WHO and (a == ['all'] or k in a)]
    os.makedirs(RAW, exist_ok=True); redo = '--redo' in sys.argv; new = [k for k in do if redo or not os.path.exists(f'{RAW}/{k}.wav')]; print('фраз', len(do), 'новых', len(new), 'знаков', sum(len(L[k]['text']) for k in new))
    if '--dry' in sys.argv: sys.exit()
    who = ids() if new else {}
    with ThreadPoolExecutor(2) as ex: raw = list(ex.map(lambda k: get(k, L[k]['kind'], L[k]['text'], who, redo), do))   # сначала все дубли, потом замена в игре
    for k, x in zip(do, raw): old = L[k]['len']; L[k] = finish(k, L[k]['kind'], L[k]['text'], x); print(k, old, '->', L[k]['len'], flush=True)
    json.dump(L, open(OUT + '/lines.json', 'w', encoding='utf8'), ensure_ascii=False)

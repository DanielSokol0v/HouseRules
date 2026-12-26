"""Звук на numpy: чтение/запись wav, эффекты голоса, реверберация. Запуск Python из Blender."""
import json, os, subprocess, tempfile, wave
import numpy as np
SR = 48000
HERE = os.path.dirname(os.path.abspath(__file__))

def read(path):
    with wave.open(path) as w:
        n, ch, sr, sw = w.getnframes(), w.getnchannels(), w.getframerate(), w.getsampwidth()
        x = np.frombuffer(w.readframes(n), dtype={2: np.int16, 4: np.int32}[sw]).astype(float) / (2 ** (8 * sw - 1))
    x = x.reshape(-1, ch)
    return resample(x, sr / SR)

def write(path, x):
    x = np.atleast_2d(x.T).T
    if x.shape[1] == 1: x = np.repeat(x, 2, 1)
    with wave.open(path, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes())

def resample(x, step):
    """step > 1: быстрее и выше, < 1: медленнее и ниже."""
    x = np.atleast_2d(x.T).T
    if abs(step - 1) < 1e-9: return x
    t = np.arange(0, len(x) - 1, step)
    return np.stack([np.interp(t, np.arange(len(x)), x[:, c]) for c in range(x.shape[1])], 1)

def filt(x, lo=0, hi=1e9, order=2):
    """Полосовой фильтр через спектр."""
    n = len(x); N = 1 << int(np.ceil(np.log2(n * 1.2 + 4800))); X = np.fft.rfft(x, N, axis=0); f = np.fft.rfftfreq(N, 1 / SR)
    g = 1 / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo: g *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * order))
    return np.fft.irfft(X * (g[:, None] if x.ndim > 1 else g), N, axis=0)[:n]

def hall(x, sec=3.0, wet=0.35, dark=3500, pre=0.03, seed=1):
    """Стерео-реверберация: свёртка с затухающим шумом."""
    r = np.random.default_rng(seed); n = int(sec * SR); t = np.arange(n) / SR
    ir = filt(r.standard_normal((n, 2)) * (10 ** (-3 * t / sec))[:, None], 150, dark)
    ir /= np.sqrt((ir ** 2).sum(0)).mean()
    x = np.atleast_2d(x.T).T
    if x.shape[1] == 1: x = np.repeat(x, 2, 1)
    p = int(pre * SR); m = len(x) + n + p; N = 1 << int(np.ceil(np.log2(m)))
    y = np.fft.irfft(np.fft.rfft(x, N, axis=0) * np.fft.rfft(ir, N, axis=0), axis=0)[:len(x) + n]
    out = np.zeros((m, 2)); out[:len(x)] += x; out[p:p + len(y)] += y * wet
    return out

def say(lines):
    """[(текст, темп, тон)] -> список моно-массивов."""
    d = tempfile.mkdtemp()
    js = [dict(out=os.path.join(d, f'{i}.wav'), text=t, rate=r, pitch=p) for i, (t, r, p) in enumerate(lines)]
    j = os.path.join(d, 'l.json'); open(j, 'w', encoding='utf8').write(json.dumps(js, ensure_ascii=False))
    subprocess.run(['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', os.path.join(HERE, 'tts.ps1'), j], check=True)
    out = []
    for l in js:
        x = read(l['out'])[:, 0]; on = np.nonzero(np.abs(x) > 0.004)[0]
        out.append(x[max(0, on[0] - 400):on[-1] + 2400])
    return out

def norm(x, rms=0.12):
    e = np.abs(x) > 0.02 * np.abs(x).max()
    return x * rms / np.sqrt((x[e] ** 2).mean())

def soft(x): return np.tanh(x)

def titan(v):   # низкий, гулкий
    a = resample(v, 0.80)[:, 0]
    y = soft(norm(filt(a, 60, 9000), 0.2) * 1.5) * 0.8
    sub = filt(a * np.sign(np.sin(2 * np.pi * 45 * np.arange(len(a)) / SR)), 40, 160)
    y = y + norm(sub, 0.05) + filt(y, 80, 260) * 0.5
    return hall(y, 3.2, 0.30, 3000)

def fate(v):    # тихий, близкий, со вторым голосом
    a, b = resample(v, 0.86)[:, 0], resample(v, 0.70)[:, 0]
    n = max(len(a), len(b)); y = np.zeros((n, 2))
    b = resample(b, len(b) / len(a))[:, 0] if False else b
    y[:len(a)] += norm(filt(a, 90, 10000), 0.15)[:, None]
    y[:len(b)] += (norm(filt(b, 60, 2500), 0.06))[:, None] * [1.0, 0.7]
    return hall(y, 4.5, 0.45, 5000, 0.06)

def thunder(v): # самый тяжёлый, с хрипотцой
    a = resample(v, 0.72)[:, 0]
    y = soft(norm(filt(a, 55, 8000), 0.25) * 3.2) * 0.45
    y = filt(y, 55, 7000) + filt(y, 60, 220) * 0.8
    return hall(y, 2.6, 0.26, 2500)

def jester(v):  # Шут: выше и быстрее
    a = resample(v, 1.13)[:, 0]
    return hall(norm(filt(a, 160, 12000), 0.15), 1.0, 0.12, 6000)

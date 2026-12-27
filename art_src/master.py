"""Общий мастеринг музыки: одинаковая громкость и читаемая середина. python master.py [имена]. Без имён: все ../audio/m_*.wav"""
import sys, glob, os, wave, numpy as np
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'audio'); E = np.array([30, 60, 120, 250, 500, 1000, 2000, 4000, 8000, 16000.]); G = np.array([3, 13, 24, 25, 17, 10, 5, 2.2, .7])
def one(p):
    w = wave.open(p); sr, ch, n = w.getframerate(), w.getnchannels(), w.getnframes(); x = np.frombuffer(w.readframes(n), '<i2').reshape(-1, ch).astype(float) / 32768; w.close(); X = np.fft.rfft(x, axis=0); f = np.fft.rfftfreq(n, 1 / sr); P = (np.abs(X) ** 2).sum(1); a = np.array([P[(f >= E[i]) & (f < E[i + 1])].sum() for i in range(9)]) + 1e-12; a = a / a.sum() * 100
    g = 10 * np.log10(G / a); g = np.clip(g - 0, -11, 7) * .75; m = np.sqrt(E[:-1] * E[1:]); k = 10 ** (np.interp(np.log2(np.maximum(f, 1)), np.log2(m), g) / 20); k *= 1 / (1 + (28 / np.maximum(f, 1)) ** 4); y = np.fft.irfft(X * k[:, None], n, axis=0); r = np.sqrt((y ** 2).mean()); y = y * .150 / r; y = np.where(np.abs(y) > .55, np.sign(y) * (.55 + .38 * np.tanh((np.abs(y) - .55) / .38)), y)
    with wave.open(p, 'wb') as w: w.setnchannels(ch); w.setsampwidth(2); w.setframerate(sr); w.writeframes((np.clip(y, -1, 1) * 32767).astype('<i2').tobytes())
    print(os.path.basename(p), 'было', a.round(0).astype(int).tolist(), 'усиление', g.round(1).tolist())
for p in [f'{D}/{n}.wav' for n in sys.argv[1:]] or sorted(glob.glob(D + '/m_*.wav')): one(p)

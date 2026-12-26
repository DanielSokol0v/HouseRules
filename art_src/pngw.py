# запись png без сторонних библиотек (в Python Блендера нет Pillow)
import zlib, struct, numpy as np
def png(path, a):
    a = (np.clip(a, 0, 1) * 255 + .5).astype('u1'); h, w, c = a.shape; q = a.astype(np.int16); f = q.copy(); f[1:] -= q[:-1]; raw = np.c_[np.full((h, 1), 2, 'u1'), f.astype('u1').reshape(h, -1)].tobytes()
    k = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d)); open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + k(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + k(b'IDAT', zlib.compress(raw, 6)) + k(b'IEND', b''))

"""tex_wear.py ПАПКА : ткани костюмов (саржа, парча, стёганка, замша, кольчуга, рогожка), правила из tex.py. Почти белые: цвет даёт материал"""
import os
exec(open(os.path.join(os.path.dirname(__file__), 'tex_kart.py'), encoding='utf8').read().split('W = np.ones(3)')[0].split('"""', 2)[2])
g1 = nz(160, 2, s=701); f0 = nz(5, 4, s=702)
# саржа: косой рубчик
q = np.sin(T * (X * 56 + Y * 56)) * .5 + .5; w = np.sin(T * Y * 112) * .5 + .5; h = q ** .7 * (.75 + .25 * w); save('twill', H('ffffff') * (.70 + .20 * h + .08 * g1 + .06 * (f0 - .5))[..., None], h * .035 + g1 * .006, 1.6, gl=.12 + .18 * h)
# парча: медальоны вразбежку, нить узора глаже фона
def med(cx, cy):
    x = (X * 4 - cx + .5) % 1 - .5; y = (Y * 4 - cy + .5) % 1 - .5; r = np.hypot(x, y); a = np.arctan2(x, -y); m = ss(.025, 0, r - .055); m = np.maximum(m, ss(.02, 0, np.abs(r - .17 - .075 * np.abs(np.cos(2 * a)) ** .7) - .022)); m = np.maximum(m, ss(.03, 0, np.abs(((a * 4 / T) % 1) - .5) * r * 2.2 - .02) * (r > .08) * (r < .20)); return np.maximum(m, ss(.02, 0, np.abs(r - .36) - .010) * (np.cos(8 * a) > -.2))
m = np.maximum(med(0, 0), med(.5, .5)); w = np.sin(T * X * 128) * .5 + .5; v = np.sin(T * Y * 128) * .5 + .5; h = m * .6 + (1 - m) * w * .25 + m * v * .2; save('brocade', H('ffffff') * (.60 + .36 * m + .05 * w * (1 - m) + .05 * g1)[..., None], h * .05, 1.8, gl=.15 + .55 * m)
# стёганка: ромбы с набивкой и стежками
u, v = X * 6 + Y * 6, X * 6 - Y * 6; du, dv = np.abs(((u + .5) % 1) - .5), np.abs(((v + .5) % 1) - .5); d = np.minimum(du, dv); puff = np.clip(d * 2, 0, 1) ** .5; st = ((du < .030) & (np.sin(T * v * 7) > -.2)) | ((dv < .030) & (np.sin(T * u * 7) > -.2)); tw = np.sin(T * (X * 90 + Y * 90)) * .5 + .5
save('quilted', mix(H('ffffff') * (.62 + .30 * puff + .05 * tw + .05 * g1)[..., None], H('fff4d8'), .55 * st), puff * .16 + tw * .006 + st * .03, 1.9, gl=.15 + .15 * puff)
# замша: мягкие разводы и поры
b = nz(7, 5, s=711); p = nz(60, 3, s=712); save('suede', H('ffffff') * (.70 + .22 * b + .10 * (p - .5))[..., None], b * .05 + p * .035, 1.6, gl=.10 + .25 * ss(.5, .8, b))
# кольчуга: колечки вперехлёст
Q = 16; H_ = np.zeros((N, N)); 
for ox, oy, t in ((0, 0, 1), (.5, .5, -1)): x = (X * Q + ox) % 1 - .5; y = (Y * Q + oy) % 1 - .5; r = np.hypot(x, y * 1.05); ring_ = np.sqrt(np.clip(1 - ((r - .40) / .13) ** 2, 0, 1)); H_ = np.maximum(H_, ring_ * (.62 + .38 * t * np.sin(np.arctan2(y, x))))
save('mail', H('ffffff') * (.16 + .80 * H_ + .05 * g1)[..., None], H_ * .16, 1.8, gl=.2 + .7 * H_); print('готово')

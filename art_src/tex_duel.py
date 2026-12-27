"""tex_duel.py ПАПКА : текстуры Колизея (травертин, песок, мозаика, бронза с патиной), правила из tex.py"""
import os
exec(open(os.path.join(os.path.dirname(__file__), 'tex_kart.py'), encoding='utf8').read().split('W = np.ones(3)')[0].split('"""', 2)[2].replace("__file__", "__file__"))
W = np.ones(3)
# травертин: тёплый камень с горизонтальными порами
def trav(seed, sx=.28):
    b = nz(9, 5, sx, 1.6, seed); p = ss(.66, .76, nz(46, 3, .30, 1.3, seed + 1)) * ss(.42, .60, b); st = ss(.52, .85, nz(4, 5, s=seed + 2)); return b, p, st
b, p, st = trav(401); g1 = nz(130, 2, s=404); c = mix(H('b99a72') , H('f0dcb6'), .15 + .95 * b); c = mix(c, H('8a6a58'), .35 * st) * (.90 + .14 * g1)[..., None]; c = mix(c, H('5a4238'), .75 * p); save('travsm', c, b * .05 - p * .11 + g1 * .014, 2.2, gl=.50 + .2 * b - .4 * p - .25 * st)
# кладка: четыре ряда блоков со сбитыми углами
R = 4; row = np.floor(Y * R).astype(int); fy = (Y * R) % 1; k = 3; off = np.array([0., .5, .17, .67])[row]; u = X * k + off; ci = np.floor(u).astype(int) % k; fx = u % 1; rn = np.random.default_rng(411).random((R, k))[row, ci]; rn2 = np.random.default_rng(412).random((R, k))[row, ci]
wob = (nz(24, 3, s=413) - .5) * .020; e = np.minimum(np.minimum(fx, 1 - fx) / k, np.minimum(fy, 1 - fy) / R) + wob; s = ss(.003, .017, e); chip = ss(.60, .74, nz(15, 4, s=414)) * ss(.055, .0, e); s = s * (1 - .8 * chip)
b2 = nz(9, 5, .3, 1.5, 421); c = mix(H('ab8a66'), H('ecd4aa'), .1 + .62 * b2 + .42 * rn); c = mix(c, H('9a6f5a'), .30 * ss(.6, .95, rn2)); run = ss(.55, .85, nz(26, 3, 1, .06, 415)) * ss(.0, .9, 1 - fy); c = mix(c, H('6b5348'), .35 * run); c = mix(c, H('5a4238'), .55 * p); c = c * (.90 + .14 * g1)[..., None] * (.34 + .66 * s)[..., None]
save('traver', c, s * .42 + b2 * .05 - p * .07 + rn * .07 + g1 * .014, 2.6, gl=(.42 + .2 * b2 - .3 * run) * s)
# песок: рябь, следы, камешки
r1 = np.sin(T * (Y * 14 + 1.1 * nz(3, 4, s=431))) * .5 + .5; pit = ss(.62, .80, nz(8, 4, s=432)); gr = nz(300, 1, s=433); m1 = nz(5, 5, s=434); e, w = cells(60, 435); peb = ss(.45, .7, e) * (w > .93)
c = mix(H('b58a58'), H('e9c78c'), .25 + .45 * m1 + .25 * r1 * (1 - pit) + .35 * (gr - .5)); c = mix(c, H('8a6444'), .35 * pit); c = mix(c, H('cdb89a') * .9, peb); save('sand', c, r1 * .07 * (1 - pit) - pit * .13 + gr * .03 + peb * .08 + m1 * .05, 2.2, gl=.16 + .10 * gr + .2 * peb)
# бронза: тёплый металл, в углублениях зелень
w1 = nz(5, 5, s=441); d1 = nz(16, 4, s=442); pat = ss(.50, .70, w1 * .7 + d1 * .3); dents = ss(.60, .75, nz(20, 3, s=443)); sc = scratches(70, 444, 90) if 'scratches' in globals() else 0
c = mix(H('d99a4e') * (.80 + .30 * d1)[..., None], H('4f9a80') * (.75 + .4 * d1)[..., None], .80 * pat); save('bronze', c, d1 * .06 - dents * .04 + pat * .03, 2., gl=.80 - .60 * pat - .15 * dents)
# мозаика: лицо Хохотуна в круге, из кубиков смальты
Q = 92; ix, iy = np.floor(X * Q), np.floor(Y * Q); jx, jy = (ix + .5) / Q - .5, (iy + .5) / Q - .5; rr = np.hypot(jx, jy); a = np.arctan2(jy, jx); col = np.zeros((N, N, 3)) + H('e8d8b4')
def pt(m, h): global col; col = np.where(np.broadcast_to(m, (N, N))[..., None], H(h), col)
pt((rr > .335), '7c2f2a'); pt((rr > .355) & (rr < .445), 'e6cf9a'); wv = np.abs(rr - .40 - .022 * np.sin(a * 16)); pt((rr > .355) & (rr < .445) & (wv < .013), '2f5f6a'); pt((rr > .355) & (rr < .445) & (np.abs(rr - .40 + .022 * np.sin(a * 16)) < .008), 'b8482e'); pt(rr > .475, '3a2c34'); pt((rr > .455) & (rr < .475), 'd9a441')
pt((rr < .335) & (np.floor((a / T + .5) * 24) % 2 == 0), 'd8bf8a')
X0, Y0 = jx / .30, jy / .30; El = lambda cx, cy, rx, ry: ((X0 - cx) / rx) ** 2 + ((Y0 - cy) / ry) ** 2 < 1
for s_ in (-1, 1): pt(El(.62 * s_, -.18, .30, .36), 'c8432c'); pt(El(.70 * s_, .10, .20, .24), 'c8432c'); pt(El(.62 * s_, -.22, .16, .20), 'e2743a')
pt(El(0, 0, .60, .74), '3a2c34'); pt(El(0, 0, .565, .705), 'f4ead2')
for s_ in (-1, 1): pt(El(.23 * s_, -.18, .155, .21), '2f7a5a'); pt(El(.23 * s_, -.16, .105, .15), 'f6efda'); pt(El(.21 * s_, -.13, .055, .085), '2a1c22'); pt((np.abs(X0 - .24 * s_) < .15) & (np.abs(Y0 + .46 + .18 * np.cos((X0 - .24 * s_) * 9) * .6) < .03), '3a2c34')
pt(El(0, .06, .115, .115), 'c22f2a'); pt((np.abs(X0) < .38) & (Y0 > .22 + .10 - (X0 * 1.0) ** 2 * 1.1) & (Y0 < .52 - (X0) ** 2 * 1.4), '8a1f26'); pt((np.abs(X0) < .30) & (np.abs(Y0 - .345 + X0 ** 2 * .9) < .035), 'f6efda')
fx, fy = (X * Q) % 1, (Y * Q) % 1; e = np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)); s = ss(.02, .16, e + (nz(90, 2, s=451) - .5) * .10); rn = np.random.default_rng(452).random((Q, Q))[iy.astype(int), ix.astype(int)]; lost = (nz(6, 4, s=453) + .25 * rn > .84); hgt = np.where(lost, 0., s * (.7 + .3 * rn)); sand_ = H('c9a670') * (.85 + .25 * g1)[..., None]
c = np.where(lost[..., None], sand_, col * (.80 + .30 * rn)[..., None] * (.35 + .65 * s)[..., None]); c = mix(c, sand_, .45 * ss(.55, .8, nz(4, 5, s=454))); save('mosaic', c, hgt * .22, 1.6, gl=np.where(lost, .15, .55 + .35 * rn) * s); print('готово')

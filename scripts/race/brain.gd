class_name Brain
# водитель-кукла (и автопилот после финиша): держит полосу, срезает повороты, заносит, прыгает, объезжает помехи
var k: Kart
var skill := 0.7             # 0..1
var lane := 0.0
var _want := 0.0
var _t := 0.0
var _way := 0                # выбранный короткий путь
var _seen := -1
var _stuck := 0.0
var _hop := 0.0
var _spot := Track.Spot.new()
var bad: Array = []          # что объезжать: [s, x, радиус]
static func make(kart: Kart, sk: float) -> Brain: var b := Brain.new(); b.k = kart; b.skill = sk; b.lane = randf_range(-0.6, 0.6); b._t = randf() * 3.0; return b
func think(d: float) -> void:
	var tr := k.track; var o := k.at; var sp := absf(k.speed); _t -= d; k.hop_now = false; k.gas = 1.0; var w := tr.ways[o.w]
	if _t < 0.0: _t = randf_range(1.5, 4.0); lane = clampf(lane + randf_range(-0.5, 0.5), -0.65, 0.65)
	if o.w == 0 and tr.ways.size() > 1:
		for i in range(1, tr.ways.size()):
			var a := fposmod(tr.ways[i].a - o.s, tr.length)
			if a < 45.0 and _seen != k.lap * 10 + i: _seen = k.lap * 10 + i; _way = i if randf() < 0.25 + 0.45 * skill else 0
			if _way == i and a > 60.0 and fposmod(o.s - tr.ways[i].a, tr.length) > 25.0: _way = 0
	var look := 6.0 + sp * 0.55; var tp: Vector3; var kk := 0.0
	if o.w: var s2 := o.s + look; tp = tr.spot(o.w, s2, _spot).p if s2 < w.length else tr.spot(0, w.b + s2 - w.length, _spot).p
	else:
		var a := fposmod(o.s - tr.ways[_way].a + 30.0, tr.length) - 30.0 if _way else -99.0
		if _way and a + look > 0.0 and a < 25.0: tp = tr.spot(_way, a + look, _spot).p
		else:
			tr.spot(0, o.s + look, _spot); var hw := _spot.hw - 1.3; var cv := _spot.k; var x := clampf(lane * hw + clampf(cv * 60.0, -0.8, 0.8) * hw * (0.4 + 0.6 * skill), -hw, hw)
			if _spot.flag & 1 or o.flag & 1: x *= 0.3
			for b: Array in bad:   # помехи впереди: сдвинуться в свободную сторону
				var ds := fposmod(float(b[0]) - o.s + tr.length * 0.5, tr.length) - tr.length * 0.5
				if ds > 0.0 and ds < look + 12.0 and absf(x - b[1]) < b[2] + 1.1: var side := 1.0 if x > b[1] else -1.0; x = b[1] + side * (b[2] + 1.6); x = b[1] - side * (b[2] + 1.6) if absf(x) > hw else x
			_want = lerpf(_want, x, 1.0 - exp(-4.0 * d)); tp = _spot.p + _spot.r * _want
		kk = tr.spot(0, o.s + 14.0, _spot).k
	var g := tp - k.position; var err := wrapf(k.yaw - atan2(-g.x, -g.z), -PI, PI); k.steer = clampf(err * 2.8, -1.0, 1.0)
	if absf(err) > 1.2 and sp > 8.0: k.gas = 0.2
	_hop -= d; var far := 0.0
	if o.w == 0: far = tr.spot(0, o.s + 26.0, _spot).k
	if k.drift:
		k.hop = true; var out: bool = err * k.drift < -0.30 or (kk * k.drift < 0.012 and far * k.drift < 0.012) or absf(o.x) > o.hw - 0.4 and o.x * k.drift < 0.0
		if out or k.charge > Kart.SPARK[2] + 0.15: k.hop = false; _hop = 0.5
	elif k.grounded and _hop < 0.0 and sp > 13.0 and absf(kk) > 0.022 and signf(kk) == signf(err) and err * signf(kk) > 0.05 and randf() < 0.05 + 0.2 * skill and k.stun <= 0.0: k.hop = true; k.hop_now = true; _hop = 0.8; k.steer = signf(kk)
	elif not k.grounded and k.hop and k.air < 0.6: k.steer = signf(kk) if absf(kk) > 0.015 else k.steer
	else: k.hop = false
	if k.grounded and tr.on_ramp(o) and tr.bump(tr.spot(0, o.s + 1.0, _spot)) < 0.2 and randf() < 0.3 + 0.6 * skill: k.hop_now = true
	_stuck = _stuck + d if sp < 2.0 and k.lost <= 0.0 and k.stun <= 0.0 else 0.0
	if _stuck > 1.2: k.gas = -1.0; k.steer = -k.steer; if _stuck > 2.4: _stuck = 0.0
	if k.lost > 0.0: _way = 0   # сорвался: дальше по главной

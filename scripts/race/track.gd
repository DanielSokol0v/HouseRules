class_name Track extends RefCounted
# трасса как кривая: где я (s вдоль, x поперёк), где пол, край и ограда. Физика не трогает сетки, поэтому нельзя провалиться или застрять
class Way:
	var n: int; var ds: float; var length: float; var closed: bool; var a: float; var b: float; var tag: String
	var P: PackedVector3Array; var T: PackedVector3Array; var R: PackedVector3Array; var k: PackedFloat32Array; var hw: PackedFloat32Array; var wl: PackedFloat32Array; var wr: PackedFloat32Array; var rl: PackedByteArray; var rr: PackedByteArray; var f: PackedByteArray
	var sl: PackedFloat32Array; var sr: PackedFloat32Array   # где на самом деле кончается место: у обочины стоят вещи
	func _init(d: Dictionary) -> void:
		n = int(d.n); ds = d.ds; length = d.len; closed = d.closed; a = d.a; b = d.b; tag = d.tag; P = _v(d.P); T = _v(d.T); R = _v(d.R); k = PackedFloat32Array(d.k); hw = PackedFloat32Array(d.hw); wl = PackedFloat32Array(d.wl); wr = PackedFloat32Array(d.wr); rl = PackedByteArray(d.rl); rr = PackedByteArray(d.rr); f = PackedByteArray(d.f); sl = wl.duplicate(); sr = wr.duplicate()
	func _v(q: Array) -> PackedVector3Array:
		var o := PackedVector3Array(); o.resize(q.size() / 3)
		for i in o.size(): o[i] = Vector3(q[i * 3], q[i * 3 + 1], q[i * 3 + 2])
		return o
	func id(i: int) -> int: return posmod(i, n) if closed else clampi(i, 0, n - 1)
	func at(s: float) -> int: return id(roundi(s / ds))
class Spot:   # место на трассе
	var w := 0; var s := 0.0; var x := 0.0; var h := 0.0; var i := 0
	var p: Vector3; var t: Vector3; var r: Vector3; var u: Vector3; var hw := 6.0; var wl := 6.0; var wr := 6.0; var ground := true; var flag := 0; var k := 0.0
var id := ""
var info: Dictionary
var ways: Array[Way] = []
var laps := 3
var length := 100.0
static func read(n: String) -> Track:
	var t := Track.new(); t.id = n; t.info = JSON.parse_string(FileAccess.get_file_as_string("res://art/trk_%s.json" % n))
	for d: Dictionary in t.info.paths: t.ways.append(Way.new(d))
	t.laps = int(t.info.laps); t.length = t.ways[0].length; t._fit(); for r: Array in t.info.ramps: r[2] = t.ramp_w(r)   # толкает ровно там, где видны доски
	return t
static var _cut: Dictionary
func _fit() -> void:   # вещи у обочины твёрдые: место сужается к ним плавно, чтобы не било об угол. Снято tests/trk.gd
	if _cut.is_empty() and FileAccess.file_exists("res://art/trk_fit.json"): _cut = JSON.parse_string(FileAccess.get_file_as_string("res://art/trk_fit.json"))
	for k: String in _cut.get(id, {}):
		var q := k.split(":"); var w := ways[int(q[0])]; var i := int(q[2]); var x := maxf(3.4, float(_cut[id][k])); var m := int(14.0 / w.ds)
		for j in range(-m, m + 1):
			var n := w.id(i + j); var v := x + maxf(0.0, absf(j) * w.ds - 1.2) * 0.22
			if q[1] == "1": w.sr[n] = minf(w.sr[n], v)
			else: w.sl[n] = minf(w.sl[n], v)
func spot(wi: int, s: float, o: Spot = null) -> Spot:   # рамка трассы на расстоянии s
	if o == null: o = Spot.new()
	var w := ways[wi]; s = fposmod(s, w.length) if w.closed else clampf(s, 0.0, w.length); var q := s / w.ds; var i := int(q); var u := q - i; i = w.id(i); var j := w.id(i + 1)
	o.w = wi; o.s = s; o.i = i; o.p = w.P[i].lerp(w.P[j], u); o.t = w.T[i].lerp(w.T[j], u).normalized(); o.r = w.R[i].lerp(w.R[j], u); o.r = (o.r - o.t * o.r.dot(o.t)).normalized(); o.u = o.r.cross(o.t)
	o.hw = lerpf(w.hw[i], w.hw[j], u); o.wl = lerpf(w.wl[i], w.wl[j], u); o.wr = lerpf(w.wr[i], w.wr[j], u); o.k = lerpf(w.k[i], w.k[j], u); o.flag = w.f[i]; o.x = 0.0; o.h = 0.0; o.ground = not (w.f[i] & 1); return o
func find(pos: Vector3, wi: int, s0: float, o: Spot = null, reach := 9.0) -> Spot:   # ближайшее место рядом с прошлым
	var w := ways[wi]; var c := roundi(s0 / w.ds); var m := int(reach / w.ds) + 1; var best := 1e9; var bi := c
	for q in range(c - m, c + m + 1):
		if not w.closed and (q < 0 or q >= w.n): continue
		var v := pos - w.P[w.id(q)]; var d := v.x * v.x + v.z * v.z + v.y * v.y * 0.3
		if d < best: best = d; bi = q
	var ii := w.id(bi); var a := (pos - w.P[ii]).dot(w.T[ii]); o = spot(wi, bi * w.ds + clampf(a, -w.ds, w.ds), o); a = (pos - o.p).dot(o.t)
	if absf(a) > 0.02: o = spot(wi, o.s + clampf(a, -w.ds, w.ds), o)
	var g := pos - o.p; o.x = g.dot(o.r); o.h = g.dot(o.u); return o
func whole(pos: Vector3) -> Spot:   # поиск по всей трассе
	var b := 1e9; var r: Spot
	for wi in ways.size():
		for i in range(0, ways[wi].n, 3):
			var d := pos.distance_squared_to(ways[wi].P[i])
			if d < b: b = d; r = spot(wi, i * ways[wi].ds)
	return find(pos, r.w, r.s)
func fork(o: Spot, pos: Vector3) -> Spot:   # не съехали ли на соседнюю дорожку
	if ways.size() < 2: return o
	if o.w == 0:
		for wi in range(1, ways.size()):
			var w := ways[wi]; var ln := fposmod(w.b - w.a, length); var q := fposmod(o.s - w.a, length)
			if q > ln: continue
			var c := find(pos, wi, w.length * q / ln, null, 40.0)
			if c.s > 1.0 and c.s < w.length - 1.0 and absf(c.h - o.h) < 3.0 and _out(c) < minf(_out(o) - 0.4, 0.3): return c
	else:
		var c := find(pos, 0, along(o), null, 40.0)
		if absf(c.h - o.h) < 3.0 and (o.s > ways[o.w].length - 1.0 or o.s < 0.6 or _out(c) < _out(o) - 0.3): return c
	return o
static func _out(o: Spot) -> float: return absf(o.x) - (o.wl if o.x < 0.0 else o.wr)   # насколько за краем
func along(o: Spot) -> float:   # пройдено по кругу, даже если едем в объезд
	if o.w == 0: return o.s
	var w := ways[o.w]; return fposmod(w.a + fposmod(w.b - w.a, length) * o.s / w.length, length)
func ramp_w(r: Array) -> float: return minf(float(r[2]), spot(0, float(r[0])).hw - 0.1)   # половина ширины трамплина
func bump(o: Spot, over := 0.0) -> float:   # трамплины поверх полотна; over: на сколько мысленно продлить верхний край
	if o.w: return 0.0
	for r: Array in info.ramps:
		var a := fposmod(o.s - float(r[0]) + length * 0.5, length) - length * 0.5
		if a > -float(r[3]) and a <= over and absf(o.x - float(r[1])) < float(r[2]): return (1.0 + a / float(r[3])) * float(r[4])
	return 0.0
func gap(s: float, to: float) -> float: return fposmod(s - to + length * 0.5, length) - length * 0.5   # насколько s впереди отметки
func on_ramp(o: Spot) -> bool: return bump(o) > 0.15
var pad_no := 0
func pad(o: Spot) -> bool:
	if o.w: return false
	for n in info.pads.size():
		var r: Array = info.pads[n]
		var a := fposmod(o.s - float(r[0]) + length * 0.5, length) - length * 0.5
		if absf(a) < 3.2 and absf(o.x - float(r[1])) < 1.9: pad_no = n; return true
	return false
func place(s: float, x: float, up := 0.0, wi := 0) -> Vector3: var o := spot(wi, s); return o.p + o.r * x + o.u * up
func grid(i: int) -> Array:   # место на старте: [позиция, курс]
	var s := length - 7.0 - i * 3.4; var o := spot(0, s); return [o.p + o.r * (-2.4 if i % 2 else 2.4) , atan2(-o.t.x, -o.t.z)]

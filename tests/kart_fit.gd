extends SceneTree
# сажает колёса вплотную к кузову так, чтобы они не входили в него и при полном повороте руля, и пишет числа в scripts/race/kart_fit.gd
# godot --headless --path . -s tests/kart_fit.gd [-- check]   check: только проверка, без записи
const R := {"cart": 0.29, "pump": 0.26, "spool": 0.25, "tire": 0.28, "helm": 0.29, "ball": 0.27, "melon": 0.285}
const HALF := {"cart": 0.10, "pump": 0.13, "spool": 0.13, "tire": 0.085, "helm": 0.08, "ball": 0.20, "melon": 0.09}
const TURN := 0.24
const GAP := 0.012
func _init() -> void: run.call_deferred()
func run() -> void:
	var P = load("res://scripts/race/parts.gd"); var X := {}; var old: Dictionary = load("res://scripts/race/kart_fit.gd").X; var bad := 0; var chk := "check" in OS.get_cmdline_user_args()
	for b: Array in P.BODY:
		var pts := points(load("res://art/kb_%s.res" % b[0])); X[b[0]] = {}; var out := "%-7s" % b[0]
		for wn: Array in P.WHEEL:
			var h: float = HALF[wn[0]]; var r: float = R[wn[0]]; var res := []
			for z: float in [-0.55, 0.55]:
				var wx := h + 0.20
				for st: float in ([-TURN, -TURN / 2, 0.0, TURN / 2, TURN] if z < 0 else [0.0]): wx = maxf(wx, need(pts, st, h, r, z))
				res.append(snappedf(wx + GAP, 0.001))
			X[b[0]][wn[0]] = res; out += "  %s %.2f/%.2f" % [wn[0], res[0], res[1]]
			if chk and (not b[0] in old or absf(old[b[0]][wn[0]][0] - res[0]) > 0.006 or absf(old[b[0]][wn[0]][1] - res[1]) > 0.006): bad += 1
		var se: Vector3 = load("res://scripts/race/kart_look.gd").SEAT[b[0]]; var top := -1.0   # на чём сидит водитель
		for p in seat(load("res://art/kb_%s.res" % b[0]), se): top = maxf(top, p)
		var bk := back(load("res://art/kb_%s.res" % b[0]), se)
		out += "  спинка %.2f" % bk; out += "  сиденье %+.3f" % (se.y - top); if absf(se.y - top) > 0.03: bad += 1
		print(out)
	if chk: print("ошибок ", bad)
	else:
		var f := FileAccess.open("res://scripts/race/kart_fit.gd", FileAccess.WRITE); f.store_string("class_name KartFit   # считает tests/kart_fit.gd: на сколько от середины стоят колёса [перед, зад]\nconst X := " + JSON.stringify(X) + "\n"); f.close(); print("записано")
	quit()
func points(m: ArrayMesh) -> PackedVector3Array:   # точки поверхности не реже 4 см в зоне колёс
	var o := PackedVector3Array()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, ix.size(), 3):
			var p := v[ix[i]]; var q := v[ix[i + 1]]; var w := v[ix[i + 2]]
			if maxf(p.x, maxf(q.x, w.x)) < 0.05 or minf(p.y, minf(q.y, w.y)) > 0.62: continue
			var n := clampi(ceili(maxf(p.distance_to(q), maxf(q.distance_to(w), w.distance_to(p))) / 0.04), 1, 40)
			for j in n + 1:
				for k in n + 1 - j: o.append(p + (q - p) * (float(j) / n) + (w - p) * (float(k) / n))
	return o
func need(pts: PackedVector3Array, st: float, h: float, r: float, z: float) -> float:   # где должна стоять ось, чтобы точки кузова остались снаружи цилиндра
	var c := cos(st); var s := sin(st); var best := 0.0
	for p in pts:
		var y := p.y - r; if y > r or p.x < 0.05: continue
		var ez := p.z - z; if absf(ez) > r + h: continue
		var t := sqrt(maxf(0.0, r * r - y * y)); var lo := (s * ez - h) / c; var hi := (s * ez + h) / c   # вдоль оси: |ex c - ez s| < h
		if absf(s) < 0.001:
			if absf(ez) >= t: continue
		else: var u := (-t - ez * c) / s; var w := (t - ez * c) / s; lo = maxf(lo, minf(u, w)); hi = minf(hi, maxf(u, w))
		if lo < hi: best = maxf(best, p.x - lo)
	return best
func seat(m: ArrayMesh, se: Vector3) -> Array[float]:   # высоты поверхностей прямо под водителем
	var o: Array[float] = []
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, ix.size(), 3):
			var h: Variant = Geometry3D.ray_intersects_triangle(se + Vector3(0.03, 0.12, 0.02), Vector3.DOWN, v[ix[i]], v[ix[i + 1]], v[ix[i + 2]])
			if h != null: o.append((h as Vector3).y)
	return o
func back(m: ArrayMesh, se: Vector3) -> float:   # далеко ли опора за спиной
	var best := 9.0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i in range(0, ix.size(), 3):
			for h: float in [0.07, 0.14, 0.22]:
				var q: Variant = Geometry3D.ray_intersects_triangle(se + Vector3(0.03, h, 0.0), Vector3.BACK, v[ix[i]], v[ix[i + 1]], v[ix[i + 2]])
				if q != null: best = minf(best, (q as Vector3).z - se.z)
	return best

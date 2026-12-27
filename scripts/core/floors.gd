class_name Floors
# ходы по дому в несколько этажей: точки заранее сняты с твёрдых стен (tools/nav_manor.gd), лестницы получаются сами
const S := 0.3
var a := AStar3D.new()
var _at := {}                # клетка -> номера точек на разной высоте
static func read(f: String) -> Floors:
	var n := Floors.new(); var d := FileAccess.get_file_as_bytes(f); var k := d.decode_u32(0); var pts := d.slice(4, 4 + k * 12).to_float32_array(); var ln := d.slice(4 + k * 12).to_int32_array(); n.a.reserve_space(k)
	for i in k:
		var p := Vector3(pts[i * 3], pts[i * 3 + 1], pts[i * 3 + 2]); n.a.add_point(i, p); var c := cell(p)
		if not c in n._at: n._at[c] = []
		n._at[c].append(i)
	for i in ln.size() / 2: n.a.connect_points(ln[i * 2], ln[i * 2 + 1])
	return n
static func cell(p: Vector3) -> Vector2i: return Vector2i(floori(p.x / S), floori(p.z / S))
func near(p: Vector3, far := 8) -> int:   # ближайшая точка на той же высоте
	var c := cell(p)
	for r in far:
		var b := -1; var bl := 1e9
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r: continue
				for k: int in _at.get(c + Vector2i(i, j), []):
					if a.is_point_disabled(k): continue
					var q := a.get_point_position(k); if absf(q.y - p.y) > 1.3: continue
					var l := q.distance_squared_to(p); if l < bl: bl = l; b = k
		if b >= 0: return b
	return -1
func block(p: Vector3, r: float, v: bool) -> void:   # запертая дверь
	var c := cell(p)
	for j in range(-4, 5): for i in range(-4, 5): for k: int in _at.get(c + Vector2i(i, j), []): if absf(a.get_point_position(k).y - p.y) < 1.0 and a.get_point_position(k).distance_to(p) < r: a.set_point_disabled(k, v)
func path(p: Vector3, q: Vector3, part := false) -> PackedVector3Array:
	var i := near(p); var j := near(q); if i < 0 or j < 0: return PackedVector3Array()
	var l := a.get_point_path(i, j)
	if l.is_empty() and part: l = a.get_point_path(i, j, true)
	var r := PackedVector3Array(); for k in l.size(): if k % 2 == 0 or k == l.size() - 1: r.append(l[k])
	return r
func some(p: Vector3, r0: float, r1: float, tries := 24) -> Vector3:   # случайная точка в кольце вокруг p, на любом этаже
	var n := a.get_point_count()
	for t in tries:
		var k := randi() % n
		if a.is_point_disabled(k): continue
		var q := a.get_point_position(k); var l := q.distance_to(p); if l > r0 and l < r1: return q
	return Vector3.INF
static func long(l: PackedVector3Array) -> float:
	var r := 0.0; for i in range(1, l.size()): r += l[i].distance_to(l[i - 1])
	return r

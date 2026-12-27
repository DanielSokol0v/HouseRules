class_name Nav
# сетка проходимости из твёрдых коробок и стволов карты
const S := 0.3
var g := AStarGrid2D.new()
var o := Vector2.ZERO        # угол карты
static func make(box: Rect2, boxes: Array, trunks: Array, rad := 0.33) -> Nav:
	var n := Nav.new(); n.o = box.position; var a := n.g; a.region = Rect2i(0, 0, int(box.size.x / S), int(box.size.y / S)); a.cell_size = Vector2.ONE; a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; a.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE; a.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE; a.update()
	for t: Transform3D in boxes:
		var hy := (absf(t.basis.x.y) + absf(t.basis.y.y) + absf(t.basis.z.y)) / 2; if t.origin.y - hy > 1.05 or t.origin.y + hy < 0.32: continue
		n.fill(t, rad, true)
	for t: Array in trunks: n.disc(Vector2(t[0], t[1]), float(t[2]) + rad)
	return n
func cell(p: Vector3) -> Vector2i: return Vector2i(floori((p.x - o.x) / S), floori((p.z - o.y) / S))
func pos(c: Vector2i) -> Vector3: return Vector3(o.x + (c.x + 0.5) * S, 0, o.y + (c.y + 0.5) * S)
func fill(t: Transform3D, rad: float, v: bool) -> void:   # прямоугольник коробки с запасом на плечи
	var x := Vector2(t.basis.x.x, t.basis.x.z); var z := Vector2(t.basis.z.x, t.basis.z.z); if absf(t.basis.y.y) < 0.5 * t.basis.y.length(): x = Vector2(t.basis.y.x, t.basis.y.z) if x.length() < 0.05 else x; z = Vector2(t.basis.y.x, t.basis.y.z) if z.length() < 0.05 else z
	var hx := x.length() / 2 + rad; var hz := z.length() / 2 + rad; if x.length() < 0.001 or z.length() < 0.001: return
	x = x.normalized(); z = z.normalized(); var c := Vector2(t.origin.x, t.origin.z); var r := hx + hz; var a := cell(Vector3(c.x - r, 0, c.y - r)); var b := cell(Vector3(c.x + r, 0, c.y + r))
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1):
			if not g.is_in_boundsv(Vector2i(i, j)): continue
			var p := Vector2(o.x + (i + 0.5) * S, o.y + (j + 0.5) * S) - c; if absf(p.dot(x)) < hx and absf(p.dot(z)) < hz: g.set_point_solid(Vector2i(i, j), v)
func disc(c: Vector2, r: float) -> void:
	var a := cell(Vector3(c.x - r, 0, c.y - r)); var b := cell(Vector3(c.x + r, 0, c.y + r))
	for j in range(a.y, b.y + 1): for i in range(a.x, b.x + 1): if g.is_in_boundsv(Vector2i(i, j)) and Vector2(o.x + (i + 0.5) * S, o.y + (j + 0.5) * S).distance_to(c) < r: g.set_point_solid(Vector2i(i, j), true)
func open(p: Vector3) -> bool: var c := cell(p); return g.is_in_boundsv(c) and not g.is_point_solid(c)
func near(p: Vector3, far := 12) -> Vector2i:   # ближайшая свободная клетка
	var c := cell(p); if g.is_in_boundsv(c) and not g.is_point_solid(c): return c
	for r in range(1, far): 
		var b := Vector2i(-1, -1); var bl := 1e9
		for j in range(-r, r + 1):
			for i in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r: continue
				var q := c + Vector2i(i, j); if g.is_in_boundsv(q) and not g.is_point_solid(q) and Vector2(i, j).length() < bl: bl = Vector2(i, j).length(); b = q
		if b.x >= 0: return b
	return Vector2i(-1, -1)
func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	var r := PackedVector3Array(); var ca := near(a); var cb := near(b); if ca.x < 0 or cb.x < 0: return r
	var ids := g.get_id_path(ca, cb, true); for i in ids.size(): if i % 3 == 0 or i == ids.size() - 1: r.append(pos(ids[i]))
	return r

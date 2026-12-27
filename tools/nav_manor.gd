extends SceneTree
# снимает проходимость с твёрдых стен поместья: godot --headless -s tools/nav_manor.gd
func _initialize() -> void: _run()
func _run() -> void:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = load("res://art/manor_col.res"); b.add_child(c); root.add_child(b); await physics_frame; await physics_frame
	var sp := root.world_3d.direct_space_state; var cap := CapsuleShape3D.new(); cap.radius = 0.31; cap.height = 0.95; var S := 0.3; var at := {}; var pts: Array[Vector3] = []
	for lv: float in [-3.4, 0.0, 3.8, 7.2]:
		for j in range(-34, 34):
			for i in range(-50, 50):
				var x := (i + 0.5) * S; var z := (j + 0.5) * S; var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, lv + 1.9, z), Vector3(x, lv - 2.3, z), 1)); if h.is_empty() or h.normal.y < 0.6: continue
				var y: float = h.position.y; var dup := false; for k: int in at.get(Vector2i(i, j), []): dup = dup or absf(pts[k].y - y) < 0.4
				if dup: continue
				var slope: bool = h.normal.y < 0.98; var q := PhysicsShapeQueryParameters3D.new(); q.shape = cap; q.collision_mask = 1; q.transform.origin = Vector3(x, y + 0.475 + (0.26 if slope else 0.07), z); if not sp.intersect_shape(q, 1).is_empty(): continue
				at.get_or_add(Vector2i(i, j), []).append(pts.size()); pts.append(Vector3(x, y, z))
	var ln := []; var adj := []; adj.resize(pts.size()); for i in pts.size(): adj[i] = []
	for c0: Vector2i in at:
		for k: int in at[c0]:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
				for m: int in at.get(c0 + d, []):
					if absf(pts[k].y - pts[m].y) > (0.32 if d.x * d.y == 0 else 0.4): continue
					if d.x * d.y != 0 and not (at.get(c0 + Vector2i(d.x, 0), []).any(func(q: int) -> bool: return absf(pts[q].y - pts[k].y) < 0.35) and at.get(c0 + Vector2i(0, d.y), []).any(func(q: int) -> bool: return absf(pts[q].y - pts[k].y) < 0.35)): continue
					adj[k].append(m); adj[m].append(k)
	var seen := {}; var q := []; var s := 0; var bd := 1e9
	for i in pts.size(): if pts[i].distance_to(Vector3(0, 0, 7.6)) < bd: bd = pts[i].distance_to(Vector3(0, 0, 7.6)); s = i
	q.append(s); seen[s] = 0
	while q: var k: int = q.pop_back(); for m: int in adj[k]: if not m in seen: seen[m] = 0; q.append(m)
	var id := {}; var out := PackedFloat32Array(); var lk := PackedInt32Array(); var lv := {}
	for i in pts.size(): if i in seen: id[i] = id.size(); out.append_array([pts[i].x, pts[i].y, pts[i].z]); var r := snappedf(pts[i].y, 0.1); lv[r] = lv.get(r, 0) + 1
	for i in pts.size(): if i in seen: for m: int in adj[i]: if m > i and m in id: lk.append_array([id[i], id[m]])
	var f := FileAccess.open("res://art/manor_nav.dat", FileAccess.WRITE); f.store_32(id.size()); f.store_buffer(out.to_byte_array()); f.store_buffer(lk.to_byte_array()); f.close()
	print("ХОДЫ всего ", pts.size(), " связано ", id.size(), " уровни ", [-3.4, 0.0, 3.8, 7.2].map(func(v: float) -> int: return lv.get(snappedf(v, 0.1), 0)))
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/manor.json"))
	for k: String in info.stations: _chk("место " + k, info.stations[k].pos, pts, id)
	for h: Dictionary in info.hides: _chk("шкаф", [h.p[0] + sin(h.yaw) * 1.15, h.p[1], h.p[2] + cos(h.yaw) * 1.15], pts, id)
	for l: Dictionary in info.leaves: _chk("дверь " + l.id, l.p, pts, id)
	for l: Dictionary in info.spots: if l.k == "low": _chk("пол", l.p, pts, id)
	else: _chk("стол", l.p, pts, id, 1.45)
	quit()
func _chk(n: String, p: Array, pts: Array[Vector3], id: Dictionary, far := 0.45) -> void:
	var v := Vector3(p[0], p[1], p[2]); var b := 1e9; for i: int in id: var q := pts[i]; if absf(q.y - v.y) < 1.4: b = minf(b, Vector2(q.x - v.x, q.z - v.z).length())
	if b > far: print("  НЕ ДОЙТИ ", n, " ", v, " ", snappedf(b, 0.01))

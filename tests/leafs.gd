extends Node
func run() -> void:
	var m := ManorPlace.create(); add_child(m); await get_tree().process_frame; await get_tree().physics_frame; await get_tree().physics_frame
	var T := {"склеп": Vector3(-9, -3.4, -3.2), "погреб": Vector3(9.2, -3.4, 0.1), "тайная": m.at("toy"), "чердак": Vector3(5, 7.2, 0), "детская": m.at("dolls"), "спальня": Vector3(-8, 3.8, 7), "гостевая": Vector3(8, 3.8, 6), "ванная": Vector3(6, 3.8, -8), "кабинет": m.at("radio")}
	var say := func(t: String) -> void: print(t, " | ", T.keys().map(func(k: String) -> String: return "%s %d" % [k, m.nav.path(Vector3(0, 0, 6), T[k]).size()]))
	say.call("всё заперто")
	for z: Array in [["books"], ["crypt"], ["cellar"], ["master"], ["pic"], ["nursery"], ["u3"], ["u4"], ["secret"]]:
		m.nav.block(m.leaves[z[0]].p, 0.62, false); say.call("открыто " + z[0]); m.nav.block(m.leaves[z[0]].p, 0.62, true)
	for k: String in m.leaves: m.free_lock(k)
	say.call("всё открыто")
	var sp := m.get_world_3d().direct_space_state; var sh := CapsuleShape3D.new(); sh.radius = 0.31; sh.height = 1.05; var bad := {}; var n := 0
	for k: String in m.leaves: m.swing(k, true, true)
	await get_tree().physics_frame; await get_tree().physics_frame
	for i in m.nav.a.get_point_count():
		var q := m.nav.a.get_point_position(i); var x := PhysicsShapeQueryParameters3D.new(); x.shape = sh; x.transform.origin = q + Vector3(0, 0.60, 0); x.collision_mask = 1; var h := sp.intersect_shape(x, 1)
		if h: n += 1; bad.get_or_add(m.room_at(q) + " %d %d" % [q.x, q.z], []).append(h[0].collider.name)
	print("точек в стене ", n); print(bad.keys())
	get_tree().quit()

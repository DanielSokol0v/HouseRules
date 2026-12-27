extends Node
func run() -> void:
	var m := ManorPlace.create(); add_child(m); await get_tree().process_frame; await get_tree().physics_frame
	for k: String in m.leaves: m.free_lock(k)
	m.nav.block(m.leaves.crypt.p, 0.62, true); m.nav.block(m.leaves.cellar.p, 0.62, true)
	for t: Array in [[Vector3(-14, -1.5, -5.6), "лестница"], [Vector3(-14, -3.4, -8.6), "низ"], [Vector3(-13.4, -3.4, -9.1), "проём"], [Vector3(-12, -3.4, -9), "склеп"], [Vector3(-9, -3.4, -3), "круг"]]: print(t[1], " ", m.nav.a.get_point_position(m.nav.near(t[0])), " путь ", m.nav.path(Vector3(-13, 0, -2), t[0]).size())
	for t: Array in [[Vector3(14, -1.5, -5.6), "лестница"], [Vector3(14, -3.4, -8.6), "низ"], [Vector3(12, -3.4, -9), "погреб"]]: print(t[1], " ", m.nav.a.get_point_position(m.nav.near(t[0])), " путь ", m.nav.path(Vector3(13, 0, -2), t[0]).size())
	var o := {}; for i in m.nav.a.get_point_count(): var p := m.nav.a.get_point_position(i); if p.x < -11.5 and p.z < -7.8 and p.y < -2.9: o.get_or_add(snappedf(p.z, 0.1), []).append(snappedf(p.x, 0.1))
	for z in o: o[z].sort(); print(z, " ", o[z])
	var sp := m.get_world_3d().direct_space_state
	for y in [0.15, 0.5, 0.9, 1.4]: for z in [-9.4, -9.1, -8.8]: var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-14, -3.4 + y, z), Vector3(-10, -3.4 + y, z), 1)); print(y, " ", z, " ", h.get("position"))
	get_tree().quit()

extends Node
# -- cam_walls manor|camp [сколько] : камера со спины и из глаз в случайных местах, не вышла ли за стену
func run() -> void:
	var a := OS.get_cmdline_user_args(); var p: Place = {"manor": ManorPlace.create, "camp": CampPlace.create}[a[1]].call(); get_tree().root.add_child(p); var m := Player.make(1, "tiger", "Х"); m.mine = true; p.add_child(m); m.first = false; m.set_physics_process(true); var nav: Floors = p.nav
	for i in 20: await get_tree().physics_frame
	var n := int(a[2]) if a.size() > 2 else 400; var bad := 0; var near := 0; var pts: Array = []; var at := m.position; var rng := RandomNumberGenerator.new(); rng.seed = 5
	if a[1] == "manor": at = ManorPlace.v3(p.info.spawn)
	for i in n:
		var q := nav.some(at, 0.0, 60.0); if q == Vector3.INF or q == Vector3.ZERO: continue
		if a[1] == "manor" and i % 3 == 0: var s: Dictionary = p.spots[rng.randi() % p.spots.size()]; q = nav.some(s.p, 0.0, 4.0); if q == Vector3.INF: continue
		m.position = q + Vector3(0, 0.05, 0); m._net_pos = m.position; m.velocity = Vector3.ZERO; m.yaw = rng.randf_range(-PI, PI); m.pitch = rng.randf_range(-0.9, 0.5); m._zoom = 3.6; for f in 24: m.yaw += 0.05; await get_tree().physics_frame
		await get_tree().physics_frame; var c := m.cam; var o := c.global_position; var h := m.global_position + Vector3(0, 0.9, 0); var sp := p.get_world_3d().direct_space_state; var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(h, o, 1)); var e := false
		for x: float in [-1.0, 1.0]: for y: float in [-1.0, 1.0]: var t := c.global_transform * Vector3(x * 0.055, y * 0.031, -0.045); e = e or not sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, t, 1)).is_empty()
		if hit: bad += 1; pts.append(m.position.snapped(Vector3.ONE * 0.1))
		if e: near += 1
	print("КАМЕРА ", a[1], " проб ", n, " за стеной ", bad, " срез у стены ", near, " ", pts.slice(0, 8))

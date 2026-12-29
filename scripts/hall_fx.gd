class_name HallFx extends Node3D
# живой воздух холла: огонь с искрами, лучи из окон, пыль, туман у пола, паутина, молнии с громом
var hall: Hall
var storm := true
var _flash := 0.0
var _next := 7.0
var _fire: OmniLight3D
var _t := 0.0
var _spook := 9.0
var _beds: Array[AudioStreamPlayer] = []
func _quad(sz: Vector2, m: Material, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var o := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = sz; o.mesh = q; o.material_override = m; o.position = at; o.rotation = rot; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); return o
func _ready() -> void:
	(Kit.mat("window") as ShaderMaterial).set_shader_parameter("noise", Gfx.noise())
	for f: Array in hall.info.fires:   # камин: три слоя пламени, искры, живой свет на персонажах
		var p := Vector3(f[0], 0.0, f[2])
		for i in 3: _quad(Vector2([1.25, 1.05, 0.8][i], [1.05, 0.9, 0.7][i]), Gfx.mat("fire", {"seed": i * 0.37, "gain": [0.8, 0.8, 0.9][i]}), p + Vector3(-0.12 + 0.09 * i, 0.14 + [0.52, 0.45, 0.35][i], [0.0, 0.12, -0.10][i]), Vector3(0, PI / 2, 0))
		var s := Gfx.sparks(26, 1.9, Vector3(0.1, 0.05, 0.4), Vector3(0.25, 1, 0), 1.0, 0.028, Color(1.0, 0.55, 0.15) * 3.0, Vector3(0.12, 0.5, 0)); s.position = p + Vector3(0, 0.35, 0); add_child(s)
		_fire = OmniLight3D.new(); _fire.light_color = Color("ff8a3a"); _fire.omni_range = 7.0; _fire.light_cull_mask = 2; _fire.position = p + Vector3(0.7, 0.8, 0); add_child(_fire)
	for w: Array in hall.info.windows:   # лучи: две скрещённые полосы от окна к полу
		var at := Vector3(w[0], w[1], w[2]); var n := Vector3(sin(w[3]), 0, cos(w[3])); var dir := (n + Vector3(0, -0.62, 0)).normalized(); var side := Vector3.UP.cross(n).normalized(); var len := minf(9.5, (at.y - 0.1) / 0.62 * 1.18)
		for k in 2:
			var sd := side if k == 0 else dir.cross(side).normalized(); var wd: float = w[4] if k == 0 else w[5] * 0.62; var m := ImmediateMesh.new(); m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			for q: Array in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]: m.surface_set_uv(Vector2(q[0] * 0.5 + 0.5, q[1])); m.surface_add_vertex(at + dir * len * q[1] + sd * q[0] * wd * 0.5 * (1.0 + 0.55 * q[1]))
			m.surface_end(); var o := MeshInstance3D.new(); o.mesh = m; o.material_override = Gfx.mat("shaft"); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o)
	var dust := Gfx.sparks(420, 14.0, Vector3(9.5, 4.2, 13.0), Vector3(1, 0.2, 0.4), 0.10, 0.022, Color(1.0, 0.82, 0.55, 0.55)); dust.position = Vector3(0, 4.4, 0); add_child(dust)
	var wisp := Gfx.sparks(26, 9.0, Vector3(9.0, 1.2, 12.0), Vector3.UP, 0.25, 0.075, Color(0.35, 1.0, 0.62, 0.8) * 1.5); wisp.position = Vector3(0, 1.3, 0); add_child(wisp)
	for i in (3 if Gfx.high else 1): _quad(Vector2(20, 28), Gfx.mat("mist", {"amount": 0.30}), Vector3(0, 0.10 + i * 0.13, 0), Vector3(-PI / 2, 0, 0))
	if has_node("/root/Snd"):   # звуковой фон: дождь, ветер, камин, часы
		var sn := get_node("/root/Snd")
		for q: Array in [["rain", -24.0], ["wind", -23.0]]: _beds.append(sn.bed(q[0], q[1], self))
		for f: Array in hall.info.fires: var h := Node3D.new(); h.position = Vector3(f[0], 0.6, f[2]); add_child(h); sn.at("fire", h, -4.0, 1.0, true).max_distance = 14.0
		var ck := Node3D.new(); ck.position = Vector3(9.6, 1.4, 12.6); add_child(ck); sn.at("clock", ck, -8.0, 1.0, true).max_distance = 11.0
	var c := 0   # паутина в углах: x, y, z, поворот, размер, вниз
	for q: Array in [[-9.95, 9.6, -13.9, 0.785, 2.0], [9.95, 9.6, -13.9, -0.785, 1.7], [-9.95, 4.15, -13.9, 0.785, 1.1], [9.95, 4.15, -13.9, -0.785, 1.3], [9.95, 9.6, 13.9, -2.356, 1.9], [-9.95, 9.6, 13.9, 2.356, 1.6], [-3.05, 4.1, -10.4, 0.6, 0.9], [9.7, 3.4, 11.6, -1.57, 0.8]]:
		var sg := 1.0 if q[0] < 0 else -1.0; var o := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var N := 6; var a0 := Vector3(q[0], q[1], q[2]); var zs := 1.0 if q[2] < 0 else -1.0; var ax := Vector3(sg, 0, zs).normalized() * float(q[4])
		for y in N + 1:
			for x in N + 1: var u := float(x) / N; var v := float(y) / N; st.set_uv(Vector2(u, v)); st.add_vertex(a0 + ax * u + Vector3(0, -v * float(q[4]), 0) + Vector3(sg, 0, zs) * 0.10 * sin(u * PI) * v)
		for y in N:
			for x in N:
				var k := y * (N + 1) + x
				for z in [k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1]: st.add_index(z)
		o.mesh = st.commit(); o.material_override = Gfx.mat("web", {"seed": float(c)}); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o); c += 1
	for d: Dictionary in hall.info.doors:   # из-под дверей сочится свет своего цвета
		var b := Basis(Vector3.UP, d.yaw); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_texture = Gfx.dot(); m.disable_fog = true; m.albedo_color = Color(d.color) * Color(1, 1, 1, 0.30)
		var o := _quad(Vector2(2.2, 1.9) * d.big, m, Vector3(d.pos[0], d.pos[1] + 0.035, d.pos[2]) + b * Vector3(0, 0, 0.35), Vector3(-PI / 2, d.yaw, 0)); o.name = "glow_" + d.id
		if Gfx.high: var g := Gfx.sparks(7, 3.5, Vector3(0.6, 0.1, 0.1) * d.big, Vector3.UP, 0.45, 0.035, Color(d.color) * 2.0); g.position = Vector3(d.pos[0], d.pos[1] + 0.25, d.pos[2]) + b * Vector3(0, 0, 0.28); g.rotation.y = d.yaw; add_child(g)
func hush(v: bool) -> void:   # пока компания в режиме, холл молчит: иначе его часы тикали бы и там
	for q in hall.find_children("*", "AudioStreamPlayer", true, false) + hall.find_children("*", "AudioStreamPlayer3D", true, false): q.stream_paused = v
func strike(far := 0.6) -> void:   # молния, гром приходит позже
	_flash = 1.0; await get_tree().create_timer(far).timeout
	if has_node("/root/Snd") and is_visible_in_tree(): get_node("/root/Snd").play("thunder", -9.0 - far * 5.0, randf_range(0.8, 1.05))
func _process(d: float) -> void:
	_t += d; if _fire: _fire.light_energy = 1.7 + 0.35 * sin(_t * 11.0) * sin(_t * 4.3) + 0.2 * sin(_t * 23.0)
	if storm:
		_next -= d
		if _next < 0.0: _next = randf_range(14.0, 34.0); strike(randf_range(0.3, 1.6))
	if storm and has_node("/root/Snd") and is_visible_in_tree():   # дом живёт: скрипы, шёпот, стук, капли
		_spook -= d
		if _spook < 0.0: _spook = randf_range(7.0, 18.0); var h := Node3D.new(); h.position = Vector3([-9.0, 9.0][randi() % 2], randf_range(1.0, 7.0), randf_range(-13.0, 12.0)); add_child(h); get_node("/root/Snd").at(["groan0", "groan1", "groan2", "whisper", "knock", "drip"][randi() % 6], h, randf_range(-7.0, -2.0), randf_range(0.85, 1.12)); get_tree().create_timer(8.0).timeout.connect(h.queue_free)
	_flash = maxf(0.0, _flash - d * 1.7); var f := _flash * _flash * (1.0 if fmod(_flash * 7.0, 1.0) > 0.35 else 0.15); f *= 1.0 - hall.deep; RenderingServer.global_shader_parameter_set("flash", f)
	for i in _beds.size(): if is_instance_valid(_beds[i]) and _t > 2.5: _beds[i].volume_db = lerpf([-24.0, -23.0][i], [-44.0, -19.0][i], hall.deep)
	hall.spark(f)

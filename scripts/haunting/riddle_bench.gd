class_name RiddleBench extends Bench
# вид загадок: крупные предметы на тёмном сукне под лампой
func r() -> Riddle: return g as Riddle
func part(s: String, p := Vector3.ZERO, to: Node3D = null) -> MeshInstance3D: var o := Kit.kart("c_r" + s); o.position = p; (to if to else _w).add_child(o); return o
func _ready() -> void:
	var bg := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(14, 9); bg.mesh = q; var m := StandardMaterial3D.new(); m.albedo_texture = load("res://art/tex/wood.res"); m.albedo_color = Color("4a3040"); m.uv1_scale = Vector3(4, 2.6, 1); m.roughness = 0.7; bg.material_override = m; bg.position.z = -0.95; _w.add_child(bg); _was["c"] = true   # Хохотун здесь не выглядывает
	match g.kind:
		"clock":
			part("clock", at(Vector2(380, 268))); for i in 12: var a := (i + 1) * TAU / 12.0; lab(["I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"][i], at(Vector2(380, 268)) + Vector3(sin(a) * 1.38, cos(a) * 1.38, 0.02), 30, Color("1c1420")).outline_size = 0
			n = [part("hour", at(Vector2(380, 268), 0.02)), part("minute", at(Vector2(380, 268), 0.02))]
		"piano":
			part("piano", at(Vector2(380, 255), -0.1)); for i in 8: n.append(part("keyw", at(Vector2(Riddle.key_x(i), 255)))); lab(Lore.NOTES[i].get_slice(" ", 0), Vector3(0, -0.92, 0.13), 20, Color("3a2030")).reparent(n[i], false); n[i].get_child(-1).outline_size = 0
			for i in [0, 1, 3, 4, 5]: part("keyb", at(Vector2(Riddle.key_x(i) + 33, 205)))
		"shelf":
			part("shelf", at(Vector2(380, 285), -0.1))
			for i in 5: var o := part("book", at(g.pcs[i].pos)); paint(o, [Color("b03a3a"), Color("c8962a"), Color("2f6aa8"), Color("3a8a55"), Color("8a4aa8")][i]); n.append(o); var l := lab(Lore.FAMILY[i][3], Vector3(0, 0, 0.27), 22, Color("3a2030")); l.rotation.z = PI / 2; l.outline_size = 0; l.reparent(o, false)
		"dinner", "dolls":
			part("table" if g.kind == "dinner" else "house", at(Vector2(380, 255 if g.kind == "dinner" else 270), -0.1))
			for p in g.pcs:
				var o := Node3D.new(); o.position = at(p.pos); _w.add_child(o); var a := Animal.make(Lore.FAMILY[p.id][1]); a.solo = true; a.scale = Vector3.ONE * (0.62 if g.kind == "dolls" else 0.72); a.position = Vector3(0, -0.42, 0.1); a.rotation.y = PI; a._t = randf() * 9.0; o.add_child(a); n.append(o)
		"radio":
			part("radio", at(Vector2(380, 260), -0.05)); n = [part("knob", at(Vector2(510, 372), 0.0))]
			for i in 6: var f := 88 + i * 4; lab(str(f), at(Vector2(_wx(f), 212), 0.04), 15, Color("3a2030")).outline_size = 0
			for i in 21: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.018, 0.22 if i % 4 == 1 else 0.11, 0.02); b.mesh = bm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color("3a2030"); b.material_override = mt; b.position = at(Vector2(_wx(87 + i), 185), 0.03); _w.add_child(b)
			var nd := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(0.05, 0.84, 0.03); nd.mesh = bx; var mr := StandardMaterial3D.new(); mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mr.albedo_color = Color(2.4, 0.4, 0.3); nd.material_override = mr; _w.add_child(nd); n.append(nd)
			var ey := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 0.13; sp.height = 0.26; ey.mesh = sp; var me := StandardMaterial3D.new(); me.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ey.material_override = me; ey.position = at(Vector2(380, 372), 0.05); _w.add_child(ey); n.append(ey)
		"safe":
			part("safe", at(Vector2(380, 250), -0.1))
			for i in 3:
				n.append(lab("0", at(Vector2(255 + i * 125, 195), 0.02), 92, Color("2a1c28"))); n[i].outline_size = 0
				for z in 2: var o := part("arrow", at(Vector2(255 + i * 125, 116 if z == 0 else 274), 0.08)); o.rotation.z = z * PI; ex.append(o)
	if g.kind in ["dinner", "dolls"]: key.light_energy = 14.0
static func _wx(f: float) -> float: return 372.0 + (f - 87.0) / 21.0 * 276.0
func _sync(d: float) -> void:
	var e := 1.0 - exp(-14.0 * d); var u := r()
	match g.kind:
		"clock": n[1].rotation.z = lerp_angle(n[1].rotation.z, -u.v[1] * TAU / 60.0, e); n[0].rotation.z = lerp_angle(n[0].rotation.z, -(u.v[0] + u.v[1] / 60.0) * TAU / 12.0, e)
		"piano": for i in 8: n[i].position.z = lerpf(n[i].position.z, -0.16 if i in g._flash else 0.0, e); n[i].rotation.x = lerpf(n[i].rotation.x, 0.05 if i in g._flash else 0.0, e)
		"shelf": for i in 5: put(n[i], g.pcs[i].pos if g.held != i else Vector2(g.pcs[i].pos.x, clampf(g.pcs[i].pos.y, 180, 300)), 0.6 if g.held == i else 0.0, d, 18.0)
		"dinner", "dolls":
			for i in 4:
				put(n[i], g.pcs[i].pos, 0.7 if g.held == i else 0.05, d, 20.0); var a: Animal = n[i].get_child(0); a.mood = "startle" if g.held == i else "cheer" if g.won else "sit" if g.kind == "dinner" and u.at_[i] >= 0 else "idle"
		"radio":
			n[0].rotation.z = -(u.v[0] - 98.0) / 1.6; n[1].position = at(Vector2(_wx(u.v[0]), 188), 0.05); (n[2].material_override as StandardMaterial3D).albedo_color = Color(0.25, 0.06, 0.05).lerp(Color(0.5, 2.6, 1.0), u.hum)
		"safe":
			for i in 3: n[i].text = str(u.v[i])

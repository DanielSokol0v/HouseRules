class_name Kit
# материалы дома по имени части модели
static var _m := {}
static var _defs: Dictionary
static func mat(n: String, mapped := false, baked := true, lm := "") -> Material:   # lm: чья карта света, пусто = холл
	var key := "%s%d%d%s" % [n, int(mapped), int(baked), lm]
	if key in _m: return _m[key]
	if _defs.is_empty(): _defs = JSON.parse_string(FileAccess.get_file_as_string("res://art/mats.json"))
	var d: Dictionary = _defs[n]; var m := ShaderMaterial.new(); var kind: String = d.get("kind", "")
	if kind == "flame": m.shader = load("res://shaders/flame.gdshader"); m.set_shader_parameter("gain", d.emit)
	elif kind == "glow": var g := StandardMaterial3D.new(); g.albedo_color = Color.BLACK; g.emission_enabled = true; g.emission = Color(d.color); g.emission_energy_multiplier = d.emit; g.disable_fog = true; g.disable_receive_shadows = true; _m[key] = g; return g
	elif kind == "glass": m.shader = load("res://shaders/glass.gdshader")
	elif kind == "lamp": m.shader = load("res://shaders/lamp.gdshader")
	elif kind == "pane": m.shader = load("res://shaders/pane.gdshader")
	elif kind == "window": m.shader = load("res://shaders/window.gdshader")
	else:
		m.shader = load("res://shaders/house.gdshader")
		m.set_shader_parameter("tex", load("res://art/tex/%s.res" % d.tex))
		m.set_shader_parameter("nrm", load("res://art/tex/%s_n.res" % d.tex))
		m.set_shader_parameter("orm", load("res://art/tex/%s_m.res" % d.tex))
		m.set_shader_parameter("tint", Color(d.get("color", "ffffff")))
		m.set_shader_parameter("rough", d.get("rough", 0.6))
		m.set_shader_parameter("metal", d.get("metal", 0.0))
		m.set_shader_parameter("bump", d.get("bump", 1.0))
		m.set_shader_parameter("grime", Gfx.noise()); m.set_shader_parameter("age", d.get("age", 1.0))
		m.set_shader_parameter("mapped", mapped)
		m.set_shader_parameter("baked", baked)
		m.set_shader_parameter("over", lm != "")
		if mapped: var q := lm + "_" if lm != "" else ""; m.set_shader_parameter("lm_warm", load("res://art/lm_%swarm.res" % q)); m.set_shader_parameter("lm_dark", load("res://art/lm_%sdark.res" % q))
	_m[key] = m; return m
static func model(n: String, mapped := false, baked := true, lm := "") -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.mesh = load("res://art/%s.res" % n); o.name = n
	for i in o.mesh.get_surface_count(): o.set_surface_override_material(i, mat(o.mesh.surface_get_name(i).get_slice("|", 1), mapped, baked, lm))
	return o

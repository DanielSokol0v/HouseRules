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
	elif kind == "jelly": var j := StandardMaterial3D.new(); j.albedo_color = Color(d.color); j.roughness = 0.22; j.metallic_specular = 0.7; j.rim_enabled = true; j.rim = 0.7; j.rim_tint = 0.4; j.emission_enabled = true; j.emission = Color(d.color); j.emission_energy_multiplier = d.emit; _m[key] = j; return j   # глянцевое и чуть светится
	elif kind == "phantom": return kart_mat(n)
	elif kind == "fire":
		m.shader = load("res://shaders/tongue.gdshader"); m.set_shader_parameter("noise", Gfx.noise()); m.set_shader_parameter("gain", d.emit); if n == "fireb": m.set_shader_parameter("core", Color("d8f4ff")); m.set_shader_parameter("body", Color("2a86ff")); m.set_shader_parameter("rim", Color("0a22d8"))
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
static func kart(n: String) -> MeshInstance3D:   # деталь машины: лак, запечённые тени, качание
	if n.begins_with("c_i_"): n = n.substr(2)
	var o := MeshInstance3D.new(); o.mesh = load("res://art/%s.res" % n); o.name = n
	if n.begins_with("i_"): o.material_override = plush(n); return o   # лепная вещь
	for i in o.mesh.get_surface_count(): o.set_surface_override_material(i, kart_mat(o.mesh.surface_get_name(i).get_slice("|", 1)))
	return o
static func phantom(c: Color, gain := 1.0, tex := "res://art/tex/wood.res", key := "phantom#g") -> ShaderMaterial:
	if key in _m: return _m[key]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/phantom.gdshader"); m.set_shader_parameter("tint", c); m.set_shader_parameter("gain", gain); m.set_shader_parameter("tex", load(tex)); m.set_shader_parameter("grime", Gfx.noise()); _m[key] = m; return m
static func plush(n: String) -> ShaderMaterial:   # запечённая лепка: art/skins/<имя>
	if n in _m: return _m[n]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/plush.gdshader"); for q: Array in [["tex", ""], ["nrm", "_n"], ["orm", "_m"]]: m.set_shader_parameter(q[0], load("res://art/skins/%s%s.res" % [n, q[1]]))
	_m[n] = m; return m
static var _env := {}
static func surround(a: Color, b: Color, moon: Vector3) -> void:   # что отражают лаковые вещи на этой карте
	_env = {"sky_a": a, "sky_b": b, "moon": moon}; for k: String in _m: if "#" in k and _m[k] is ShaderMaterial: for q: String in _env: _m[k].set_shader_parameter(q, _env[q])
static func kart_mat(n: String, wind := false) -> Material:
	var key := n + ("#w" if wind else "#k"); if key in _m: return _m[key]
	if _defs.is_empty(): _defs = JSON.parse_string(FileAccess.get_file_as_string("res://art/mats.json"))
	var d: Dictionary = _defs[n]; var kind: String = d.get("kind", ""); if kind in ["glass", "fire"]: return mat(n, false, false)
	if kind == "phantom": return phantom(Color(d.color), d.emit, "res://art/tex/%s.res" % d.tex, key)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/kart.gdshader"); var c := Color(d.get("avg" if kind == "flame" else "color", "ffffff")); var en: bool = d.tex == "enamel"
	for q: Array in [["tex", ""], ["nrm", "_n"], ["orm", "_m"]]: m.set_shader_parameter(q[0], load("res://art/tex/%s%s.res" % [d.tex, q[1]]))
	for q: Array in [["tint", c], ["rough", d.get("rough", 0.6)], ["metal", d.get("metal", 0.0)], ["bump", d.get("bump", 1.0)], ["grime", Gfx.noise()], ["age", d.get("age", 0.4)], ["blink", float(d.get("blink", 0.0))]]: m.set_shader_parameter(q[0], q[1])
	m.set_shader_parameter("coat", 1.0 if en and float(d.get("rough", 0.6)) < 0.45 and float(d.get("metal", 0.0)) < 0.5 and kind == "" else 0.35 if d.tex in ["wood", "woodlight"] and kind == "" else 0.0)
	m.set_shader_parameter("emit", float(d.get("emit", 0.0)) if kind in ["glow", "flame"] else 1.6 if kind == "lamp" else 0.0); m.set_shader_parameter("soul", float(d.get("emit", 0.0)) if kind == "soul" else 0.0); m.set_shader_parameter("wind", float(wind)); m.set_shader_parameter("melon", 2.0 if n == "flesh" else float(n == "melon")); for q: String in _env: m.set_shader_parameter(q, _env[q])
	_m[key] = m; return m
static func tact_mat(n: String) -> Material:   # карты «ТАКТИКИ»: свет в вершинах
	var key := n + "@t"; if key in _m: return _m[key]
	if _defs.is_empty(): _defs = JSON.parse_string(FileAccess.get_file_as_string("res://art/mats.json"))
	var d: Dictionary = _defs[n]; var m := ShaderMaterial.new(); m.shader = load("res://shaders/tact.gdshader"); _m[key] = m
	for q: Array in [["tex", ""], ["nrm", "_n"], ["orm", "_m"]]: m.set_shader_parameter(q[0], load("res://art/tex/%s%s.res" % [d.tex, q[1]]))
	for q: Array in [["tint", Color(d.get("color", "ffffff"))], ["rough", d.get("rough", 0.6)], ["metal", d.get("metal", 0.0)], ["bump", d.get("bump", 1.0)], ["age", d.get("age", 0.4)], ["emit", float(d.get("emit", 0.0)) if d.get("kind", "") != "" else 0.0], ["grime", Gfx.noise()]]: m.set_shader_parameter(q[0], q[1])
	return m
static func tact_air(a: Color, b: Color, dust: Color, dusty: float, wind: float) -> void: for k: String in _m: if k.ends_with("@t"): for q: Array in [["sky_a", a], ["sky_b", b], ["dust", dust], ["dusty", dusty], ["wind", wind]]: _m[k].set_shader_parameter(q[0], q[1])
static func model(n: String, mapped := false, baked := true, lm := "") -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.mesh = load("res://art/%s.res" % n); o.name = n
	for i in o.mesh.get_surface_count(): o.set_surface_override_material(i, mat(o.mesh.surface_get_name(i).get_slice("|", 1), mapped, baked, lm))
	return o

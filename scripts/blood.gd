class_name Blood extends MeshInstance3D
# надпись кровью. Буквы рисуются один раз в картинку, потом ложатся на стену проекцией
static var _ink := {}
var show := 1.0: set = _set_show
func _set_show(v: float) -> void: show = v; if material_override: (material_override as ShaderMaterial).set_shader_parameter("show", v)
static func put(under: Node3D, text: String, at: Transform3D, size: Vector2, glow := 0.0, depth := 0.44) -> Blood:   # -Z уходит в стену
	var b := Blood.new(); var m := BoxMesh.new(); m.size = Vector3(size.x, size.y, depth); b.mesh = m; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.transform = at; b.visible = false; under.add_child(b); b._fill(text, size, depth, glow); return b
func _fill(text: String, size: Vector2, depth: float, glow: float) -> void:
	var t: Texture2D = await ink(text, size.x / size.y, get_tree()); if not is_instance_valid(self) or t == null: return
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/blood.gdshader"); m.render_priority = 3; m.set_shader_parameter("ink", t); m.set_shader_parameter("size", Vector3(size.x, size.y, depth)); m.set_shader_parameter("glow", glow); m.set_shader_parameter("show", show); material_override = m; visible = true
static func ink(text: String, ratio: float, tree: SceneTree) -> Texture2D:
	var key := "%s %.2f" % [text, ratio]; if key in _ink: return _ink[key]
	if DisplayServer.get_name() == "headless": return null
	var H := 512 if ratio < 2.6 else 320; var W := int(H * ratio); var v := SubViewport.new(); v.size = Vector2i(W, H); v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; v.gui_disable_input = true
	var g := RandomNumberGenerator.new(); g.seed = hash(text); var f := FontVariation.new(); f.base_font = UI.bold(900); f.variation_embolden = 0.55
	var words := text.split(" "); var lines: Array = []; var z := 0; var wd := func(s: String, q: int) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, q).x * 1.06
	for q in range(int(H * 0.62), 24, -6):   # самый крупный размер, при котором всё помещается
		lines = [""]; z = q
		for w: String in words: if lines[-1] == "": lines[-1] = w
		elif wd.call(lines[-1] + " " + w, q) < W * 0.9: lines[-1] += " " + w
		else: lines.append(w)
		if lines.size() * q * 1.06 < H * 0.72 and lines.all(func(s: String) -> bool: return wd.call(s, q) < W * 0.9): break
	var y := H * 0.45 - lines.size() * z * 0.53
	for s: String in lines:
		var x: float = W / 2.0 - wd.call(s, z) / 2.0
		for ch in s:
			var l := Label.new(); l.text = ch; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", int(z * g.randf_range(0.94, 1.10))); l.add_theme_color_override("font_color", Color.WHITE); l.position = Vector2(x, y + g.randf_range(-0.045, 0.045) * z - z * 0.10); l.rotation = g.randf_range(-0.09, 0.09); l.scale = Vector2(1.0, g.randf_range(1.0, 1.16)); v.add_child(l); x += wd.call(ch, z)
		y += z * 1.06
	var v2 := SubViewport.new(); v2.size = v.size; v2.transparent_bg = true; v2.render_target_update_mode = SubViewport.UPDATE_DISABLED; var c := ColorRect.new(); c.size = Vector2(v.size); var m := ShaderMaterial.new(); m.shader = load("res://shaders/blood_ink.gdshader"); m.set_shader_parameter("src", v.get_texture()); m.set_shader_parameter("ratio", ratio); m.set_shader_parameter("seed", float(g.randi() % 50)); c.material = m; v2.add_child(c); tree.root.add_child(v); tree.root.add_child(v2)
	await RenderingServer.frame_post_draw; await tree.process_frame; v2.render_target_update_mode = SubViewport.UPDATE_ONCE; await RenderingServer.frame_post_draw; await tree.process_frame
	var im := v2.get_texture().get_image(); v.queue_free(); v2.queue_free(); if im == null: return null
	im.generate_mipmaps(); var t := ImageTexture.create_from_image(im); _ink[key] = t; return t

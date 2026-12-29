class_name Hair extends MeshInstance3D
# волосы с физикой: ведущие пряди считаются здесь (инерция, вес, столкновение с головой), а сотни волосков вокруг них рисует видеокарта
const N := 8
var rest: Array[PackedVector3Array] = []     # форма покоя в системе головы
var head := Transform3D()                    # голова в системе этого узла
var hit_c := Vector3(0, 0.19, -0.01)         # голова: эллипсоид в системе кости
var hit_r := Vector3(0.186, 0.235, 0.200)
var gust := 0.25
var stiff := 3.2                            # как крепко концы держат форму
var _p: Array[PackedVector3Array] = []
var _o: Array[PackedVector3Array] = []
var _img: Image
var _tex: ImageTexture
var _t := 0.0
var _fresh := true
static var _mesh := {}
static func weave(guides: int, per: int) -> ArrayMesh:
	var key := Vector2i(guides, per); if key in _mesh: return _mesh[key]
	var g := RandomNumberGenerator.new(); g.seed = 7; var v := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var S := 9
	for q in guides:
		for s in per:
			var a := g.randf() * TAU; var r := sqrt(g.randf()); var col := Color(cos(a) * r * 0.5 + 0.5, 0.5, sin(a) * r * 0.5 + 0.5, g.randf()); var rn := g.randf(); var b := v.size()
			for i in S + 1: for k in 2: v.append(Vector3(0, 1, 0)); u.append(Vector2(k, float(i) / S)); w.append(Vector2(q, rn)); c.append(col)
			for i in S: var m := b + i * 2; ix.append_array([m, m + 1, m + 2, m + 1, m + 3, m + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_TEX_UV2] = w; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = ix; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE * 0); _mesh[key] = o; return o
static func locks(guides: int, per: int) -> ArrayMesh:   # клочья: у каждой ведущей пряди per жгутов разной длины
	var key := Vector3i(guides, per, 1); if key in _mesh: return _mesh[key]
	var g := RandomNumberGenerator.new(); g.seed = 11; var v := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var S := 12; var R := 8
	for q in guides:
		for s in per:
			var col := Color(0.5, 1.0, 0.5) if s == 0 else Color(g.randf(), g.randf() * 0.75, g.randf()); var rn := g.randf(); var b := v.size()
			for i in S + 1: for k in R + 1: v.append(Vector3(0, 1, 0)); u.append(Vector2(float(k) / R, float(i) / S)); w.append(Vector2(q, rn)); c.append(col)
			for i in S: for k in R: var m := b + i * (R + 1) + k; ix.append_array([m, m + R + 1, m + 1, m + 1, m + R + 1, m + R + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = v; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_TEX_UV2] = w; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = ix; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); _mesh[key] = o; return o
func setup(r: Array[PackedVector3Array], per := 24, clump := false) -> void:
	rest = r; mesh = locks(r.size(), per) if clump else weave(r.size(), per); cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-1.2, -0.6, -1.2), Vector3(2.4, 2.8, 2.4)); _img = Image.create(N, r.size(), false, Image.FORMAT_RGBAF); _tex = ImageTexture.create_from_image(_img)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/clump.gdshader" if clump else "res://shaders/hair.gdshader"); m.set_shader_parameter("pts", _tex); if clump: m.set_shader_parameter("noise", Gfx.noise())
	material_override = m
	for q in r: _p.append(q.duplicate()); _o.append(q.duplicate())
func fade(v: float) -> void: (material_override as ShaderMaterial).set_shader_parameter("show", v)
func _process(d: float) -> void:
	if not is_visible_in_tree(): _fresh = true; return
	_t += d; d = clampf(d, 0.004, 0.033); var g := global_transform; var sc := g.basis.get_scale().x; var H := g * head; var inv := g.affine_inverse(); var hi := H.affine_inverse(); var dt2 := d * d; var damp := exp(-3.2 * d); var wind := Vector3(sin(_t * 1.3), 0.25 * sin(_t * 2.1), cos(_t * 0.9)) * gust * sc * 3.0
	for q in rest.size():
		var r := rest[q]; var p := _p[q]; var o := _o[q]
		if _fresh: for i in N: p[i] = H * r[i]; o[i] = p[i]
		p[0] = H * r[0]; o[0] = p[0]; p[1] = H * r[1]; o[1] = p[1]
		for i in range(2, N):
			var f := float(i) / (N - 1); var v := (p[i] - o[i]) * damp; if v.length() > 0.35 * sc: v = v.normalized() * 0.35 * sc
			o[i] = p[i]; p[i] += v + (Vector3(0, -6.5 * sc, 0) + wind * (0.4 + 0.6 * sin(_t * 3.1 + q * 1.7 + f * 3.0))) * dt2; p[i] = p[i].lerp(H * r[i], 1.0 - exp(-lerpf(34.0, stiff, sqrt(f)) * d))
		for it in 2:
			for i in range(2, N):
				var L := r[i].distance_to(r[i - 1]) * sc; var e := p[i] - p[i - 1]; var l := e.length(); if l > 0.0001: p[i] = p[i - 1] + e * (L / l)
				var h := (hi * p[i] - hit_c) / hit_r; var hl := h.length(); if hl < 1.0 and hl > 0.001: p[i] = H * (h / hl * hit_r + hit_c)
		_p[q] = p; _o[q] = o
		for i in N: var z := inv * p[i]; _img.set_pixel(i, q, Color(z.x, z.y, z.z))
	_fresh = false; _tex.update(_img)

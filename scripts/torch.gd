class_name Torch extends Node3D
# фонарик: у себя луч с тенями и качающийся корпус в кадре, у других луч попроще из лапы
var mine := false
var lit := false: set = _set_lit
var _l: SpotLight3D
var _b: Node3D
var _g: OmniLight3D
var _t := 0.0
var dip := 0.0               # 0..1 садится: рядом что-то не так
var _lag := Vector2.ZERO
static func shape() -> Node3D:
	var n := Node3D.new(); var m := StandardMaterial3D.new(); m.albedo_color = Color("2a2c38"); m.metallic = 0.7; m.roughness = 0.35; var g := StandardMaterial3D.new(); g.albedo_color = Color("d8a040"); g.metallic = 0.8; g.roughness = 0.3; var w := StandardMaterial3D.new(); w.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; w.albedo_color = Color(2.2, 2.0, 1.5)
	for q: Array in [[0.020, 0.020, 0.15, 0.0, m], [0.023, 0.023, 0.014, 0.05, g], [0.034, 0.021, 0.05, -0.095, m], [0.036, 0.036, 0.012, -0.122, g], [0.031, 0.031, 0.004, -0.128, w]]:
		var c := CylinderMesh.new(); c.top_radius = q[0]; c.bottom_radius = q[1]; c.height = q[2]; c.radial_segments = 20; c.rings = 1; var o := MeshInstance3D.new(); o.mesh = c; o.material_override = q[4]; o.rotation.x = -PI / 2; o.position.z = q[3]; o.layers = 2; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(o)
	return n
func _ready() -> void:
	_b = shape(); add_child(_b); _l = SpotLight3D.new(); _l.light_color = Color("ffe9c4"); _l.spot_range = 19.0 if mine else 12.0; _l.spot_angle = 33.0; _l.spot_angle_attenuation = 0.75; _l.spot_attenuation = 0.75; _l.light_energy = 30.0 if mine else 16.0; _l.light_volumetric_fog_energy = 0.30 if mine else 0.6; _l.shadow_enabled = mine and Gfx.high; _l.shadow_blur = 1.4; _l.shadow_bias = 0.04; _l.position = Vector3(-0.12, 0.10, 0.34) if mine else Vector3(0, 0, -0.14); add_child(_l)
	if mine: _b.scale = Vector3.ONE * 1.5; _g = OmniLight3D.new(); _g.light_color = Color("ffdcb0"); _g.light_energy = 0.55; _g.omni_range = 3.2; _g.light_volumetric_fog_energy = 0.0; _g.position = Vector3(-0.27, 0.2, 0.2); add_child(_g)   # отсвет от стен вокруг
	if mine and Gfx.high: _l.light_projector = _spot()
	if not mine: _l.distance_fade_enabled = true; _l.distance_fade_begin = 24.0; _l.distance_fade_length = 5.0
	_set_lit(lit)
static var _sp: Texture2D
static func _spot() -> Texture2D:   # пятно с кольцами, как у настоящего старого фонарика
	if _sp: return _sp
	var im := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128: var r := Vector2(x - 63.5, y - 63.5).length() / 63.5; var v := clampf((1.0 - smoothstep(0.82, 0.98, r)) * (0.42 + 0.58 * exp(-r * r * 7.0) + 0.10 * sin(r * 21.0)), 0.0, 1.0); im.set_pixel(x, y, Color(v, v * lerpf(1.0, 0.92, r), v * lerpf(1.0, 0.8, r)))
	im.generate_mipmaps(); _sp = ImageTexture.create_from_image(im); return _sp
func _set_lit(v: bool) -> void:
	lit = v
	if _l: _l.visible = v; _b.visible = v
	if _g: _g.visible = v
func sway(d: float, look: Vector2, step: float, sp: float) -> void:   # лапа чуть отстаёт от взгляда
	_t += d; if mine: _l.light_energy = 30.0 * (1.0 - 0.85 * dip); dip = move_toward(dip, 0.0, d * 3.0)
	_lag.x = lerp_angle(_lag.x, look.x, 1.0 - exp(-12.0 * d)); _lag.y = lerpf(_lag.y, look.y, 1.0 - exp(-12.0 * d)); var g := Vector2(clampf(wrapf(look.x - _lag.x, -PI, PI), -0.35, 0.35), clampf(look.y - _lag.y, -0.35, 0.35))
	var k := clampf(sp / 5.0, 0.0, 1.0); position = Vector3(0.31 + sin(step) * 0.012 * k, -0.27 + absf(cos(step)) * 0.014 * k + sin(_t * 1.6) * 0.002, -0.42); rotation = Vector3(0.045 - g.y * 0.8 + sin(_t * 1.1) * 0.004, 0.055 - g.x * 0.8, 0)

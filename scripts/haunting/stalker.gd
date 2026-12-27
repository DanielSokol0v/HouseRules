class_name Stalker extends Animal
# Наблюдатель: своя модель, походка рывками, размытый силуэт. Умеет таять и сутулиться в дверях
const FINGL := 18
const FINGR := 19
const HANDL := 16
const HANDR := 17
const TOEL := 20
const TOER := 21
const NECK := 4
var act := "stand"           # stand walk search hunt grab scream crouch
var stoop := 0.0             # 0..1 под притолокой
var fade := 1.0              # 1 плотный, 0 растаял
var rage := 0.0
var figure := false          # только силуэт: без света глаз и звука
var _at := 0.0
var _tick := 0.0
var _p: Array[Vector3] = []
var _eye: StandardMaterial3D
var _aura: ShaderMaterial
var _smoke: GPUParticles3D
var _lamp: OmniLight3D
var _ho := Vector3.ZERO
static var _bn: Array
func _ready() -> void:
	if _bn.is_empty(): _bn = JSON.parse_string(FileAccess.get_file_as_string("res://art/bones_stalker.json"))
	kind = "stalker"; skel = Skeleton3D.new(); add_child(skel); var at: Array[Vector3] = []
	for i in _bn.size():
		var b: Dictionary = _bn[i]; skel.add_bone(b.name); at.append(Vector3(b.at[0], b.at[1], b.at[2])); var par := -1
		if b.parent != null: par = skel.find_bone(b.parent); skel.set_bone_parent(i, par)
		skel.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[par] if par >= 0 else Vector3.ZERO))); _pose.append(Vector3.ZERO); _p.append(Vector3.ZERO)
	skel.reset_bone_poses(); mesh = MeshInstance3D.new(); mesh.mesh = load("res://art/stalker.res"); skel.add_child(mesh); mesh.skeleton = NodePath(".."); var sk := Skin.new(); for i in _bn.size(): sk.add_bind(i, Transform3D(Basis(), -at[i]))
	mesh.skin = sk; mesh.custom_aabb = AABB(Vector3(-1.6, -0.3, -1.8), Vector3(3.2, 3.2, 3.4)); var m := ShaderMaterial.new(); _coat(m, "plush"); mesh.set_surface_override_material(0, m); mesh.layers = 2
	_eye = StandardMaterial3D.new(); _eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; _eye.albedo_color = Color(3.4, 3.6, 4.4); _eye.disable_fog = true; mesh.set_surface_override_material(1, _eye)
	_aura = ShaderMaterial.new(); _aura.shader = load("res://shaders/haze_skin.gdshader"); _aura.set_shader_parameter("noise", Gfx.noise()); mesh.material_overlay = _aura
	_smoke = Gfx.sparks(26 if Gfx.high else 12, 2.4, Vector3(0.22, 0.3, 0.2), Vector3(0, 0.25, 0), 0.12, 0.55, Color(0.02, 0.018, 0.035, 0.5)); _smoke.position.y = 0.45; _smoke.local_coords = false; var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_texture = Gfx.dot(); sm.albedo_color = Color(0.015, 0.012, 0.03, 0.42); sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.vertex_color_use_as_albedo = false; _smoke.material_override = sm; add_child(_smoke)
	_lamp = OmniLight3D.new(); _lamp.light_color = Color("8fa8ff"); _lamp.light_energy = 0.0; _lamp.omni_range = 4.0; _lamp.position = Vector3(0, 2.2, -0.5); add_child(_lamp); _blob = MeshInstance3D.new(); var bq := QuadMesh.new(); bq.size = Vector2(1.2, 1.2); _blob.mesh = bq; _blob.rotation.x = -PI / 2; _blob.position.y = 0.02; _blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _blob.material_override = Gfx.mat("blob"); add_child(_blob); _t = randf() * 10.0
func go(a: String) -> void: if act != a: act = a; _at = 0.0
func head_height() -> float: return 2.2
func _process(d: float) -> void:
	_t += d; _at += d; _tick -= d; var mv := clampf(speed / 1.2, 0.0, 1.0); var run := 1.0 if act == "hunt" else 0.0; var was := _step
	if speed > 0.1: _step += d * PI * speed / lerpf(1.25, 1.95, run)
	if signf(sin(was)) != signf(sin(_step)): stepped.emit()
	if _tick <= 0.0: _tick = lerpf(0.105, 0.055, run) * randf_range(0.7, 1.35); _aim(mv, run)   # поза меняется рывками, а не плавно
	var k := 1.0 - exp(-lerpf(26.0, 34.0, run) * d); for i in _bn.size(): _pose[i] = _pose[i].lerp(_p[i], k); skel.set_bone_pose_rotation(i, Basis.from_euler(_pose[i]).get_rotation_quaternion())
	_off = _off.lerp(_ho, k); skel.set_bone_pose_position(HIPS, skel.get_bone_rest(HIPS).origin + _off); mesh.transparency = clampf(1.0 - fade, 0.0, 1.0); visible = fade > 0.01; _aura.set_shader_parameter("power", fade * (1.0 + 0.5 * rage)); _aura.set_shader_parameter("thick", 0.055 + 0.05 * (1.0 - fade) + 0.03 * rage); _smoke.amount_ratio = clampf(fade * 1.2, 0.0, 1.0); _blob.visible = fade > 0.6
	_eye.albedo_color = (Color(3.4, 3.6, 4.4).lerp(Color(6.0, 0.9, 0.5), rage)) * (0.75 + 0.25 * sin(_t * 9.0) * sin(_t * 3.7)) * fade; _lamp.light_color = Color("8fa8ff").lerp(Color("ff4a30"), rage); _lamp.light_energy = 0.0 if figure else (0.35 + 1.1 * rage) * fade
func _aim(mv: float, run: float) -> void:
	var p: Array[Vector3] = []; p.resize(_bn.size()); p.fill(Vector3.ZERO); var off := Vector3.ZERO; var br := sin(_t * 1.1); var tw := func(q: float) -> float: return randf_range(-q, q)
	p[SPINE] = Vector3(-0.10 + br * 0.02, 0, 0.03); p[NECK].x = 0.05; p[HEAD] = Vector3(look.y * 0.7 + 0.06, clampf(look.x, -1.5, 1.5), 0.10 + 0.20 * sin(_t * 0.31) + tw.call(0.03)); p[ARML] = Vector3(0.05, 0, -0.02); p[ARMR] = Vector3(0.03, 0, 0.02); p[FOREL].x = 0.16; p[FORER].x = 0.20; p[FINGL].z = 0.12 + tw.call(0.16); p[FINGR].z = -0.12 + tw.call(0.16); p[HANDL].x = tw.call(0.08); p[HANDR].x = tw.call(0.08); p[TAIL1].x = 0.03 * br
	if mv > 0.05:
		var s := sin(_step); var c := cos(_step); var a := lerpf(0.36, 0.78, run) * mv
		p[LEGL].x = s * a + 0.10; p[LEGR].x = -s * a + 0.10; p[FOOTL].x = -(maxf(0.0, c) * lerpf(0.85, 1.5, run) + 0.16) * mv; p[FOOTR].x = -(maxf(0.0, -c) * lerpf(0.85, 1.5, run) + 0.16) * mv; p[TOEL].x = -(p[LEGL].x + p[FOOTL].x) * 0.6; p[TOER].x = -(p[LEGR].x + p[FOOTR].x) * 0.6
		off = Vector3(-s * 0.05, -0.04 - absf(s) * 0.09, 0) * mv; p[HIPS] = Vector3(-0.06, s * 0.12, c * 0.07) * mv; p[SPINE] += Vector3(-0.12, -s * 0.18, -c * 0.16 + tw.call(0.05)) * mv; p[HEAD].x += 0.14 * mv; p[ARML].x += -s * a * 0.5; p[ARMR].x += s * a * 0.35; p[TAIL1].x = -0.22 * mv - 0.3 * run; p[TAIL2].x = -0.14 * mv + 0.1 * sin(_step * 2.0)
	match act:
		"hunt": p[SPINE].x = -0.62; p[NECK].x = 0.30; p[HEAD].x = 0.42; var s := sin(_step); p[ARML] = Vector3(1.75 + 0.30 * s, 0.15, -0.10); p[ARMR] = Vector3(1.60 - 0.30 * s, -0.15, 0.10); p[FOREL].x = 0.30 + tw.call(0.2); p[FORER].x = 0.40 + tw.call(0.2); p[FINGL].z = -0.35; p[FINGR].z = 0.35; p[HEAD].z = tw.call(0.22); off.y -= 0.05
		"search": p[HEAD].y = 1.25 * sin(_at * 1.5); p[SPINE].y = 0.45 * sin(_at * 1.5 - 0.5); p[SPINE].x = -0.28; p[ARMR] = Vector3(1.1, 0, 0.35); p[FORER].x = 0.7; p[HEAD].z = 0.35 * sin(_at * 0.9)
		"grab": var u := smoothstep(0.0, 0.16, _at); p[SPINE].x = lerpf(0.10, -0.75, u); p[ARML] = Vector3(lerpf(2.6, 1.5, u), 0.45 * u, 0.1); p[ARMR] = Vector3(lerpf(2.7, 1.4, u), -0.45 * u, -0.1); p[FOREL].x = 0.2; p[FORER].x = 0.2; p[HEAD].x = 0.5; p[FINGL].z = -0.7 * u; p[FINGR].z = 0.7 * u
		"scream": var u := smoothstep(0.0, 0.2, _at); p[SPINE].x = 0.22 * u; p[HEAD] = Vector3(0.55 * u, 0, tw.call(0.25)); p[ARML] = Vector3(0.3, 0.2, 0.95 * u + tw.call(0.06)); p[ARMR] = Vector3(0.3, -0.2, -0.95 * u + tw.call(0.06)); p[FOREL].x = 0.5; p[FORER].x = 0.5; p[FINGL].z = 0.6; p[FINGR].z = -0.6
		"wave": p[ARMR] = Vector3(0.2, 0, -1.9); p[FORER] = Vector3(0.0, 0, -0.5 + 0.35 * sin(_t * 1.7)); p[HEAD].z = 0.55
	if stoop > 0.0: var q := stoop; p[SPINE].x -= 0.50 * q; p[HEAD].x += 0.42 * q; off.y -= 0.16 * q; p[LEGL].x += 0.30 * q; p[LEGR].x += 0.30 * q; p[FOOTL].x -= 0.55 * q; p[FOOTR].x -= 0.55 * q; p[TOEL].x += 0.22 * q; p[TOER].x += 0.22 * q
	_p = p; _ho = off

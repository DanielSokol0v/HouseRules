class_name Mirror extends MeshInstance3D
# настоящее зеркало: вторая камера стоит за стеклом и смотрит сквозь него, ближняя граница её кадра и есть стекло
const GHOST := 16            # слой, который видно только в зеркалах
var size := Vector2(0.8, 1.5)
var live := false
var _vp: SubViewport
var _cam: Camera3D
var _m: ShaderMaterial
func _ready() -> void:
	var q := QuadMesh.new(); q.size = size; mesh = q; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _m = ShaderMaterial.new(); _m.shader = load("res://shaders/mirror.gdshader"); _m.set_shader_parameter("grime", Gfx.noise()); material_override = _m; visible = false
func follow(c: Camera3D) -> void:
	visible = live
	if not live:
		if _vp: _vp.queue_free(); _vp = null; _cam = null
		return
	if _vp == null:
		_vp = SubViewport.new(); var h := 720 if Gfx.high else 360; _vp.size = Vector2i(int(h * size.x / size.y), h); _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; _vp.positional_shadow_atlas_size = 1024; _vp.msaa_3d = Viewport.MSAA_2X if Gfx.high else Viewport.MSAA_DISABLED; add_child(_vp); _cam = Camera3D.new(); _cam.cull_mask = 0xFFFFF; _vp.add_child(_cam); _m.set_shader_parameter("tex", _vp.get_texture())
	var p := global_transform.affine_inverse() * c.global_position; var n := maxf(p.z, 0.06)
	_cam.global_transform = global_transform * Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(p.x, p.y, -n)); _cam.set_frustum(size.y, Vector2(p.x, -p.y), n, 30.0)
	if c.environment: _cam.environment = c.environment

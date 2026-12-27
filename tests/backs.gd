extends Node
# изнанка розовым: всё, что рисуется с одной стороны, а видно с другой. Включается словом backs у go.gd
var _m := ShaderMaterial.new()
var _done := {}
func _ready() -> void: _m.shader = Shader.new(); _m.shader.code = "shader_type spatial; render_mode unshaded, fog_disabled, cull_disabled; void fragment() { ALBEDO = FRONT_FACING ? vec3(0.0, 0.18, 0.05) : vec3(1.0, 0.0, 1.0); }"
func _one(m: Material) -> bool:
	if m is BaseMaterial3D: return m.cull_mode == BaseMaterial3D.CULL_BACK and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
	if m is ShaderMaterial and m.shader: var c: String = m.shader.code; return not "cull_disabled" in c and not "cull_front" in c and not "blend_add" in c and not "ALPHA" in c
	return false
func _process(_d: float) -> void:
	for q: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if q in _done or not (q is MeshInstance3D or q is MultiMeshInstance3D): continue
		_done[q] = true; var me: Mesh = q.mesh if q is MeshInstance3D else q.multimesh.mesh if q.multimesh else null; if me == null: continue
		if q is MeshInstance3D and q.material_override == null:
			for s in me.get_surface_count(): if _one(q.get_active_material(s)): q.set_surface_override_material(s, _m)
		elif _one(q.material_override if q.material_override else me.surface_get_material(0) if me.get_surface_count() else null): q.material_override = _m

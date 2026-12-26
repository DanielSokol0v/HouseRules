extends SceneTree
# упрощённые копии моделей для дали: движок сам берёт их, когда ошибка меньше точки экрана. godot -s tools/lod.gd [-- имена]; без имён все art/*.res
static func make(m: ArrayMesh) -> ArrayMesh:
	var im := ImporterMesh.new(); var any := false
	for i in m.get_blend_shape_count(): im.add_blend_shape(m.get_blend_shape_name(i))
	im.set_blend_shape_mode(m.blend_shape_mode)
	for i in m.get_surface_count():
		var d := RenderingServer.mesh_get_surface(m.get_rid(), i); if d.get("lods", []).size(): return null
		var a := m.surface_get_arrays(i); if m.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES: return null
		var n: int = (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3; any = any or n > 400
		if a[Mesh.ARRAY_INDEX] == null: return null
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, m.surface_get_blend_shape_arrays(i), {}, m.surface_get_material(i), m.surface_get_name(i), m.surface_get_format(i) & ~((1 << Mesh.ARRAY_FORMAT_CUSTOM_BASE) - 1))
	if not any: return null
	im.generate_lods(25.0, 60.0, []); var r := im.get_mesh(); r.custom_aabb = m.custom_aabb; r.resource_name = m.resource_name; return r
func _init() -> void:   # после pack_house и pack_animals
	var a := OS.get_cmdline_user_args(); var t0 := 0; var t1 := 0
	for f in DirAccess.get_files_at("res://art"):
		if not f.ends_with(".res") or (a and not f.get_basename() in a): continue
		var m := load("res://art/" + f) as ArrayMesh; if m == null: continue
		var r := make(m); if r == null: continue
		var full := 0; var low := 0
		for i in r.get_surface_count(): var d := RenderingServer.mesh_get_surface(r.get_rid(), i); full += d.index_count / 3; var l: Array = d.get("lods", []); low += (l[-1].index_data.size() / (2 if d.vertex_count <= 65535 else 4) / 3) if l else d.index_count / 3
		t0 += full; t1 += low; print(f, " ", full, " -> ", low, " уровней ", RenderingServer.mesh_get_surface(r.get_rid(), 0).get("lods", []).size()); ResourceSaver.save(r, "res://art/" + f, ResourceSaver.FLAG_COMPRESS)
	print("УПРОЩЕНО ", t0, " -> ", t1); quit()

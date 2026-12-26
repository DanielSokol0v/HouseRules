extends SceneTree
# art_src/<зверь>.bin -> art/<зверь>.res (ArrayMesh с костями)
func _init() -> void:
	for n: String in ["rat", "ox", "tiger", "rabbit", "dragon", "snake", "horse", "goat", "monkey", "rooster", "dog", "pig", "clown", "hand_open", "hand_grab", "horror"]:
		var f := FileAccess.open("res://art_src/%s.bin" % n, FileAccess.READ)
		if f == null: continue
		var m := ArrayMesh.new()
		for s in f.get_32():
			var part := f.get_buffer(8).get_string_from_ascii(); var nv := f.get_32(); var nt := f.get_32(); var a := []; a.resize(Mesh.ARRAY_MAX)
			var v3 := func() -> PackedVector3Array: return PackedVector3Array(f.get_buffer(nv * 12).to_vector3_array())
			a[Mesh.ARRAY_VERTEX] = v3.call(); a[Mesh.ARRAY_NORMAL] = v3.call(); a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array(); a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
			a[Mesh.ARRAY_BONES] = f.get_buffer(nv * 16).to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(nv * 16).to_float32_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(nt * 12).to_int32_array()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_name(m.get_surface_count() - 1, part)
		ResourceSaver.save(m, "res://art/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
	print("готово: звери"); quit()

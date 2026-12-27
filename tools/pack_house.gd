extends SceneTree
# art_src -> art: текстуры (сжатые, с мипами), карты света и модели дома. -- [tex] [lm] [имена моделей]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if "tex" in a:
		var jobs: Array[String] = []; var done: Array[Image] = []
		for f in DirAccess.get_files_at("res://art_src/tex"):
			if not f.begins_with("_"): jobs.append(f); done.append(null)
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void:
			var im := Image.load_from_file("res://art_src/tex/" + jobs[i]); var n := jobs[i].get_basename(); var nor := n.ends_with("_n"); im.generate_mipmaps(nor)
			im.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL if nor else Image.COMPRESS_SOURCE_GENERIC if n.ends_with("_m") else Image.COMPRESS_SOURCE_SRGB); done[i] = im, jobs.size()))
		for i in jobs.size(): ResourceSaver.save(ImageTexture.create_from_image(done[i]), "res://art/tex/%s.res" % jobs[i].get_basename())
	for q in a:
		if q != "lm" and not q.begins_with("lm_"): continue
		for md: String in ["warm", "dark"]:
			var m := md if q == "lm" else q.substr(3) + "_" + md
			var im := Image.load_from_file("res://art_src/lm_%s.exr" % m); im.clear_mipmaps(); im.convert(Image.FORMAT_RGBH); im.compress(Image.COMPRESS_BPTC); ResourceSaver.save(ImageTexture.create_from_image(im), "res://art/lm_%s.res" % m, ResourceSaver.FLAG_COMPRESS)
	for n in a:
		var f := FileAccess.open("res://art_src/%s.bin" % n, FileAccess.READ)
		if f == null: continue
		var m := ArrayMesh.new(); var hf := Mesh.ARRAY_CUSTOM_RGBA_HALF
		for s in f.get_32():
			var part := f.get_buffer(48).get_string_from_ascii(); var nv := f.get_32(); var nt := f.get_32(); var r := []; r.resize(Mesh.ARRAY_MAX)
			r[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array(); r[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array(); r[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array(); r[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array(); r[Mesh.ARRAY_CUSTOM0] = f.get_buffer(nv * 8); r[Mesh.ARRAY_CUSTOM1] = f.get_buffer(nv * 8); r[Mesh.ARRAY_INDEX] = f.get_buffer(nt * 12).to_int32_array()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r, [], {}, (hf << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (hf << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)); m.surface_set_name(m.get_surface_count() - 1, part)
		ResourceSaver.save(m, "res://art/%s.res" % n, ResourceSaver.FLAG_COMPRESS); print(n, " частей ", m.get_surface_count())
		var c := FileAccess.get_file_as_bytes("res://art_src/%s_col.bin" % n.replace("_room", "")) if n.ends_with("_room") else PackedByteArray()
		if c.size(): var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(c.to_vector3_array()); ResourceSaver.save(sh, "res://art/%s_col.res" % n.replace("_room", ""), ResourceSaver.FLAG_COMPRESS)
	print("готово: дом"); quit()

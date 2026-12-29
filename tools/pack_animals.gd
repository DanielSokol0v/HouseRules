extends SceneTree
# art_src/<имя>.bin -> art/<имя>.res (модель с костями и формами рта), art_src/skins -> art/skins (сжатые текстуры). -- [имена]
func _init() -> void:
	var only := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("res://art/skins")
	var jobs: Array[String] = []
	for f in DirAccess.get_files_at("res://art_src/skins"):
		if f.ends_with(".png") and (only.is_empty() or f.get_basename().trim_suffix("_n").trim_suffix("_m") in only): jobs.append(f)
	var done: Array[Image] = []; done.resize(jobs.size())
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void:
		var im := Image.load_from_file("res://art_src/skins/" + jobs[i]); var n := jobs[i].get_basename(); var nor := n.ends_with("_n"); im.generate_mipmaps(nor)
		im.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_NORMAL if nor else Image.COMPRESS_SOURCE_GENERIC if n.ends_with("_m") else Image.COMPRESS_SOURCE_SRGB); done[i] = im, jobs.size()))
	for i in jobs.size(): ResourceSaver.save(ImageTexture.create_from_image(done[i]), "res://art/skins/%s.res" % jobs[i].get_basename(), ResourceSaver.FLAG_COMPRESS)
	for n: String in ["rat", "ox", "tiger", "rabbit", "dragon", "snake", "horse", "goat", "monkey", "rooster", "dog", "pig", "clown", "butcher", "giant", "hunter", "wraith", "brute", "ranger", "luna", "vega", "stalker", "hand_open", "hand_grab", "horror", "owl", "mole", "toad", "bear", "cat", "hedge", "beaver", "moth", "shroom", "spool", "wolf", "dummy", "slime", "pin", "sheet", "bog", "sock", "queen", "tailor", "drag"] + _things():
		if only.size() and n not in only: continue
		var f := FileAccess.open("res://art_src/%s.bin" % n, FileAccess.READ)
		if f == null: continue
		var m := ArrayMesh.new(); var parts := f.get_32(); var v2 := parts == 0xFFFFFFFE; var shapes: Array[String] = []
		if v2:
			parts = f.get_32()
			for i in f.get_32(): shapes.append(f.get_buffer(16).get_string_from_ascii()); m.add_blend_shape(shapes[-1])
			m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		for s in parts:
			var part := f.get_buffer(8).get_string_from_ascii(); var nv := f.get_32(); var nt := f.get_32(); var a := []; a.resize(Mesh.ARRAY_MAX)
			var v3 := func() -> PackedVector3Array: return PackedVector3Array(f.get_buffer(nv * 12).to_vector3_array())
			a[Mesh.ARRAY_VERTEX] = v3.call(); a[Mesh.ARRAY_NORMAL] = v3.call()
			if n.begins_with("i_"): a[Mesh.ARRAY_VERTEX] = q_(a[Mesh.ARRAY_VERTEX])
			if v2: a[Mesh.ARRAY_TANGENT] = f.get_buffer(nv * 16).to_float32_array()
			a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array(); a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
			a[Mesh.ARRAY_BONES] = f.get_buffer(nv * 16).to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(nv * 16).to_float32_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(nt * 12).to_int32_array()
			if not n.begins_with("i_"): _parts(a)
			if n.begins_with("i_"): a[Mesh.ARRAY_BONES] = null; a[Mesh.ARRAY_WEIGHTS] = null
			var forms: Array[Array] = []
			for q in shapes: var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = v3.call(); b[Mesh.ARRAY_NORMAL] = v3.call(); b[Mesh.ARRAY_TANGENT] = a[Mesh.ARRAY_TANGENT]; forms.append(b)
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, forms); m.surface_set_name(m.get_surface_count() - 1, part)
			if part == "body" and v2 and shapes.is_empty(): _fur(n, a)
		ResourceSaver.save(m, "res://art/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
	var D := {}   # лица и суставы кукол одним файлом
	for f in DirAccess.get_files_at("res://art_src"):
		if f.ends_with(".json") and FileAccess.file_exists("res://art_src/%s.bin" % f.get_basename()): var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://art_src/" + f)); if j is Dictionary and j.get("face") is Dictionary and "lid" in j.face: D[f.get_basename()] = j.face
	var o := FileAccess.open("res://art/dolls.json", FileAccess.WRITE); o.store_string(JSON.stringify(D)); o.close()
	print("готово: звери"); quit()

func _parts(a: Array) -> void:   # альфа вершины: 0,5 рубаха, 0,75 штаны, 1 остальное. По ней костюм перекрашивает свою одежду зверя
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]; var B: PackedInt32Array = a[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for v in c.size():
		var k := 0; for q in 4: if W[v * 4 + q] > W[v * 4 + k]: k = q
		var b := B[v * 4 + k]; c[v].a = 0.5 if b in [1, 6, 8] else 0.75 if b in [0, 10, 12] else 1.0
	a[Mesh.ARRAY_COLOR] = c
func q_(p: PackedVector3Array) -> PackedVector3Array:   # вещь: середина в нуле, половина размера
	for i in p.size(): p[i] = (p[i] - Vector3(0, 0.5, 0)) * 0.5
	return p
func _things() -> Array:
	var o := []
	for f in DirAccess.get_files_at("res://art_src"): if f.begins_with("i_") and f.ends_with(".bin"): o.append(f.get_basename())
	return o
const SHELLS := 7
func _fur(n: String, a: Array) -> void:   # ворс: копии мохнатых мест друг над другом, номер слоя в UV2.x
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var used := PackedInt32Array(); var map := {}; var tri := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if maxf(col[idx[t]].r, maxf(col[idx[t + 1]].r, col[idx[t + 2]].r)) < 0.04: continue
		for q in 3:
			var v := idx[t + q]
			if v not in map: map[v] = used.size(); used.append(v)
			tri.append(map[v])
	var path := "res://art/%s_fur.res" % n
	if used.size() < 200:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
		return
	var o := []; o.resize(Mesh.ARRAY_MAX); var c := used.size()
	var P := PackedVector3Array(); var N := PackedVector3Array(); var T := PackedFloat32Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var B := PackedInt32Array(); var W := PackedFloat32Array(); var I := PackedInt32Array()
	for s in range(1, SHELLS + 1):
		for v in used:
			P.append(a[Mesh.ARRAY_VERTEX][v]); N.append(a[Mesh.ARRAY_NORMAL][v]); C.append(col[v]); U.append(a[Mesh.ARRAY_TEX_UV][v]); U2.append(Vector2(float(s) / SHELLS, 0))
			for q in 4: T.append(a[Mesh.ARRAY_TANGENT][v * 4 + q]); B.append(a[Mesh.ARRAY_BONES][v * 4 + q]); W.append(a[Mesh.ARRAY_WEIGHTS][v * 4 + q])
		for q in tri: I.append(q + (s - 1) * c)
	o[Mesh.ARRAY_VERTEX] = P; o[Mesh.ARRAY_NORMAL] = N; o[Mesh.ARRAY_TANGENT] = T; o[Mesh.ARRAY_COLOR] = C; o[Mesh.ARRAY_TEX_UV] = U; o[Mesh.ARRAY_TEX_UV2] = U2; o[Mesh.ARRAY_BONES] = B; o[Mesh.ARRAY_WEIGHTS] = W; o[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o); ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS); print(n, " ворс ", I.size() / 3)

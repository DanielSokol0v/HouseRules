extends SceneTree
# режет мебель поместья на куски по этажам и сторонам, чтобы движок не рисовал весь дом сразу: -s tools/split.gd
func _init() -> void:
	var m: ArrayMesh = load("res://art/manor_props.res"); var out := {}; var hf := Mesh.ARRAY_CUSTOM_RGBA_HALF
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var by := {}
		for t in ix.size() / 3: var c := (v[ix[t * 3]] + v[ix[t * 3 + 1]] + v[ix[t * 3 + 2]]) / 3.0; var k := (0 if c.y < -0.35 else 1 if c.y < 3.6 else 2 if c.y < 7.0 else 3) * 3 + (0 if c.x < -4.0 else 1 if c.x < 4.0 else 2); by.get_or_add(k, PackedInt32Array()).append_array([ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]])
		for k: int in by:
			var map := {}; var idx := PackedInt32Array(); var src := PackedInt32Array(); for q: int in by[k]:
				if not q in map: map[q] = src.size(); src.append(q)
				idx.append(map[q])
			var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_INDEX] = idx
			for ch: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1]:
				if a[ch] == null: continue
				var n: int = a[ch].size() / v.size(); var o: Variant = a[ch].duplicate(); o.resize(src.size() * n)
				for s in src.size(): for w in n: o[s * n + w] = a[ch][src[s] * n + w]
				b[ch] = o
			var g: ArrayMesh = out.get_or_add(k, ArrayMesh.new()); g.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, (hf << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (hf << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)); g.surface_set_name(g.get_surface_count() - 1, m.surface_get_name(i))
	for k: int in out: ResourceSaver.save(out[k], "res://art/manor_props_%d.res" % k, ResourceSaver.FLAG_COMPRESS)
	DirAccess.remove_absolute("res://art/manor_props.res"); print("РАЗРЕЗАНО на ", out.size()); quit()

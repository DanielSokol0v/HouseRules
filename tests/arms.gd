extends Node
func run() -> void:
	for k: String in Animal.KINDS:
		var m: Mesh = load("res://art/%s.res" % k); var out := {}
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			for i in v.size():
				var best := 0; for j in 4: if w[i * 4 + j] > w[i * 4 + best]: best = j
				var bn := b[i * 4 + best]; if not bn in out: out[bn] = AABB(v[i], Vector3.ZERO)
				out[bn] = (out[bn] as AABB).expand(v[i])
		var t := k
		for bn: int in [9, 8, 1, 0, 2]: if bn in out: t += "  %d:%s..%s" % [bn, out[bn].position.snappedf(0.01), out[bn].end.snappedf(0.01)]
		print(t)

extends Node
func run() -> void:
	for k: String in Animal.KINDS:
		var n := Animal.make(k); get_tree().root.add_child(n); await get_tree().process_frame; var m: Mesh = n.mesh.mesh; var s := k + " " + str(m.get_class()) + " "
		for i in m.get_surface_count(): var q := m.surface_get_arrays(i); var bb := AABB(q[0][0], Vector3.ZERO); for v: Vector3 in q[0]: bb = bb.expand(v)
		for i in m.get_surface_count(): var q := m.surface_get_arrays(i); var mt := n.mesh.get_active_material(i); s += "[%d %s v%d arr%s]" % [i, mt.resource_path.get_file() if mt and mt.resource_path else str(mt).left(20), q[0].size(), "".join(range(13).map(func(j: int) -> String: return "1" if q[j] != null else "0"))]
		print(s)
		if k == "rat": for i in n.skel.get_bone_count(): print(n.skel.get_bone_name(i), " ", n.skel.get_bone_global_rest(i).origin.snapped(Vector3.ONE * 0.001))

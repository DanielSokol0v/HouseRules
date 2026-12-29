extends Node
func run() -> void:
	for m: String in ["range"] + TactPlace.MAPS:
		var d := {}; var tot := 0; var t0 := Time.get_ticks_msec()
		for f in ResourceLoader.list_directory("res://art"):
			if not f.begins_with("tm_%s_" % m) or not f.ends_with(".res"): continue
			var me: ArrayMesh = load("res://art/" + f)
			for i in me.get_surface_count(): var k := me.surface_get_name(i).get_slice("|", 1); var n := me.surface_get_array_index_len(i) / 3; var far := "_far" in f; d[("far:" if far else "") + k] = d.get(("far:" if far else "") + k, 0) + n; tot += n
		print("TM ", m, " ", tot, " ", d, " мс ", Time.get_ticks_msec() - t0)

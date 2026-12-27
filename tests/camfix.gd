extends Node
# камера со спины должна стоять позади зверя, а не в голове
func run() -> void:
	var w := Node3D.new(); get_tree().root.add_child(w); var p := Player.make(1, "rat", "Х"); p.mine = true; w.add_child(p); p.first = false
	for i in 90: await get_tree().process_frame
	print("КАМЕРА со спины ", snappedf(p.cam.global_position.distance_to(p.global_position + Vector3(0, 1.1, 0)), 0.01), " z ", snappedf(p.cam.position.z, 0.01), " рука ", p._arm.get_hit_length())
	p.first = true
	for i in 90: await get_tree().process_frame
	print("КАМЕРА из глаз ", snappedf(p.cam.position.z, 0.01))

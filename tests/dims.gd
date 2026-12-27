extends Node
func run() -> void:
	for f in ResourceLoader.list_directory("res://art"):
		if f.begins_with(OS.get_cmdline_user_args()[1]): var a := (load("res://art/" + f) as Mesh).get_aabb(); print(f.get_basename(), " ", a.position.snappedf(0.01), " .. ", a.end.snappedf(0.01))
	get_tree().quit()

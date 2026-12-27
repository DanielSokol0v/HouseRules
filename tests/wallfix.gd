extends Node
# хозяин комнаты сам себе не стена: луч до него не должен ни во что упираться
func run() -> void:
	var w := Node3D.new(); get_tree().root.add_child(w); var p := Player.make(1, "rat", "Х"); w.add_child(p); p.position = Vector3(0, 0, 0); for i in 4: await get_tree().physics_frame
	var h := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(3, 0.8, 0), p.position + Vector3(0, 0.8, 0), 9)); print("СТЕНА ", h.is_empty())

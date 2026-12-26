class_name Visions extends Node3D
# видения: каждый видит своё. Высокая фигура стоит в темноте и исчезает, как только в неё вгляделись
var play: Node
var spots: Array[Vector3] = []
var gap := Vector2(45.0, 100.0)
var _h: Horror
var _seen := 0.0
var _age := 0.0
var _next := 30.0
var _dread := 0.0
func _process(d: float) -> void:
	_dread = move_toward(_dread, 0.0, d * 0.35); Gfx.dread(_dread); var m: Player = play.me() if play else null
	if m == null or m.cam == null or spots.is_empty(): return
	var c := m.cam
	if _h == null:
		_next -= d
		if _next > 0.0 or m.frozen or m.grabbed: return
		_next = 3.0; var s: Vector3 = spots.pick_random(); var far := s.distance_to(c.global_position)
		if far < 8.0 or far > 26.0 or (c.is_position_in_frustum(s + Vector3(0, 1.2, 0)) and _clear(c, s)): return
		_h = Horror.new(); _h.scale = Vector3.ONE * 1.35; add_child(_h); _h.global_position = s + Vector3(0, 0.75, 0); _seen = 0.0; _age = 0.0; return
	_age += d; var p := _h.global_position; var g := c.global_position - p; _h.rotation.y = atan2(-g.x, -g.z)
	if c.is_position_in_frustum(p + Vector3(0, 0.5, 0)) and _clear(c, p):
		if _seen == 0.0: Snd.play("whisper", -6.0, 0.7)
		_seen += d; _dread = minf(0.9, _dread + d * 1.6)
	if _seen > 1.1 or g.length() < 5.5 or _age > 30.0:
		if _seen > 0.0: Snd.at("groan2", self, -4.0, 0.6); play.blink()
		_h.queue_free(); _h = null; _next = randf_range(gap.x, gap.y)
func _clear(c: Camera3D, p: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position, p + Vector3(0, 0.6, 0), 1)).is_empty()
func clear(s: Array[Vector3], g := Vector2(45.0, 100.0)) -> void:   # новая карта
	spots = s; gap = g; _next = randf_range(gap.x, gap.y) * 0.6
	if _h: _h.queue_free(); _h = null

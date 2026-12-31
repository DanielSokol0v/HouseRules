class_name WinterBrain extends WildBrain
# кукла зимой: держит расстояние, кидается с упреждением, носит игрушки к ёлке
var _cast := 1.0
static var _net: AStarGrid2D   # где можно пройти на ровной карте: одна сетка на всех кукол
static var _of := ""
static var _when := 0
func w() -> Winter: return g as Winter
func _think() -> void:
	super(); var p := b.p
	match w().game():
		"snow", "fire":
			var box := Vector3.INF; for i in w().land().boxes.size(): if w().land().boxes[i].visible and w().land().boxes[i].position.distance_to(p.position) < 7.0 and absf(w().land().boxes[i].position.y - p.position.y) < 1.2: box = w().land().boxes[i].position
			if box != Vector3.INF and w().S.perk.get(b.id, ["", 0])[1] <= 0: goal = box
			elif foe and g.body(foe): var v := (p.position - g.body(foe).position) * Vector3(1, 0, 1); if v.length() < 8.0: goal = p.position + v.normalized().rotated(Vector3.UP, 1.3 * _side) * 3.0; foe = foe if v.length() < 1.6 else 0
		"tree":
			var it := b.item(); var tr: Array = g.map().info.tree
			if it and it.a().has("v"): goal = Vector3(tr[0], tr[1], tr[2]); foe = 0
			elif b.holds().is_empty():
				var bd := 1e9; for o: WildItem in g.items.values(): if o.a().has("v") and not g.item_holder(o.iid): var d := o.global_position.distance_to(p.position); if d < bd: bd = d; goal = o.global_position; foe = 0
	goal = _round(p.position, goal)
func _round(a: Vector3, z: Vector3) -> Vector3:   # прямо стена: ведём по сетке в обход
	var m: String = w().map().map; if not m in ["fort", "pier", "village"] or a.distance_to(z) < 2.0 or b.ray(a + Vector3(0, 0.5, 0), z + Vector3(0, 0.5, 0)).is_empty(): return z
	if _of != m or Time.get_ticks_msec() - _when > 12000: _of = m; _when = Time.get_ticks_msec(); _scan()
	var l := _net.get_point_path(_cell(a), _cell(z), true); if l.size() < 2: return z
	var q := l[mini(2, l.size() - 1)]; return Vector3(q.x, z.y, q.y)
static func _cell(o: Vector3) -> Vector2i: return Vector2i(clampi(roundi(o.x), -40, 40), clampi(roundi(o.z), -40, 40))
func _scan() -> void:
	_net = AStarGrid2D.new(); _net.region = Rect2i(-40, -40, 81, 81); _net.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES; _net.update()
	for x in range(-40, 41): for y in range(-40, 41):
		var h := b.ray(Vector3(x, 2.6, y), Vector3(x, -1.0, y)); if h.is_empty() or h.position.y > 0.6: _net.set_point_solid(Vector2i(x, y))
func _physics_process(d: float) -> void:
	super(d); if not is_instance_valid(b) or not g.here() or g.phase != "go" or not is_instance_valid(b.p) or b.gone > 0.0 or not b.able() or not b.holds().is_empty(): return
	_cast -= d; if _cast > 0.0: return
	_cast = randf_range(0.9, 1.9) / skill; var z := _near(g.folk.keys()); var q := g.body(z); if q == null: return
	var gun: bool = w().game() == "fire"; var o := b.p.position + Vector3(0, 0.92, 0); var l := q.position.distance_to(o); if l > (20.0 if gun else 13.0) or l < 1.4: return
	if w().own(b.id) <= 0 and not gun: b.say("mold", 0.7); w().ask(b.id, "mold", Vector3.ZERO); return
	if not b.ray(o, q.position + Vector3(0, 0.7, 0)).is_empty(): return
	var a: Dictionary = Shots.ALL.rk1 if gun else Shots.ALL.snow; var to := q.position + Vector3(0, 0.6, 0) + q.velocity * (l / float(a.sp)) * skill + Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * (1.3 - skill); var v := (to - o).normalized() + Vector3.UP * float(a.g) * l / (2.0 * pow(float(a.sp) * (1.0 if gun else 0.9), 2))
	b.p.yaw = atan2(-v.x, -v.z); b.p.body.rotation.y = b.p.yaw; b.say("throw", 0.3); w().ask(b.id, "perk" if w().S.perk.get(b.id, ["", 0])[1] > 0 and randf() < 0.6 else "ball", v.normalized() * (1.0 if gun else 0.6))

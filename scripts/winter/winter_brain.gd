class_name WinterBrain extends WildBrain
# кукла зимой: держит расстояние, кидается с упреждением, носит игрушки к ёлке
var _cast := 1.0
func w() -> Winter: return g as Winter
func _think() -> void:
	super(); var p := b.p
	match w().game():
		"snow", "fire":
			var box := Vector3.INF; for i in w().land().boxes.size(): if w().land().boxes[i].visible and w().land().boxes[i].position.distance_to(p.position) < 7.0: box = w().land().boxes[i].position
			if box != Vector3.INF and w().S.perk.get(b.id, ["", 0])[1] <= 0: goal = box
			elif foe and g.body(foe): var v := (p.position - g.body(foe).position) * Vector3(1, 0, 1); if v.length() < 8.0: goal = p.position + v.normalized().rotated(Vector3.UP, 1.3 * _side) * 3.0; foe = foe if v.length() < 1.6 else 0
		"tree":
			var it := b.item(); var tr: Array = g.map().info.tree
			if it and it.a().has("v"): goal = Vector3(tr[0], tr[1], tr[2]); foe = 0
			elif b.holds().is_empty():
				var bd := 1e9; for o: WildItem in g.items.values(): if o.a().has("v") and not g.item_holder(o.iid): var d := o.global_position.distance_to(p.position); if d < bd: bd = d; goal = o.global_position; foe = 0
func _physics_process(d: float) -> void:
	super(d); if not is_instance_valid(b) or not g.here() or g.phase != "go" or not is_instance_valid(b.p) or b.gone > 0.0 or not b.able() or not b.holds().is_empty(): return
	_cast -= d; if _cast > 0.0: return
	_cast = randf_range(0.9, 1.9) / skill; var z := _near(g.folk.keys()); var q := g.body(z); if q == null: return
	var gun: bool = w().game() == "fire"; var o := b.p.position + Vector3(0, 0.92, 0); var l := q.position.distance_to(o); if l > (20.0 if gun else 13.0) or l < 1.4: return
	if w().own(b.id) <= 0 and not gun: b.say("mold", 0.7); w().ask(b.id, "mold", Vector3.ZERO); return
	if not b.ray(o, q.position + Vector3(0, 0.7, 0)).is_empty(): return
	var a: Dictionary = Shots.ALL.rk1 if gun else Shots.ALL.snow; var to := q.position + Vector3(0, 0.6, 0) + q.velocity * (l / float(a.sp)) * skill + Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * (1.3 - skill); var v := (to - o).normalized() + Vector3.UP * float(a.g) * l / (2.0 * pow(float(a.sp) * (1.0 if gun else 0.9), 2))
	b.p.yaw = atan2(-v.x, -v.z); b.p.body.rotation.y = b.p.yaw; b.say("throw", 0.3); w().ask(b.id, "perk" if w().S.perk.get(b.id, ["", 0])[1] > 0 and randf() < 0.6 else "ball", v.normalized() * (1.0 if gun else 0.6))

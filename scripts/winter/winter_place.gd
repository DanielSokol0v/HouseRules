class_name WinterPlace extends WildPlace
# места «Новогоднего переполоха»: как арены «Потасовки», плюс снежные стенки, парящие коробы, дым из труб и погода
const SPOTS := ["village", "fort", "pier", "roofs", "peak"]
const TITLE := {"village": "НОВОГОДНЯЯ ДЕРЕВНЯ", "fort": "СНЕЖНЫЕ КРЕПОСТИ", "pier": "ЗАМЁРЗШАЯ ПРИСТАНЬ", "roofs": "КРЫШИ ГОРОДКА", "peak": "ЛЕДЯНАЯ ГОРА"}
var walls := {}              # номер -> {n: тело, hp}
var boxes: Array[Node3D] = []
var hung: Array[Node3D] = []
var _made := 0
var _snow := 0.4             # сколько снега в воздухе, 0..1
static func create(m := "village") -> WinterPlace: var p := WinterPlace.new(); p.id = "winter"; p.map = m; return p
func build(m: String) -> void:
	walls = {}; boxes = []; hung = []; super(m); mend_walls()
	for q: Array in info.box: var o := Kit.kart("c_v_wbox"); o.layers = 2; o.position = v(q); add_child(o); boxes.append(o)
	for q: Array in info.smoke: var s := Gfx.bits(9, 4.5, Vector3(0.12, 0.05, 0.12), Vector3(0.25, 1, 0.1), 0.8, Vector2(1.1, 1.1), Color(0.75, 0.8, 0.95, 0.30), "smoke", Vector3(0.12, 0.05, 0), 10.0); s.position = v(q); s.visibility_range_end = 60.0; add_child(s)
func wall(n: String, p: Vector3, yaw: float, hp := 4) -> void:
	if n in walls: return
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; b.set_meta("wall", n); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(1.9, 1.25, 0.46); c.shape = s; c.position.y = 0.62; b.add_child(c); var o := Kit.kart("c_v_swall"); o.layers = 2; b.add_child(o); b.position = p; b.rotation.y = yaw; add_child(b); walls[n] = {"n": b, "hp": hp}
	o.scale.y = 0.05; o.create_tween().tween_property(o, "scale:y", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func crack(n: String, hp: int) -> void:
	if not n in walls: return
	var w: Dictionary = walls[n]; w.hp = hp; var b: Node3D = w.n; _debris(b.position + Vector3(0, 0.7, 0), Color(0.95, 0.98, 1.05), 26 if hp <= 0 else 10); Snd.at("w_snow", b, 0.0 if hp <= 0 else -5.0, 0.7 if hp <= 0 else 1.0)
	if hp <= 0: walls.erase(n); b.queue_free()
	else: b.get_child(1).scale = Vector3(1.0, 0.70 + 0.075 * hp, 1.0)
func mend_walls() -> void:
	for n: String in walls.keys(): walls[n].n.queue_free()
	walls = {}; for i in info.wall.size(): wall("w%d" % i, v(info.wall[i]), info.wall[i][3])
	for o in hung: if is_instance_valid(o): o.queue_free()
	hung = []
func mend() -> void: super(); mend_walls()
func hang(k: String, n: int) -> void:   # повесить на большую ёлку: по спирали сверху вниз
	if info.tree.is_empty(): return
	var t: Array = info.tree; var f := fposmod(n * 0.381966, 1.0) * 0.86 + 0.02; var a := n * 2.39996; var r := (float(t[3]) * pow(1.0 - f, 0.85) + 0.45) * 1.02; var o := Kit.kart("c_v_" + k); o.layers = 2; o.position = Vector3(t[0] + cos(a) * r, 1.45 + (float(t[4]) - 2.6) * f, t[2] + sin(a) * r); o.rotation.y = -a + PI / 2; add_child(o); hung.append(o)
	o.scale = Vector3.ONE * 0.1; o.create_tween().tween_property(o, "scale", Vector3.ONE * (2.4 if k == "orng" else 1.7), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func on_rink(p: Vector3) -> bool: var q: Array = info.rink; return not q.is_empty() and p.y < 0.3 and pow((p.x - q[0]) / q[2], 2) + pow((p.z - q[1]) / q[3], 2) < 1.0
func slick() -> bool: return map in ["pier", "peak"]
func sole(p: Vector3) -> String:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p - Vector3(0, 0.5, 0), 1)); if h.is_empty(): return "o_snow"
	if h.collider.has_meta("tile") or on_rink(p): return "step"
	return "wood" if h.collider.has_meta("mv") or (map == "pier" and p.y > 0.4) or (map == "village" and p.y > 0.6) else "o_snow"
func turn(c: float, d: float) -> void:
	super(c, d); for i in boxes.size(): boxes[i].rotation.y = c * 1.3 + i; boxes[i].position.y = float(info.box[i][1]) + sin(c * 2.0 + i) * 0.10
	var storm := smoothstep(0.55, 0.95, sin(c * TAU / 95.0 + 0.6)); _snow = 0.30 + 0.25 * sin(c * TAU / 61.0) + 0.6 * storm; env.fog_density = float(info.air.fog[1]) * (1.0 + 1.6 * storm)   # погода по общим часам: у всех одна
	if is_instance_valid(_bits): var cam := get_viewport().get_camera_3d(); _bits.amount_ratio = clampf(_snow, 0.15, 1.0); _bits.speed_scale = 1.0 + 0.9 * storm; if cam: _bits.position = cam.global_position + Vector3(0, 2.0, 0)

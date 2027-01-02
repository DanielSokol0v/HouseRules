extends Node
# Сердце у гостей: подбежал, нажал на бегу, держит. --bombtry: первый гость Гильдии заводит, первый гость Ордена останавливает
var a: Node
var st := ""
var n := 0
var _was := ""
var t0 := 0.0
var _acts := {}
func press(on: bool) -> void: var e := InputEventAction.new(); e.action = "use"; e.pressed = on; Input.parse_input_event(e)
func _physics_process(_d: float) -> void:
	var h: PlayHall = a.get_parent().play; if h == null or not h.tact.here() or h.busy: return
	var g := h.tact; var m := h.me(); var k: String = a.arg("name"); if m == null: return
	if multiplayer.is_server():
		for id: int in g.S.get("f", {}): var q: String = g.S.f[id].act; if id > 1 and q != _acts.get(id, ""): _acts[id] = q; var b := g.body(id); print("ДЕЙ %.2f %d %s хочет %s скорость %.2f в воздухе %s до Сердца %.2f" % [Time.get_ticks_msec() / 1000.0, id % 1000, q, g.S.f[id].want, Vector2(b.velocity.x, b.velocity.z).length(), b._air, b.position.distance_to(g.bomb().p) if g.planted() else -1.0])
		if g.phase == "live" and g.bomb().st == "held": for id: int in g.S.f: if id == _first(g, 0) and not g.S.f[id].heart: for o: int in g.S.f: g.S.f[o].heart = o == id; g._give(o); pub_(g, id)
		return
	a._live = true; m.bot = false; var s := "%s сторона %d сердце %s бомба %s" % [g.phase, g.side(Net.me()), g.my.get("heart"), g.bomb().st]; if s != _was: _was = s; print("СТ ", k, " ", s)
	if g.side(Net.me()) == 0 and g.phase == "live" and g.bomb().st == "held" and g.my.get("heart", false): _run(g, m, _site(g, n), "заведено")
	elif Net.me() == _first(g, 1) and g.planted(): _run(g, m, g.bomb().p, "остановлено")
	elif st != "": print("ПРОВЕРКА ", "да  " if g.planted() or g.bomb().st == "calm" or g.my.get("heart", true) == false else "НЕТ ", st, " за %.1f с" % (Time.get_ticks_msec() / 1000.0 - t0)); st = ""; n += 1; press(false)
func pub_(g: Tact, id: int) -> void: g.pub.bomb.by = id; g._push()
func _site(g: Tact, i: int) -> Vector3: var q: Array = g.map().info.site[["A", "B"][i % 2]]; var o := Vector3((q[0] + q[2]) / 2, 6.0, (q[1] + q[3]) / 2); var r := g.map().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - Vector3(0, 12, 0), 1)); return r.position if r else o
func _run(g: Tact, m: Player, o: Vector3, w: String) -> void:   # ставим рядом на бегу и сразу жмём
	if st != "": return
	st = w; t0 = Time.get_ticks_msec() / 1000.0; var v := Vector3(1.0, 0.15, 0.6); m.place(o + v, 0.0); m.velocity = Vector3(-3.5, 0, -2.0); press(true)
func _first(g: Tact, sd: int) -> int: var l: Array = Net.players.keys().filter(func(i: int) -> bool: return i > 1 and g.side(i) == sd); l.sort(); return l[0] if l else 0

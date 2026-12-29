extends Node
# случайные ходоки ищут места, где застревают, проваливаются или куда выталкивает сквозь стены. --fuzz --map=N --walk=сек
var a: Node
const N := 120
func run() -> void:
	while a.get_parent().play == null: await get_tree().process_frame
	var p: PlayHall = a.get_parent().play; while p.place == null or p.busy: await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout; var pl: Place = p.place; var pid := pl.id; var hop := not pl.id in ["manor", "camp"]
	if pl.id == "arena" and a.arg("map") != "": pl.build(int(a.arg("map")))
	if pl.id == "tact": pl.build(TactPlace.MAPS[int(a.arg("map", "0"))])
	if pl.id == "manor": for k: String in pl.leaves: pl.swing(k, true, true)
	if pl.id == "wild": pl.build(a.arg("map", pl.map))
	await get_tree().create_timer(1.0).timeout; await get_tree().physics_frame
	var me := p.me(); me.process_mode = Node.PROCESS_MODE_DISABLED; var low := me.low; var ws: Array[CharacterBody3D] = []; var st: Array = []; var o := me.position
	if pl.id == "arena" and a.arg("map") != "0": o = ArenaMaps.spots(int(a.arg("map")))[4]
	for i in N:
		var b := CharacterBody3D.new(); var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.31; s.height = 1.05; c.shape = s; c.position.y = 0.53; b.add_child(c); b.collision_layer = 0; b.collision_mask = me.collision_mask & ~2; b.floor_max_angle = deg_to_rad(50); b.floor_snap_length = 0.35; p.add_child(b)
		b.position = o + Vector3(0, 0.2, 0); if pl.id == "manor": b.position = pl.nav.a.get_point_position(randi() % pl.nav.a.get_point_count()) + Vector3(0, 0.1, 0)
		ws.append(b); st.append({"d": randf() * TAU, "t": 0.0, "a": b.position, "at": 0.0})
	var dt := 1.0 / 60.0; var jumps := {}; var falls := {}; var stuck := {}; var seen := {}; var back := {}; var home := cell(o); var T := float(a.arg("walk", "60")); var t := 0.0; var t0 := Time.get_ticks_msec()
	while t < T and Time.get_ticks_msec() - t0 < 80000:
		await get_tree().physics_frame
		for z in 6:
			t += dt
			for i in N:
				var b := ws[i]; var q: Dictionary = st[i]; q.t -= dt; q.at += dt
				if q.t <= 0.0: q.t = randf_range(0.4, 2.5); q.d = randf() * TAU; q.j = hop and randf() < 0.5
				if b.is_on_wall() and randf() < 0.04: q.d += randf_range(-1.6, 1.6)
				var v := Vector3(sin(q.d), 0, cos(q.d)) * 5.2; var vy := b.velocity.y - (15.0 if b.velocity.y > 0 else 21.0) * dt if not b.is_on_floor() else 6.0 if q.get("j", false) else 0.0; if vy == 6.0: q.j = randf() < 0.6
				b.velocity = Vector3(v.x, vy, v.z); var was := b.position; b.move_and_slide(); var m := b.position - was
				if m.length() > 0.40 + absf(vy) * dt * 1.5: var k := str(was.snapped(Vector3.ONE * 0.5)); if not k in jumps: jumps[k] = [0, was, b.position]
				if m.length() > 0.40 + absf(vy) * dt * 1.5: jumps[str(was.snapped(Vector3.ONE * 0.5))][0] += 1
				if b.position.y < low: var k := str((q.a as Vector3).snapped(Vector3.ONE * 2.0)); falls[k] = falls.get(k, 0) + 1; b.position = o + Vector3(0, 0.2, 0); b.velocity = Vector3.ZERO; q.a = b.position; q.at = 0.0; continue
				var ca := cell(was); var cb := cell(b.position); seen[cb] = seen.get(cb, 0) + 1
				if ca != cb: if not cb in back: back[cb] = {}
				if ca != cb: back[cb][ca] = 1
				if q.at > 14.0:
					q.at = 0.0; if b.position.distance_to(q.a) < 0.5 and q.get("far", 0.0) < 0.6: var k := str(b.position.snapped(Vector3.ONE)); stuck[k] = stuck.get(k, 0) + 1; b.position = o + Vector3(0, 0.2, 0); b.velocity = Vector3.ZERO
					q.a = b.position; q.far = 0.0
				q.far = maxf(q.get("far", 0.0), b.position.distance_to(q.a))
	var ok := {home: 1}; var l: Array = [home]   # откуда можно вернуться в начало
	while l: var c: Vector3i = l.pop_back(); for q: Vector3i in back.get(c, {}): if not q in ok: ok[q] = 1; l.append(q)
	var trap := {}; for c: Vector3i in seen: if not c in ok and seen[c] > 120: var k := Vector3i(c.x / 4, c.y, c.z / 4); trap[k] = trap.get(k, 0) + seen[c]
	print("ХОДОКИ ", pid, " ", a.arg("map"), " время ", roundi(t), " клеток ", seen.size()); print("ХОДОКИ рывки ", jumps.values().slice(0, 14)); print("ХОДОКИ провалы ", falls); print("ХОДОКИ застряли ", stuck); print("ХОДОКИ ловушки ", trap.keys().map(func(k: Vector3i) -> Array: return [Vector3(k.x * 2 + 1, k.y, k.z * 2 + 1), trap[k]]))
	a._bye()
func cell(v: Vector3) -> Vector3i: return Vector3i(floori(v.x * 2.0), floori(v.y), floori(v.z * 2.0))

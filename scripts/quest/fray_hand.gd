class_name FrayHand extends Node
# бой моими лапами: кто под прицелом, удар с подскоком, приёмы, перекат. Правила считает fray.gd
var d: Quest
var foe := 0                 # враг под прицелом
var pal := 0                 # друг, которому поможем
var lock := 0                # закреплённая цель
var tip := ""
var tip_t := 0.0
var roll_t := 0.0            # когда снова можно кувыркнуться
var _push := 0.0
var _ask := 0.0
func me() -> int: return d.me()
func on() -> bool: return d.here() and d.phase == "play" and d.in_fray(me()) and d.fray.can(me())
func say(t: String) -> void: tip = t; tip_t = 1.1
func _process(dt: float) -> void:
	if not d.here(): return
	tip_t -= dt; roll_t -= dt; _ask -= dt; var m := d.play.me(); if m == null: return
	if _push > 0.0: _push -= dt; if _push <= 0.0: m.push = Vector3.ZERO
	if not d.in_fray(me()): foe = 0; pal = 0; lock = 0; return
	_aim(m); if on() and not m.bot and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("hit"): hit()
func _aim(m: Player) -> void:
	var o := m.global_position + Vector3(0, 1.0, 0); var fw := -m.cam.global_basis.z; if m.bot: fw = Basis(Vector3.UP, m.yaw) * Vector3.FORWARD
	var L := d.fray.alive(); if lock < 0 and not (-1 - lock) in L: lock = 0
	foe = lock; var bv := 1e9; if foe == 0:
		for i: int in L: var v := d.stage.at(-1 - i) + Vector3(0, 0.6, 0) - o; var s := fw.angle_to(v) * 2.2 + v.length() * 0.10; if s < bv: bv = s; foe = -1 - i
	pal = 0; bv = 1e9; for id: int in d.fray.ours(): if id != me(): var v := d.pos(id) + Vector3(0, 0.6, 0) - o; var s := fw.angle_to(v); if s < bv and s < 0.7: bv = s; pal = id
func fallen() -> int:
	var b := 0; var bv := 99.0; for id: int in d.pub.fray.who: if d.hero(id).get("down", false): var g := d.pos(id).distance_to(d.pos(me())); if g < bv: bv = g; b = id
	return b
func hurt_pal() -> int:   # кому лечение нужнее, если никто не под прицелом
	if pal != 0: return pal
	var b := me(); var bv := 2.0; for id: int in d.fray.ours(): var v := float(d.hero(id).hp) / d.most(id); if v < bv: bv = v; b = id
	return b
func next() -> void:   # закрепить следующую цель, после последней отпустить
	var L := d.fray.alive(); if L.is_empty(): return
	L.sort_custom(func(a: int, b: int) -> bool: return d.stage.at(-1 - a).distance_to(d.pos(me())) < d.stage.at(-1 - b).distance_to(d.pos(me()))); var i := L.find(-1 - lock) if lock < 0 else -1; lock = -1 - int(L[i + 1]) if i + 1 < L.size() else 0; Snd.play("click", -10.0, 1.4 if lock else 0.9)
func far(k := "") -> bool: return foe == 0 or d.fray.gap(me(), foe) > d.fray.reach(me(), k)
func _step() -> void:   # подскок к цели
	var m := d.play.me(); var v := d.stage.at(foe) - m.position; v.y = 0.0; var l := v.length() - Fray.fat(d.fray.foe(foe).k) - 0.95; if l > 0.25: m.push = v.normalized() * 11.0; _push = minf(0.32, l / 11.0)
	if not m.first: m.body.rotation.y = atan2(-v.x, -v.z)
func hit() -> void:
	if _ask > 0.0 or foe == 0 or d.fray.cool(me(), "_") > 0.05: return
	if far(): say("Далеко, подойдите ближе"); return
	if not d.fray.see(me(), foe): say("Цель за препятствием"); return
	_ask = 0.22; if not d.hero(me()).cls in Fray.FAR: _step()
	d.fray.ask("hit", "", foe)
func skill(n: int) -> void:
	var L := d.fray.skills(me()); if n >= L.size(): say("Откроется на %d уровне" % (n + 1)); return
	var k: String = L[n]; if not on() or d.fray.cool(me(), k) > 0.05: say("Ещё не готово"); return
	var to := 0; var t: String = Tale.SKILLS[k].to
	if t == "foe" or k in ["storm", "rain", "lull", "fire"]:
		if far(k): say("Далеко, подойдите ближе"); return
		if not d.fray.see(me(), foe): say("Цель за препятствием"); return
		to = foe; if k in Fray.NEAR_SK: _step()
	elif t == "ally": to = hurt_pal()
	elif t == "down": to = fallen(); if to == 0: say("Все на ногах"); return
	d.fray.ask("sk", k, to)
func bag_of(n: int) -> Array:   # [номер вещи в сумке, сколько таких]: 0 лечение, 1 всё остальное боевое
	var H: Array = d.hero(me()).get("bag", []); var b := -1; var c := 0
	for i in H.size():
		var t: Dictionary = Tale.ITEMS[H[i]]; if t.k != "u" or t.has("aid") or t.has("heal") != (n == 0): continue
		if t.has("raise") and fallen() == 0 and b >= 0: continue
		c += 1; if b < 0 or (n == 0 and absf(t.heal - (d.most(me()) - d.hero(me()).hp)) < absf(Tale.ITEMS[H[b]].heal - (d.most(me()) - d.hero(me()).hp))) or (n == 1 and t.has("raise") and fallen() != 0): b = i
	return [b, c]
func item(n: int) -> void:
	var q := bag_of(n); if q[0] < 0: say("Лечить нечем" if n == 0 else "В сумке нет боевых вещей"); return
	if d.fray.cool(me(), "item") > 0.05: say("Ещё не готово"); return
	var t: Dictionary = Tale.ITEMS[d.hero(me()).bag[q[0]]]; if t.has("raise") and fallen() == 0: say("Все на ногах"); return
	d.fray.ask("item", str(q[0]), pal if t.has("heal") and pal != 0 and d.hero(pal).hp * 2 < d.most(pal) else me() if t.has("heal") else fallen())
func help() -> void:
	var f := fallen(); if f != 0 and d.pos(f).distance_to(d.pos(me())) < 2.5: d.fray.ask("lift", "", f); return
	if pal == 0: say("Посмотрите на друга" if d.fray.ours().size() > 1 else "Вы тут одни"); return
	d.fray.ask("aid", "", pal)
func dodge() -> void:
	var m := d.play.me(); if roll_t > 0.0 or not m.is_on_floor(): return
	roll_t = Fray.REST.dodge; var w := m.wish if m.bot else Vector2(Input.get_axis("left", "right"), Input.get_axis("fwd", "back")); if w.length() < 0.1: w = Vector2(0, 1)
	m.push = (Basis(Vector3.UP, m.yaw) * Vector3(w.x, 0, w.y)).normalized() * 9.5; _push = 0.30; d.stage.act(me(), "dodge", m.push); Snd.at("d_roll", m, -4.0); d.fray.ask("dodge")
func _unhandled_input(e: InputEvent) -> void:
	if not on() or d.ui.busy() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not e.is_pressed() or e.is_echo(): return
	if e.is_action("block"): d.fray.ask("def")
	elif e is InputEventKey:
		if e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_3: skill(e.physical_keycode - KEY_1)
		elif e.physical_keycode in [KEY_4, KEY_5]: item(e.physical_keycode - KEY_4)
		elif e.is_action("use"): help()
		elif e.is_action("duck"): dodge()
		elif e.is_action("report"):
			if d.pub.fray.env > 0: d.fray.ask("env")
			else: say("Обрушивать больше нечего")
		elif e.is_action("map"): next()
		else: return
		get_viewport().set_input_as_handled()

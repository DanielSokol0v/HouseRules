class_name WildFx
# что видно и слышно в «Дикой потасовке»: удары, вылеты, беды, голос ведущего
static func at(g: Wild, n: String, p: Vector3, db := 0.0, pitch := 1.0) -> void: var o := Node3D.new(); g.map().add_child(o); o.position = p; Snd.at(n, o, db, pitch); var t := o.create_tween(); t.tween_interval(6.0); t.tween_callback(o.queue_free)
static func puff(g: Wild, p: Vector3, n: int, c: Color, z := 0.5, sp := 2.0, kind := "smoke") -> void: var b := Gfx.burst(Gfx.bits(n, 0.9 if kind == "smoke" else 0.7, Vector3.ONE * 0.15, Vector3.UP, sp, Vector2.ONE * z, c, kind, Vector3(0, 0.4, 0) if kind == "smoke" else Vector3(0, -9, 0), 80.0)); b.position = p; g.map().add_child(b); var t := b.create_tween(); t.tween_interval(2.2); t.tween_callback(b.queue_free)
static func shake(g: Wild, p: Vector3, r: float, k: float) -> void: var q := g.play.me(); if q and q.position.distance_to(p) < r: q.shake(k * (1.0 - q.position.distance_to(p) / r))
static func feathers(g: Wild, p: Vector3) -> void: puff(g, p, 22, Color(1.0, 0.97, 0.92, 0.95), 0.11, 2.6, "dot")
static func hit(g: Wild, z: int, v: Vector3, b: float, kd: String, by: int) -> void:   # удар по зверю
	var q := g.body(z); if q == null: return
	var p := q.position + Vector3(0, 0.6, 0) - v.normalized() * 0.25; var r := randf_range(0.93, 1.08); var big := b >= 45.0; var n := "w_hit"; var s := 0.10 + b * 0.0012
	match kd:
		"punch": n = "w_hit"
		"kick": n = "w_kick"
		"shove": n = "w_shove"
		"trip": n = "w_trip"
		"throw": n = "w_kick"
		"blast", "world": n = ""
		"water": n = "w_splash"
		"bounce": n = "w_rubber"
		_: n = "w_" + kd.trim_prefix("item_")
	if n != "": at(g, n, p, 0.0 if big else -4.0, r)
	if kd == "item_soft": feathers(g, p)
	puff(g, p, 5 if not big else 12, Color(2.6, 2.0, 0.7), s, 3.0 if not big else 5.0, "star")
	if big: Gfx.flash(q, Color("ffe0a0"), 2.2, 3.0, 0.18); shake(g, p, 6.0, 0.35); at(g, "w_yelp%d" % (1 + absi(z) % 3), p, -5.0, 1.25 - 0.05 * (absi(z) % 7))
	if by == Net.me(): g.ui.mark(big)
	if z == Net.me(): g.ui.hurt(v, b)
static func act(g: Wild, id: int, a: String) -> void:   # чужие движения слышно
	var q := g.body(id); if q == null: return
	match a:
		"punchl", "punchr": Snd.at("w_whoosh", q, -12.0, 1.3)
		"kick", "swing", "slam", "throw", "shove": Snd.at("w_whoosh", q, -8.0, 0.95)
		"down": Snd.at("w_thud", q, -3.0, randf_range(0.9, 1.1)); puff(g, q.position, 6, Color(0.8, 0.75, 0.7, 0.4), 0.6)
		"slide": Snd.at("w_slide", q, -9.0)
		"zip": Snd.at("w_zip", q, -6.0)
static func mark(g: Wild, p: Vector3, sec: float, c: Color, r := 1.1) -> void:   # куда прилетит
	var o := g.map()._halo(p, c, r); g.map()._hal.erase(o); o.scale = Vector3(1.6, 0.35, 1.6); var t := o.create_tween(); t.tween_property(o, "scale", Vector3(0.45, 0.35, 0.45), sec); t.tween_callback(o.queue_free)
static func event(g: Wild, e: String, id: int, p: Vector3) -> void:
	var me := id == Net.me(); var r := randf_range(0.94, 1.07); var ui := g.ui
	if e.begins_with("bonk_"): at(g, "w_" + e.substr(5), p, -3.0, r); puff(g, p, 5, Color(2.0, 1.6, 0.7), 0.10, 3.0, "star"); return
	if e.begins_with("snap_"): at(g, "o_crack", p, 0.0, r); puff(g, p, 18, Color(0.62, 0.42, 0.24), 0.08, 4.5, "dot"); return
	if e.begins_with("bank"): at(g, "w_bank", p, 0.0, r); puff(g, p + Vector3(0, 0.8, 0), 26, Color(2.4, 1.8, 0.6), 0.12, 5.0, "star"); ui.feed_text("%s: в тележку +%s" % [g.who(id), e.substr(4)], WildUI.TEAM[maxi(0, g.side(id))]); return
	if e.begins_with("goal"):
		var s := int(e.substr(4)); at(g, "w_goal", p, 3.0); Snd.play("w_goal", -8.0); puff(g, p, 60, Color(WildUI.TEAM[s]) * 2.0, 0.15, 8.0, "star"); shake(g, p, 30.0, 0.5); ui.head("ГОЛ!", "%s   %d : %d" % [g.who(id), g.pub.ts[0], g.pub.ts[1]], WildUI.TEAM[s]); g.say(["w_goal1", "w_goal2"].pick_random()); return
	match e:
		"count": ui.count = 3.6; Snd.play("w_count", -4.0)
		"go": ui.head("ДЕРИСЬ!" if not g.mode() in ["storm", "loot", "ball"] else {"storm": "ДЕРЖИСЬ!", "loot": "ХВАТАЙ!", "ball": "ИГРАЕМ!"}[g.mode()], "", UI.GOLD, 1.6); Snd.play("w_gong", -3.0); g.say("w_go_" + g.mode())
		"ruin": ui.head("АРЕНА РАЗВАЛИВАЕТСЯ", "следите за полом под ногами", WildUI.TEAM[0]); g.say("w_ruin"); Snd.play("d_quake", -6.0); g.hurry()
		"storm": ui.head("НАЧАЛОСЬ!", "", WildUI.TEAM[0]); g.say("w_storm")
		"hurry": ui.head("ПОСЛЕДНИЕ 30 СЕКУНД", "", UI.GOLD); g.hurry(); Snd.play("w_count", -8.0)
		"round": ui.head("РАУНД ЗА: %s" % g.who(id) if id else "НИЧЬЯ", "раунд %d из %d" % [g.pub.get("round", 1), WildRules.ROUNDS], UI.GOLD, 3.6); Snd.play("w_gong", -4.0); if id in g.bodies: g.bodies[id].say("win", 3.0)
		"over": Snd.play("w_cheer", -4.0); g.say(["w_over1", "w_over2"].pick_random())
		"out":
			var c: Color = {"factory": Color(3.0, 1.1, 0.3), "ship": Color(0.8, 0.95, 1.1, 0.9), "ice": Color(0.8, 0.95, 1.1, 0.9)}.get(g.map().map, Color(0.8, 0.8, 1.0, 0.7)); var o := Vector3(p.x, maxf(p.y, g.map().tide.position.y) + 0.3, p.z); puff(g, o, 40, c, 0.16, 8.0, "dot"); puff(g, o, 12, Color(c.r, c.g, c.b, 0.6), 1.5, 4.0); at(g, "w_lava" if g.map().map == "factory" else "w_splash" if (g.map().info.has("sea") or g.map().info.has("water")) else "w_fall", o, 2.0, r)
			if randf() < 0.3: g.say(["w_out1", "w_out2", "w_out3", "w_out4"].pick_random())
		"splash", "splash_i": var o := Vector3(p.x, g.map().tide.position.y + 0.3, p.z); puff(g, o, 14, Color(1.0, 0.95, 0.9, 0.7), 0.12, 5.0, "dot"); at(g, "w_lava" if g.map().map == "factory" else "w_splash" if (g.map().info.has("sea") or g.map().info.has("water")) else "w_fall", o, -4.0, r)
		"fell": if randf() < 0.12: g.say(["w_down1", "w_down2"].pick_random())
		"item": at(g, "w_pop", p, -8.0, r); puff(g, p + Vector3(0, 0.5, 0), 8, Color(1.6, 1.4, 0.8), 0.10, 2.4, "star")
		"puff": puff(g, p, 8, Color(0.9, 0.9, 0.95, 0.5), 0.6); at(g, "w_pop", p, -12.0, 0.8)
		"grab": at(g, "w_grab", p, -4.0, r)
		"lift": at(g, "w_lift", p, -4.0, r)
		"squirm": at(g, "w_squirm", p, -8.0, randf_range(0.9, 1.2))
		"toss": at(g, "w_throw", p, -4.0, r)
		"fuse": at(g, "w_fuse", p, -2.0)
		"boom": at(g, "d_blast", p, 3.0, r); puff(g, p, 26, Color(3.0, 1.4, 0.5), 1.3, 5.0, "flame"); puff(g, p, 18, Color(0.3, 0.28, 0.28, 0.6), 2.0, 4.0); shake(g, p, 11.0, 0.9); var f := Node3D.new(); g.map().add_child(f); f.position = p; Gfx.flash(f, Color("ffb060"), 6.0, 7.0, 0.4); f.create_tween().tween_callback(f.queue_free).set_delay(1.0)
		"conf": at(g, "w_conf", p, 2.0, r); for c: Color in [Color(2.4, 0.7, 0.9), Color(0.6, 1.8, 2.2), Color(2.4, 2.0, 0.6)]: puff(g, p, 22, c, 0.11, 7.0, "dot")
		"gun": at(g, "o_cannon", p, 3.0, r); puff(g, p, 22, Color(0.85, 0.82, 0.8, 0.65), 1.4, 5.0); shake(g, p, 9.0, 0.6)
		"mark": mark(g, p, 1.45, Color(1.6, 0.35, 0.25)); at(g, "w_fallen", p, -6.0, r)
		"mark_shot": mark(g, p, 1.35, Color(1.8, 0.3, 0.2), 1.6); at(g, "w_shell", p, -2.0, r)
		"slide": ui.head("ЛАВИНА!", "прочь с дороги", Color("bfe4ff"), 2.4); at(g, "d_quake", Vector3(0, 4, -18), 2.0, 0.8); g.say("w_slide_v"); shake(g, Vector3.ZERO, 60.0, 0.3)
		"wave": ui.head("ВОЛНА!", "%s: присесть, или заберитесь выше" % Settings.key("duck"), Color("bfe4ff"), 2.4); Snd.play("w_wave", -3.0); g.say("w_wave_v")
		"wave_l", "wave_r":
			var s := 1.0 if e == "wave_r" else -1.0; Snd.play("w_splash", 0.0, 0.7); shake(g, Vector3.ZERO, 40.0, 0.7)
			for i in 7: puff(g, Vector3(-9.0 + i * 3.0, 1.0, -s * 4.6), 26, Color(0.85, 0.95, 1.05, 0.8), 0.5, 6.0, "smoke"); puff(g, Vector3(-9.0 + i * 3.0, 0.6, -s * 2.0), 20, Color(0.8, 0.95, 1.1), 0.14, 7.0, "dot")
		"poltergeist": puff(g, p, 16, Color(0.5, 1.8, 0.9, 0.6), 0.7, 1.5); at(g, "w_ghost", p, 0.0, r)
		"moving": ui.say("Круг скоро переедет", UI.GOLD, 2.6); Snd.play("w_tick", -6.0)
		"moved": at(g, "w_bank", p, 0.0, 0.8); ui.say("Круг переехал", UI.GOLD, 2.0); puff(g, p + Vector3(0, 0.4, 0), 26, Color(2.4, 1.8, 0.6), 0.12, 5.0, "star")
		"tick": if me: Snd.play("w_tick", -12.0, 1.2)
		"ballout": ui.say("Мяч упал, новый в середине", UI.GOLD, 2.0); at(g, "w_splash", p, 0.0, 0.7)
		"bonus": at(g, "w_bank", p, -2.0, 1.2); ui.say("Корона на арене: +5 команде", UI.GOLD, 2.6)
		"crown": at(g, "w_bank", p, 2.0, 1.3); ui.feed_text("%s: корона +5" % g.who(id), WildUI.TEAM[maxi(0, g.side(id))])
		"chest": at(g, "w_bank", p, 2.0, 0.7); ui.head("СУНДУК!", "тяжёлый, зато восемь очков", UI.GOLD, 2.6); g.say("w_chest"); puff(g, p, 40, Color(2.4, 1.8, 0.6), 0.14, 6.0, "star")
		"steal": at(g, "w_coin", p, 0.0, r); ui.feed_text("%s ворует из тележки!" % g.who(id), WildUI.TEAM[maxi(0, g.side(id))])
		"star": at(g, "w_bank", p, 0.0, 1.5); puff(g, p + Vector3(0, 1, 0), 24, Color(2.4, 2.0, 0.7), 0.13, 5.0, "star"); if me: ui.say("Личное задание выполнено", UI.GOLD, 2.6)
static var _ring: Array = []
static func frame(g: Wild, _d: float) -> void:   # круги на полу, ведущий, звёзды над лежачими
	var m := g.map(); var want := []
	if g.phase in ["go", "count"]:
		if g.mode() == "king":
			var o: int = g.pub.get("king", 0); want.append([m.hills[int(g.pub.get("hill", 0))], Color("ff5a5a") if o == -1 else UI.GOLD if o == 0 else Color("7dffb0")])
		elif g.mode() == "team" and g.pub.has("zones"):
			for i in 2: var o: int = g.pub.own[i]; want.append([m.hills[g.pub.zones[i]], WildUI.TEAM[o] if o >= 0 else Color(1, 1, 1) if o == -1 else Color("ffb040")])
		elif g.mode() == "loot": for i in 2: want.append([WildPlace.v(m.info.bank[i]), WildUI.TEAM[i], 0.72])
	while _ring.size() > want.size(): var o: Variant = _ring.pop_back(); if is_instance_valid(o): o.queue_free()
	for i in want.size():
		if i >= _ring.size() or not is_instance_valid(_ring[i]):
			var o := m._halo(Vector3.ZERO, Color.WHITE, 1.9); m._hal.erase(o)
			if i < _ring.size(): _ring[i] = o
			else: _ring.append(o)
		var n: MeshInstance3D = _ring[i]; n.position = (want[i][0] as Vector3) + Vector3(0, 0.07 + 0.02 * sin(g.clock * 3.0), 0); var k: float = want[i][2] if want[i].size() > 2 else 1.0; n.scale = Vector3(k, 0.5, k) * (1.0 + 0.02 * sin(g.clock * 4.0)); (n.material_override as StandardMaterial3D).albedo_color = Color(want[i][1]) * 1.7
	if is_instance_valid(g.host_clown) and not g.host_clown.has_meta("free"): var c := g.host_clown; c.position.y = float(c.get_meta("y", 5.5)) + sin(g.clock * 0.9) * 0.4; var q := g.play.me(); if q: var v := q.position - c.position; c.rotation.y = lerp_angle(c.rotation.y, atan2(-v.x, -v.z), 0.05)

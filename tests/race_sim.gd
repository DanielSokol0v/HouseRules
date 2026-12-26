extends SceneTree
# без сети и картинки: куклы проезжают все трассы. карта кругов -> время кругов, падения, застревания
class R extends Node3D:
	var n := {}
	var mad = null
	func fx(k: Node, t: String) -> void: n[t] = n.get(t, 0) + 1
func _init() -> void: run.call_deferred()
func run() -> void:
	var TK = load("res://scripts/race/track.gd"); var KT = load("res://scripts/race/kart.gd"); var BR = load("res://scripts/race/brain.gd"); var ok := true; var maps := OS.get_cmdline_user_args() if OS.get_cmdline_user_args().size() else PackedStringArray(["grave", "swamp", "kitchen", "carnival", "moon"])
	for m in maps:
		var tr = TK.read(m); var race := R.new(); root.add_child(race); var ks: Array = []; var res := []
		for i in 6:
			var k = KT.new(); k.parts = [i % 3, (i / 2) % 3, (i + 1) % 3]; k.track = tr; k.race = race; race.add_child(k); k.setup(); var g: Array = tr.grid(i); k.put(g[0], g[1]); ks.append([k, BR.make(k, 0.3 + 0.14 * i), 0, 0.0, 0.0, 0.0]); k.fell.connect(func() -> void: ks[i][2] += 1; print("  упал s=%.0f x=%.1f h=%.1f полуширина %.1f путь %d полёт %s скорость %.0f воздух %.1f" % [k.at.s, k.at.x, k.at.h, k.at.hw, k.at.w, k.glide, k.vel.length(), k.air])); if k.prog > 0.0: k.prog -= tr.length
		var t := 0.0; var d := 1.0 / 60.0; var mx := 0.0; var off := 0.0; var br := 0
		while t < 170.0 and ks.any(func(q: Array) -> bool: return q[0].prog < tr.length * 2.0):
			t += d
			for q: Array in ks:
				var k = q[0]; if k.prog >= tr.length * 2.0: continue
				q[1].think(d); k.step(d); mx = maxf(mx, k.vel.length()); if k._off and k.grounded: off += d
				if k.at.w: br += 1
				if q[3] == 0.0 and k.prog >= tr.length: q[3] = t
				if k.prog >= tr.length * 2.0: q[4] = t - q[3]
				if not k.position.is_finite(): print("СЛОМАНО"); quit(1); return
		var fin := ks.filter(func(q: Array) -> bool: return q[4] > 0.0).size(); if fin < 6: ok = false
		print("%s: доехали %d/6, круги %s, падений %s, предел %.0f м/с, вне дороги %.0f c, коротким путём %.1f c, %s" % [m, fin, ks.map(func(q: Array) -> String: return "%.1f" % q[4]), ks.map(func(q: Array) -> int: return q[2]), mx, off, br / 60.0, race.n]); 
		if fin < 6: for q: Array in ks: if q[4] == 0.0: print("  стоит на s=", q[0].at.s, " x=", q[0].at.x, " h=", q[0].at.h, " w=", q[0].at.w, " prog=", q[0].prog, " скорость ", q[0].speed, " упал ", q[0].lost)
		race.free()
	print("гонки: ", "хорошо" if ok else "ПЛОХО"); quit(0 if ok else 1)

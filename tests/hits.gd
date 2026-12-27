extends SceneTree
# честность удара при задержке: бегун бежит поперёк и прочь, маньяк бьёт то, что видит (картинка опаздывает на пинг)
func _init() -> void:
	for ping: float in [0.0, 0.05, 0.12, 0.2, 0.4]:
		var ok := 0; var miss := 0; var naive := 0; var n := 400
		for i in n:
			var h := Hits.new(); var g := RandomNumberGenerator.new(); g.seed = i; var a := g.randf() * TAU; var v := Vector3(sin(a), 0, cos(a)) * 5.0; var t0 := 1.0 + g.randf() * 0.5; var from := Vector3.ZERO
			var seen := Vector3(0, 0, -g.randf_range(0.9, 1.75)); var now := t0 + ping   # что видел маньяк в миг t0
			for f in 60: var t := now - 0.5 + f / 60.0 * 0.5; h.note(7, t, seen + v * (t - t0))
			var k: Dictionary = Killers.ALL.butcher
			var r: float = k.get("reach", 2.0); var c: float = k.get("cone", 0.45)
			if h.swing(from, 0.0, [7], now, ping, r, c) == 7: ok += 1
			if h.swing(from, 0.0, [7], now, 0.0, r, c) == 7: naive += 1
			var far := Hits.new(); for f in 60: far.note(7, now - 0.5 + f / 60.0 * 0.5, Vector3(0, 0, -r - 0.6))
			if far.swing(from, 0.0, [7], now, ping, r, c) == 7: miss += 1
		print("пинг %d мс: попадание в видимую цель %d%%, без поправки было бы %d%%, ложных издалека %d" % [ping * 1000, ok * 100 / n, naive * 100 / n, miss])
	quit()

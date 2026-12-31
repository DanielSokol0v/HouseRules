extends Node
# вещи, которые стоят на дороге (в них можно въехать), и размеры помех
var fit := {}
var seen := {}
func run() -> void:
	for m: String in ["grave", "swamp", "kitchen", "carnival", "moon", "mad", "frost", "yule", "glacier"]:
		var t := Track.read(m); print("== ", m, " длина ", roundi(t.length), " путей ", t.ways.size(), " трамплинов ", t.info.ramps.size(), " помех ", t.info.hz.map(func(h: Array) -> Array: return [h[0], h[1], h[4], h[8] if h.size() > 8 else 1]))
		var bad := {}; var cut := {}; fit[m] = cut
		for h: Array in t.info.hz:
			if h[0] == "chop": continue
			var hm: Mesh = load("res://art/hand_open.res") if h[1] == "hand" else RacePlace._mesh(h[1]); var b := hm.get_aabb(); var k: float = 5.0 if h[1] == "hand" else float(h[8]); var id := str(h[0], h[1])
			if not id in seen: seen[id] = 1; print("  ПОМЕХА ", h[0], " ", h[1], " r ", h[4], " сетка ", (b.position * k).snapped(Vector3.ONE * 0.1), " .. ", (b.end * k).snapped(Vector3.ONE * 0.1))
		for n: String in t.info.deco:
			if n in ["p_tuft", "p_cloud"]: continue
			var me: Mesh = load("res://art/%s.res" % n); var vs := me.get_faces(); var pick := {}; for v in vs: pick[v.snapped(Vector3.ONE * 0.25)] = 1
			for q: Array in t.info.deco[n]:
				var x := RacePlace._tr(q); var r: float = me.get_aabb().size.length() * float(q[4]); var o := t.whole(x.origin); if x.origin.distance_to(o.p) > r + 14.0: continue
				var deep := 0.0; var at := Vector3.ZERO; var c := 0
				for v: Vector3 in pick:
					var w := x * v; if w.distance_to(o.p) > 30.0: continue
					var s := t.find(w, o.w, o.s, null, 14.0); var g := minf(s.wl + s.x, s.wr - s.x) - 0.1
					if g > 0.0 and s.h > 0.3 and s.h < 1.8 and s.ground and n != "p_leafg": var kk := "%d:%d:%d" % [o.w, 1 if s.x > 0.0 else -1, s.i]; cut[kk] = snappedf(minf(cut.get(kk, 99.0), absf(s.x)), 0.01)
					if g > 0.0 and s.h > 0.3 and s.h < 1.8 and s.ground: c += 1; if g > deep: deep = g; at = Vector3(s.s, s.x, s.h)
				if deep > 0.15: if not n in bad: bad[n] = []
				if deep > 0.15: bad[n].append([snappedf(deep, 0.1), roundi(at.x), snappedf(at.y, 0.1), snappedf(at.z, 0.1), c, o.w])
		for n: String in bad: bad[n].sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); print("  ", n, " штук ", bad[n].size(), " ", bad[n].slice(0, 6))
	var fa := FileAccess.open("res://art/trk_fit.json", FileAccess.WRITE); fa.store_string(JSON.stringify(fit)); fa.close(); print("КОНЕЦ"); get_tree().quit()

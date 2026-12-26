extends SceneTree
# колёса не входят в кузов и ничего не отрывается: все кузова со всеми колёсами, руль до упора. godot --headless --path . -s tests/kart_fit.gd
func _init() -> void: run.call_deferred()
func run() -> void:
	var KL = load("res://scripts/race/kart_look.gd"); var P = load("res://scripts/race/parts.gd"); var bad := 0
	for b: Array in P.BODY:
		var m: ArrayMesh = load("res://art/kb_%s.res" % b[0]); var V := PackedVector3Array(); var sway := 0; var low := 0
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var c: PackedByteArray = a[Mesh.ARRAY_CUSTOM0]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in v.size():
				var w := c.decode_half(i * 8); if w > 0.001: sway += 1
				if w > 0.06 and v[i].y < 0.55: low += 1
			for i in range(0, ix.size(), 3): var p := v[ix[i]]; var q := v[ix[i + 1]]; var r := v[ix[i + 2]]; V.append_array([p, q, r, (p + q + r) / 3.0, (p + q) / 2.0, (q + r) / 2.0, (p + r) / 2.0])
		var out := "%-7s качается %4d вершин, внизу сильно %d; колёса внутри кузова:" % [b[0], sway, low]; if low: bad += 1
		for wn: Array in P.WHEEL:
			var R: float = KL.R[wn[0]]; var h: float = KL.HALF[wn[0]]; var n := 0
			for z: float in [-0.55, 0.55]:
				for st: float in ([-0.36, 0.0, 0.36] if z < 0 else [0.0]):
					var wx: float = KL.WIDE[b[0]] + h + (0.02 if z > 0 else 0.02 + R * 0.36); var ax := Vector3(cos(st), 0, -sin(st)); var o := Vector3(wx, R, z)
					for p in V:
						if p.x < 0.2: continue
						var e := p - o; var x := e.dot(ax); if absf(x) < h - 0.012 and (e - ax * x).length() < R - 0.012: n += 1
			out += " %s %d" % [wn[0], n]; if n > 0: bad += 1
		print(out)
	print("ошибок ", bad); quit()

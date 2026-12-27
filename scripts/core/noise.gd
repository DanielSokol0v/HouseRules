class_name Noise
# шум: где и на сколько метров слышно. Живёт пару секунд, по нему ходят боты и маньяк видит волну
var l: Array = []            # {p, r, t, by}
func make(p: Vector3, r: float, by := 0) -> Dictionary: var q := {"p": p, "r": r, "t": 2.5, "by": by}; l.append(q); return q
func tick(d: float) -> void:
	for q: Dictionary in l: q.t -= d
	l = l.filter(func(q: Dictionary) -> bool: return q.t > 0.0)
func best(p: Vector3) -> Dictionary:   # самый громкий для того, кто стоит здесь
	var b := {}; var k := 0.0
	for q: Dictionary in l: var v: float = 1.0 - p.distance_to(q.p) / q.r; if v > k: k = v; b = q
	return b

class_name Jobs
# дела с удержанием кнопки: у каждого места один работник, работа сохраняется если велено, удар сбивает
var on := {}                 # id -> {key, t, need, rate}
var kept := {}               # key -> сколько уже сделано
func busy(key: String) -> bool: return on.values().any(func(q: Dictionary) -> bool: return q.key == key)
func start(id: int, key: String, need: float, rate := 1.0, keep := false) -> bool:
	if id in on or busy(key): return false
	on[id] = {"key": key, "t": kept.get(key, 0.0) if keep else 0.0, "need": need, "rate": rate, "keep": keep}; return true
func stop(id: int) -> bool:
	if not id in on: return false
	var q: Dictionary = on[id]; if q.keep: kept[q.key] = q.t
	on.erase(id); return true
func tick(d: float) -> Array:   # вернёт [[id, key], ...] законченные
	var r := []
	for id: int in on.keys():
		var q: Dictionary = on[id]; q.t += d * q.rate; if q.keep: kept[q.key] = q.t
		if q.t >= q.need: on.erase(id); kept.erase(q.key); r.append([id, q.key])
	return r

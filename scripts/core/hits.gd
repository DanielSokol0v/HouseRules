class_name Hits
# удар по сети: хозяин помнит, где все были последние 0,35 с, и проверяет удар на тот миг, который видел нападавший
const KEEP := 0.35
const FORGIVE := 0.25        # больше этого в прошлое не смотрим
var _h := {}                 # id -> [[время, место], ...]
func note(id: int, now: float, p: Vector3) -> void:
	if not id in _h: _h[id] = []
	var l: Array = _h[id]; l.append([now, p]); while l.size() > 2 and l[0][0] < now - KEEP: l.pop_front()
func drop(id: int) -> void: _h.erase(id)
func at(id: int, time: float) -> Vector3:   # где был игрок в этот миг
	var l: Array = _h.get(id, []); if l.is_empty(): return Vector3(0, -999, 0)
	if time <= l[0][0]: return l[0][1]
	for i in range(l.size() - 1, 0, -1):
		if l[i - 1][0] <= time: return (l[i - 1][1] as Vector3).lerp(l[i][1], clampf((time - l[i - 1][0]) / maxf(0.0001, l[i][0] - l[i - 1][0]), 0.0, 1.0))
	return l[-1][1]
func swing(from: Vector3, yaw: float, ids: Array, now: float, lag: float, reach := 2.0, cone := 0.45) -> int:   # кого достал: ближайший в конусе, 0 никого
	var t := now - clampf(lag, 0.0, FORGIVE); var f := Basis(Vector3.UP, yaw) * Vector3.FORWARD; var best := 0; var bl := reach
	for id: int in ids:
		var g := at(id, t) - from; if absf(g.y) > 1.6: continue
		g.y = 0.0; var l := g.length(); if l < bl and (l < 0.55 or g.normalized().dot(f) > cone): bl = l; best = id
	return best

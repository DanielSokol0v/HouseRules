extends Node
# для роликов: --cap=ПАПКА пишет кадры миллисекунды.jpg и журнал мест; в гараже по очереди примеряет машины
var dir := ""; var _next := 0; var _w := ""; var _i := 0; var _g := 0.0
func _process(d: float) -> void:
	var ms := Time.get_ticks_msec(); var mn := get_parent().get_parent(); var pl: PlayHall = mn.play if is_instance_valid(mn.play) else null; var w: String = "нет" if pl == null else "холл" if pl.place == null else pl.place.id if pl.place.id != "race" else "race " + str(pl.race.phase)
	if w != _w: _w = w; var f := FileAccess.open(dir + "/log.txt", FileAccess.READ_WRITE if FileAccess.file_exists(dir + "/log.txt") else FileAccess.WRITE); f.seek_end(); f.store_line("%d %s" % [ms, w])
	if w == "race garage":
		_g -= d; if _g <= 0.0: _g = 1.15; var b: int = [8, 6, 7, 5, 4, 3, 1, 2, 0][_i % 9]; pl.race.pick([b, _i % Parts.WHEEL.size(), _i % Parts.WING.size()], false); _i += 1
	if pl and ms >= _next: _next = ms + 62; var im := get_viewport().get_texture().get_image(); var n := "%s/%07d.jpg" % [dir, ms]; WorkerThreadPool.add_task(func() -> void: im.save_jpg(n, 0.9))

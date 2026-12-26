extends Node
# измеритель: --prof. Раз в секунду: где мы, кадр, видеокарта, вызовы отрисовки; отдельно каждый рывок
var _t := 0.0; var _n := 0; var _mx := 0.0; var _g := 0.0; var _c := 0.0; var _last := 0; var _pc := 0; var T := 0.0; var where := ""; var sum := {}
func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true); process_priority = 999; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; _last = Time.get_ticks_usec()
func pipes() -> int:
	var s := 0
	for i in range(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION + 1): s += RenderingServer.get_rendering_info(i)
	return s
func _process(_d: float) -> void:
	var now := Time.get_ticks_usec(); var ms := (now - _last) / 1000.0; _last = now; T += ms / 1000.0; var v := get_viewport().get_viewport_rid(); var pc := pipes()
	var mn := get_parent().get_parent(); var pl: PlayHall = mn.play if is_instance_valid(mn.play) else null
	var w: String = ("интро" if mn.intro else "меню") if pl == null else "холл" if pl.place == null else pl.place.id
	if pl and pl.place and pl.place.id == "race" and pl.race: w = "race " + str(pl.race.phase) if "phase" in pl.race else w
	if w != where: print("ПРОФ %.1f место %s" % [T, w]); where = w
	if ms > 28.0: print("ПРОФ %.1f РЫВОК %.0f мс, новых конвейеров %d (%s)" % [T, ms, pc - _pc, w])
	_pc = pc; _t += ms; _n += 1; _mx = maxf(_mx, ms); _g += RenderingServer.viewport_get_measured_render_time_gpu(v); _c += RenderingServer.viewport_get_measured_render_time_cpu(v)
	if _t > 1000.0:
		if not w in sum: sum[w] = []
		sum[w].append([_t / _n, _g / _n, _c / _n, _mx, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]); _t = 0; _n = 0; _mx = 0; _g = 0; _c = 0
func _exit_tree() -> void:
	for w: String in sum:
		var a: Array = sum[w]; var r := []; 
		for k in 6:
			var s := 0.0
			for q: Array in a: s = maxf(s, q[k]) if k == 3 else s + q[k] / a.size()
			r.append(s)
		print("ИТОГ %s: кадр %.2f мс, видеокарта %.2f, процессор-отрисовка %.2f, худший %.0f, вызовов %d, треугольников %dт (%d с)" % [w, r[0], r[1], r[2], r[3], r[4], r[5] / 1000, a.size()]); 
	print("ПАМЯТЬ видео %d МБ" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576))

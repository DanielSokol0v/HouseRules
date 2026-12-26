class_name AutoRes extends Node
# следит за видеокартой: не успевает, картинка мира рисуется чуть мельче; есть запас, снова чётче. Меню и надписи не меняются
var _t := 0.0; var _s := 0.0; var _n := 0; var _bad := 0; var lite := false; var k := 1.0
func _ready() -> void: RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true); process_mode = PROCESS_MODE_ALWAYS
func _process(d: float) -> void:
	if not Settings.v.get("auto", true): if k != 1.0 or lite: k = 1.0; _apply()
	if not Settings.v.get("auto", true) or get_window().mode == Window.MODE_MINIMIZED: return
	_t += d; _s += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); _n += 1
	if _t < 1.0 or _n < 8: return
	var g := _s / _n; var lim := 1000.0 / clampf(DisplayServer.screen_get_refresh_rate(), 50.0, 75.0) * 0.86; _t = 0.0; _s = 0.0; _n = 0; var was := k
	if g > lim: k = maxf(0.55, k * clampf(sqrt(lim / g), 0.75, 0.95)); _bad += 1 if k <= 0.56 else 0
	elif g < lim * 0.60 and k < 1.0: k = minf(1.0, k * 1.08)
	if _bad >= 4 and not lite: lite = true   # совсем слабая карта: убрать воздух, отражения и мягкие тени в углах
	if absf(was - k) > 0.005 or lite: _apply()
func _apply() -> void:
	var r := get_tree().root; var s: float = float(Settings.v.scale) * (1.0 if Settings.v.high else 0.75) * k; r.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR; r.fsr_sharpness = 0.4; if absf(r.scaling_3d_scale - s) > 0.004: r.scaling_3d_scale = s
	var e := r.world_3d.environment if r.world_3d else null
	if e and lite: e.volumetric_fog_enabled = false; e.ssr_enabled = false; e.ssao_enabled = false

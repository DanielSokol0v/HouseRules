class_name WildMe extends Node
# клавиши своего бойца
var g: Wild
func b() -> WildBody: return g.bodies.get(Net.me())
func free_() -> void: pass
func ok() -> bool: var q := g.play.me(); return g.here() and q != null and not q.bot and not g.ui.busy() and not g.play.stopped() and not g.play.busy and not g.play.wheel.visible and b() != null and g.phase != "count"
func _input(e: InputEvent) -> void:
	if not g.here() or e.is_echo() or not ok(): return
	var m := b(); var used := true
	if e.is_action_pressed("hit"): m.punch()
	elif e.is_action_pressed("block"): m.take(true)
	elif e.is_action_released("block"): m.take(false)
	elif e.is_action_pressed("use"): m.lift()
	elif e.is_action_pressed("drop"): m.throw()
	elif e.is_action_pressed("sab"): m.shove()
	elif e.is_action_pressed("jump"): m.jump(); used = false
	else: used = false
	if used: get_viewport().set_input_as_handled()
func _physics_process(_d: float) -> void:
	var m := b(); if m == null or not g.here() or m.p == null: return
	if not m.p.bot: m.duck = ok() and Input.is_action_pressed("duck"); m.p.dash_run = Input.is_action_pressed("run"); m.p.low_walk = m.duck and m.slide <= 0.0 and m.able()
	m.p.frozen = g.phase == "count" and m.gone <= 0.0 or g.ui.busy()
	m.p.away = m.gone > 0.0 and g.phase in ["go", "round", "over"]
var _eye := Vector3(0, 9, 12)
func _process(d: float) -> void:   # рука камеры двигает её в физическом кадре, поэтому ставим здесь
	var m := b(); if m and g.here() and m.p and m.p.away: _watch(m, d)
func _watch(m: WildBody, d: float) -> void:   # вылетевший смотрит за дракой со стороны, мышь крутит вид
	var c := m.p.cam; if c == null: return
	var o := Vector3.ZERO; var n := 0; for id: int in g.pub.get("alive", []): if g.body(id) and id != m.id and g.body(id).position.y > -20.0: o += g.body(id).position; n += 1
	o = o / n if n else Vector3.ZERO; c.top_level = true; var to := o * 0.6 + Basis(Vector3.UP, m.p.yaw) * Basis(Vector3.RIGHT, clampf(m.p.pitch - 0.4, -1.3, -0.15)) * Vector3(0, 0, 12.5); _eye = _eye.lerp(to, 1.0 - exp(-3.0 * d)); c.global_position = _eye; c.look_at(o + Vector3(0, 0.6, 0))

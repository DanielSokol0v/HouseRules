class_name CasinoCrew extends Node3D
# жители лайнера: крупье, бармен, кассир, капитан, оркестр, гости, вор и незнакомец. Живут сами, на игру не влияют
const TALK := {
	"guest": ["Ставьте на красное. Или нет. Я призрак, мне всё равно", "Сто лет плывём, а суп всё тот же", "Вы не видели мои часы?", "Говорят, капитан выиграл этот корабль в кости", "Не доверяйте человеку в маске", "Мой муж ушёл за удачей в тысяча девятьсот двенадцатом", "Чудесный шторм сегодня", "Я поставила всё. И тело тоже", "Автомат у окна мне подмигнул", "Проигрыш отрезвляет лучше кофе", "Тут где-то был спасательный круг. Уже проиграли", "Танцуйте, пока пол не ушёл из-под ног"],
	"deal": ["Делайте ставки", "Стол ждёт", "Удача любит сидящих", "Карты сегодня добрые. Кажется", "Казино не хитрит. Ему незачем"],
	"barm": ["Что налить?", "От качки помогает второй бокал. От второго бокала помогает качка", "Поднос сам себя не разнесёт", "Кофе? Скучно, но честно"],
	"capt": ["Рында на носу бруса. Кто позвонит, тому полторы сотни", "Шторм? Это лёгкий ветерок", "Я этот корабль ещё ни разу не топил дважды", "Держитесь за что-нибудь. Желательно не за меня"],
	"cash": ["Заём без вопросов. Вопросы будут потом", "Долг красит только стену позора", "Триста на руки, триста тридцать в книгу"], "maid": ["Шляпа делает призрака", "Пропуск к своим стоит две тысячи. Без скидок", "Корона? Серьёзный выбор"],
	"mask": ["Подойди. Не бойся. Ну, немного бойся", "Есть предложение", "Я никогда не обманываю дважды"]}
const FACE := ["lady", "gent", "madam", "dandy", "miss", "sir", "gent"]
var g: Casino
var men: Array = []          # {f: Folk, k: кто, home: место, yaw}
var guests: Array[Folk] = []
var thief: Folk
var mask: Folk
var _sack: Node3D
var _glow: Array[Node3D] = []
var _t := 0.0
var _say := 3.0
func _folk(k: String, p: Vector3, yaw: float, who := "", role := "guest") -> Folk: var f := Folk.new(); f.kind = k; f.who = who; f.home_yaw = yaw; f.pitch = {"barm": 0.75, "capt": 0.68, "lady": 1.3, "madam": 1.2, "miss": 1.4, "mask": 0.6}.get(k, 0.92); add_child(f); f.position = p; f.rotation.y = yaw; f.turn = true; men.append({"f": f, "k": role, "home": p}); return f
func _ready() -> void:
	for v in g.deck().views:
		if v.k == "slot": continue
		var x := v.transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -1.08 if v.k in ["jack", "poker"] else -1.0)); var f := _folk("deal", x.origin, x.basis.get_euler().y, "", "deal"); f.act = "deal"; f.turn = false; f.set_meta("tab", v.i)
	for q: Array in g.deck().info.npc:
		var p := WildPlace.v(q, 1); match String(q[0]):
			"barm": _folk("barm", p + Vector3(0, 0.42, 0), PI, "Бармен", "barm")
			"cash": _folk("deal", p + Vector3(0, 0.66, 0), PI, "Кассир", "cash")
			"maid": _folk("maid", p + Vector3(0, 0.55, 0), PI, "Лавка", "maid")
			"capt": _folk("capt", p, q[4], "Капитан", "capt")
	for i in g.guests(): var f := _folk(FACE[i % FACE.size()], Vector3.ZERO, 0.0); f.turn = false; guests.append(f)
	var b := WildPlace.v(g.deck().info.band); for i in 3: var f := _folk(["gent", "miss", "dandy"][i], b + Vector3([-1.7, 0.0, 1.7][i], 0, 0.1), PI * 0.0, "", "band"); f.turn = false; f.act = "play"; f.set_meta("ph", i)
	var dr := Kit.kart("c_adrum"); dr.layers = 2; add_child(dr); var bb := dr.mesh.get_aabb(); dr.scale = Vector3.ONE * 0.62 / maxf(bb.size.x, bb.size.y); dr.position = b + Vector3(1.7, 0, -0.42) - Vector3(0, bb.position.y * dr.scale.x, 0)
	for q: Array in [["lady", Vector3(14.2, 0.42, -5.95), 0.0], ["sir", Vector3(19.7, 0.42, -5.95), 0.0], ["madam", Vector3(1.55, 0, 1.45), 0.8], ["gent", Vector3(-1.5, 0, -1.5), -2.4], ["miss", Vector3(1.6, 0, -1.4), 2.3], ["dandy", Vector3(-6.7, 0, -0.3), PI], ["lady", Vector3(6.9, 0, 2.4), 0.6], ["sir", Vector3(2.35, 0, -4.2), 1.0], ["miss", Vector3(-9.0, 0, -7.0), 2.6], ["gent", Vector3(9.6, 0, -4.0), 1.9], ["lady", Vector3(-7.6, 0, 6.9), 1.6], ["dandy", Vector3(7.7, 0, 5.2), -1.4], ["miss", Vector3(14.6, 0, 3.6), -1.8], ["gent", Vector3(19.4, 0, 1.2), 1.4], ["dandy", Vector3(-13.6, 0, -7.4), PI]]: _folk(q[0], q[1], q[2])
	thief = _folk("sir", Vector3.ZERO, 0.0, "", "thief"); thief.turn = false; _sack = Kit.kart("c_z_sack"); _sack.layers = 2; thief.add_child(_sack); _sack.position = Vector3(0.12, 0.45, 0.30); _sack.scale = Vector3.ONE * 1.3; mask = _folk("mask", Vector3.ZERO, 0.0, "Незнакомец", "mask")
func joy(p: Vector3, r := 7.0) -> void:
	for q: Dictionary in men: if q.f.visible and q.f.global_position.distance_to(p) < r: q.f.wave(); q.f.watch = p + Vector3(0, 0.8, 0)
	if r > 5.0: Snd.at("z_cheer", self, -2.0)
func fear() -> void: for q: Dictionary in men: if q.f.visible: q.f.startle()
func pour() -> void: for q: Dictionary in men: if q.k == "barm": q.f.wave(); q.f.speak(["Ваше здоровье!", "До дна, пока не качнуло", "Хороший выбор"].pick_random())
func thank(p: Vector3) -> void: for f in guests: if f.global_position.distance_to(p) < 1.5: f.wave(); f.speak(["Благодарю!", "Какая прелесть", "Вы лучший на этом корыте"].pick_random())
func call_out(i: int, t: String) -> void: for q: Dictionary in men: if q.f.get_meta("tab", -1) == i: q.f.speak(t)
func _process(d: float) -> void:
	if not g.here(): return
	_t += d; _say -= d; var c := g.clock; var pl := g.play.me(); var o := pl.position if pl else Vector3.ZERO; var L := g.deck()
	for i in guests.size():
		var f := guests[i]; var q := L.guest(i, c); f.position = f.position.lerp(q[0], 1.0 - exp(-8.0 * d)) if f.position.distance_to(q[0]) < 3.0 else q[0]; f.glide = lerpf(f.glide, 0.6 if q[2] else 0.0, 1.0 - exp(-4.0 * d)); var yw: float = q[1]
		if not q[2] and o.distance_to(f.position) < 3.0: yw = atan2(f.position.x - o.x, f.position.z - o.z)
		f.rotation.y = lerp_angle(f.rotation.y, yw, 1.0 - exp(-4.0 * d))
	thief.visible = g.ev() == "thief"; if thief.visible: var q := L.guest(-1, c); thief.position = q[0]; thief.rotation.y = lerp_angle(thief.rotation.y, q[1], 1.0 - exp(-9.0 * d)); thief.glide = 1.4
	mask.visible = g.ev() == "mask"; if mask.visible: mask.position = WildPlace.v(g.pub.ev.at)
	for q: Dictionary in men:
		var f: Folk = q.f; var dist := f.global_position.distance_to(o); f.process_mode = Node.PROCESS_MODE_INHERIT if dist < 24.0 and f.visible else Node.PROCESS_MODE_DISABLED
		if dist < 3.6: f.watch = o + Vector3(0, 0.75, 0)
		elif _t > 1.2: f.watch = null
		if L.gale > 0.0 and f._b: f._b.rotation.z += L.roll.x * 2.0
	if _t > 1.2: _t = 0.0
	if _say < 0.0:
		_say = randf_range(5.0, 11.0); var near := men.filter(func(q: Dictionary) -> bool: return q.f.visible and q.k in TALK and not q.f.talking() and q.f.global_position.distance_to(o) < 4.2); if near and g.phase == "wait": var q: Dictionary = near.pick_random(); if not (q.k == "deal" and g.seated(Net.me())): q.f.speak(TALK[q.k].pick_random())
	var want: Array = g.pub.ev.glow if g.ev() == "dark" else []
	while _glow.size() < want.size(): var n := Kit.kart("c_z_c100"); n.layers = 2; n.scale = Vector3.ONE * 2.6; var l := OmniLight3D.new(); l.light_color = UI.GOLD; l.light_energy = 0.8; l.omni_range = 1.6; l.position.y = 0.2; n.add_child(l); add_child(n); _glow.append(n)
	while _glow.size() > want.size(): _glow.pop_back().queue_free()
	for i in want.size(): _glow[i].visible = not want[i].is_empty(); if want[i]: _glow[i].position = WildPlace.v(want[i]) + Vector3(0, 0.25 + 0.06 * sin(c * 3.0 + i), 0); _glow[i].rotation = Vector3(1.2, c * 2.0 + i, 0)

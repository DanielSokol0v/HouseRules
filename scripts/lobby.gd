class_name Lobby extends Node3D
# жизнь дома между играми: жильцы, которые замечают гостей, и вещи, которые можно трогать. Нажатия видят все
const PATH := [[-10.4, 0.8, 7.0], [-10.4, -4.8, 7.0], [-5.2, -4.8, 0.0], [-5.2, -16.5, 6.0], [-5.2, -2.0, 0.0], [0.0, 0.8, 0.0], [5.2, -2.0, 0.0], [5.2, -16.5, 6.0], [5.2, -4.8, 0.0], [10.4, -4.8, 7.0], [10.4, 0.8, 7.0], [5.2, 0.5, 0.0], [0.0, 1.8, 0.0], [-5.2, 0.5, 0.0]]
const TUNES := [[[4, 2], [4, 2], [5, 2], [7, 2], [7, 2], [5, 2], [4, 2], [2, 2], [0, 2], [0, 2], [2, 2], [4, 2], [4, 3], [2, 1], [2, 4]], [[12, 1], [11, 1], [12, 1], [11, 1], [12, 1], [7, 1], [10, 1], [8, 1], [5, 3], [-4, 1], [0, 1], [5, 1], [7, 3], [0, 1], [4, 1], [7, 1], [8, 3]], [[0, 2], [3, 2], [7, 2], [12, 3], [11, 1], [8, 2], [7, 4], [5, 2], [3, 2], [2, 2], [0, 4]]]
const SAY := {
	"porter": ["Добро пожаловать. Ключей нет, все комнаты заняты играми.", "Дом за ночь вырос, вы не заметили? За лестницей три новые двери: слева зима, справа казино и телешоу. Подвал слева, за решёткой, но я бы не ходил.", "Правила дома простые: не бегать, не кричать, не умирать. Последнее уже никто не соблюдает.", "Хозяин сегодня в духе. В каком именно, лучше не спрашивать.", "Чемоданы оставьте тут. Их всё равно никто не заберёт, проверено в 1912 году.", "Усы настоящие. Всё остальное призрачное."],
	"maid": ["Ой! Вы меня напугали. Обычно это моя работа.", "Триста лет протираю пыль. Пыль ведёт.", "Не топчите ковёр, я его только что пропылесосила. Собой.", "В подвале я не убираюсь. Там кто-то уже прибирает. Людей.", "Рыцари опять шептались ночью. Обсуждали ваши причёски."],
	"pian": ["Заказывайте музыку! Беру аплодисментами.", "Этот рояль расстроен. Я тоже, но мы держимся.", "Публика нынче живая. Редкость.", "Тише, сейчас будет моя любимая часть. Вот она. Пропустили."],
	"bone": ["Эй! Вы не видели мою кожу? Нет? Ну ладно, ладно.", "Череп на полу это Геннадий. Он спорил с хозяином про правила.", "Маньяк честный малый: сначала шаги, потом тесак. Слушайте шаги.", "В поместье не бегите от дворецкого по прямой. По прямой он быстрее.", "В театре смотрите, кто молчит. И кто слишком много говорит. То есть на всех.", "Сижу тут за караоке. Зато какая акустика."],
	"cat": ["Мр-р-р.", "Мяу? Мяу.", "Кот призрачный, а шерсть на брюках настоящая.", "Мр-р... кусь."]}
var play: Node
var folk := {}
var spots: Array = []      # [имя, точка, подпись, радиус]
var _near := ""
var _gram: Node3D
var _disc: Node3D
var _spin := 0.0
var _cat: Array[Node3D] = []
var _purr := 0.0
var _t := 0.0
var _said := {}
var _met := {}
var _tune := 0
var _busy := 0.0
var _flare: OmniLight3D
var _heat := 0.0
func _thing(n: String, p: Vector3, yaw: float, box := Vector3.ZERO) -> MeshInstance3D:
	var o := Folk.part(n, self, p); o.rotation.y = yaw
	if box != Vector3.ZERO: var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = box; c.shape = s; c.position.y = box.y / 2; b.add_child(c); o.add_child(b)
	return o
func _folk(k: String, who: String, p: Vector3, yaw: float, pitch: float) -> Folk:
	var f := Folk.new(); f.kind = k; f.who = who; f.pitch = pitch; f.position = p; f.rotation.y = yaw; f.home_yaw = yaw; add_child(f); folk[k] = f; return f
func _ready() -> void:
	var c := Hall.CELLAR; _thing("desk", Vector3(4.3, 0, 4.2), PI / 2, Vector3(1.9, 0.9, 0.52)); _folk("porter", "Савелий, портье", Vector3(5.05, 0.30, 4.2), PI / 2, 0.72).turn = true
	_folk("pian", "Модест, пианист", Vector3(5.33, 0.20, 10.68), PI + 0.35, 0.86).act = "play"; _folk("maid", "Клавдия, горничная", Vector3(-10.4, 0, 0.8), 0.0, 1.35)
	var b := _folk("bone", "Костя, узник", c + Vector3(4.86, 0.07, -10.12), 2.61, 0.62); b.scale = Vector3.ONE * 0.94
	_gram = _thing("gram", Vector3(-9.7, 0, 12.9), 0.25 + PI * 0.0, Vector3(0.5, 0.85, 0.46)); _disc = Folk.part("disc", _gram, Vector3(-0.02, 0.822, -0.02))
	var ct := Node3D.new(); ct.position = Vector3(-5.62, 0.53, 10.0); ct.rotation.y = PI / 2 - 0.4; add_child(ct); Folk.part("cat", ct); _cat = [ct, Folk.part("cat_h", ct, Vector3(0, 0.205, -0.145)), Folk.part("cat_t", ct, Vector3(0, 0.17, 0.165))]
	for q: Array in [[Vector3(-1.75, 0, -9.9), 0.35 + PI, "ПОДМЕНА", "Театр. 4-12 гостей.\nОдин из вас чужой.\n\nСвои чинят сцену\nи ищут чужака.\nЧужой мешает и ест.\n\nЗаметили тело?\nЗвоните в колокол."], [Vector3(-5.3, 0, 0.55), -PI / 2 - 0.35, "МАНЬЯК", "Лагерь. 2-12 гостей.\nОдин с тесаком.\n\nСоберите детали,\nпочините машину\nи уезжайте.\n\nСлышите шаги?\nНе дышите."], [Vector3(5.3, 0, 0.55), PI / 2 + 0.35, "ПОМЕСТЬЕ", "Особняк. 1-12 гостей.\nВодит дворецкий.\n\nРазгадайте загадки,\nсоберите дары,\nзакончите обряд.\n\nОн считает до ста.\nСейчас 99."]]:
		var e := _thing("east", c + q[0], q[1], Vector3(0.7, 1.5, 0.3)); var h := Label3D.new(); h.text = q[2]; h.font = UI.bold(900); h.font_size = 80; h.pixel_size = 0.0014; h.modulate = Color("8a0f12"); h.outline_size = 0; var t := Label3D.new(); t.text = q[3]; t.font = UI.bold(700); t.font_size = 52; t.pixel_size = 0.00115; t.modulate = Color("2c1a1c"); t.outline_size = 0; t.line_spacing = -4.0
		for l: Label3D in [h, t]: l.shaded = false; l.double_sided = false; l.rotation = Vector3(0.05, PI, 0); l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; e.add_child(l)
		var o := OmniLight3D.new(); o.light_color = Color("ffd9a0"); o.light_energy = 0.55; o.omni_range = 2.4; o.light_cull_mask = 2; o.light_specular = 0.0; o.position = Vector3(0.1, 1.7, -1.0); e.add_child(o); h.position = Vector3(0, 1.375, -0.085); t.position = Vector3(0, 0.95, -0.056)
	_flare = OmniLight3D.new(); _flare.light_color = Color("ff9a4a"); _flare.omni_range = 9.0; _flare.light_energy = 0.0; _flare.light_cull_mask = 2; _flare.position = Vector3(-10.6, 0.9, 10); add_child(_flare)
	spots = [["porter", Vector3(4.0, 0, 4.2), "поговорить с портье", 1.7], ["bell", Vector3(4.0, 0, 3.4), "позвонить в звонок", 1.0], ["pian", Vector3(5.0, 0, 10.2), "заказать музыку", 1.8], ["gram", Vector3(-9.7, 0, 12.5), "сменить пластинку", 1.5], ["cat", Vector3(-5.4, 0, 10), "погладить кота", 1.4], ["fire", Vector3(-10.9, 0, 10), "подуть на угли", 1.6], ["clock", Vector3(11.4, 0, 12.9), "который час?", 1.6], ["arm0", Vector3(-4.0, 0, -8.1), "отдать честь рыцарю", 1.3], ["arm1", Vector3(4.0, 0, -8.1), "отдать честь рыцарю", 1.3], ["books", Vector3(11.2, 0, 10), "вытащить книгу", 1.7],
		["bone", c + Vector3(4.5, 0, -9.4), "поговорить с узником", 1.8], ["stove", c + Vector3(-5.4, 0, 3.6), "заглянуть в печь", 1.6], ["doll", c + Vector3(-3.9, 0, 6.7), "посмотреть кукле в глаза", 1.5], ["barrel", c + Vector3(-5.6, 0, 0.75), "постучать по бочке", 1.1], ["cable", c + Vector3(3.2, 0, 7.0), "понюхать банку", 1.4], ["maid", Vector3(0, -99, 0), "", 0.1]]
func hint() -> String: return "" if _near == "" else Settings.key("use") + "  " + _label
var _label := ""
func use() -> void:
	if _near != "" and _busy <= 0.0: _busy = 0.35; _act.rpc(_near, randi() % 1000)
func _line(k: String, r: int) -> String:   # по кругу, чтобы не повторяться
	if not k in _said: _said[k] = r % (SAY[k] as Array).size()
	_said[k] = (int(_said[k]) + 1) % (SAY[k] as Array).size(); return SAY[k][_said[k]]
func _node(p: Vector3, life := 8.0) -> Node3D: var n := Node3D.new(); n.position = p; add_child(n); get_tree().create_timer(life).timeout.connect(n.queue_free); return n
func _tell(p: Vector3, t: String) -> void:   # подпись над вещью
	var l := Label3D.new(); l.text = t; l.font = UI.bold(700); l.font_size = 44; l.pixel_size = 0.0026; l.outline_size = 16; l.outline_modulate = Color(0.05, 0.02, 0.08); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.shaded = false; l.width = 720; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.position = p; add_child(l); var w := l.create_tween(); w.tween_property(l, "position:y", p.y + 0.25, 3.5); w.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_delay(2.7); w.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.8).set_delay(2.7); w.tween_callback(l.queue_free)
@rpc("any_peer", "call_local", "reliable") func _act(id: String, r: int) -> void:
	if not is_visible_in_tree(): return
	var i := spots.find_custom(func(q: Array) -> bool: return q[0] == id); if i < 0: return
	var p: Vector3 = spots[i][1]
	match id:
		"porter", "bone": (folk[id] as Folk).speak(_line(id, r))
		"maid": (folk.maid as Folk).startle(); (folk.maid as Folk).speak(_line("maid", r))
		"bell": Snd.at("h_bell" if ResourceLoader.exists("res://audio/h_bell.wav") else "h_chime", _node(Vector3(4.3, 1.0, 3.9)), -4.0, 1.9); (folk.porter as Folk).wave(); if not (folk.porter as Folk).talking(): (folk.porter as Folk).speak(["Слышу, слышу. Я в метре от вас.", "Обслуживание номеров закрыто с 1912 года.", "Ещё раз звякнете, и я начну звенеть в ответ."][r % 3])
		"pian": _music(r)
		"gram": _spin = 6.0; _tune += 1; Snd.at("click", _gram, -4.0); Snd.at("s_crank", _gram, -10.0, 1.4); Snd.music(["m_hall", "m_hall2", "m_carnival", "m_tale"][_tune % 4], -13.0, 1.2); _tell(Vector3(-9.7, 1.7, 12.7), ["Вечер в особняке", "Полночь без хозяев", "Бродячий цирк", "Сказка на ночь"][_tune % 4])
		"cat": _purr = 3.5; Snd.at("talk%d" % (r % 8), _cat[0], -6.0, 2.1); _tell(Vector3(-5.6, 1.35, 10), SAY.cat[r % 4])
		"fire": _heat = 1.0; Snd.at("whoosh", _node(p), -4.0, 0.8); var s := Gfx.sparks(60, 1.6, Vector3(0.15, 0.1, 0.5), Vector3(0.35, 1, 0), 1.6, 0.035, Color(1.0, 0.5, 0.12) * 3.0, Vector3(0.2, 0.6, 0)); s.one_shot = true; s.position = Vector3(-11.4, 0.5, 10); add_child(s); get_tree().create_timer(4.0).timeout.connect(s.queue_free)
		"clock": var t := Time.get_time_dict_from_system(); Snd.at("h_chime", _node(p + Vector3(0, 2, 0)), -2.0); _tell(p + Vector3(-0.4, 2.0, -0.4), "%02d:%02d. Самое время для глупостей" % [t.hour, t.minute])
		"arm0", "arm1": Snd.at("knock", _node(p + Vector3(0, 1, 0)), -4.0, 1.7); Snd.at("creak", _node(p + Vector3(0, 1, 0)), -8.0, 1.5); _tell(p + Vector3(0, 2.0, 0), ["Вольно.", "Рыцарь сделал вид, что пустой.", "Внутри кто-то чихнул.", "Он отдал честь. Вам показалось."][r % 4])
		"books": Snd.at("q_page", _node(p + Vector3(0, 1.2, 0)), -2.0); _tell(p + Vector3(-0.6, 1.8, 0), ["«Как выйти из дома». Страницы пустые.", "«1001 оправдание проигравшего», зачитана до дыр.", "«Кто убил дворецкого». Последняя глава вырвана дворецким.", "«Кулинария для призраков»: берём ничего, солим.", "Это не книга, это ручка. Стена задумалась и передумала."][r % 5])
		"stove": Snd.at("fire", _node(p, 3.0), 2.0); Snd.at("h_giggle", _node(p + Vector3(-0.6, 0.8, 0)), -8.0, 0.8); _tell(p + Vector3(0.2, 1.5, 0), "Из печи посмотрели в ответ")
		"doll": hall_flick(); Snd.at("h_static", _node(p, 2.0), -14.0); Snd.at("h_giggle", _node(p + Vector3(0, 0.8, 0)), -4.0, 1.25); _tell(p + Vector3(0, 1.4, 0), "Она моргнула первой")
		"barrel": Snd.at("knock", _node(p), -2.0, 1.1); get_tree().create_timer(0.9).timeout.connect(func() -> void: Snd.at("knock", _node(p), 0.0, 0.75); _tell(p + Vector3(0.2, 1.3, 0), ["Постучали в ответ", "Занято!", "Там кто-то считает до ста"][r % 3]))
		"cable": Snd.at("drip", _node(p), -2.0); _tell(p + Vector3(0, 1.8, -0.2), ["Огурцы. Почти наверняка огурцы.", "На этикетке ваше имя.", "Содержимое помахало."][r % 3])
func hall_flick() -> void: (get_parent() as Hall).cellar.flicker(0.8)
var _playing := false
func _music(r: int) -> void:
	var f: Folk = folk.pian; if _playing: f.speak("Дайте доиграть!"); return
	_playing = true; f.speak(_line("pian", r)); Snd.duck(true); var n := _node(Vector3(5.6, 0.9, 11.4), 40.0); var tn: Array = TUNES[r % TUNES.size()]
	for q: Array in tn:
		if not is_instance_valid(n) or not is_visible_in_tree(): break
		Snd.at("h_note", n, 4.0, pow(2.0, float(q[0]) / 12.0)); Snd.at("h_note", n, -6.0, pow(2.0, (float(q[0]) - 12.0) / 12.0)); await get_tree().create_timer(0.17 * float(q[1])).timeout
	Snd.duck(false); await get_tree().create_timer(1.0).timeout; _playing = false
func _maid() -> void:   # обход по общему времени: у всех она в одном месте
	var f: Folk = folk.maid; var tot := 0.0; var n := PATH.size()
	for i in n: tot += float(PATH[i][2]) + Vector2(PATH[i][0], PATH[i][1]).distance_to(Vector2(PATH[(i + 1) % n][0], PATH[(i + 1) % n][1])) / 0.85
	var u := fmod(Time.get_unix_time_from_system(), tot)
	for i in n:
		var a := Vector3(PATH[i][0], 0, PATH[i][1]); var b := Vector3(PATH[(i + 1) % n][0], 0, PATH[(i + 1) % n][1])
		if u < float(PATH[i][2]): f.position = a; f.glide = lerpf(f.glide, 0.0, 0.05); f.act = "dust"; var w := Vector3(signf(a.x) * 12.0, 0, a.z) if absf(a.x) > 6.0 else Vector3(a.x, 0, -19.5); if f.watch == null: f.rotation.y = lerp_angle(f.rotation.y, atan2(a.x - w.x, a.z - w.z), 0.05); return
		u -= float(PATH[i][2]); var L := a.distance_to(b) / 0.85
		if u < L: f.position = a.lerp(b, u / L); f.glide = lerpf(f.glide, 1.0, 0.05); f.act = "idle"; f.rotation.y = lerp_angle(f.rotation.y, atan2(a.x - b.x, a.z - b.z), 0.07); return
		u -= L
func _process(d: float) -> void:
	if play == null or not is_visible_in_tree(): return
	_t += d; _busy -= d; _maid(); var m: Player = play.me(); var ps: Array = play.players.values()
	_spin = maxf(0.0, _spin - d); _disc.rotation.y -= d * (3.4 + _spin * 3.0); _gram.scale = Vector3.ONE * (1.0 + 0.012 * absf(sin(_t * 6.0)))
	_heat = maxf(0.0, _heat - d * 0.7); _flare.light_energy = _heat * 5.0; _purr = maxf(0.0, _purr - d)
	_cat[0].scale = Vector3.ONE * (1.0 + (0.02 * sin(_t * 26.0) if _purr > 0.0 else 0.015 * sin(_t * 1.8))); _cat[2].rotation = Vector3(0, 0, 0.45 * sin(_t * (4.0 if _purr > 0.0 else 1.3)))
	var cat_look := Vector2(0.4 * sin(_t * 0.31), 0.1 * sin(_t * 0.5))
	for k: String in folk:   # кто ближе, на того и смотрят; на крик вздрагивают
		var f: Folk = folk[k]; var best: Player = null; var bl := 5.5
		for p: Player in ps: if is_instance_valid(p) and absf(p.position.y - f.position.y) < 2.5: var l := p.position.distance_to(f.position); if l < bl: bl = l; best = p
		f.watch = best.position + Vector3(0, 0.85, 0) if best and not (k == "pian" and _playing) else null
		if best:
			var key := "%s%d" % [k, best.id]; if not key in _met or _t - float(_met[key]) > 90.0: f.wave()
			_met[key] = _t; if best._talk > 0.35 and best._manner == 2 and f.hush <= 0.0: f.startle()
			if k == "maid" and bl < 0.7 and f.hush <= 0.0 and not f.talking() and best == m: _act.rpc("maid", randi() % 1000)
	if m:
		var g := m.position - _cat[0].position; if g.length() < 4.0: cat_look = Vector2(clampf(wrapf(atan2(-g.x, -g.z) - _cat[0].rotation.y, -PI, PI), -1.1, 1.1), 0.25)
		_near = ""; var bl := 99.0
		for q: Array in spots: var l := m.position.distance_to(q[1]) / float(q[3]); if l < 1.0 and l < bl and not q[0] == "maid": bl = l; _near = q[0]; _label = q[2]
		var mp := (folk.maid as Folk).position; if _near == "" and m.position.distance_to(mp) < 1.8: _near = "maid"; _label = "поговорить с горничной"
	_cat[1].rotation = _cat[1].rotation.lerp(Vector3(cat_look.y, cat_look.x, 0), 1.0 - exp(-4.0 * d))

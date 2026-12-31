class_name Quiz extends Wild
# режим «ШОУ ХОХОТУНА»: викторина в телестудии. Ход шоу ведёт хозяин одной цепочкой шагов, у всех на экране текущий шаг pub.step. Ответы принимает и считает только хозяин
const LENS := [["короткое", 4], ["обычное", 7], ["полное", 10]]
const ROUNDS := {
	"board": ["КАТЕГОРИИ", "Выбираем клетку на табло, отвечают все. Кто выбирал, рискует и получает больше"],
	"buzz": ["КТО БЫСТРЕЕ", "Первый нажавший кнопку отвечает. Ошибся, очередь за остальными"],
	"pic": ["УГАДАЙ ИЗОБРАЖЕНИЕ", "Картинка проясняется. Чем раньше угадали, тем больше очков"],
	"odd": ["ЧТО ИЗМЕНИЛОСЬ", "Запомните сцену. Потом укажите мышью три места, где стало иначе"],
	"truth": ["ПРАВДА ИЛИ ЛОЖЬ", "Бегите: слева зелёное поле «правда», справа красное «ложь»"],
	"seq": ["ПОСЛЕДОВАТЕЛЬНОСТЬ", "Нажимайте предметы на сцене в верном порядке"],
	"rev": ["ВОПРОС НАОБОРОТ", "Ответ уже есть. Придумайте к нему вопрос, лучший выберет зал"],
	"bluff": ["БЛЕФ", "Всем дали правду, одному ложь. Намекайте осторожно и ищите обманщика"],
	"stake": ["РИСКОВАННАЯ СТАВКА", "Сначала ставка, потом вопрос"],
	"move": ["ФИЗКУЛЬТУРА", "Мозги отдыхают, лапы работают"],
	"final": ["ФИНАЛ", "Три вопроса, каждый дороже прежнего"]}
const EVENTS := {
	"box": ["ЧЁРНЫЙ ЯЩИК", "Вопрос внутри. Ставить надо вслепую. Если вопрос трудный, выигрыш двойной"],
	"double": ["ДВОЙНАЯ СТАВКА", "Можно рискнуть всем счётом: удвоить или обнулить"],
	"traitor": ["ТАЙНЫЙ ПРЕДАТЕЛЬ", "Одному из вас дали секретное задание на следующий раунд. Следите друг за другом"],
	"chance": ["ПОСЛЕДНИЙ ШАНС", "Отстающие получают вопрос, который подтянет их к лидеру"],
	"absurd": ["АБСУРДНЫЙ ВОПРОС", "Логика вышла покурить. Отвечайте, как чувствуете"],
	"flip": ["ПЕРЕВОРОТ ТАБЛО", "Весь следующий раунд отстающим очки вдвойне, лидеру вполовину"],
	"surprise": ["СЮРПРИЗ ВЕДУЩЕГО", ""]}
const SPOTS := [[-5, 1], [5, 1], [0, 1.8], [-9, -5], [9, -5], [-11.5, 1.5], [11.5, 1.5], [-7, -3], [7, -3], [-3, .5], [3, .5], [-11, -7], [6, -8]]
const FIND := {"chair": "стул", "fish": "рыбу", "beach": "мяч", "candela": "канделябр", "pillow": "подушку", "bat": "весло", "crown": "корону", "bomb": "", "pres": "подарок"}
var bank: QuizBank
var mine := {}               # только моё: тайная карточка, выбор на этом шаге
var _n := 0
func _ready() -> void:
	name = "Quiz"; pid = "quiz"; process_physics_priority = -10; words = {"again": "Ещё одно шоу", "soon": "Скоро новое шоу"}; opt = {"mode": 0, "map": 0, "mod": 0, "bots": 0, "len": 1}
	rules = WildRules.new(); rules.g = self; me_ = QuizMe.new(); me_.g = self; add_child(me_); ui = QuizUI.new(); ui.g = self; play.hud.add_child(ui)
func deck() -> QuizPlace: return play.place as QuizPlace
func mode() -> String: return "last"
func mod() -> String: return ""
func teams() -> bool: return false
func needs_foe() -> bool: return false
func mname() -> String: return "ШОУ ХОХОТУНА"
func mnote() -> String: return "Викторина"
func pname() -> String: return "студия"
func arms() -> Array: return []
func idle_text() -> String: return "%s: доска шоу" % Settings.key("map")
func step() -> Dictionary: return pub.get("step", {})
func pts(id: int) -> int: return int(pub.get("pts", {}).get(id, 0))
func pod(id: int) -> int: return int(pub.get("pod", {}).get(id, -1))
func seated(id: int) -> bool: return phase in ["show", "over"] and pod(id) >= 0 and not step().get("free", false)
func men() -> Array: return pub.get("pts", {}).keys().filter(func(id: int) -> bool: return id in Net.players and id in Net.here)
func foe(a: int, b: int) -> bool: return a != b and b in folk
# ---------- хозяин: подготовка
func opening() -> void: super(); pub.merge({"map": "studio", "pts": {}, "pod": {}, "step": {}, "done": []}, true); _push()
func close() -> void: S = {}; super()
func set_opt(k: String, v: int) -> void: if multiplayer.is_server() and phase == "wait": opt[k] = v; pub.opt = opt; _push()
func joined(id: int) -> void:
	if phase == "show": _seat(id)
	_push()
func _seat(id: int) -> void:
	if id in pub.pod: return
	for i: int in [5, 6, 4, 7, 3, 8, 2, 9, 1, 10, 0, 11]:
		if not i in pub.pod.values(): pub.pod[id] = i; break
	pub.pts[id] = 0; S.stat[id] = {"right": 0, "wrong": 0, "fast": 0, "lie": 0, "row": 0, "best": 0}
func gone(id: int) -> void:
	if on() and pub.has("pts"): pub.pts.erase(id); pub.pod.erase(id); if S.has("want"): S.want.erase(id)
	super(id)
func start() -> void:
	if not multiplayer.is_server() or phase != "wait" or not here() or not ready_all(): return
	_wipe_items(); S = _blank(); S.merge({"run": randi(), "stat": {}, "want": [], "ans": {}, "judge": Callable(), "mod": "", "odd": "", "tr": {}}, true);
	bank = QuizBank.load_(); pub.pts = {}; pub.pod = {}; pub.erase("res"); pub.done = []; var l: Array = Net.here.keys().filter(func(i: int) -> bool: return i in Net.players); l.sort()
	for id: int in l: _seat(id)
	phase = "show"; _show()
func again() -> void:
	if not multiplayer.is_server() or phase != "over": return
	_wipe_items(); S = _blank(); pub.pts = {}; pub.pod = {}; pub.step = {}; pub.erase("res"); phase = "wait"; _push(); _all(&"_wake", [])
func stop() -> void:   # хозяин прерывает шоу
	if multiplayer.is_server() and phase == "show": phase = "over"; again()
# ---------- хозяин: кирпичики шоу. Каждая ждущая функция возвращает false, если шоу уже прервали
func _alive(r: int) -> bool: return phase == "show" and int(S.get("run", -1)) == r and here()
func w(t: float) -> bool:
	var r := int(S.get("run", -1)); var e := clock + t
	while clock < e:
		await get_tree().physics_frame
		if not is_inside_tree() or not _alive(r): return false
	return _alive(r)
func _beat(k: String, d: Dictionary, sec: float, want: Array = [], judge := Callable()) -> void:
	_n += 1; var s := {"n": _n, "k": k, "t0": clock, "t1": clock + sec, "want": want}; s.merge(d, true); pub.step = s; pub.done = []; S.want = want.duplicate(); S.ans = {}; S.judge = judge; _push()
func _wait() -> bool:   # пока не ответят все или не выйдет время
	var r := int(S.get("run", -1)); var e := float(pub.step.t1) + 0.35
	while clock < e and not S.want.all(func(id: int) -> bool: return id in S.ans):
		await get_tree().physics_frame
		if not is_inside_tree() or not _alive(r): return false
	return _alive(r)
func answer(v: Variant) -> void:
	if step(): _ans.rpc_id(1, int(step().n), v)
@rpc("any_peer", "call_local", "reliable") func _ans(n: int, v: Variant) -> void:
	if not multiplayer.is_server() or phase != "show" or not pub.get("step") or n != int(pub.step.n): return
	var id := _by(); if not id in S.want or id in S.ans or clock > float(pub.step.t1) + 0.3 or not _fair(pub.step, v): return
	if v is String: v = v.strip_edges().left(int(pub.step.get("max", 40)))
	var r: int = S.judge.call(id, v) if S.judge.is_valid() else 1
	if r == 1: S.ans[id] = [v, clock - float(pub.step.t0)]; pub.done.append(id); _all(&"_did", [n, id])
	elif r == -1: _to(id, &"_nope", [])
static func _fair(s: Dictionary, v: Variant) -> bool:   # чужое и испорченное не принимаем
	match String(s.k):
		"type", "pic", "ring": return v is String and v.strip_edges() != "" and v.length() <= 200
		"board", "pick", "stake": return v is int
		"buzz", "react": return v is float or v is int
		"odd", "seq", "keys":
			if not v is Array or v.size() > 12 or not v.all(func(q: Variant) -> bool: return q is int and q >= 0 and q < 12): return false
			if s.k == "keys": return true
			for i in v.size(): if v.find(v[i]) != i: return false
			return true
	return false
func _pay(id: int, n: int) -> int:   # все очки проходят здесь
	if not id in pub.pts: return 0
	if S.mod == "flip" and n > 0 and pub.pts.size() > 1:
		var l: Array = pub.pts.values(); l.sort(); if pts(id) >= int(l[-1]) and pts(id) > 0: n /= 2
		elif pts(id) <= int(l[l.size() / 2]): n *= 2
	if S.odd == "fast" and n > 0: n *= 2
	var was := pts(id); pub.pts[id] = maxi(0, was + n); return pts(id) - was
func _mark(id: int, ok: bool, t := 99.0) -> void:
	var s: Dictionary = S.stat.get(id, {}); if s.is_empty(): return
	s["right" if ok else "wrong"] += 1; s.row = s.row + 1 if ok else 0; s.best = maxi(s.best, s.row); if ok and t < 5.0: s.fast += 1
	if not ok and S.tr.get("id", 0) == id: S.tr.miss += 1
func _reveal(title: String, answer_: String, res: Dictionary, note := "", sec := 5.0) -> bool:   # res: номер -> [верно ли 1/0/-1, что ответил, сколько очков]
	var ok := res.keys().filter(func(i: int) -> bool: return res[i][0] == 1); var no := res.keys().filter(func(i: int) -> bool: return res[i][0] == 0); var mute := res.keys().filter(func(i: int) -> bool: return res[i][0] == -1)
	var line := ""; var hot := ok.filter(func(i: int) -> bool: return int(S.stat.get(i, {}).get("row", 0)) == 3)
	if hot: line = bank.line("streak", {"имя": who(hot[0])})
	elif ok.size() == 1 and res.size() > 1: line = bank.line("right_one", {"имя": who(ok[0])})
	elif no and randf() < 0.6 and String(res[no[0]][1]).length() > 2: var i: int = no.pick_random(); line = bank.line("funny", {"имя": who(i), "ответ": res[i][1]})
	elif mute and randf() < 0.5: line = bank.line("silent", {"имя": who(mute.pick_random())})
	else: line = bank.line("right_all" if ok.size() == res.size() else "wrong_all" if ok.is_empty() else "some")
	_beat("show", {"title": title, "ans": answer_, "note": note, "res": res, "line": line}, sec)
	event("qz_res", ok.size() - no.size() - mute.size(), Vector3(ok.size(), res.size(), 0)); _voice("qs_ok" if ok else "qs_bad", 4)
	return await w(sec)
func _voice(k: String, n := 0) -> void: _all(&"_talk", [k + (str(1 + randi() % n) if n else "")])
func _q(s: String) -> String: return s.reverse() if S.odd == "back" else s
func _sec(t: float) -> float: return t * 0.55 if S.odd == "fast" else t
func _splash(k: String, a: Array, voice: String, sec := 5.0, extra := {}) -> bool: var d := {"title": a[0], "text": a[1], "cam": "host", "id": k}; d.merge(extra, true); _beat("info", d, sec); event("qz_title"); _voice(voice); return await w(sec)
func _quiz_(title: String, q: Array, sec: float, want: Array, d := {}) -> bool: var e := {"title": title, "q": _q(q[1]), "cat": d.get("cat", "")}; e.merge(d, true); _beat("type", e, _sec(sec), want); return await _wait()
# ---------- хозяин: шоу целиком
func _show() -> void:
	event("qz_begin"); if not await _splash("intro", ["ШОУ ХОХОТУНА", "Прямой эфир из места, где нет часов и совести"], "qs_intro", 6.0): return
	for id: int in men(): _beat("meet", {"cam": id, "text": bank.line("meet", {"имя": who(id)}), "id": id}, 3.4 if men().size() < 6 else 2.4); event("qz_clap", id); if not await w(3.4 if men().size() < 6 else 2.4): return
	var L := _plan(int(LENS[int(opt.len)][1])); var ev := EVENTS.keys(); ev.shuffle()
	for i in L.size():
		pub.round = [i + 1, L.size() + 1]
		if i > 0 and (i % 2 == 1 or randf() < 0.35) and ev: var e: String = ev.pop_back(); if _can(e): if not await _event_(e): return
		if not await _splash(L[i], ROUNDS[L[i]], "qs_r_" + L[i], 6.0): return
		var ok: bool = await call("_r_" + L[i]); if not ok: return
		if S.tr: if not await _unmask(): return
		S.mod = ""; S.odd = ""; pub.erase("twist"); if not await _table(): return
	pub.round = [L.size() + 1, L.size() + 1]; if not await _splash("final", ROUNDS.final, "qs_r_final", 5.0): return
	if not await _r_final(): return
	bank.save(); await _award()
func _plan(n: int) -> Array:   # табло первым, остальное вперемешку; блеф и вопрос наоборот только в компании
	var a := ["buzz", "pic", "odd", "truth", "seq", "stake", "move"]; if men().size() > 1: a.append("rev")
	if men().size() > 2: a.append("bluff")
	a.shuffle(); var act := a.filter(func(k: String) -> bool: return k in ["truth", "move"]); a.erase(act[0]); a.insert(mini(1, a.size()), act[0]); a = a.slice(0, n - 1); a.push_front("board")
	while a.size() < n: a.append(["buzz", "pic", "seq"].pick_random())
	return a
func _table() -> bool:
	var l := men(); l.sort_custom(func(a: int, b: int) -> bool: return pts(a) > pts(b)); if l.is_empty(): return false
	_beat("table", {"title": "СЧЁТ", "l": l, "line": bank.line("last", {"имя": who(l[-1])}) if l.size() > 1 and randf() < 0.4 else bank.line("lead", {"имя": who(l[0])})}, 4.5); event("qz_table"); return await w(4.5)
# ---------- раунды
func _long(a: int, b: int, c: int) -> int: return [a, b, c][int(opt.len)]
func _score_all(q: Array, cost: int, low := {}) -> Dictionary:   # разбор письменных ответов: low номер -> сколько снять за промах
	var res := {}
	for id: int in S.want:
		if not id in S.ans: _mark(id, false); res[id] = [-1, "", _pay(id, -int(low.get(id, 0)))]; continue
		var ok := QuizBank.right(S.ans[id][0], q[2]); _mark(id, ok, S.ans[id][1]); res[id] = [int(ok), S.ans[id][0], _pay(id, cost if ok else -int(low.get(id, 0)))]
	return res
func _r_board() -> bool:
	var cats := bank.themes.keys(); cats.shuffle(); cats = cats.slice(0, 5); var used := []; var n := clampi(men().size(), _long(3, 5, 7), _long(4, 8, 10)); var turn := men(); turn.shuffle()
	for i in n:
		if men().is_empty(): return false
		var who_: int = turn[i % turn.size()]; if not who_ in men(): who_ = men().pick_random()
		_beat("board", {"title": "ВЫБИРАЕТ %s" % who(who_).to_upper(), "cats": cats, "used": used, "who": who_}, 14.0, [who_], func(_id: int, v: int) -> int: return 1 if v >= 0 and v < 25 and not v in used else 0)
		if not await _wait(): return false
		var free := range(25).filter(func(v: int) -> bool: return not v in used); var c: int = S.ans[who_][0] if who_ in S.ans else free.pick_random(); used.append(c); event("qz_pick", 0, Vector3(c, 0, 0))
		var lv := c % 5 + 1; var cat: String = cats[c / 5]; var q := bank.one(cat, lv); if not await _quiz_("%s, %d" % [cat, lv * 100], q, 26.0, men(), {"cat": cat, "who": who_}): return false
		var res := _score_all(q, lv * 100, {who_: lv * 50}); if who_ in res and res[who_][0] == 1: res[who_][2] += _pay(who_, lv * 50)
		if not await _reveal(q[1], q[2][0], res, "Выбирал %s: плюс половина цены за верный ответ, минус половина за промах" % who(who_)): return false
	return true
func _r_buzz() -> bool:
	for i in _long(3, 5, 6):
		var q := bank.one(bank.themes.keys().pick_random(), randi_range(1, 4)); var out := []; var res := {}; var left := 16.0
		for id: int in men(): res[id] = [-1, "", 0]
		while out.size() < men().size():
			var want := men().filter(func(id: int) -> bool: return not id in out); _beat("buzz", {"title": "ЖМИТЕ КНОПКУ!", "q": _q(q[1]), "out": out}, _sec(left), want, func(id: int, _v: Variant) -> int:
				if S.ans.is_empty(): S.want = [id]; return 1
				return 0)
			if not await _wait(): return false
			if S.ans.is_empty(): break
			var id: int = S.ans.keys()[0]; left = maxf(6.0, left - float(S.ans[id][1])); event("qz_buzz", id); _beat("ring", {"title": "ОТВЕЧАЕТ %s" % who(id).to_upper(), "q": _q(q[1]), "who": id}, 15.0, [id])
			if not await _wait(): return false
			var a: String = S.ans[id][0] if id in S.ans else ""; var ok := QuizBank.right(a, q[2]); _mark(id, ok, 1.0); res[id] = [int(ok), a, _pay(id, 200 if ok else -100)]
			if ok: break
			out.append(id); event("qz_no", id)
		if not await _reveal(q[1], q[2][0], res): return false
	return true
func _r_pic() -> bool:
	for p: Array in bank.draw(bank.pics, _long(3, 4, 5)):
		var res := {}; for id: int in men(): res[id] = [-1, "", 0]
		var T := _sec(32.0); _beat("pic", {"title": "ЧТО ЭТО?", "m": p[0], "how": randi() % 3, "turn": randf() * TAU}, T, men(), func(id: int, v: String) -> int:
			if not QuizBank.right(v, p[1]): res[id] = [0, v, 0]; return -1
			var t := clampf((clock - float(pub.step.t0)) / T, 0.0, 1.0); _mark(id, true, t * T); res[id] = [1, v, _pay(id, int(round(100 - 80 * t) * 5))]; return 1)
		if not await _wait(): return false
		for id: int in res: if res[id][0] != 1: _mark(id, false)
		if not await _reveal("Это был предмет", p[1][0], res, "", 4.0): return false
	return true
func _r_odd() -> bool:
	for i in _long(1, 2, 3):
		var l := bank.pics.duplicate(); l.shuffle(); var a: Array = l.slice(0, 12).map(func(q: Array) -> String: return q[0]); var b := a.duplicate(); var s := range(12); s.shuffle()
		_beat("look", {"title": "ЗАПОМИНАЙТЕ", "items": a}, 11.0 - i); if not await w(11.0 - i): return false
		_beat("hide", {"title": "НЕ ПОДГЛЯДЫВАТЬ", "text": "Хохотун хозяйничает на сцене", "items": [], "dark": true}, 2.6); event("qz_off"); if not await w(2.6): return false
		b[s[0]] = ""; if randf() < 0.5: b[s[1]] = l[12][0]; b[s[2]] = l[13][0]
		else: var x: String = b[s[1]]; b[s[1]] = b[s[2]]; b[s[2]] = x
		var bad := [s[0], s[1], s[2]]; _beat("odd", {"title": "ЧТО ИЗМЕНИЛОСЬ?", "text": "Три места. Нажмите на них мышью", "items": b, "pickn": 3}, _sec(24.0), men()); if not await _wait(): return false
		var res := {}
		for id: int in S.want:
			var v: Array = S.ans[id][0] if id in S.ans else []; var n := v.filter(func(q: int) -> bool: return q in bad).size(); _mark(id, n == 3); res[id] = [int(n == 3) if v else -1, "%d из 3" % n, _pay(id, n * 100 + (100 if n == 3 else 0) - (v.size() - n) * 40)]
		if not await _reveal("Изменились три места", "они подсвечены на сцене", res, "", 6.0): return false
		pub.step.items = b
	return true
func _r_truth() -> bool:
	for q: Array in bank.draw(bank.truth, _long(4, 6, 8)):
		_beat("truth", {"title": "ПРАВДА ИЛИ ЛОЖЬ?", "q": _q(q[1]), "free": true}, _sec(12.0) + 2.0); event("qz_run"); if not await w(_sec(12.0) + 2.0): return false
		var res := {}
		for id: int in men():
			var p := body(id); if p == null: continue
			var side_ := -1 if absf(p.position.z + 1.6) > 3.7 or absf(p.position.x) < 9.0 else int(p.position.x < 0.0); var ok: bool = side_ == int(q[0]); _mark(id, ok); res[id] = [int(ok) if side_ >= 0 else -1, ["ложь", "правда"][side_] if side_ >= 0 else "", _pay(id, 150 if ok else 0)]
			if side_ >= 0 and not ok: knock(id, Vector3(-signf(p.position.x) * 5.0, 6.5, randf_range(-1, 1)), 12.0, "punch", 0); event("puff", 0, p.position)
		_voice("qs_ok" if res.values().any(func(r: Array) -> bool: return r[0] == 1) else "qs_bad", 4); _beat("show", {"title": q[1], "ans": "ПРАВДА" if q[0] else "ЛОЖЬ", "note": q[2], "res": res, "free": true, "line": ""}, 4.8); event("qz_res", 1 if res.values().any(func(r: Array) -> bool: return r[0] == 1) else -1, Vector3(1, 1, 0)); if not await w(4.8): return false
	return true
func _r_seq() -> bool:
	for i in _long(2, 3, 4):
		var real := []; var task := ""
		if i % 2 == 0:
			var l := bank.pics.duplicate(); l.shuffle(); real = l.slice(0, 5).map(func(q: Array) -> Array: return [q[0], q[1][0]]); task = "В каком порядке их показали?"
			_beat("parade", {"title": "СЛЕДИТЕ ЗА ПОРЯДКОМ", "items": real}, 8.0); if not await w(8.0): return false
		else: var o: Array = bank.draw(bank.order, 1)[0]; task = o[0]; real = o[1].map(func(s: String) -> Array: return ["", s])
		var mix := range(5); while mix == range(5): mix.shuffle()
		_beat("seq", {"title": "СОБЕРИТЕ ПОРЯДОК", "text": _q(task), "items": mix.map(func(k: int) -> Array: return real[k]), "pickn": 5}, _sec(26.0), men()); if not await _wait(): return false
		var res := {}
		for id: int in S.want:
			var v: Array = S.ans[id][0] if id in S.ans else []; var n := 0; for k in v.size(): if v[k] < 5 and mix[v[k]] == k: n += 1
			_mark(id, n == 5); res[id] = [int(n == 5) if v else -1, "%d из 5 на месте" % n, _pay(id, n * 40 + (100 if n == 5 else 0))]
		if not await _reveal(task, ", ".join(real.map(func(q: Array) -> String: return q[1])), res, "", 6.5): return false
	return true
func _vote(title: String, text: String, rows: Array, own: Dictionary, sec := 20.0) -> bool:   # выбор строки на большом экране; own: номер -> своя строка, её нельзя
	_beat("pick", {"title": title, "text": text, "rows": rows, "own": own}, sec, men(), func(id: int, v: int) -> int: return 1 if v >= 0 and v < rows.size() and own.get(id, -1) != v else 0); return await _wait()
func _r_rev() -> bool:
	for a: String in bank.draw(bank.reverse, _long(1, 2, 2)):
		_beat("type", {"title": "ОТВЕТ: «%s»" % a, "q": "Каким был вопрос? Чем смешнее, тем лучше", "max": 70, "cat": "вопрос наоборот"}, 40.0, men()); if not await _wait(): return false
		var ids: Array = S.ans.keys(); ids.shuffle(); var txt := ids.map(func(id: int) -> String: return S.ans[id][0]); var res := {}; for id: int in men(): res[id] = [0 if id in ids else -1, S.ans[id][0] if id in S.ans else "", 0]
		if ids.size() < 2: if not await _reveal("«%s»" % a, "голосовать не из чего", res): return false
		if ids.size() < 2: continue
		var own := {}; for i in ids.size(): own[ids[i]] = i
		if not await _vote("ЛУЧШИЙ ВОПРОС К ОТВЕТУ", "«%s»" % a, txt, own): return false
		var n := {}; for id: int in S.ans: n[ids[S.ans[id][0]]] = n.get(ids[S.ans[id][0]], 0) + 1
		var pet: int = ids.pick_random(); for id: int in ids: var got := int(n.get(id, 0)) * 150 + (75 if id == pet else 0); res[id] = [int(n.get(id, 0) > 0), res[id][1], _pay(id, got)]
		var top: int = ids[0]; for id: int in ids: if int(n.get(id, 0)) > int(n.get(top, 0)): top = id
		if not await _reveal("«%s»" % a, "%s: «%s»" % [who(top), res[top][1]], res, "Голос стоит 150. Хохотуну больше понравился %s, ещё 75" % who(pet), 7.0): return false
	return true
func _r_bluff() -> bool:
	for b: Array in bank.draw(bank.bluff, _long(1, 1, 2)):
		var l := men(); if l.size() < 3: return true
		var liar: int = l.pick_random(); for id: int in l: _to(id, &"_secret", ["%s. %s" % [b[0], b[2] if id == liar else b[1]], "Это ложь, и дали её только вам. Не выдайте себя" if id == liar else "Это правда. У одного из игроков другое утверждение"])
		_beat("type", {"title": "НАМЕКНИТЕ НА СВОЮ КАРТОЧКУ", "q": "%s. Напишите подсказку, но не пересказывайте утверждение" % b[0], "max": 60, "cat": "блеф"}, 45.0, l); if not await _wait(): return false
		var ids := men(); var rows := ids.map(func(id: int) -> String: return "%s: %s" % [who(id), S.ans[id][0] if id in S.ans else "молчит"]); var own := {}; for i in ids.size(): own[ids[i]] = i
		if not await _vote("КТО ОБМАНЩИК?", b[0], rows, own, 30.0): return false
		var res := {}; var wrong := 0
		for id: int in ids:
			var v: int = S.ans[id][0] if id in S.ans else -1; if id == liar: continue
			var ok: bool = v >= 0 and ids[v] == liar; wrong += int(not ok); _mark(id, ok); res[id] = [int(ok) if v >= 0 else -1, who(ids[v]) if v >= 0 else "", _pay(id, 200 if ok else 0)]
		if liar in ids: res[liar] = [int(wrong > 0), "обманщик", _pay(liar, wrong * 150)]; S.stat[liar].lie += wrong
		_all(&"_secret", ["", ""]); if not await _reveal("Правда: %s" % b[1], "Обманщик %s" % who(liar), res, "Ложь была такая: %s" % b[2], 7.0): return false
	return true
func _bet(title: String, text: String, want: Array, d := {}) -> Dictionary:   # ставки: номер -> сколько. Пусто, если шоу прервали
	var hi := {}; for id: int in want: hi[id] = maxi(300, pts(id))
	var e := {"title": title, "text": text, "hi": hi}; e.merge(d, true); _beat("stake", e, 15.0, want, func(id: int, v: int) -> int: return 1 if v >= 0 and v <= hi.get(id, 0) else 0)
	if not await _wait(): return {}
	var r := {}; for id: int in want: r[id] = int(S.ans[id][0]) if id in S.ans else mini(100, hi[id])
	return r
func _r_stake() -> bool:
	for i in _long(2, 3, 3):
		var cat: String = bank.themes.keys().pick_random(); var lv := randi_range(2, 5); var bet := await _bet("СДЕЛАЙТЕ СТАВКУ", "Тема: %s. Сложность %d из 5" % [cat, lv], men()); if bet.is_empty(): return false
		if not await _staked(cat, bank.one(cat, lv), bet, 1): return false
	return true
func _staked(title: String, q: Array, bet: Dictionary, k: int) -> bool:
	if not await _quiz_(title, q, 28.0, bet.keys()): return false
	var res := {}
	for id: int in bet:
		if not id in men(): continue
		var a: String = S.ans[id][0] if id in S.ans else ""; var ok := QuizBank.right(a, q[2]); _mark(id, ok); res[id] = [int(ok) if a else -1, a, _pay(id, int(bet[id]) * k if ok else -int(bet[id]))]
	return await _reveal(q[1], q[2][0], res)
func _r_move() -> bool:
	var l := ["spot", "find", "keys", "react"]; l.shuffle()
	for k: String in l.slice(0, _long(2, 3, 4)): var ok: bool = await call("_m_" + k); if not ok: return false
	return true
func _m_spot() -> bool:   # догони прожектор
	var at := SPOTS.duplicate(); at.shuffle(); var got := {}; var r := int(S.run)
	for i in 7:
		_beat("spot", {"title": "ДОГОНИ ПРОЖЕКТОР", "text": "Кто первым встанет в луч, тому 60 очков. Осталось лучей: %d" % (7 - i), "at": at[i], "free": true}, 9.0); event("qz_run"); var e := clock + 9.0; var hit := 0
		while clock < e and hit == 0:
			await get_tree().physics_frame; if not _alive(r): return false
			if clock > float(pub.step.t0) + 0.8: for id: int in men(): var p := body(id); if p and Vector2(p.position.x - at[i][0], p.position.z - at[i][1]).length() < 0.95: hit = id
		if hit: got[hit] = got.get(hit, 0) + _pay(hit, 60); event("qz_got", hit, body(hit).position if body(hit) else Vector3.ZERO)
	return await _tally("ПРОЖЕКТОР", got, "лучей")
func _tally(title: String, got: Dictionary, _of: String) -> bool:
	var res := {}; for id: int in men(): res[id] = [int(got.get(id, 0) > 0), "", got.get(id, 0)]
	return await _reveal(title, "%s молодцы" % ", ".join(got.keys().map(func(id: int) -> String: return who(id))) if got else "никто не успел", res, "", 4.0)
func _m_find() -> bool:   # принеси на сцену
	var ks := FIND.keys().filter(func(k: String) -> bool: return FIND[k] != ""); ks.shuffle(); var at: Array = map().info.item.duplicate(); at.shuffle(); var r := int(S.run); var got := {}
	for i in mini(at.size(), 11): make(ks[i % ks.size()], WildPlace.v(at[i]) + Vector3(0, 0.3, 0))
	for i in 3:
		var k: String = ks[i]; _beat("find", {"title": "НЕСИТЕ НА СЦЕНУ %s" % FIND[k].to_upper(), "text": "Предметы разбросаны по студии. Взять: %s. Первому 150 очков" % Settings.key("use"), "free": true}, 24.0); event("qz_run"); var e := clock + 24.0; var hit := 0
		while clock < e and hit == 0:
			await get_tree().physics_frame; if not _alive(r): return false
			for id: int in holds: if holds[id].t == "i" and items.has(holds[id].id) and items[holds[id].id].k == k and body(id) and body(id).position.distance_to(WildPlace.v(map().info.stage)) < 3.5: hit = id
		if hit: got[hit] = got.get(hit, 0) + _pay(hit, 150); event("qz_got", hit, body(hit).position); let(hit)
	_wipe_items(); return await _tally("ДОСТАВКА", got, "")
func _m_keys() -> bool:   # повтори движения
	var got := {}
	for i in 2:
		var a := []; for k in 5 + 2 * i: a.append(randi() % 4)
		_beat("dance", {"title": "СМОТРИТЕ НА ХОХОТУНА", "keys": a}, a.size() * 0.75 + 0.8); if not await w(a.size() * 0.75 + 0.8): return false
		var place_ := [0]; _beat("keys", {"title": "ПОВТОРИТЕ ДВИЖЕНИЯ", "text": "Стрелки или %s %s %s %s" % [Settings.key("fwd"), Settings.key("left"), Settings.key("back"), Settings.key("right")], "len": a.size()}, 14.0, men(), func(id: int, v: Array) -> int:
			var ok: bool = v == a; _mark(id, ok); if ok: got[id] = got.get(id, 0) + _pay(id, maxi(80, 200 - 40 * place_[0])); place_[0] += 1
			return 1)
		if not await _wait(): return false
	return await _tally("ЗАРЯДКА", got, "")
func _m_react() -> bool:   # кто быстрее нажмёт на зелёный
	var got := {}
	for i in 3:
		var early := []; _beat("react", {"title": "ЖДИТЕ ЗЕЛЁНЫЙ", "on": false}, 60.0, men(), func(id: int, _v: Variant) -> int: early.append(id); event("qz_no", id); return 1)
		if not await w(randf_range(2.2, 6.0)): return false
		for id: int in early: got[id] = got.get(id, 0) + _pay(id, -50)
		_beat("react", {"title": "ЖМИТЕ!", "on": true, "out": early}, 3.0, men().filter(func(id: int) -> bool: return not id in early)); event("qz_green"); if not await _wait(): return false
		var l: Array = S.ans.keys(); var t := {}; for id: int in l: t[id] = clampf(float(S.ans[id][0]), 0.10, float(S.ans[id][1]) + 0.05)   # меряет сам игрок, чтобы сеть не мешала, но не быстрее человеческого и не дольше настоящего
		l.sort_custom(func(a: int, b: int) -> bool: return t[a] < t[b]); for k in l.size(): got[l[k]] = got.get(l[k], 0) + _pay(l[k], [150, 90, 50, 25][mini(k, 3)])
		_beat("info", {"title": "%s: %d мс" % [who(l[0]), int(t[l[0]] * 1000)] if l else "НИКТО", "text": "    ".join(l.slice(1, 4).map(func(id: int) -> String: return "%s %d мс" % [who(id), int(t[id] * 1000)]))}, 2.2); if not await w(2.2): return false
	return await _tally("РЕАКЦИЯ", got, "")
func _r_final() -> bool:
	for i in 3:
		var cat: String = bank.themes.keys().pick_random(); var q := bank.one(cat, i + 2); var cost: int = [300, 500, 800][i]; if not await _quiz_("ФИНАЛ, %d" % cost, q, 30.0, men(), {"cat": cat, "hot": true}): return false
		if not await _reveal(q[1], q[2][0], _score_all(q, cost)): return false
	return true
# ---------- события между раундами
func _can(e: String) -> bool: return men().size() > 1 if e in ["traitor", "chance", "flip"] else men().any(func(id: int) -> bool: return pts(id) > 0) if e == "double" else true
func _event_(e: String) -> bool:
	var a: Array = EVENTS[e].duplicate()
	if e == "surprise": S.odd = ["back", "fast"].pick_random(); a[1] = "Весь следующий раунд вопросы написаны задом наперёд" if S.odd == "back" else "Весь следующий раунд времени вдвое меньше, а очков вдвое больше"; pub.twist = "задом наперёд" if S.odd == "back" else "вдвое быстрее, вдвое дороже"
	if e == "flip": S.mod = "flip"; pub.twist = "отстающим вдвойне, лидеру вполовину"
	event("qz_event"); if not await _splash(e, a, "qs_e_" + e, 5.5, {"prop": "box" if e == "box" else ""}): return false
	match e:
		"box":
			var bet := await _bet("СТАВЬТЕ ВСЛЕПУЮ", "Что в ящике, не знает даже ящик", men(), {"prop": "box"}); if bet.is_empty(): return false
			var cat: String = bank.themes.keys().pick_random(); var q := bank.one(cat, randi_range(1, 5)); return await _staked("ИЗ ЯЩИКА: %s%s" % [cat, ", трудный, выигрыш вдвойне" if q[0] >= 4 else ""], q, bet, 2 if q[0] >= 4 else 1)
		"double":
			if not await _vote("РИСКНЁТЕ ВСЕМ СЧЁТОМ?", "Верный ответ удвоит счёт, неверный обнулит", ["Рискну всем", "Останусь при своих"], {}, 14.0): return false
			var brave: Array = S.ans.keys().filter(func(id: int) -> bool: return S.ans[id][0] == 0 and pts(id) > 0); if brave.is_empty(): _beat("info", {"title": "СМЕЛЫХ НЕТ", "text": "Хохотун записал всех в осторожные"}, 3.0); return await w(3.0)
			var bet := {}; for id: int in brave: bet[id] = pts(id)
			var cat: String = bank.themes.keys().pick_random(); return await _staked("ВСЁ ИЛИ НИЧЕГО: %s" % cat, bank.one(cat, 3), bet, 1)
		"traitor":
			var id: int = men().pick_random(); S.tr = {"id": id, "miss": 0}; for z: int in men(): _to(z, &"_secret", ["Вы предатель", "Ошибитесь или промолчите хотя бы раз в следующем раунде. Получится незаметно, дадим 400"] if z == id else ["Вы честный игрок", "Кто-то в этом раунде ошибётся нарочно. Запоминайте, кто"])
			return await w(3.5)
		"chance":
			var l := men(); l.sort_custom(func(x: int, y: int) -> bool: return pts(x) > pts(y)); var low := l.slice((l.size() + 1) / 2); var q := bank.one(bank.themes.keys().pick_random(), 2); if not await _quiz_("ПОСЛЕДНИЙ ШАНС", q, 24.0, low, {"cat": "отвечают отстающие"}): return false
			var res := {}; for id: int in low: var ok: bool = id in S.ans and QuizBank.right(S.ans[id][0], q[2]); _mark(id, ok); res[id] = [int(ok) if id in S.ans else -1, S.ans[id][0] if id in S.ans else "", _pay(id, maxi(150, (pts(l[0]) - pts(id)) / 2) if ok else 0)]
			return await _reveal(q[1], q[2][0], res, "Верный ответ сокращает отставание вдвое")
		"absurd":
			var q: Array = bank.draw(bank.absurd, 1)[0]; if not await _quiz_("АБСУРДНЫЙ ВОПРОС", ["", q[0]], 28.0, men(), {"cat": "логика вышла"}): return false
			var res := {}; for id: int in men(): var a_: String = S.ans[id][0] if id in S.ans else ""; var ok := QuizBank.near(a_, q[1]); res[id] = [int(ok) if a_ else -1, a_, _pay(id, 200 if ok else 60 if a_ else 0)]
			return await _reveal(q[0], "единственно верного нет", res, "Хохотуну близки по духу 200, остальным за смелость 60", 7.0)
	return true
func _unmask() -> bool:   # после раунда предателя: кто это был?
	var id: int = S.tr.id; var done: bool = S.tr.miss > 0; S.tr = {}; _all(&"_secret", ["", ""]); var ids := men(); if not id in ids or ids.size() < 2: return true
	var own := {}; for i in ids.size(): own[ids[i]] = i
	if not await _vote("КТО БЫЛ ПРЕДАТЕЛЕМ?", "Он ошибся нарочно", ids.map(func(z: int) -> String: return who(z)), own, 16.0): return false
	var res := {}; var hit := 0; for z: int in ids: if z != id: var v: int = S.ans[z][0] if z in S.ans else -1; var ok: bool = v >= 0 and ids[v] == id; hit += int(ok); res[z] = [int(ok) if v >= 0 else -1, who(ids[v]) if v >= 0 else "", _pay(z, 120 if ok else 0)]
	var safe := hit * 2 <= ids.size() - 1; res[id] = [int(done and safe), "предатель", _pay(id, 400 if done and safe else 150 if done else 0)]
	return await _reveal("Предатель", who(id), res, "Задание %s, %s" % ["выполнено" if done else "провалено", "большинство его не раскусило" if safe else "большинство догадалось"], 6.0)
func _award() -> void:
	var l := men(); l.sort_custom(func(a: int, b: int) -> bool: return pts(a) > pts(b)); if l.is_empty(): return
	var top: int = l[0]; _beat("award", {"title": "ПОБЕЖДАЕТ %s" % who(top).to_upper(), "text": "%d очков, корона и право говорить «я же говорил»" % pts(top), "cam": top, "id": top, "l": l}, 9.0); event("qz_win", top); _voice("qs_win"); if not await w(9.0): return
	var names := {}
	for q: Array in [["right", "светлая голова"], ["fast", "самый быстрый"], ["lie", "главный врун"], ["best", "лучшая серия"], ["wrong", "смелость важнее"]]:
		var b: int = l[0]; for id: int in l: if int(S.stat[id][q[0]]) > int(S.stat[b][q[0]]): b = id
		if int(S.stat[b][q[0]]) > 0 and not b in names: names[b] = q[1]
	pub.res = {"l": l.map(func(id: int) -> Dictionary: return {"id": id, "n": who(id), "kind": kind(id), "p": pts(id), "s": S.stat[id], "t": names.get(id, "душа компании")}), "win": [top], "f": {}}; pub.alive = pub.pts.keys(); phase = "over"; S.left = 60.0; _push(); event("over", top)
# ---------- у всех
@rpc("authority", "call_local", "reliable") func _did(n: int, id: int) -> void:
	if not here() or int(step().get("n", -1)) != n: return
	if not id in pub.done: pub.done.append(id)
	deck().sync(self); Snd.play("qz_lock", -8.0 if id == Net.me() else -16.0, randf_range(0.95, 1.1)); ui.refresh()
@rpc("authority", "call_local", "reliable") func _nope() -> void: if here(): (ui as QuizUI).nope()
@rpc("authority", "call_local", "reliable") func _secret(t: String, note: String) -> void: if here(): mine.card = [t, note] if t else []; ui.refresh(true); if t: Snd.play("qz_card", -6.0)
@rpc("authority", "call_local", "reliable") func _talk(k: String) -> void: if here(): _sayt = 0.0; say(k)
func say(n: String) -> void:
	if not n in Snd.lines or _sayt > 0.0 or not is_instance_valid(host_clown): return
	super(n); deck().voice = [Snd.lines[n], 0.0]
func arrived() -> void: mine = {}; super(); deck().sync(self)
func leave() -> void:
	for id: int in folk: if is_instance_valid(folk[id]): crown(id, false)
	if play.me(): play.me().body.visible = true
	super()
func _clown() -> void: host_clown = Clown.new(); map().add_child(host_clown); host_clown.scale = Vector3.ONE * 2.1; host_clown.set_meta("free", 1); host_clown.position = Vector3(-6.2, 0.7, -6.2)
func crown(id: int, on_: bool) -> void:
	var q := body(id); if q == null: return
	var o: Node = q.get_meta("hat", null) if q.has_meta("hat") else null; if is_instance_valid(o): o.queue_free()
	q.remove_meta("hat") if q.has_meta("hat") else null; if not on_: return
	var b := BoneAttachment3D.new(); q.body.skel.add_child(b); b.bone_idx = Animal.HEAD; var m := Kit.kart("c_v_crown"); m.layers = 2; b.add_child(m); m.transform = Transform3D(Basis(Vector3.RIGHT, -0.08).scaled(Vector3.ONE * 0.9), Vector3(0, 0.34, 0)); q.set_meta("hat", b)
func _got(ph: String, p: Dictionary, c: float) -> void:
	super(ph, p, c); if not here(): return
	var n := int(step().get("n", -1)); if int(mine.get("n", -2)) != n: mine.n = n; mine.pick = []; mine.erase("sent"); ui.refresh(true)   # у хозяина pub общий, поэтому номер шага помнится отдельно
	deck().sync(self)
func _enter(ph: String) -> void:
	ui.phase_(ph); map().wipe()
	if ph == "wait": say("qs_lobby"); mine = {}; for id: int in folk: crown(id, false)
func fx(e: String, id: int, p: Vector3) -> void:
	var u := ui as QuizUI; var D := deck()
	match e:
		"qz_begin": Snd.play("qz_open", -3.0); D.roar(1.0)
		"qz_title": Snd.play("qz_title", -4.0); D.flash(1.0)
		"qz_event": Snd.play("qz_event", -2.0); D.flash(2.0)
		"qz_clap": Snd.play("qz_clap", -8.0, randf_range(0.95, 1.05)); D.roar(0.6); var b := body(id); if b: b._emote = "wave" if id == Net.me() else b._emote
		"qz_res": Snd.play("qz_right" if id >= 0 and p.x > 0.0 else "qz_wrong", -3.0); Snd.play("qz_clap" if p.x > 0.0 else "qz_oh", -11.0); D.roar(clampf(p.x / maxf(p.y, 1.0), 0.0, 1.0)); D.paid(self)
		"qz_pick": Snd.play("qz_pick", -5.0)
		"qz_buzz": Snd.play("qz_buzz", -2.0); D.press(pod(id))
		"qz_no": Snd.play("qz_wrong", -6.0, 1.1)
		"qz_green": Snd.play("qz_green", -2.0)
		"qz_run": Snd.play("qz_run", -5.0)
		"qz_off": Snd.play("z_off", -5.0)
		"qz_got": Snd.play("qz_right", -5.0); WildFx.puff(self, p + Vector3(0, 0.8, 0), 40, Color(3, 2.4, 0.7), 0.08, 4.0, "star"); u.feed_text("%s успевает первым" % who(id), UI.GOLD)
		"qz_table": Snd.play("qz_points", -5.0)
		"qz_win": Snd.play("qz_win", -1.0); Snd.play("qz_clap", -5.0); D.roar(1.0, 9.0); D.flash(3.0); D.confetti(); crown(id, true)
		"over": pass
		_: super(e, id, p)
func _feed(_d: float) -> void: pass   # предметы на сцену выносит только ведущий
func _process(d: float) -> void:
	super(d); if not here(): return
	var s := step(); var k: String = s.get("k", ""); _music("m_s_win" if phase == "over" or k == "award" else "m_s_theme" if phase == "wait" or k in ["info", "meet", "table", "show", ""] else "m_s_fast" if s.get("free", false) or k in ["react", "keys", "dance"] else "m_s_final" if s.get("hot", false) else "m_s_think")

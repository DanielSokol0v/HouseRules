class_name Lore
# история дома и ответы загадок. Всё считается из одного числа, поэтому у всех игроков одинаково
const FAMILY := [["Бабушка Аглая", "goat", "Аглаи", "Аглая"], ["Дядя Фёдор", "pig", "Фёдора", "Фёдор"], ["Отец Аркадий", "horse", "Аркадия", "Аркадий"], ["Мама Вера", "rabbit", "Веры", "Вера"], ["Лиза", "monkey", "Лизы", "Лиза"]]
const NOTES := ["до", "ре", "ми", "фа", "соль", "ля", "си", "до верхнее"]
const SEMI := [0, 2, 4, 5, 7, 9, 11, 12]
const GLYPH := ["Луна", "Солнце", "Звезда", "Глаз", "Пирамида", "Кольцо"]
const ROOMS := ["Спальня", "Библиотека", "Детская", "Гостиная", "Столовая", "Ванная"]
const IN := ["в спальне", "в библиотеке", "в детской", "в гостиной", "в столовой", "в ванной"]
const SEATS := ["Во главе стола", "У окна", "Напротив главы", "У камина"]
const RELICS := {"hknife": "Серебряный нож", "hcandle": "Чёрная свеча", "hring": "Обручальное кольцо", "hdoll": "Кукла Лизы", "hbell": "Колокольчик дворецкого", "hmirror": "Ручное зеркало"}
const FROM := {"clock": "hring", "piano": "hcandle", "dolls": "hdoll", "dinner": "hbell", "safe": "hknife"}   # что лежит в загадке
const KEYS := {"master": ["Ключ от спальни", "от спальни"], "nursery": ["Ключ от детской", "от детской"], "attic": ["Ключ от чердака", "от чердака"], "cellar": ["Ключ от подвала", "от подвала"]}
const STORY := [
	["Обязанности дворецкого", "Игнат, прошу вас: двери запирать в десять. Свечи гасить в одиннадцать. За детьми смотреть всегда.\n\nПоследнее слово подчёркнуто трижды."],
	["Открытка", "В сочельник затеяли прятки на весь дом. Водить поставили Игната: он один не жульничает. Велели считать до ста и искать, пока не найдёт всех."],
	["Договор", "«Я, Хохотун, обязуюсь сделать эту игру самой долгой на свете. Взамен беру самую малость: конец».\n\nНиже подпись Аркадия. Он думал, что это шутка."],
	["Письмо Веры", "Мы вышли из шкафов, а дом уже другой. Игнат ходит по коридорам и смотрит сквозь нас. Он всё ещё считает. Мы зовём его, а он не слышит."],
	["Записка врача", "Больной утверждает, что дворецкий боится колокольного звона и живого огня. И что от него можно закрыться: он вежлив и сперва всегда берётся за ручку."]]
const LAST := ["Записка Тима", "Я спрятался лучше всех. Меня так и не нашли.\n\nЕсли кто-нибудь это читает: отнесите Игнату мою погремушку, положите к остальным вещам. Он узнает. Он поймёт, что нашёл всех и можно больше не искать."]
static func small(n: String) -> String: var s: String = RELICS[n]; return s[0].to_lower() + s.substr(1)
static func make(sd: int, n: int) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = sd; var o := {}
	var mix := func(a: Array) -> Array:
		var b := a.duplicate()
		for i in range(b.size() - 1, 0, -1):
			var j := r.randi() % (i + 1); var x: Variant = b[i]; b[i] = b[j]; b[j] = x
		return b
	var many: int = 3 if n <= 2 else 4 if n <= 4 else 5 if n <= 8 else 6
	var rest: Array = mix.call(["hcandle", "hring", "hdoll", "hbell", "hmirror"]); o.relics = ["hknife"] + rest.slice(0, many - 1)
	o.time = [1 + r.randi() % 12, 5 * (1 + r.randi() % 11)]; o.notes = []
	for i in 6:
		var k := r.randi() % 8
		while i > 0 and k == o.notes[i - 1]: k = r.randi() % 8
		o.notes.append(k)
	o.books = mix.call(range(5)); o.sym = mix.call(range(6)); o.seats = mix.call(range(5)).slice(0, 4); o.dolls = mix.call(range(6)).slice(0, 4); o.wave = 88.5 + 0.5 * (r.randi() % 36); o.code = [r.randi() % 10, r.randi() % 10, r.randi() % 10]
	var d: Array = [["Обряд", "Шесть знаков вокруг алтаря зажигают по порядку:\n\n%s.\n\nПотом стойте в круге и не давайте огню погаснуть." % ", ".join(o.sym.map(func(i: int) -> String: return GLYPH[i])), "sym"],
		["Семейные книги", "Полка в библиотеке не простая. Кто расставит книги как надо, тому откроется ход:\n\n%s." % ", за ней ".join(o.books.map(func(i: int) -> String: return "книга " + FAMILY[i][2])), "shelf"],
		["Программа передач", "Ночной диктор выходит на волне %.1f. Вера просила записать цифры, которые он называет. Приёмник в кабинете, но без света он молчит." % o.wave, "radio"]]
	if "hring" in o.relics: d.append(["Остановленные часы", "Часы в холле встали в тот самый миг, когда началась игра: %d:%02d. Поверните стрелки обратно, и они отдадут то, что прячут." % o.time, "clock"])
	if "hcandle" in o.relics:
		var h: Array = o.notes.map(func(i: int) -> String: return NOTES[i]); d.append(["Колыбельная, первая половина", "%s…\n\nДальше лист оторван." % ", ".join(h.slice(0, 3)), "piano"]); d.append(["Колыбельная, вторая половина", "…%s.\n\nРояль в гостиной помнит её наизусть." % ", ".join(h.slice(3)), "piano"])
	if "hdoll" in o.relics: d.append(["Дневник Лизы", "Я знаю, кто где спрятался! %s. Только Игнату не говорите. Все они есть у меня в кукольном домике." % ". ".join(range(4).map(func(i: int) -> String: return "%s %s" % [FAMILY[i][0], IN[o.dolls[i]]])), "dolls"])
	if "hbell" in o.relics: d.append(["Рассадка гостей", "Ужин подают, только когда все на своих местах.\n\n%s." % ".\n".join(range(4).map(func(i: int) -> String: return "%s: %s" % [SEATS[i], FAMILY[o.seats[i]][3]])), "dinner"])
	o.need = d.size(); d.append_array(STORY); d.append(LAST); d.append(["Голос из приёмника", "Диктор повторяет одно и то же: %d… %d… %d…\n\nСейф стоит в этом же кабинете." % o.code, "safe"]); o.docs = d; o.last = d.size() - 2; o.voice = d.size() - 1
	return o
# знаки: контуры для пола и для экрана, размер около единицы
static func glyph(i: int) -> Array[PackedVector2Array]:
	var l: Array[PackedVector2Array] = []; var arc := func(c: Vector2, r: float, a: float, b: float, n: int) -> PackedVector2Array:
		var p := PackedVector2Array()
		for k in n + 1: p.append(c + Vector2.from_angle(lerpf(a, b, k / float(n))) * r)
		return p
	match i:
		0:
			var p: PackedVector2Array = arc.call(Vector2(-0.15, 0), 0.9, -1.15, 1.15 - TAU, 26); var q: PackedVector2Array = arc.call(Vector2(0.25, 0), 0.82, 1.55 - TAU + PI * 2, 1.55, 1); q = arc.call(Vector2(0.27, 0), 0.82, 1.72, TAU - 1.72, 22); p.append_array(q); l.append(p)
		1:
			l.append(arc.call(Vector2.ZERO, 0.45, 0, TAU * 23 / 24, 23))
			for k in 8: var a := k * TAU / 8; l.append(PackedVector2Array([Vector2.from_angle(a - 0.16) * 0.58, Vector2.from_angle(a) * 0.98, Vector2.from_angle(a + 0.16) * 0.58]))
		2:
			var p := PackedVector2Array()
			for k in 10: p.append(Vector2.from_angle(-PI / 2 + k * PI / 5) * (0.98 if k % 2 == 0 else 0.42))
			l.append(p)
		3:
			var a: PackedVector2Array = arc.call(Vector2(0, 0.55), 1.12, -2.62, -0.52, 16); var b: PackedVector2Array = arc.call(Vector2(0, -0.55), 1.12, 0.52, 2.62, 16); var c: PackedVector2Array = arc.call(Vector2(0, 0.62), 1.02, -2.52, -0.62, 16); var e: PackedVector2Array = arc.call(Vector2(0, -0.62), 1.02, 0.62, 2.52, 16)
			c.reverse(); a.append_array(c); l.append(a); e.reverse(); b.append_array(e); l.append(b); l.append(arc.call(Vector2.ZERO, 0.24, 0, TAU * 17 / 18, 17))
		4:
			for q: Array in [[Vector2(0, -0.95), Vector2(0.95, 0.75)], [Vector2(0.95, 0.75), Vector2(-0.95, 0.75)], [Vector2(-0.95, 0.75), Vector2(0, -0.95)], [Vector2(-0.45, 0.02), Vector2(0.45, 0.02)]]:
				var t: Vector2 = (q[1] - q[0]).normalized(); var n := t.orthogonal() * 0.08; l.append(PackedVector2Array([q[0] - t * 0.05 + n, q[1] + t * 0.05 + n, q[1] + t * 0.05 - n, q[0] - t * 0.05 - n]))
		5:
			for q: Array in [[0.95, 0.80], [0.45, 0.30]]:
				for h in 2: var a: PackedVector2Array = arc.call(Vector2.ZERO, q[0], h * PI, h * PI + PI, 18); var b: PackedVector2Array = arc.call(Vector2.ZERO, q[1], h * PI, h * PI + PI, 18); b.reverse(); a.append_array(b); l.append(a)
	return l
static func sign_mesh(i: int, z: float) -> ArrayMesh:   # знак плашмя, лицом вверх
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var n := PackedVector3Array()
	for p in glyph(i):
		var t := Geometry2D.triangulate_polygon(p); var o := v.size()
		for q in p: v.append(Vector3(q.x * z, 0, q.y * z)); n.append(Vector3.UP)
		for k in t: ix.append(o + k)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

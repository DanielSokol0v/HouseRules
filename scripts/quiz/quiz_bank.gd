class_name QuizBank extends RefCounted
# база викторины: текстовые файлы quiz/<язык>/*.txt внутри игры и такая же папка quiz рядом с игрой. Имя файла начинается с вида: questions, truth, order, reverse, bluff, absurd, pictures, host
const SEEN := "user://quiz_seen.json"
const NUM := {"ноль": "0", "один": "1", "одна": "1", "одно": "1", "два": "2", "две": "2", "три": "3", "четыре": "4", "пять": "5", "шесть": "6", "семь": "7", "восемь": "8", "девять": "9", "десять": "10", "одиннадцать": "11", "двенадцать": "12", "тринадцать": "13", "сто": "100"}
const SKIP := ["это", "в", "во", "на", "у", "из", "с", "со", "наверное", "может", "думаю", "кажется", "город", "планета", "страна", "the", "a"]
var themes := {}             # тема -> [[уровень, вопрос, [ответы]]]
var truth: Array = []        # [правда ли, факт, пояснение]
var order: Array = []        # [задание, [по порядку]]
var reverse: Array = []
var bluff: Array = []        # [тема, правда, обман]
var absurd: Array = []       # [вопрос, [куски ответов]]
var pics: Array = []         # [модель, [названия]]
var host := {}               # случай -> [реплики]
var _seen := {}
static func load_(lang := "ru") -> QuizBank:
	var b := QuizBank.new()
	for dir: String in ["res://quiz/" + lang, OS.get_executable_path().get_base_dir() + "/quiz/" + lang]:
		var d := DirAccess.open(dir)
		if d == null: continue
		for f in d.get_files():
			if f.ends_with(".txt"): b._read(f, FileAccess.get_file_as_string(dir + "/" + f))
	var s: Variant = JSON.parse_string(FileAccess.get_file_as_string(SEEN)) if FileAccess.file_exists(SEEN) else null
	if s is Dictionary: b._seen = s
	return b
static func cut(s: String, by: String) -> Array:
	var r := []
	for q in s.split(by):
		if q.strip_edges() != "": r.append(q.strip_edges())
	return r
func _read(f: String, text: String) -> void:
	var th := "Разное"
	for l0 in text.split("\n"):
		var l := l0.strip_edges(); if l == "" or l.begins_with(";"): continue
		if l.begins_with("#"): th = l.substr(1).strip_edges(); continue
		var c := cut(l, "|")
		if f.begins_with("questions") and c.size() == 3:
			if not th in themes: themes[th] = []
			themes[th].append([clampi(int(c[0]), 1, 5), c[1], cut(c[2], ";")])
		elif f.begins_with("truth") and c.size() >= 2: truth.append([c[0].to_lower() == "да", c[1], c[2] if c.size() > 2 else ""])
		elif f.begins_with("order") and c.size() == 2 and cut(c[1], ";").size() == 5: order.append([c[0], cut(c[1], ";")])
		elif f.begins_with("reverse"): reverse.append(l)
		elif f.begins_with("bluff") and c.size() == 3: bluff.append(c)
		elif f.begins_with("absurd") and c.size() == 2: absurd.append([c[0], cut(c[1], ";")])
		elif f.begins_with("pictures") and c.size() == 2:
			if ResourceLoader.exists("res://art/%s.res" % c[0]): pics.append([c[0], cut(c[1], ";")])
		elif f.begins_with("host") and c.size() == 2:
			if not c[0] in host: host[c[0]] = []
			host[c[0]].append(c[1])
# ---------- выбор без повторов: сначала то, что давно не попадалось
static func _key(v: Variant) -> String: return str(v).md5_text().substr(0, 10)
func draw(l: Array, n: int) -> Array:
	var a := l.duplicate(); a.shuffle(); a.sort_custom(func(x: Variant, y: Variant) -> bool: return int(_seen.get(_key(x), 0)) < int(_seen.get(_key(y), 0)))
	a = a.slice(0, n)
	for v: Variant in a: _seen[_key(v)] = int(_seen.get(_key(v), 0)) + 1
	return a
func one(theme: String, lvl: int) -> Array:   # вопрос темы ближайшего уровня: [уровень, вопрос, ответы]
	var l: Array = themes[theme]; var best := 9
	for q: Array in l: best = mini(best, absi(q[0] - lvl))
	return draw(l.filter(func(q: Array) -> bool: return absi(q[0] - lvl) == best), 1)[0]
func save() -> void:
	var f := FileAccess.open(SEEN, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(_seen))
func line(k: String, d := {}) -> String:
	var l: Array = host.get(k, []); return String(l.pick_random()).format(d) if l else ""
# ---------- проверка ответа
static func norm(s: String) -> String:
	var r := ""
	for ch in s.to_lower().replace("ё", "е").replace("й", "и"):
		r += ch if (ch >= "а" and ch <= "я") or (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else " "
	var o := []; var all := cut(r, " ")
	for q: String in all: if not q in SKIP or all.size() == 1: o.append(NUM_().get(q, q))
	return " ".join(o)
static var _num := {}
static func NUM_() -> Dictionary:
	if _num.is_empty(): for k: String in NUM: _num[k.replace("й", "и")] = NUM[k]
	return _num
static func far(a: String, b: String) -> int:   # сколько букв надо поправить
	var p := range(b.length() + 1)
	for i in a.length():
		var c := [i + 1]
		for j in b.length(): c.append(mini(mini(int(p[j + 1]) + 1, int(c[j]) + 1), int(p[j]) + int(a[i] != b[j])))
		p = c
	return p[-1]
static func right(s: String, answers: Array) -> bool:
	var a := norm(s).replace(" ", ""); if a == "": return false
	for w: String in answers:
		var b := norm(w).replace(" ", ""); if a == b: return true
		if b.is_valid_int() or a.is_valid_int() or b.length() < 4: continue
		if far(a, b) <= (1 if b.length() < 7 else 2 if b.length() < 13 else 3): return true
	return false
static func near(s: String, bits: Array) -> bool:   # для абсурдных: достаточно, чтобы в ответе нашёлся подходящий кусок
	var a := " " + norm(s) + " "
	for w: String in bits:
		var b := norm(w); if b != "" and (" " + b) in a: return true
	return false

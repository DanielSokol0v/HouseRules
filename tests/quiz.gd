extends SceneTree
# база викторины и проверка ответов: -s tests/quiz.gd
var bad := 0
func ok(n: String, v: bool) -> void:
	bad += int(not v)
	if not v: print("НЕТ ", n)
func _init() -> void:
	var B: GDScript = load("res://scripts/quiz/quiz_bank.gd"); var b: Object = B.load_()
	for q: Array in [["Красную!", ["красную"], true], ["жирав", ["жираф"], true], ["юпитр", ["юпитер"], true], ["Четыре", ["4"], true], ["5", ["4"], false], ["марс", ["март"], true], ["лак", ["лук"], false], ["", ["лук"], false], ["в Лондоне", ["лондон", "в лондоне"], true], ["чёрная жемчужена", ["черная жемчужина"], true], ["сатурн юпитер", ["юпитер"], false], ["WALL-E", ["wall-e"], true], ["1968", ["1969"], false]]:
		ok("%s = %s" % [q[0], q[1]], B.right(q[0], q[1]) == q[2])
	ok("абсурд", B.near("потому что ему лень", ["лень"]) and not B.near("синий", ["лень"]))
	var n := 0
	for t: String in b.themes:
		n += b.themes[t].size(); for l in range(1, 6): ok("%s уровень %d" % [t, l], b.themes[t].any(func(q: Array) -> bool: return q[0] == l))
		for q: Array in b.themes[t]: ok("длина: " + q[1], q[1].length() < 130)
	var first := {}; for i in 3: for q: Array in b.draw(b.truth, 10): first[q[1]] = first.get(q[1], 0) + 1
	ok("повторы", first.values().max() == 1)
	print("тем %d, вопросов %d, фактов %d, порядков %d, наоборот %d, блеф %d, абсурд %d, картинок %d, реплик %d" % [b.themes.size(), n, b.truth.size(), b.order.size(), b.reverse.size(), b.bluff.size(), b.absurd.size(), b.pics.size(), b.host.size()]); print("ИТОГ ошибок ", bad); quit()

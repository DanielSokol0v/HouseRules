class_name Guns
# арсенал «ТАКТИКИ»: числа, отдача, разброс, полёт пули сквозь стены. Клиент и хозяин считают одним и тем же кодом, решает хозяин
# dmg в тело, head во сколько раз в голову, ap сколько доходит сквозь броню, gap пауза, rl перезарядка, draw достать, sp разброс стоя (градусы), mv на бегу, bl прибавка за выстрел, fall остаток урона на 20 м, pen пробитие, run скорость, pay за убийство, zoom углы прицела
const ALL := {
	"knife": {"n": "Нож", "cat": "", "cost": 0, "dmg": 34, "head": 1.0, "ap": .85, "gap": .42, "run": 1.10, "pay": 1500, "draw": .35, "ab": "Тише всех и быстрее всех. В спину насмерть."},
	"nut": {"n": "Щелкунчик", "cat": "pistol", "cost": 200, "dmg": 25, "head": 2.5, "ap": .50, "gap": .15, "mag": 15, "res": 60, "rl": 1.9, "draw": .45, "sp": .35, "mv": 1.0, "bl": .30, "fall": .82, "pen": .25, "run": 1.05, "pay": 300, "rec": .32, "zoom": [66], "pat": [[0, 0, 0], [4, .2, 1.8], [10, -.4, 3.0], [15, .3, 3.4]], "ab": "Верный пистолет из прихожей. Точен, если не торопиться."},
	"spit": {"n": "Стрекотун", "cat": "pistol", "cost": 500, "dmg": 19, "head": 2.4, "ap": .60, "gap": .085, "mag": 18, "res": 72, "rl": 2.1, "draw": .45, "sp": .55, "mv": 1.0, "bl": .28, "fall": .72, "pen": .2, "run": 1.05, "pay": 300, "rec": .36, "auto": true, "zoom": [66], "pat": [[0, 0, 0], [5, -.5, 2.8], [11, .8, 4.6], [18, -.6, 5.6]], "ab": "Стреляет очередью. Вблизи злой, вдали бестолковый."},
	"sledge": {"n": "Кувалда", "cat": "pistol", "cost": 700, "dmg": 50, "head": 2.6, "ap": .90, "gap": .27, "mag": 7, "res": 28, "rl": 2.1, "draw": .6, "sp": .30, "mv": 2.6, "bl": 1.5, "fall": .86, "pen": .6, "run": 1.02, "pay": 300, "rec": .55, "zoom": [64], "pat": [[0, 0, 0], [2, .5, 3.4], [7, -.8, 6.0]], "ab": "Семь тяжёлых пуль. В голову хватает одной."},
	"baron": {"n": "Барон", "cat": "pistol", "cost": 600, "dmg": 58, "head": 2.0, "ap": .85, "gap": .50, "mag": 6, "res": 24, "rl": 2.9, "draw": .6, "sp": .16, "mv": 2.2, "bl": 1.0, "fall": .92, "pen": .6, "run": 1.02, "pay": 300, "rec": .50, "zoom": [58], "pat": [[0, 0, 0], [1, .3, 3.0], [6, -.3, 4.4]], "ab": "Револьвер с характером: медленный, зато бьёт далеко и ровно."},
	"wasp": {"n": "Оса", "cat": "smg", "cost": 1250, "dmg": 21, "head": 2.1, "ap": .58, "gap": .070, "mag": 30, "res": 120, "rl": 2.1, "draw": .55, "sp": .65, "mv": .55, "bl": .11, "fall": .70, "pen": .3, "run": 1.04, "pay": 600, "rec": .34, "auto": true, "zoom": [66], "pat": [[0, 0, 0], [5, .4, 1.7], [12, -1.1, 3.6], [20, 1.3, 4.3], [30, -.9, 4.8]], "ab": "Лёгкая, жалит на бегу."},
	"button": {"n": "Кнопка", "cat": "smg", "cost": 1050, "dmg": 19, "head": 2.1, "ap": .55, "gap": .058, "mag": 32, "res": 100, "rl": 2.4, "draw": .5, "sp": .85, "mv": .5, "bl": .12, "fall": .62, "pen": .25, "run": 1.05, "pay": 600, "rec": .34, "auto": true, "zoom": [68], "pat": [[0, 0, 0], [6, -.6, 2.4], [14, 1.5, 4.6], [22, -1.6, 5.4], [32, 1.2, 6.0]], "ab": "Маленькая и трещит быстрее всех. Для узких мест."},
	"organ": {"n": "Шарманка", "cat": "smg", "cost": 2350, "dmg": 23, "head": 2.0, "ap": .68, "gap": .067, "mag": 50, "res": 100, "rl": 3.2, "draw": .7, "sp": .70, "mv": .7, "bl": .10, "fall": .74, "pen": .35, "run": .99, "pay": 300, "rec": .38, "auto": true, "zoom": [66], "pat": [[0, 0, 0], [8, .6, 2.4], [20, -1.4, 3.6], [34, 1.6, 4.2], [50, -1.0, 4.6]], "ab": "Барабан на пятьдесят пуль. Крутит и поёт."},
	"stub": {"n": "Коротыш", "cat": "rifle", "cost": 1900, "dmg": 26, "head": 2.3, "ap": .72, "gap": .088, "mag": 30, "res": 90, "rl": 2.4, "draw": .65, "sp": .50, "mv": 1.5, "bl": .18, "fall": .90, "pen": .6, "run": .97, "pay": 300, "rec": .40, "auto": true, "zoom": [62], "pat": [[0, 0, 0], [4, .2, 2.0], [10, -.9, 4.8], [17, 1.4, 5.8], [24, -1.5, 6.2], [30, .4, 6.5]], "ab": "Короткая винтовка по короткой цене."},
	"guard": {"n": "Страж", "cat": "rifle", "cost": 3000, "dmg": 29, "head": 2.5, "ap": .74, "gap": .092, "mag": 30, "res": 90, "rl": 2.6, "draw": .7, "sp": .30, "mv": 1.6, "bl": .16, "fall": .94, "pen": .7, "run": .95, "pay": 300, "rec": .40, "auto": true, "zoom": [60], "pat": [[0, 0, 0], [4, .1, 1.7], [10, .7, 4.4], [16, -1.3, 5.4], [23, 1.2, 5.8], [30, -.3, 6.0]], "ab": "Ровная и послушная. Прощает ошибки."},
	"thunder": {"n": "Гром", "cat": "rifle", "cost": 2700, "dmg": 34, "head": 2.7, "ap": .80, "gap": .104, "mag": 30, "res": 90, "rl": 2.5, "draw": .75, "sp": .34, "mv": 1.9, "bl": .22, "fall": .97, "pen": .8, "run": .94, "pay": 300, "rec": .46, "auto": true, "zoom": [62], "pat": [[0, 0, 0], [3, .1, 2.3], [8, -.5, 6.6], [12, 1.8, 7.8], [18, -2.9, 8.2], [24, 2.0, 8.5], [30, -1.2, 8.8]], "ab": "Бьёт сильно и брыкается сильно. Первый выстрел в голову решает."},
	"needle": {"n": "Игла", "cat": "rifle", "cost": 3300, "dmg": 30, "head": 2.6, "ap": .92, "gap": .100, "mag": 25, "res": 75, "rl": 2.9, "draw": .75, "sp": .22, "mv": 1.8, "bl": .17, "fall": .98, "pen": .8, "run": .92, "pay": 300, "rec": .42, "auto": true, "zoom": [36], "scope": 1, "pat": [[0, 0, 0], [4, -.2, 1.9], [10, .9, 4.4], [17, 1.8, 5.8], [25, .6, 6.4]], "ab": "С прицелом. Броню почти не замечает."},
	"grump": {"n": "Ворчун", "cat": "shotgun", "cost": 1100, "dmg": 17, "head": 1.5, "ap": .55, "gap": .88, "mag": 8, "res": 32, "rl": .52, "draw": .7, "sp": 2.6, "mv": .5, "bl": .0, "fall": .30, "pen": .1, "run": .97, "pay": 900, "rec": .5, "shells": true, "n_": 9, "zoom": [68], "pat": [[0, 0, 0], [1, .2, 4.0], [8, .0, 4.6]], "ab": "Помпа. Вблизи сносит с ног, дальше десяти шагов щекочет."},
	"hail": {"n": "Картечник", "cat": "shotgun", "cost": 2000, "dmg": 13, "head": 1.4, "ap": .62, "gap": .30, "mag": 7, "res": 32, "rl": .50, "draw": .7, "sp": 3.2, "mv": .5, "bl": .3, "fall": .28, "pen": .1, "run": .96, "pay": 900, "rec": .5, "shells": true, "n_": 8, "zoom": [68], "pat": [[0, 0, 0], [2, .4, 4.2], [7, -.4, 6.0]], "ab": "Самозарядный: семь раз подряд, не глядя."},
	"hush": {"n": "Шёпот", "cat": "sniper", "cost": 1700, "dmg": 74, "head": 3.0, "ap": .85, "gap": 1.15, "mag": 10, "res": 60, "rl": 3.0, "draw": .8, "sp": 2.2, "mv": 1.0, "bl": .0, "fall": .97, "pen": .8, "run": 1.02, "pay": 300, "rec": .5, "zoom": [28, 12], "scope": 2, "zsp": .04, "pat": [[0, 0, 0], [1, .1, 2.2], [10, .1, 2.2]], "ab": "Лёгкая, с ней можно прыгать. Насмерть только в голову."},
	"verdict": {"n": "Приговор", "cat": "sniper", "cost": 4750, "dmg": 116, "head": 3.0, "ap": .96, "gap": 1.45, "mag": 5, "res": 20, "rl": 3.6, "draw": 1.05, "sp": 3.6, "mv": 3.0, "bl": .0, "fall": .99, "pen": 1.0, "run": .84, "pay": 100, "rec": .6, "zoom": [26, 9], "scope": 2, "zsp": .02, "pat": [[0, 0, 0], [1, .2, 4.0], [5, .2, 4.0]], "ab": "Один выстрел в тело, и всё. Дорогая, тяжёлая, громкая."},
	"grinder": {"n": "Мясорубка", "cat": "heavy", "cost": 5200, "dmg": 28, "head": 2.0, "ap": .80, "gap": .078, "mag": 100, "res": 200, "rl": 5.4, "draw": 1.1, "sp": .85, "mv": 2.4, "bl": .07, "fall": .93, "pen": .9, "run": .82, "pay": 300, "rec": .6, "auto": true, "zoom": [66], "pat": [[0, 0, 0], [6, .4, 3.2], [16, -1.8, 5.2], [30, 2.2, 5.8], [50, -2.2, 6.2], [75, 2.0, 6.4], [100, -1.0, 6.6]], "ab": "Сто пуль без остановки. Носить тяжело, целиться не обязательно."},
	"frag": {"n": "Хлопушка", "cat": "nade", "cost": 300, "run": 1.05, "draw": .4, "pay": 300, "ab": "Взрывается через полторы секунды. Прячьтесь сами."},
	"smoke": {"n": "Туман", "cat": "nade", "cost": 300, "run": 1.05, "draw": .4, "pay": 300, "ab": "Четырнадцать секунд густого дыма."},
	"flash": {"n": "Вспышка", "cat": "nade", "cost": 200, "run": 1.05, "draw": .4, "pay": 300, "ab": "Слепит всех, кто смотрел. Можно нести две."},
	"fire": {"n": "Огнёвка", "cat": "nade", "cost": 500, "run": 1.05, "draw": .4, "pay": 300, "ab": "Семь секунд пол горит. Дым её гасит."},
	"heart": {"n": "Сердце Хохотуна", "cat": "", "cost": 0, "run": 1.02, "draw": .5, "pay": 300, "ab": "Отнести на точку и завести."}}
const GEAR := {"vest": {"n": "Броня", "cost": 650, "ab": "Держит пули в тело."}, "helm": {"n": "Броня и шлем", "cost": 1000, "ab": "Голову тоже держит."}, "kit": {"n": "Набор ключей", "cost": 400, "ab": "Остановить Сердце вдвое быстрее. Только Ордену."}}
const CATS := [["pistol", "Пистолеты"], ["smg", "Пистолеты-пулемёты"], ["rifle", "Винтовки"], ["shotgun", "Дробовики"], ["sniper", "Снайперские"], ["heavy", "Пулемёт"], ["nade", "Гранаты"], ["gear", "Снаряжение"]]
const NADES := ["frag", "flash", "smoke", "fire"]
const RUN := 4.9
const REACH := 90.0
static func g(k: String) -> Dictionary: return ALL[k]
static func slot(k: String) -> int: return 3 if k == "knife" else 5 if k == "heart" else {"pistol": 2, "nade": 4}.get(ALL[k].cat, 1)
static func is_gun(k: String) -> bool: return "mag" in ALL.get(k, {})
static func list(cat: String) -> Array: return ALL.keys().filter(func(k: String) -> bool: return ALL[k].cat == cat)
static func kick(k: String, i: float) -> Vector2:   # куда увело ствол к i-му выстрелу очереди: [вправо, вверх], градусы
	var p: Array = ALL[k].pat; var a: Array = p[0]
	for b: Array in p:
		if i <= b[0]: var u: float = 0.0 if b[0] == a[0] else (i - a[0]) / (b[0] - a[0]); return Vector2(lerpf(a[1], b[1], u), lerpf(a[2], b[2], u))
		a = b
	return Vector2(a[1], a[2])
static func cool(k: String, i: float, dt: float) -> float: return maxf(0.0, i - dt * maxf(4.0, i / float(ALL[k].rec)))   # отдача проходит
static func spread(k: String, i: float, speed: float, air: bool, duck: bool, zoom: int) -> float:   # градусы
	var q: Dictionary = ALL[k]; var s: float = q.sp
	if zoom > 0: s = q.zsp if "zsp" in q else s * 0.62
	s += float(q.bl) * minf(i, 9.0) * (0.8 if zoom > 0 else 1.0); var v := clampf((speed / (RUN * float(q.run)) - 0.32) / 0.68, 0.0, 1.0); s += float(q.mv) * v * (1.6 if "zsp" in q and zoom > 0 else 1.0)
	if air: s += (2.0 + float(q.mv) * 1.5) if k != "hush" else 1.2
	if duck and not air: s *= 0.72
	return s
static func dirs(k: String, yaw: float, pitch: float, i: float, sp: float, id: int, n: int) -> Array[Vector3]:   # лучи выстрела; случай один на всех: из номера стрелка и выстрела
	var r := RandomNumberGenerator.new(); r.seed = hash([id, n, k]); var o: Array[Vector3] = []; var q: Dictionary = ALL[k]; var kk := kick(k, i); var b := Basis(Vector3.UP, yaw - deg_to_rad(kk.x)) * Basis(Vector3.RIGHT, pitch + deg_to_rad(kk.y))
	for j in int(q.get("n_", 1)): var a := r.randf() * TAU; var l := deg_to_rad(sp) * (sqrt(r.randf()) if "n_" in q else r.randf()); o.append(b * Vector3(cos(a) * tan(l), sin(a) * tan(l), -1.0).normalized())
	return o
static func harm(k: String, zone: String, dist: float, arm: float, helm: bool) -> Array:   # [урон, сколько съела броня]
	var q: Dictionary = ALL[k]; var d: float = float(q.dmg) * pow(float(q.get("fall", 1.0)), dist / 20.0) * (float(q.head) if zone == "h" else 0.75 if zone == "l" else 1.0); var by: bool = arm > 0.0 and (zone == "b" or (zone == "h" and helm))
	return [d * float(q.ap), d * (1.0 - float(q.ap)) * 0.5] if by else [d, 0.0]
const THICK := {"w": 1.7, "c": 1.6, "d": 0.45, "m": 0.30, "s": 0.16, "r": 9.0}   # сколько метров проходит самая сильная пуля
const LOSS := {"w": 0.45, "c": 0.25, "d": 0.9, "m": 1.0, "s": 1.6, "r": 0.1}
static var mask := 1          # по чему летит пуля: у карт с моделями это сама модель, а не коробки для ходьбы
static func ray(sp: PhysicsDirectSpaceState3D, k: String, from: Vector3, dir: Vector3) -> Array:   # путь пули по миру: [[откуда, докуда, сила]], [[точка, нормаль, материал, вышла ли]]
	var segs := []; var marks := []; var p := from; var left := REACH; var pw := 1.0; var pen: float = ALL[k].get("pen", 0.0)
	for step in 8:
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + dir * left, mask))
		if h.is_empty(): segs.append([p, p + dir * left, pw]); break
		segs.append([p, h.position, pw]); var m := mat_of(h); marks.append([h.position, h.normal, m, false]); left -= p.distance_to(h.position); var far: float = THICK[m] * pen; if far < 0.02 or left < 0.5 or step == 7: break
		var b := {}
		for k2: float in [0.04, 0.10, 0.22, 0.45, 0.8, 1.2, 1.7]:   # ближайшая обратная сторона: доска в два пальца это не весь ящик
			var a: Vector3 = h.position + dir * minf(k2, far); b = sp.intersect_ray(PhysicsRayQueryParameters3D.create(a, h.position + dir * 0.002, mask)); if b or k2 >= far: break
		if b.is_empty(): break
		var t: float = (h.position as Vector3).distance_to(b.position); if t < 0.005: break
		pw *= maxf(0.0, 1.0 - t * float(LOSS[m]) / maxf(0.1, pen) - 0.10); if pw < 0.15: break
		marks.append([b.position, b.normal, m, true]); p = b.position + dir * 0.01; left -= t
	return [segs, marks]
static func mat_of(h: Dictionary) -> String: return h.collider.get_meta("mat", "s") if h.collider is Node else "s"
# где у зверя голова, тело и ноги: [часть, низ, верх, радиус]
const ZONES := [["h", Vector3(0, .755, -.01), Vector3(0, .815, -.01), .205], ["b", Vector3(0, .34, 0), Vector3(0, .50, 0), .165], ["l", Vector3(0, .10, 0), Vector3(0, .24, 0), .135]]
const LOW := Vector3(0, -.15, -.07)     # насколько ниже и вперёд голова в приседе
static func zone(a: Vector3, b: Vector3, at: Vector3, yaw: float, duck: bool) -> Array:   # задел ли отрезок зверя: [часть, точка, расстояние от a]
	var best := []; var bs := Basis(Vector3.UP, yaw); var d := (b - a).normalized()
	for z: Array in ZONES:
		var o := (bs * LOW * (1.0 if z[0] == "h" else 0.55)) if duck else Vector3.ZERO; var c := Geometry3D.get_closest_points_between_segments(a, b, at + bs * z[1] + o, at + bs * z[2] + o); var m := c[0].distance_to(c[1]); if m > z[3]: continue
		var hit := c[0] - d * sqrt(maxf(0.0, z[3] * z[3] - m * m)); var l := a.distance_to(hit); if best.is_empty() or l < best[2]: best = [z[0], hit, l]
	return best
# стёкла прицелов: [вдоль ствола, радиус, высота] спереди и сзади
const LENS := {"needle": [[-.101, .0147, .102], [.039, .0126, .102]], "hush": [[-.117, .0172, .100], [.059, .0148, .100]], "verdict": [[-.139, .0202, .110], [.073, .0173, .110]]}
static var _lm: StandardMaterial3D
static func _lens() -> StandardMaterial3D:
	if _lm == null: _lm = StandardMaterial3D.new(); _lm.albedo_color = Color("16304e"); _lm.metallic = 0.75; _lm.roughness = 0.06; _lm.emission_enabled = true; _lm.emission = Color("0c2c50"); _lm.rim_enabled = true; _lm.rim = 0.8; _lm.rim_tint = 0.2
	return _lm
static func has(k: String) -> bool: return ResourceLoader.exists("res://art/c_g_%s.res" % k)
static func model(k: String) -> Node3D:   # оружие: ствол к -Z, рукоять в начале координат; подвижные части отдельными узлами
	var o := Node3D.new(); o.name = "gun"
	if has(k):
		o.add_child(Kit.kart("c_g_" + k))
		for q: String in ["mag", "bolt", "part"]: if ResourceLoader.exists("res://art/c_g_%s_%s.res" % [k, q]): var m := Kit.kart("c_g_%s_%s" % [k, q]); m.name = q; m.position = v3(pts(k)[q]) if q != "mag" and q in pts(k) else Vector3.ZERO; m.set_meta("at", m.position); o.add_child(m)
		for q: Array in LENS.get(k, []): var g_ := MeshInstance3D.new(); g_.name = "lens"; var cy := CylinderMesh.new(); cy.top_radius = q[1]; cy.bottom_radius = q[1]; cy.height = 0.002; cy.radial_segments = 20; cy.rings = 0; g_.mesh = cy; g_.material_override = _lens(); g_.rotation.x = PI / 2; g_.position = Vector3(0, q[2], q[0]); o.add_child(g_)
		return o
	var c := MeshInstance3D.new(); var b := BoxMesh.new(); var l: float = {"pistol": .20, "smg": .36, "rifle": .52, "shotgun": .56, "sniper": .66, "heavy": .62}.get(ALL[k].cat, .10); b.size = Vector3(.035, .06, l); c.mesh = b; c.position = Vector3(0, .05, -l * .35); o.add_child(c); return o
# где дуло, где вторая лапа, где приклад: в осях оружия
static var _pts := {}
static func pts(k: String) -> Dictionary:
	if _pts.is_empty() and FileAccess.file_exists("res://art/tact/guns.json"): _pts = JSON.parse_string(FileAccess.get_file_as_string("res://art/tact/guns.json"))
	var c: String = ALL[k].cat; var d := {"muz": [0, .055, {"pistol": -.18, "smg": -.32, "rifle": -.46, "shotgun": -.52, "sniper": -.62, "heavy": -.55}.get(c, -.1)], "fore": [0, .02, -.20] if not c in ["pistol", "", "nade"] else [-.02, -.02, .01], "mag": [0, 0, -.10] if c != "pistol" else [0, -.03, 0], "eye": [0, .10, .05], "eject": [.02, .07, -.05]}
	return _pts.get(k, d)
static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

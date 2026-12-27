class_name MessParts
# детали «Кучи малы»: вес, прочность, форма, вид. Длинное вдоль X, колесо крутится вокруг Z, ракета летит вдоль +Y, вентилятор дует в -Z
# n имя, m вес, hit удар, который ломает (Н*с), load сколько кило держит, sh твёрдое: [вид, размер, сдвиг], d что делает
const ALL := {
	"plank": {"n": "Доска", "m": 12.0, "hit": 140.0, "load": 125.0, "sh": [["b", Vector3(3.6, 0.11, 0.49), Vector3(0, -0.012, 0)]], "d": "длинная, но больше трёх зверей не держит"},
	"short": {"n": "Короткая доска", "m": 6.0, "hit": 230.0, "load": 210.0, "sh": [["b", Vector3(1.8, 0.11, 0.49), Vector3(0, -0.012, 0)]], "d": "крепче длинной"},
	"beam": {"n": "Балка", "m": 32.0, "hit": 800.0, "load": 700.0, "sh": [["b", Vector3(4.6, 0.20, 0.20), Vector3.ZERO]], "d": "самая длинная и крепкая, зато узкая и тяжёлая"},
	"deck": {"n": "Настил", "m": 22.0, "hit": 420.0, "load": 420.0, "sh": [["b", Vector3(2.0, 0.13, 2.0), Vector3.ZERO]], "d": "широкий пол для машины или моста"},
	"ladder": {"n": "Лестница", "m": 9.0, "hit": 260.0, "load": 260.0, "sh": [["b", Vector3(0.62, 3.2, 0.10), Vector3.ZERO]], "d": "приставьте и лезьте, или положите мостиком"},
	"pipe": {"n": "Труба", "m": 15.0, "hit": 500.0, "load": 400.0, "sh": [["b", Vector3(2.6, 0.24, 0.24), Vector3.ZERO]], "d": "прочная опора"},
	"crate": {"n": "Ящик", "m": 14.0, "hit": 330.0, "load": 500.0, "sh": [["b", Vector3(0.90, 0.90, 0.90), Vector3.ZERO]], "d": "ступенька"},
	"barrel": {"n": "Бочка", "m": 13.0, "hit": 420.0, "load": 500.0, "sh": [["c", Vector3(0.34, 0.95, 0), Vector3.ZERO]], "d": "ступенька, которая катится"},
	"wheel": {"n": "Колесо", "m": 8.0, "hit": 900.0, "load": 600.0, "sh": [["z", Vector3(0.45, 0.24, 0), Vector3.ZERO]], "d": "приклейте к раме: будет крутиться"},
	"engine": {"n": "Мотор", "m": 30.0, "hit": 700.0, "load": 600.0, "sh": [["b", Vector3(0.80, 0.60, 0.52), Vector3.ZERO]], "d": "крутит колёса рамы и оживляет подъёмник"},
	"fan": {"n": "Вентилятор", "m": 14.0, "hit": 380.0, "load": 300.0, "sh": [["b", Vector3(0.96, 1.05, 0.36), Vector3(0, -0.02, 0.05)]], "d": "толкает то, к чему приклеен"},
	"rocket": {"n": "Ракета", "m": 7.0, "hit": 600.0, "load": 300.0, "sh": [["c", Vector3(0.18, 1.04, 0), Vector3(0, 0.02, 0)]], "d": "пять секунд полёта, один раз"},
	"spring": {"n": "Прыгалка", "m": 10.0, "hit": 700.0, "load": 900.0, "sh": [["c", Vector3(0.45, 0.42, 0), Vector3(0, 0.01, 0)]], "d": "встаньте сверху и летите"},
	"balloon": {"n": "Шар", "m": 3.0, "hit": 200.0, "load": 100.0, "sh": [["s", Vector3(0.60, 0, 0), Vector3(0, 0.22, 0)]], "d": "поднимает сорок кило"},
	"weight": {"n": "Гиря", "m": 90.0, "hit": 9999.0, "load": 9999.0, "sh": [["c", Vector3(0.34, 0.72, 0), Vector3.ZERO]], "d": "противовес"},
	"sucker": {"n": "Присоска", "m": 4.0, "hit": 900.0, "load": 900.0, "sh": [["c", Vector3(0.31, 0.34, 0), Vector3(0, -0.01, 0)]], "d": "намертво держится за скалу, до 260 кило"},
	"cannon": {"n": "Пушка", "m": 45.0, "hit": 900.0, "load": 900.0, "sh": [["b", Vector3(0.95, 0.80, 0.80), Vector3(0, 0, 0.05)]], "d": "стреляет вами туда, куда смотрит ствол"},
	"bomb": {"n": "Бомба", "m": 8.0, "hit": 9999.0, "load": 400.0, "sh": [["s", Vector3(0.27, 0, 0), Vector3.ZERO]], "d": "три секунды, и всё разлетелось"},
	"rock": {"n": "Камень", "m": 60.0, "hit": 9999.0, "load": 9999.0, "sh": [["s", Vector3(0.50, 0, 0), Vector3.ZERO]], "d": ""}}
const SHOP := ["plank", "short", "beam", "deck", "ladder", "pipe", "crate", "barrel", "wheel", "engine", "fan", "rocket", "spring", "balloon", "weight", "sucker", "cannon", "bomb"]
const HOLD := 260.0          # сколько держит одна присоска
const WORK := ["engine", "fan", "rocket", "cannon", "bomb"]   # включаются на E
static func shape(q: Array) -> Shape3D:
	var z: Vector3 = q[1]
	match q[0]:
		"b": var s := BoxShape3D.new(); s.size = z; return s
		"s": var s := SphereShape3D.new(); s.radius = z.x; return s
	var c := CylinderShape3D.new(); c.radius = z.x; c.height = z.y; return c
static func tilt(q: Array) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, PI / 2) if q[0] == "z" else Basis(), q[2])
static func view(k: String) -> Node3D:   # вид детали, подвижное отдельными узлами
	var o: Node3D = Kit.kart("c_m_" + k); match k:
		"fan": var b := Kit.kart("c_m_fanb"); b.name = "Spin"; o.add_child(b)
		"spring":
			var c := Kit.kart("c_m_coil"); c.name = "Coil"; c.position.y = -0.14; o.add_child(c); var p := Kit.kart("c_m_plate"); p.name = "Plate"; p.position.y = 0.13; o.add_child(p)
		"cannon": var b := Kit.kart("c_m_cannonb"); b.name = "Tube"; b.position = Vector3(0, 0.02, 0.05); b.rotation.x = 0.80; o.add_child(b)
	for n: Node in [o] + o.get_children(): (n as MeshInstance3D).layers = 2
	return o

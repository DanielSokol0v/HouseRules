class_name ClownRider extends Clown
# клоун за рулём: родня Хохотуна, у каждого свой цвет. Отвечает на те же ручки, что и зверь-водитель
const NAMES := ["Бублик", "Кекс", "Пончик", "Гудок", "Ириска", "Пузырь", "Тяп-Ляп", "Пуговка", "Фантик", "Рыжик", "Свисток"]
const HUE := [0.55, 1.15, 1.7, 2.25, 2.8, 3.35, 3.9, 4.45, 5.0, 5.5, 5.95]
const TINT := ["ff9a3a", "ffd83a", "a8e83a", "3ae06a", "3ae0c8", "3ab0ff", "5a6aff", "a05aff", "f05aff", "ff5aa8", "ff4a4a"]
var mood := "drive"
var side := 0.0
var speed := 0.0
var g := Vector2.ZERO
var lift := 0.0
var look := Vector2.ZERO
var manner := 1
var mesh: MeshInstance3D: get = _get_mesh
var _blob: Node = null
var wheel := Vector3(0, 0.53, -0.23)   # где руль в осях клоуна
func _get_mesh() -> MeshInstance3D: return _mesh
static func is_clown(k: String) -> bool: return k.begins_with("clown")
static func tint(k: String) -> Color: return Color(TINT[clampi(int(k.trim_prefix("clown")), 0, 10)]) if is_clown(k) else Color(Animal.TINT[k])
static func make(k: String) -> ClownRider: var c := ClownRider.new(); c.plain = true; c.name = k; c.set_meta("no", clampi(int(k.trim_prefix("clown")), 0, 10)); return c
func _ready() -> void:
	super(); var n: int = get_meta("no"); _mesh.layers = 1
	for m in _m: if m.shader.resource_path.ends_with("clown.gdshader"): m.set_shader_parameter("hue", HUE[n])
	skel.set_bone_pose_scale(_b.tail1, Vector3(0.75, 0.22, 0.75)); _aura = Color(TINT[n])
func _more(p: Dictionary) -> void:
	pose = "drive"; var tk := mood.begins_with("trick"); var a := side * 0.9; var r := 0.15; var h := [wheel + Vector3(cos(a) * r, sin(a) * r * 0.85, -sin(a) * r * 0.4), wheel - Vector3(cos(a) * r, sin(a) * r * 0.85, -sin(a) * r * 0.4)]; var o := Vector3(g.x * 0.05, maxf(0.0, lift) * 0.08, g.y * 0.05); var hp := 0.25; var mo := 0.0; var k := 20.0
	p.hips = Vector3(0, 0, -side * 0.06 - g.x * 0.08); p.spine = Vector3(-0.05 + g.y * 0.22, -side * 0.10, -side * 0.12 - g.x * 0.20); p.head = Vector3(0.04 + look.y + g.y * 0.18, look.x - side * 0.30, side * 0.08 - g.x * 0.26)
	if mood == "drivewin": var j := absf(sin(_t * 8.0)); h = [Vector3(0.40, 0.80 + 0.12 * j, -0.08), Vector3(-0.40, 0.80 + 0.12 * j, -0.08)]; o.y += 0.06 * j; hp = 1.0; mo = 0.8; p.head.z = sin(_t * 8.0) * 0.15
	elif mood == "drivehit": h = [Vector3(0.46, 0.72 + 0.06 * sin(_t * 40.0), 0.0), Vector3(-0.46, 0.72 - 0.06 * sin(_t * 40.0), 0.0)]; mo = 0.9; _brow = 1.0; p.head.z = sin(_t * 22.0) * 0.3; p.head.y = sin(_t * 13.0) * 0.4
	elif tk: h = [Vector3(0.44, 0.86 + 0.05 * sin(_t * 20.0), 0.02), Vector3(-0.44, 0.86 - 0.05 * sin(_t * 20.0), 0.02)]; o.y += 0.10; hp = 1.0; mo = 0.7; k = 26.0; p.spine.y = sin(_t * 12.0) * 0.3
	_own = [h[0], h[1], Vector3(0.5, 0.5, 0), Vector3(0.5, -0.5, 0), 0.75 if mood == "drive" else 0.0, k, o, hp, mo]

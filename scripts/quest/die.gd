class_name Die extends Node3D
# двадцатигранник с цифрами. still(n): лежит числом n вверх; roll(n, сек): катится и останавливается на n к глазам
var size := 1.0
var _body: Node3D
var _faces: Array = []       # нормаль грани и её верх
var _t := -1.0
var _len := 1.6
var _to := Basis()
var _ax := Vector3.RIGHT
var _from := Basis()
var up := Vector3.UP         # куда смотрит выпавшая грань
var top := Vector3.FORWARD   # где у цифры верх
signal stopped
const NUM := [20, 8, 14, 2, 16, 10, 12, 6, 18, 4, 1, 13, 7, 19, 5, 11, 9, 15, 3, 17]
static func make(k: float) -> Die: var d := Die.new(); d.size = k; return d
static func _tri() -> Array:
	var p := (1.0 + sqrt(5.0)) / 2.0; var V := [Vector3(-1, p, 0), Vector3(1, p, 0), Vector3(-1, -p, 0), Vector3(1, -p, 0), Vector3(0, -1, p), Vector3(0, 1, p), Vector3(0, -1, -p), Vector3(0, 1, -p), Vector3(p, 0, -1), Vector3(p, 0, 1), Vector3(-p, 0, -1), Vector3(-p, 0, 1)]; var o: Array = []
	for f: Array in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]: o.append([V[f[0]].normalized(), V[f[1]].normalized(), V[f[2]].normalized()])
	return o
func _init() -> void:
	_body = Node3D.new(); add_child(_body); var m := Kit.kart("c_qdie"); _body.add_child(m)
	for i in 20:
		var f: Array = _tri()[i]; var c: Vector3 = (f[0] + f[1] + f[2]) / 3.0; var n := c.normalized(); var u: Vector3 = (f[0] - c).normalized(); _faces.append([n, u]); var l := Label3D.new(); l.text = str(NUM[i]) + ("." if NUM[i] in [6, 9] else ""); l.font = UI.bold(900); l.font_size = 96; l.pixel_size = 0.0042; l.outline_size = 10; l.outline_modulate = Color("5a0a18"); l.modulate = Color("ffe9b0"); l.double_sided = false; l.position = n * (c.length() + 0.012); l.basis = Basis(u.cross(n), u, n); _body.add_child(l)
func _ready() -> void: scale = Vector3.ONE * size
func _pose(n: int) -> Basis: var f: Array = _faces[NUM.find(clampi(n, 1, 20))]; var a := Basis((f[1] as Vector3).cross(f[0]), f[1], f[0]); var t := (top - up * top.dot(up)).normalized(); return Basis(t.cross(up), t, up) * a.inverse()
func still(n: int) -> void: _t = -1.0; _body.basis = _pose(n)
func roll(n: int, sec := 1.6) -> void: _len = sec; _t = 0.0; _to = _pose(n); _ax = Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized(); _from = _body.basis
func _process(d: float) -> void:
	if _t < 0.0: return
	_t += d; var u := clampf(_t / _len, 0.0, 1.0); var k := pow(1.0 - u, 2.2); _body.basis = Basis(_ax, k * 26.0) * _to; _body.position.y = absf(sin(u * PI * 3.5)) * k * 1.3
	if u >= 1.0: _t = -1.0; _body.basis = _to; _body.position.y = 0.0; stopped.emit()

class_name Skid extends MeshInstance3D
# следы шин за машиной: две ленты по земле, гаснут за пару секунд
const LIFE := 2.4
var _m := ImmediateMesh.new()
var _p: Array = []           # [левый, правый, вбок, сколько живёт, цвет, видно ли, путь]
var _way := 0.0
static var _mat: ShaderMaterial
func _ready() -> void:
	if _mat == null: _mat = Gfx.mat("skid")
	mesh = _m; material_override = _mat; top_level = true; cast_shadow = SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-900, -200, -900), Vector3(1800, 500, 1800))
func step(d: float, on: bool, l: Vector3, r: Vector3, side: Vector3, c: Color) -> void:
	for q: Array in _p: q[3] -= d
	while _p.size() and _p[0][3] <= 0.0: _p.pop_front()
	var go: bool = _p.is_empty() or (_p[-1][0] as Vector3).distance_to(l) > 0.45
	if on and go:
		if _p.size(): _way += (_p[-1][0] as Vector3).distance_to(l)
		_p.append([l, r, side, LIFE, c, true, _way]); if _p.size() > 70: _p.pop_front()
	elif not on and _p.size() and _p[-1][5]: _p.append([l, r, side, LIFE, c, false, _way])
	_m.clear_surfaces(); if _p.size() < 2: return
	var any := false; for i in _p.size() - 1: if _p[i][5]: any = true; break
	if not any: return
	_m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _p.size() - 1:
		var a: Array = _p[i]; var b: Array = _p[i + 1]; if not a[5]: continue
		var head: bool = i == 0 or not _p[i - 1][5]
		for w in 2:
			for v: Array in [[a, -1], [a, 1], [b, 1], [a, -1], [b, 1], [b, -1]]:
				var q: Array = v[0]; var cc: Color = q[4]; var f := clampf(q[3] / LIFE * 1.6, 0.0, 1.0) * (0.0 if (is_same(q, a) and head) or (is_same(q, b) and not b[5]) else 1.0); var g := clampf(q[3] / LIFE * 3.0 - 2.0, 0.0, 1.0); _m.surface_set_color(Color(cc.r * g, cc.g * g, cc.b * g, f)); _m.surface_set_uv(Vector2(0.5 + v[1] * 0.5, q[6])); _m.surface_add_vertex(q[w] + q[2] * 0.085 * v[1])
	_m.surface_end()

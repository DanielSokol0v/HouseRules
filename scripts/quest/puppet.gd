class_name Puppet extends Node3D
# кукла «Приключения»: части c_q*_ на осях, движение считается на ходу. Враги, боссы, жители
# вид: части {буква: ось}, как ходит, размер, рост до макушки
const KINDS := {
	"moth": {"at": {"b": Vector3(0, 0.80, 0), "h": Vector3(0, 0.88, -0.10), "l": Vector3(-0.09, 0.88, 0.04), "r": Vector3(0.09, 0.88, 0.04)}, "way": "fly", "tall": 1.25},
	"shroom": {"at": {"b": Vector3.ZERO, "h": Vector3(0, 0.50, 0), "l": Vector3(-0.15, 0.42, 0), "r": Vector3(0.15, 0.42, 0)}, "way": "walk", "tall": 0.95},
	"spool": {"at": {"b": Vector3(0, 0.06, 0), "h": Vector3(0, 0.36, -0.24), "l": Vector3(-0.08, 0.30, -0.04), "r": Vector3(0.08, 0.30, -0.04)}, "way": "crawl", "tall": 0.7},
	"scis": {"at": {"b": Vector3(0, 0.56, 0), "l": Vector3(0, 0.56, 0.012), "r": Vector3(0, 0.56, -0.012)}, "way": "snip", "tall": 1.05},
	"wolf": {"at": {"b": Vector3(0, 0.42, 0), "h": Vector3(0, 0.56, -0.26)}, "way": "beast", "tall": 0.95},
	"dummy": {"at": {"b": Vector3.ZERO, "h": Vector3(0, 0.93, 0), "l": Vector3(-0.17, 0.80, 0), "r": Vector3(0.17, 0.80, 0)}, "way": "roll", "tall": 1.3},
	"slime": {"at": {"b": Vector3.ZERO, "h": Vector3(0, 0.27, 0)}, "way": "hop", "tall": 0.6},
	"pin": {"at": {"b": Vector3.ZERO, "h": Vector3(0, 0.30, 0)}, "way": "hop", "tall": 0.75},
	"sheet": {"at": {"b": Vector3(0, 0.72, 0), "h": Vector3(0, 0.72, 0), "l": Vector3(-0.15, 0.74, -0.03), "r": Vector3(0.15, 0.74, -0.03)}, "way": "float", "tall": 1.1},
	"bog": {"at": {"b": Vector3.ZERO, "h": Vector3(0, 0.44, 0), "l": Vector3(-0.24, 0.46, 0), "r": Vector3(0.24, 0.46, 0)}, "way": "walk", "tall": 1.0},
	"sock": {"at": {"b": Vector3.ZERO, "h": Vector3(0, 0.66, -0.02)}, "way": "snake", "tall": 0.95},
	"queen": {"at": {"b": Vector3(0, 1.75, 0), "h": Vector3(0, 2.02, -0.22), "l": Vector3(-0.24, 1.95, 0.12), "r": Vector3(0.24, 1.95, 0.12)}, "way": "fly", "tall": 3.2, "big": true},
	"tailor": {"at": {"b": Vector3.ZERO, "h": Vector3(0, 1.64, 0), "l": Vector3(-0.23, 1.46, 0), "r": Vector3(0.23, 1.46, 0)}, "way": "walk", "tall": 2.5, "big": true},
	"drag": {"at": {"b": Vector3.ZERO, "h": Vector3(0, 1.42, -0.66), "j": Vector3(0, 1.46, -0.90), "l": Vector3(-0.36, 1.25, 0.05), "r": Vector3(0.36, 1.25, 0.05)}, "way": "drag", "tall": 2.2, "big": true},
}
var kind := "moth"
var size := 1.0
var act := ""                # hit hurt die cast talk cheer
var at := 0.0
var speed := 0.0             # едет ли
var part := {}
var home := {}
var dead := false
var _t := randf() * 20.0
var _look := 0.0
var _lk := 0.0
var _hurt := 0.0
var _mats: Array = []
static func make(k: String, s := 1.0) -> Puppet: var p := Puppet.new(); p.kind = k; p.size = s; return p
static func parts_of(k: String) -> Dictionary: return KINDS[k] if k in KINDS else Folk.KINDS[k]
func info() -> Dictionary: return parts_of(kind)
func tall() -> float: return info().tall * size
func _ready() -> void:
	scale = Vector3.ONE * size
	for k: String in info().at:
		var h := Node3D.new(); h.position = info().at[k]; home[k] = h.position; add_child(h); part[k] = h
		var o := Kit.kart("c_q%s_%s" % [info().get("mesh", kind), k]); o.layers = 2; h.add_child(o)
func play(a: String) -> void: act = a; at = 0.0; dead = a == "die" or (dead and a != "rise")
func _swing(x: float, a: float, b: float, c: float) -> float: return smoothstep(0.0, a, x) if x < a else 1.0 if x < b else 1.0 - smoothstep(b, c, x)   # вверх, держит, вниз
func _process(d: float) -> void:
	if not is_visible_in_tree(): return
	_t += d; at += d; var way: String = info().way; var t := _t; var go := clampf(speed, 0.0, 1.0); var P := {}; var R := {}; var S := Vector3.ONE; var Y := 0.0; var Z := 0.0; var tip := 0.0; var lean := 0.0
	for k: String in home: P[k] = home[k]; R[k] = Vector3.ZERO
	_look = lerpf(_look, _lk, 1.0 - exp(-4.0 * d)); if fmod(t, 3.1) < d: _lk = randf_range(-0.35, 0.35)
	var st := t * (5.0 + 6.0 * go)
	match way:
		"fly":
			var f := sin(t * (13.0 if size < 1.5 and not info().get("big", false) else 6.5)); R.l = Vector3(0, 0.35 + 0.75 * f, 0.10 * f); R.r = -R.l; R.l.x = 0.15; R.r.x = 0.15; Y = 0.07 * sin(t * 2.3) + 0.02 * f; R.b = Vector3(0.12 * sin(t * 1.7) + 0.2 * go, 0, 0); R.h = Vector3(0.08 * sin(t * 1.9), _look, 0)
		"float": Y = 0.06 * sin(t * 1.8); R.b = Vector3(0.10 * sin(t * 1.3) + 0.25 * go, 0, 0.05 * sin(t * 1.1)); R.h = R.b; R.l = Vector3(0.3 * sin(t * 1.6), 0, 0.2 + 0.2 * sin(t * 1.4)); R.r = Vector3(0.3 * sin(t * 1.6 + 1.0), 0, -0.2 - 0.2 * sin(t * 1.4 + 0.7))
		"walk", "roll", "drag":
			var b := absf(sin(st)); Y = (0.030 * b * go if way != "roll" else 0.0) + 0.0; lean = 0.05 * sin(st) * go if way != "roll" else 0.02 * sin(t * 1.4); S.y = 1.0 + 0.018 * sin(t * 2.1); S.x = 1.0 - 0.009 * sin(t * 2.1); R.h = Vector3(0.05 * sin(t * 1.3), _look * 0.8, 0.06 * sin(t * 0.9))
			if "l" in P: R.l = Vector3(0.12 * sin(t * 1.6) - 0.5 * sin(st) * go, 0, -0.06 + 0.04 * sin(t * 1.9)); R.r = Vector3(0.12 * sin(t * 1.6 + 2.0) + 0.5 * sin(st) * go, 0, 0.06 - 0.04 * sin(t * 1.9))
			if way == "drag": R.l = Vector3(0.0, 0.45 + 0.10 * sin(t * 1.2), 0.12 * sin(t * 1.2)); R.r = Vector3(0, -R.l.y, -R.l.z); R.j = Vector3(-0.10 - 0.05 * sin(t * 1.7), R.h.y, 0); P.h.y += 0.03 * sin(t * 1.2)
		"crawl": R.l = Vector3(0, 0.16 * sin(st * 1.7) * maxf(go, 0.15), 0.06 * sin(st * 1.7 + 1.5) * maxf(go, 0.2)); R.r = Vector3(0, 0.16 * sin(st * 1.7) * maxf(go, 0.15), 0.06 * sin(st * 1.7) * maxf(go, 0.2)); Y = 0.015 * sin(t * 2.6); R.h = Vector3(0.1 * sin(t * 2.0), _look, 0.1 * sin(t * 1.3))
		"snip": var o := 0.16 + 0.10 * sin(t * 2.2) + 0.20 * absf(sin(st)) * go; R.l = Vector3(0, 0, -o); R.r = Vector3(0, 0, o); lean = 0.12 * sin(st) * go + 0.04 * sin(t * 1.3); Y = -0.03 * o
		"beast": var g := sin(st * 1.2); Y = 0.05 * absf(g) * go; R.b = Vector3(0.10 * g * go, 0, 0); R.h = Vector3(0.05 * sin(t * 2.0) - 0.08 * g * go, _look, 0.05 * sin(t * 1.1)); S.x = 1.0 + 0.012 * sin(t * 2.6)
		"hop": var h := absf(sin(st * 0.6)) * go; Y = 0.16 * h; var q := 0.05 * sin(t * 2.7) + 0.10 * (h - 0.4) * go; S = Vector3(1.0 - q * 0.6, 1.0 + q, 1.0 - q * 0.6); R.h = Vector3(0, _look * 0.35, 0); tip = 0.03 * sin(t * 1.9)
		"snake": R.b = Vector3(0.05 * sin(t * 1.5), 0.10 * sin(t * 1.1), 0.05 * sin(t * 1.9)); var bb := Basis.from_euler(R.b); P.h = bb * P.h; R.h = Vector3(0.12 * sin(t * 1.7), _look + R.b.y, 0.10 * sin(t * 1.3))
	match act:
		"hit":
			var a := _swing(at, 0.18, 0.24, 0.55); var w := 1.0 - smoothstep(0.0, 0.2, at) if at < 0.2 else 0.0; Z = -0.30 * a + 0.10 * w; tip -= 0.26 * a
			if "r" in R and way in ["walk", "roll", "float"]: R.r.x += -1.2 * smoothstep(0.0, 0.13, at) * (1.0 - smoothstep(0.13, 0.24, at)) * -1.0 + 1.9 * a
			if way == "snip": R.l.z = -0.75 * (1.0 - a); R.r.z = 0.75 * (1.0 - a)
			if way in ["beast", "snake", "crawl", "drag"]: P.h.z -= 0.16 * a; R.h.x = (R.h.x if "h" in R else 0.0) - 0.25 * a + 0.4 * w
			if "j" in R: R.j.x = -0.65 * _swing(at, 0.14, 0.22, 0.34); P.j.z -= 0.16 * a
			if at > 0.6: act = ""
		"cast":
			var a := _swing(at, 0.35, 0.75, 1.1); Y += 0.12 * a; tip += 0.14 * a
			if "l" in R and not way in ["fly", "drag", "snip"]: R.l = Vector3(2.1 * a, 0, -0.5 * a); R.r = Vector3(2.1 * a, 0, 0.5 * a)
			if "j" in R: R.j.x = -0.6 * a
			S *= 1.0 + 0.05 * a * sin(t * 40.0) * 0.4; if at > 1.1: act = ""
		"hurt": var a := exp(-at * 7.0) * sin(at * 30.0); tip += 0.30 * exp(-at * 6.0); Z = 0.16 * exp(-at * 6.0); lean += 0.12 * a; if at > 0.6: act = ""
		"talk": if "h" in R: R.h.x += 0.10 * sin(t * 9.0) * absf(sin(t * 2.7)); R.h.z += 0.05 * sin(t * 5.0)
		"cheer": Y += 0.12 * absf(sin(t * 8.0)); if "l" in R and way == "walk": R.l = Vector3(2.6, 0, -0.3); R.r = Vector3(2.6, 0, 0.3)
	if dead:
		var a := smoothstep(0.0, 0.5, at); var bn := absf(sin(clampf((at - 0.5) * 8.0, 0.0, PI))) * 0.05 if at > 0.5 else 0.0; tip = (1.42 * a - bn) if way in ["walk", "roll", "drag"] else 0.0
		if way in ["fly", "float"]: Y = -home.b.y * 0.86 * a; lean = 2.6 * a if way == "fly" else 0.0; S = Vector3(1, 1.0 - 0.55 * a if way == "float" else 1.0, 1)
		elif way in ["hop"]: S = Vector3(1.0 + 0.45 * a, 1.0 - 0.72 * a, 1.0 + 0.45 * a); Y = 0.0
		elif way in ["beast", "snake", "crawl"]: lean = 1.45 * a; Y = (0.30 if way == "beast" else 0.10) * a if way != "crawl" else 0.05
		elif way == "snip": R.l = Vector3(0, 0, -1.45 * a); R.r = Vector3(0, 0, 1.45 * a); Y = -0.45 * a; tip = 1.2 * a
	for k: String in part:
		var b := Basis.from_euler(R[k]); part[k].transform = Transform3D(b, P[k])
		if k == "h" and "b" in R and way in ["beast", "fly", "float"]: var bb := Basis.from_euler(R.b); part[k].position = home.b + bb * (P.h - home.b)
	var pv := Vector3(0, home.b.y if way in ["fly", "float"] and "b" in home else 0.0, 0); var B := Basis.from_euler(Vector3(tip, 0, lean)).scaled_local(S)
	for k: String in part: var q: Transform3D = part[k].transform; part[k].transform = Transform3D(B, pv + Vector3(0, Y, Z) - B * pv) * q

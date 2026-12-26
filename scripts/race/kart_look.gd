class_name KartLook extends Node3D
# вид машины: кузов, колёса, крыло, зверь за рулём, искры и огонь
const SEAT := {"coffin": Vector3(0, 0.46, 0.10), "tub": Vector3(0, 0.54, 0.10), "chair": Vector3(0, 0.50, 0.08)}
const RIM := {"coffin": Vector3(0, 0.80, -0.30), "tub": Vector3(0, 0.88, -0.32), "chair": Vector3(0, 0.84, -0.34)}
const R := {"cart": 0.29, "pump": 0.26, "spool": 0.25}
const SPARKS := [Color(0.35, 1.0, 0.6), Color(1.0, 0.75, 0.2), Color(0.85, 0.35, 1.0)]
static var _soul: ShaderMaterial
var parts := [0, 0, 0]
var kind := "rat"
var rider: Animal
var car := Node3D.new()      # всё, что кренится
var wheels: Array[Node3D] = []
var wing: Node3D
var lean := 0.0
var spin := 0.0
var yawn := 0.0              # на сколько корпус повёрнут в заносе
var _pivots: Array[Node3D] = []
var rim := Node3D.new()
var _bob := 0.0
var _w := 0.0
var sparks: Array[GPUParticles3D] = []
var flames: Array[GPUParticles3D] = []
var dust: GPUParticles3D
var _sig := -1
static func make(k: String, p: Array) -> KartLook: var o := KartLook.new(); o.kind = k; o.parts = p; return o
func _ready() -> void:
	add_child(car); dress(parts); rider = Animal.make(kind); car.add_child(rider); rider.mood = "drive"; rider.mesh.layers = 1; _seat()
func _seat() -> void: rider.position = SEAT[Parts.BODY[parts[0]][0]]; rider.scale = Vector3.ONE * 0.92
func dress(p: Array) -> void:
	parts = p; for c in car.get_children(): if c != rider: c.queue_free()
	wheels.clear(); _pivots.clear(); sparks.clear(); flames.clear(); var b: String = Parts.BODY[p[0]][0]; var wn: String = Parts.WHEEL[p[1]][0]; car.add_child(Kit.model("kb_" + b, false, false)); rim = Node3D.new(); rim.position = RIM[b]; rim.rotation.x = -0.55; var rm := Kit.model("kb_rim", false, false); rm.rotation.x = 0.0; rim.add_child(rm); car.add_child(rim)
	for z in [-0.55, 0.55]:
		for x in [-1, 1]:
			var pv := Node3D.new(); pv.position = Vector3(x * 0.58, R[wn], z); car.add_child(pv); var sp := Node3D.new(); pv.add_child(sp); var m := Kit.model("kw_" + wn, false, false); m.rotation.y = 0.0 if x > 0 else PI; sp.add_child(m); wheels.append(sp); if z < 0: _pivots.append(pv)
	wing = Node3D.new(); wing.position = Vector3(0, 1.15, 0.62); wing.add_child(Kit.model("kg_" + Parts.WING[p[2]][0], false, false)); wing.scale = Vector3.ONE * 0.01; wing.visible = false; car.add_child(wing)
	for x in [-1, 1]:
		var g := Gfx.sparks(26, 0.32, Vector3(0.05, 0.02, 0.05), Vector3(x * 0.6, 0.7, 1.0), 4.5, 0.17, Color.WHITE, Vector3(0, -7, 0)); g.position = Vector3(x * 0.62, 0.07, 0.66); g.emitting = false; g.preprocess = 0.0; car.add_child(g); sparks.append(g)
		var f := Gfx.sparks(26, 0.20, Vector3(0.03, 0.03, 0.03), Vector3(0, 0.25, 1.0), 5.0, 0.30, Color(1.0, 0.55, 0.15) * 1.6); f.position = Vector3(x * 0.26, 0.55, 1.10); f.emitting = false; f.preprocess = 0.0; car.add_child(f); flames.append(f)
	if rider: _seat()
func tint(l: int) -> void:   # цвет искр
	if l == _sig: return
	_sig = l; for g in sparks: g.emitting = l > 0; (g.process_material as ParticleProcessMaterial).color = SPARKS[clampi(l - 1, 0, 2)] * 1.3
func skin(mode: int) -> void:   # 0 обычный, 1 полнолуние, 2 плащ призрака
	if mode == _skin: return
	_skin = mode; if _soul == null: _soul = ShaderMaterial.new(); _soul.shader = load("res://shaders/race_aura.gdshader")
	for n in car.find_children("*", "MeshInstance3D", true, false):
		if n == rider._blob: continue
		n.material_overlay = _soul if mode == 1 else null; n.transparency = 0.78 if mode == 2 else 0.0
var _skin := 0
func drive(d: float, speed: float, steer: float, drift: int, k: Dictionary) -> void:
	_w += speed * d / 0.27; for w in wheels: w.rotation.x = -_w
	for p in _pivots: p.rotation.y = lerp_angle(p.rotation.y, -steer * 0.42 if drift == 0 else drift * 0.35 - steer * 0.2, 1.0 - exp(-14.0 * d))
	yawn = lerpf(yawn, -drift * (0.42 + 0.14 * steer * drift), 1.0 - exp(-9.0 * d)); lean = lerpf(lean, clampf(steer * speed / 24.0, -1, 1) * 0.07 + drift * 0.05, 1.0 - exp(-8.0 * d)); _bob += d * speed * 1.3
	car.rotation = Vector3(0, yawn + spin, lean); car.position.y = lerpf(car.position.y, 0.0, 1.0 - exp(-12.0 * d)); var shake: float = (0.018 if k.get("off", false) else 0.004) * clampf(speed / 10.0, 0.0, 1.0); car.position.y += absf(sin(_bob)) * shake
	rider.side = lerpf(rider.side, clampf(steer * 0.8 + drift * 0.5, -1.2, 1.2), 1.0 - exp(-9.0 * d)); rider.speed = 0.0
	var gl: bool = k.get("glide", false); wing.visible = gl or wing.scale.x > 0.05; wing.scale = Vector3.ONE * lerpf(wing.scale.x, 1.0 if gl else 0.01, 1.0 - exp(-13.0 * d)); wing.rotation.z = -steer * 0.22; car.rotation.z += steer * -0.25 if gl else 0.0
	var fire: bool = k.get("boost", false); for f in flames: f.emitting = fire

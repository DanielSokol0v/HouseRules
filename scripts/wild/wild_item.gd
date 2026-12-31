class_name WildItem extends RigidBody3D
# предмет «Дикой потасовки». Физику считает хозяин, у остальных тело едет за снимками; в лапах место задаёт тот, кто несёт
# m масса, s форма, w им бьют, hit сила удара, r как далеко достаёт, big носят над головой, v цена сокровища, snd из чего сделан, h как держать: сдвиг и поворот в лапах
const ALL := {
	"pillow": {"n": "подушка", "m": 1.5, "s": ["b", 0.84, 0.28, 0.62], "w": true, "hit": 0.75, "r": 1.7, "snd": "soft"},
	"bat": {"n": "весло", "m": 4.0, "s": ["b", 1.28, 0.12, 0.13], "w": true, "hit": 1.25, "r": 2.0, "snd": "wood"},
	"mallet": {"n": "молот силомера", "m": 13.0, "s": ["b", 1.5, 0.45, 0.42], "w": true, "hit": 2.1, "r": 2.1, "snd": "wood", "slow": 1.7},
	"fish": {"n": "сельдь", "m": 3.0, "s": ["b", 1.1, 0.36, 0.18], "w": true, "hit": 1.05, "r": 1.8, "snd": "fish"},
	"pipe": {"n": "труба", "m": 7.0, "s": ["b", 1.4, 0.16, 0.16], "w": true, "hit": 1.55, "r": 2.0, "snd": "iron", "mdl": "c_m_pipe", "slow": 1.25, "sc": 0.62},
	"candela": {"n": "канделябр", "m": 5.0, "s": ["b", 1.0, 0.4, 0.4], "w": true, "hit": 1.35, "r": 1.85, "snd": "iron"},
	"chair": {"n": "стул", "m": 6.0, "s": ["b", 0.50, 1.05, 0.50], "w": true, "hit": 1.4, "r": 1.75, "snd": "wood", "slow": 1.2},
	"beach": {"n": "надувной мяч", "m": 0.9, "s": ["s", 0.42], "hit": 0.9, "snd": "rubber", "b": 0.85},
	"snowb": {"n": "снежок", "m": 1.2, "s": ["s", 0.24], "hit": 0.9, "snd": "snow", "one": true},
	"cball": {"n": "ядро", "m": 20.0, "s": ["s", 0.24], "hit": 1.6, "snd": "iron"},
	"crate": {"n": "ящик", "m": 18.0, "s": ["b", 0.9, 0.9, 0.9], "hit": 1.3, "snd": "wood", "mdl": "c_m_crate", "big": true},
	"barrel": {"n": "бочка", "m": 20.0, "s": ["c", 0.36, 0.95], "hit": 1.4, "snd": "wood", "mdl": "c_m_barrel", "big": true},
	"rock": {"n": "валун", "m": 44.0, "s": ["s", 0.48], "hit": 1.9, "snd": "stone", "mdl": "c_m_rock", "big": true},
	"bomb": {"n": "бомба", "m": 6.0, "s": ["s", 0.26], "hit": 0.6, "snd": "iron", "mdl": "c_m_bomb", "boom": true},
	"gift": {"n": "подарок Хохотуна", "m": 4.0, "s": ["b", 0.52, 0.52, 0.52], "hit": 0.6, "snd": "soft", "boom": true},
	"coins": {"n": "мешок монет", "m": 4.0, "s": ["s", 0.22], "hit": 0.7, "snd": "coin", "v": 1},
	"gem": {"n": "самоцвет", "m": 3.0, "s": ["s", 0.20], "hit": 0.7, "snd": "glass", "v": 2},
	"crown": {"n": "корона", "m": 3.0, "s": ["b", 0.5, 0.32, 0.5], "hit": 0.7, "snd": "coin", "v": 3},
	"idol": {"n": "золотой Хохотун", "m": 34.0, "s": ["b", 0.7, 1.05, 0.5], "hit": 1.6, "snd": "stone", "v": 5, "big": true},
	"chest": {"n": "сундук", "m": 48.0, "s": ["b", 0.94, 0.58, 0.54], "hit": 1.7, "snd": "wood", "v": 8, "big": true},
	"chaos": {"n": "мяч хаоса", "m": 12.0, "s": ["s", 0.86], "hit": 0.8, "snd": "rubber", "b": 0.7, "big": true},
	"gsnow": {"n": "снежный ком", "m": 90.0, "s": ["s", 1.1], "hit": 1.6, "snd": "snow", "no": true},
	"pres": {"n": "подарок", "m": 5.0, "s": ["b", 0.46, 0.44, 0.46], "hit": 0.6, "snd": "soft", "v": 1},
	"pres2": {"n": "подарок", "m": 7.0, "s": ["b", 0.46, 0.44, 0.46], "hit": 0.6, "snd": "soft", "v": 2},
	"presb": {"n": "огромный подарок", "m": 40.0, "s": ["b", 0.95, 0.9, 0.95], "hit": 1.2, "snd": "soft", "v": 5, "big": true},
	"presg": {"n": "золотой подарок", "m": 5.0, "s": ["b", 0.5, 0.48, 0.5], "hit": 0.6, "snd": "coin", "v": 4},
	"orn1": {"n": "красный шар", "m": 2.0, "s": ["s", 0.2], "hit": 0.5, "snd": "glass", "v": 1},
	"orn2": {"n": "синий шар", "m": 2.0, "s": ["s", 0.2], "hit": 0.5, "snd": "glass", "v": 1},
	"orn3": {"n": "жёлтый шар", "m": 2.0, "s": ["s", 0.2], "hit": 0.5, "snd": "glass", "v": 1},
	"orng": {"n": "золотая звезда", "m": 3.0, "s": ["b", 0.5, 0.5, 0.14], "hit": 0.5, "snd": "coin", "v": 5},
	"roll": {"n": "снежный ком", "m": 34.0, "s": ["s", 0.62], "hit": 1.3, "snd": "snow", "no": true, "mdl": "c_v_gsnow", "sc": 0.56},
	"tray": {"n": "поднос", "m": 2.0, "s": ["c", 0.20, 0.10], "hit": 0.8, "snd": "iron", "mdl": "c_z_tray"},
	"watch": {"n": "чужие часы", "m": 1.0, "s": ["b", 0.24, 0.12, 0.20], "hit": 0.4, "snd": "coin", "mdl": "c_z_lost", "sc": 1.6},
	"icic": {"n": "ледяная глыба", "m": 40.0, "s": ["b", 0.7, 1.1, 0.7], "hit": 1.5, "snd": "glass", "no": true}}
const ARMS := {"factory": ["pipe", "crate", "barrel", "mallet", "bomb", "cball", "rock"], "ship": ["bat", "fish", "barrel", "cball", "crate", "bomb", "mallet"], "ice": ["fish", "snowb", "snowb", "beach", "rock", "bat", "gift"], "manor": ["pillow", "chair", "candela", "chair", "pillow", "gift", "mallet"], "fair": ["mallet", "beach", "pillow", "gift", "bat", "fish", "crate"]}
var g: Wild
var iid := 0
var k := "crate"
var by := 0                  # кто бросил или ударил последним
var byt := -9.0
var ttl := 0.0
var fuse := -1.0
var size := 1.0
var view: Node3D
var age := 0.0
var _to := Transform3D()
var _vel := Vector3.ZERO     # для тех, кто не хозяин
var _was := Vector3.ZERO
var _nap := 0.0
func a() -> Dictionary: return ALL[k]
static func look(n: String) -> Node3D: var o := Kit.kart(ALL[n].get("mdl", "c_v_" + n)); o.layers = 2; o.scale = Vector3.ONE * float(ALL[n].get("sc", 1.0)); return o
func build() -> void:
	name = "I%d" % iid; collision_layer = 32; collision_mask = 1 | 2 | 32; mass = float(a().m) * size; continuous_cd = true; can_sleep = true; gravity_scale = g.gravity() * 1.5; angular_damp = 0.6; linear_damp = 0.05
	var c := CollisionShape3D.new(); var s: Array = a().s
	match s[0]:
		"b": var h := BoxShape3D.new(); h.size = Vector3(s[1], s[2], s[3]) * size; c.shape = h
		"s": var h := SphereShape3D.new(); h.radius = s[1] * size; c.shape = h
		"c": var h := CylinderShape3D.new(); h.radius = s[1] * size; h.height = s[2] * size; c.shape = h
	add_child(c); var pm := PhysicsMaterial.new(); pm.friction = 0.25 if g.slippery() else 0.75; pm.bounce = a().get("b", 0.12); physics_material_override = pm
	view = look(k); view.scale *= size; add_child(view); _to = transform; _was = Vector3.ZERO
	if not g.multiplayer.is_server(): freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC; freeze = true
	else: contact_monitor = true; max_contacts_reported = 3; body_entered.connect(_bump)
	if a().has("v"): var l := OmniLight3D.new(); l.light_color = Color("ffd070"); l.light_energy = 0.8; l.omni_range = 2.4; l.distance_fade_enabled = true; l.distance_fade_begin = 18.0; add_child(l)
var _bt := 0.0
func _bump(_o: Node) -> void:   # стук о пол и стены
	var v := _was; if v.length() < 2.6 or g.clock < _bt: return
	_bt = g.clock + 0.18; g.sound_at("w_" + String(a().snd), global_position, clampf(-16.0 + v.length() * 1.3, -14.0, 0.0), clampf(1.25 - mass * 0.009, 0.7, 1.25))
func _integrate_forces(s: PhysicsDirectBodyState3D) -> void: _was = s.linear_velocity
func speed() -> Vector3: return linear_velocity if g.multiplayer.is_server() else _vel
func held() -> int: return g.item_holder(iid)
func snap(x: Transform3D) -> void: _vel = (x.origin - _to.origin) / 0.07; _to = x; _nap = 0.0
func round_() -> bool: return a().s[0] == "s"
func nearest(c: Vector3) -> Vector3:   # ближайшая точка предмета: длинной трубой попадают любым концом
	if round_(): return global_position
	var s: Array = a().s; var h := Vector3(s[1], s[2], s[3]) * 0.5 * size if s[0] == "b" else Vector3(s[1], float(s[2]) * 0.5, s[1]) * size; var x := global_transform.orthonormalized(); return x * (x.affine_inverse() * c).clamp(-h, h)
func radius() -> float: var s: Array = a().s; return size * (float(s[1]) if s[0] != "b" else maxf(float(s[1]), maxf(float(s[2]), float(s[3]))) * 0.42)
func _physics_process(d: float) -> void:
	age += d; var h := held()
	if h: _carried(h, d); return
	if not g.multiplayer.is_server(): _nap += d; if _nap > 0.3: _vel = Vector3.ZERO
	if not g.multiplayer.is_server(): var q := 1.0 - exp(-16.0 * d); transform = Transform3D(transform.basis.orthonormalized().slerp(_to.basis, q), transform.origin.lerp(_to.origin, q) if transform.origin.distance_to(_to.origin) < 4.0 else _to.origin)
func _carried(h: int, d: float) -> void:   # в лапах: у всех одинаково считается по тому, кто несёт
	var p := g.body(h); if p == null: return
	var x := WildPose.grip_at(g, p, h, self); global_transform = global_transform.interpolate_with(x, 1.0 - exp(-30.0 * d)) if global_position.distance_to(x.origin) < 3.0 else x; _to = global_transform; _vel = Vector3.ZERO

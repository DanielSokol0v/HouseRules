class_name RacePlace extends Place
# карта гонок: полотно, земля, небо, вещи, ящики, огоньки, помехи. Меняется на ходу через load_map
const SLED := ["frost", "yule", "glacier"]   # зимние трассы для саней
static func maps() -> Array: return SLED if Parts.sled else MAPS
const MAPS := ["grave", "swamp", "kitchen", "carnival", "moon", "mad"]
const NAMES := {"grave": "Тихий погост", "swamp": "Ведьмино болото", "kitchen": "Кухня великана", "carnival": "Карнавал Хохотуна", "moon": "Лунная дорога", "mad": "Безумие Хохотуна", "frost": "Лесной склон", "yule": "Праздничный город", "glacier": "Сердце ледника"}
# материал: [вид, текстура, цвет, цвет, цвет, масштаб, шероховатость, рельеф, свечение]
const LOOK := {
	"grave": {"road_nave": [11, "marblew", "3a3450", "b8b0d8", "7a2a4a", 1.0, 0.22, 0.6, 0.0], "side_nave": [0, "flags", "a8a0c0", "787090", "ffffff", 0.25, 0.6, 1.2, 0.0], "road_field": [2, "ground", "a8886c", "7c6458", "5a6a34", 0.22, 0.85, 1.4, 0.0], "road_via": [2, "flags", "b4acc8", "8880a4", "4f6a3a", 0.16, 0.6, 1.3, 0.0], "road": [2, "stone", "b9b6d0", "8f8fb0", "4f6a3a", 0.30, 0.62, 1.3, 0.0], "side": [1, "ground", "56703c", "3f5a3a", "8a9a4a", 1.0, 0.95, 1.0, 0.0], "land": [1, "ground", "4c6a3a", "33503a", "7f9048", 1.0, 0.97, 1.0, 0.0], "curb": [0, "stone", "e0d8f0", "a8a4c4", "ffffff", 0.5, 0.7, 1.0, 0.0], "rail": [0, "stone", "c4bedc", "8c88ac", "ffffff", 0.55, 0.75, 1.2, 0.0], "edge": [0, "stone", "9a96b8", "6c6a8c", "ffffff", 0.4, 0.8, 1.2, 0.0],
		"sky": ["0a0a2c", "4a3a78", "1c1a50", "fff0c0", Vector3(0.75, 0.30, -0.6), 0.985, 1.0, 1.0, 0.0], "fog": ["3c3468", 0.0060], "sun": ["b4c4ff", 1.25, Vector3(-0.62, -0.9, 0)], "amb": ["7678c4", 1.05], "back": ["ff9a50", 0.30]},
	"swamp": {"road_log": [8, "beam", "c89868", "8c6444", "6a9a40", 1.0, 0.75, 1.3, 0.0], "side_log": [1, "ground", "4a6a34", "7a5a3c", "7a9a40", 1.0, 0.9, 1.0, 0.0], "road": [2, "ground", "d0a878", "a88c60", "4f8a40", 0.22, 0.7, 1.3, 0.0], "road_deck": [8, "wood", "d8a878", "a07850", "4f7a3a", 1.0, 0.7, 1.2, 0.0], "side": [1, "ground", "4a6a34", "3a5a3c", "7a9a40", 1.0, 0.9, 1.0, 0.0], "land": [1, "ground", "3f6436", "2c4a38", "6a9040", 1.0, 0.95, 1.0, 0.0], "curb": [0, "bark", "c8a880", "8a7458", "ffffff", 0.6, 0.8, 1.2, 0.0], "rail": [0, "bark", "d0ac80", "8f7656", "ffffff", 0.7, 0.8, 1.4, 0.0], "edge": [0, "bark", "a08868", "6c5a48", "ffffff", 0.5, 0.85, 1.2, 0.0],
		"sky": ["04140f", "2f6a50", "0f3a34", "d8ffb0", Vector3(-0.6, 0.34, -0.7), 0.984, 0.7, 1.3, 0.0], "fog": ["1f5444", 0.0095], "sun": ["c0ffd8", 1.5, Vector3(-0.75, 0.7, 0)], "amb": ["5cb090", 1.05], "back": ["ff9a50", 0.35]},
	"kitchen": {"road": [13, "linen", "efe0bc", "a8282e", "2c4a86", 1.6, 0.92, 0.9, 0.0], "side": [0, "beam", "b98a58", "8a5c38", "ffffff", 0.6, 0.6, 0.9, 0.0], "curb": [0, "beam", "d8a868", "b07c48", "ffffff", 0.8, 0.55, 0.8, 0.0], "rail": [0, "beam", "a06c40", "7a4c2c", "ffffff", 0.7, 0.6, 1.1, 0.0], "edge": [0, "beam", "a87848", "805030", "ffffff", 0.6, 0.6, 1.0, 0.0],
		"road_board": [8, "beam", "e0b478", "c89860", "f4e8d0", 1.0, 0.6, 0.9, 0.0], "side_board": [0, "beam", "d0a068", "b08048", "ffffff", 0.6, 0.6, 0.9, 0.0], "road_stone": [2, "flags", "c0b4a4", "988c88", "6a6a48", 0.16, 0.6, 1.3, 0.0], "side_stone": [0, "flags", "a8988c", "88807c", "ffffff", 0.5, 0.75, 1.2, 0.0], "curb_stone": [0, "stone", "c8bcac", "a89c94", "ffffff", 0.5, 0.75, 1.1, 0.0], "rail_stone": [0, "stone", "b4a89c", "8c8480", "ffffff", 0.55, 0.8, 1.2, 0.0], "edge_stone": [0, "stone", "a09488", "787070", "ffffff", 0.4, 0.8, 1.2, 0.0],
		"road_floor": [2, "flags", "b89c80", "8c7a6c", "c8a058", 0.12, 0.5, 1.4, 0.0], "side_floor": [1, "ground", "c89a50", "a87c3c", "e8c878", 1.0, 0.95, 1.2, 0.0], "road_yard": [2, "flags", "e0b888", "b89068", "5c8a3c", 0.20, 0.85, 1.3, 0.0], "side_yard": [1, "ground", "5a8a38", "44703a", "90a848", 1.0, 0.95, 1.0, 0.0], "rail_yard": [0, "bark", "b08860", "7c6044", "ffffff", 0.7, 0.8, 1.4, 0.0],
		"road_leaf": [14, "leafy", "86c850", "3c8c38", "f0ff9c", 1.0, 0.42, 1.1, 0.0], "curb_leaf": [0, "leafy", "c8e878", "a0d058", "ffffff", 0.5, 0.45, 0.8, 0.0], "rail_leaf": [0, "beam", "a4e060", "6cb03c", "ffffff", 0.6, 0.6, 1.3, 0.0], "edge_leaf": [0, "beam", "84c04c", "5a9838", "ffffff", 0.5, 0.65, 1.3, 0.0], "stalk": [0, "beam", "a8dc5c", "5ca040", "ffffff", 0.7, 0.62, 1.5, 0.0],
		"road_cloud": [15, "marblew", "fff0dc", "f0b8c0", "ffd060", 1.0, 0.45, 0.4, 1.0], "curb_cloud": [0, "gold", "ffdc80", "e8b050", "ffffff", 0.6, 0.3, 0.8, 0.0], "rail_cloud": [0, "gold", "ffe08c", "f0b858", "ffffff", 0.6, 0.3, 0.8, 0.0], "edge_cloud": [0, "marblew", "fff4e8", "f0c8d0", "ffffff", 0.4, 0.5, 0.5, 0.0], "road_plank": [8, "beam", "c89058", "a06c40", "7a5030", 1.0, 0.6, 1.2, 0.0],
		"table": [0, "beam", "c88c54", "a0683c", "ffffff", 0.16, 0.42, 1.0, 0.0], "table_side": [0, "beam", "a87044", "805030", "ffffff", 0.25, 0.5, 1.0, 0.0], "counter": [0, "flags", "b8aca0", "988c88", "ffffff", 0.11, 0.55, 1.1, 0.0], "counter_side": [0, "stone", "b0a294", "847a78", "ffffff", 0.13, 0.8, 1.4, 0.0], "floor": [0, "flags", "b49a80", "87766a", "ffffff", 0.06, 0.48, 1.3, 0.0], "wall": [0, "stone", "c4ae94", "988878", "ffffff", 0.10, 0.85, 1.4, 0.0], "beams": [0, "beam", "8a5c3c", "684028", "ffffff", 0.10, 0.7, 1.1, 0.0], "keep": [0, "stone", "a8a0b0", "7c7890", "ffffff", 0.10, 0.85, 1.4, 0.0], "roof": [0, "roof", "a85c5c", "804454", "ffffff", 0.16, 0.7, 1.2, 0.0], "land": [1, "ground", "5c9a40", "3f7a3c", "a8b850", 1.0, 0.97, 1.0, 0.0],
		"sky": ["24306c", "e88a6c", "8a5a94", "ffe8b0", Vector3(0.80, 0.34, 0.45), 0.985, 0.5, 1.4, 0.0], "fog": ["8a6a60", 0.0007], "sun": ["ffc88c", 1.45, Vector3(-0.72, 0.75, 0)], "amb": ["c0a490", 0.62], "back": ["8aa8ff", 0.45]},
	"carnival": {"road_coaster": [8, "beam", "ffd070", "e07048", "c03050", 1.0, 0.55, 1.0, 0.0], "trest": [0, "beam", "f4e4d0", "d8b8a0", "ffffff", 0.5, 0.6, 1.0, 0.0], "trest2": [0, "beam", "e05868", "b83850", "ffffff", 0.5, 0.6, 1.0, 0.0], "road": [4, "wood", "6a3f9a", "7a4cac", "ffd050", 1.0, 0.55, 0.8, 0.0], "side": [1, "ground", "c89a58", "a88048", "e0c070", 1.0, 0.95, 0.8, 0.0], "land": [1, "ground", "5f8a4a", "4a7050", "7fa050", 1.0, 0.97, 1.0, 0.0], "curb": [6, "enamel", "ff4a5a", "fff2e0", "ffffff", 0.5, 0.4, 0.0, 0.10], "rail": [6, "enamel", "ff4a5a", "fff2e0", "ffffff", 0.33, 0.35, 0.0, 0.08], "edge": [6, "enamel", "3f62d8", "ffd050", "ffffff", 0.25, 0.5, 0.0, 0.05],
		"sky": ["140a34", "a03c7c", "4a1f6c", "ffe2a0", Vector3(-0.5, 0.30, -0.8), 0.986, 0.8, 1.0, 0.0], "fog": ["6a2c70", 0.0042], "sun": ["ffc8e0", 1.15, Vector3(-0.7, 2.4, 0)], "amb": ["9a6cb8", 0.9], "back": ["ffa040", 0.5]},
	"moon": {"road_clock": [15, "marblew", "e8c890", "b07a48", "ffd060", 1.0, 0.3, 0.5, 1.0], "curb_clock": [0, "gold", "ffd878", "d09840", "ffffff", 0.6, 0.3, 0.8, 0.0], "rail_clock": [0, "gold", "ffd878", "c08838", "ffffff", 0.6, 0.35, 0.8, 0.0], "road": [5, "enamel", "2a2a80", "4a2a90", "ffd878", 1.0, 0.1, 0.0, 1.0], "side": [5, "enamel", "2a2a80", "4a2a90", "ffd878", 1.0, 0.1, 0.0, 1.0], "curb": [6, "enamel", "ffd878", "fff4c8", "ffffff", 0.3, 0.3, 0.0, 0.55], "rail": [6, "enamel", "7ad0ff", "e0a0ff", "ffffff", 0.2, 0.2, 0.0, 0.55], "edge": [6, "enamel", "4a3ab0", "7a4ad0", "ffffff", 0.12, 0.3, 0.0, 0.35],
		"sky": ["050418", "3a2a78", "14104a", "fff2c8", Vector3(0.35, 0.28, -0.9), 0.955, 1.6, 0.0, 0.7], "fog": ["2c2468", 0.0016], "sun": ["fff0d0", 1.2, Vector3(-0.55, -0.4, 0)], "amb": ["8078d8", 1.0], "back": ["6a90ff", 0.6]},
	"mad": {"road_lib": [10, "carpet", "3a9a80", "e8c060", "6a4a90", 0.36, 0.9, 0.8, 0.0], "wall_lib": [9, "wallpaper", "5a8a70", "2c4c48", "ffffff", 0.30, 0.8, 0.9, 0.0], "road": [10, "carpet", "a01c34", "e0b050", "8a5638", 0.36, 0.9, 0.8, 0.0], "road_z": [11, "marblew", "141018", "e8e0d8", "a01020", 1.0, 0.25, 0.5, 0.0], "road_deck": [8, "floorwood", "a06a48", "6a4238", "5a2a50", 1.0, 0.55, 1.1, 0.0], "side": [8, "floorwood", "80503c", "543430", "3a2038", 1.0, 0.6, 1.0, 0.0], "land": [0, "floorwood", "80503c", "543430", "ffffff", 0.4, 0.7, 1.0, 0.0], "curb": [0, "gold", "d8a848", "a07830", "ffffff", 0.6, 0.35, 0.8, 0.0], "rail": [0, "wood", "8a4a48", "5c3038", "ffffff", 0.6, 0.45, 1.0, 0.0], "edge": [0, "wood", "6a4650", "3c2838", "ffffff", 0.35, 0.8, 1.2, 0.0],
		"wall": [9, "wallpaper", "c87aa8", "8c4c90", "ffffff", 0.30, 0.8, 0.9, 0.0], "wall_z": [12, "plaster", "0c0a10", "e6ddd2", "b01020", 0.3, 0.7, 0.8, 0.0], "panel": [0, "floorwood", "e08a68", "a05a4c", "ffffff", 0.45, 0.42, 1.1, 0.0], "panel_z": [0, "floorwood", "903848", "502030", "ffffff", 0.7, 0.35, 1.1, 0.0], "trim": [0, "gold", "e0b050", "a07830", "ffffff", 0.7, 0.35, 0.8, 0.0], "ceil": [0, "ceil", "f0b8d8", "b080c0", "ffffff", 1.0, 0.8, 1.0, 0.0],
		"sky": ["060208", "4a1430", "1c0818", "70182c", Vector3(-0.62, 0.42, -0.66), 1.1, 0.5, 0.6, 0.0], "fog": ["3a1228", 0.0055], "sun": ["ffb0a0", 0.9, Vector3(-0.7, 2.3, 0)], "amb": ["a06a90", 1.0], "back": ["ff5040", 0.45]}}
const SNOWY := {"road": [16, "snowy", "eef4ff", "b8cdf0", "8fb4e8", 0.30, 0.62, 1.1, 1.0], "road_ice": [17, "icy", "bfe6ff", "6fa8d8", "f4fbff", 0.16, 0.10, 0.5, 0.0], "side": [16, "snowy", "f6f9ff", "c4d4f0", "8fb4e8", 0.30, 0.8, 1.2, 0.0], "land": [16, "snowy", "f2f6ff", "b4c6ea", "8fb4e8", 0.25, 0.85, 1.2, 0.0], "edge": [0, "rock", "a8c0e0", "7890b8", "ffffff", 0.35, 0.8, 1.2, 0.0], "rail": [0, "snowy", "f8fbff", "d0def8", "ffffff", 0.6, 0.7, 1.0, 0.0]}
static func _snow(d: Dictionary) -> Dictionary: return SNOWY.merged(d, true)
static var WINTER := {
	"frost": _snow({"curb": [6, "enamel", "d23a34", "f4ead4", "ffffff", 0.35, 0.4, 0.0, 0.0], "sky": ["0a1440", "4a6ab8", "1c2c68", "f4f0ff", Vector3(0.55, 0.34, -0.75), 0.985, 1.0, 0.7, 0.2], "fog": ["3a5490", 0.0055], "sun": ["b8ccff", 1.35, Vector3(-0.60, -0.9, 0)], "amb": ["7c94d8", 1.0], "back": ["ffb070", 0.30]}),
	"yule": _snow({"curb": [6, "enamel", "2f9c5a", "f4ead4", "ffffff", 0.35, 0.4, 0.0, 0.0], "sky": ["141038", "8a5a9c", "33265c", "fff0d8", Vector3(-0.6, 0.30, -0.7), 0.985, 0.8, 0.9, 0.0], "fog": ["5a4a80", 0.0050], "sun": ["c8c0ff", 1.15, Vector3(-0.72, 0.7, 0)], "amb": ["9088cc", 1.05], "back": ["ff9a58", 0.55]}),
	"glacier": _snow({"curb": [6, "enamel", "2a78c8", "e8f6ff", "ffffff", 0.35, 0.3, 0.0, 0.0], "edge": [0, "icy", "a8d8f8", "6aa0d0", "ffffff", 0.2, 0.2, 0.8, 0.0], "rail": [0, "icy", "c8ecff", "8cc4ec", "ffffff", 0.35, 0.15, 0.6, 0.0], "sky": ["041030", "2a8a8c", "123a68", "e0fff4", Vector3(0.2, 0.36, -0.9), 0.98, 1.4, 0.3, 0.6], "fog": ["2a5c88", 0.0050], "sun": ["b0e4ff", 1.35, Vector3(-0.55, -0.3, 0)], "amb": ["6ca0cc", 1.0], "back": ["70ffd8", 0.45]})}
static func look(m: String) -> Dictionary: return WINTER[m] if m in WINTER else LOOK[m]
const SPIN := {"p_eyeball": Vector3(0.1, 0.25, 0), "p_mchair": Vector3(0.2, 0.15, 0.1), "p_books": Vector3(0.1, 0.3, 0.2), "p_carousel": Vector3(0, 0.35, 0), "p_gear": Vector3(0, 0, 0.5), "p_ringg": Vector3(0, 0, 0.35)}
const SOFT := ["p_tuft", "p_candles", "p_reeds"]   # без тени
const LIT := {"p_sconce": [Vector3(0, 0.7, 0.9), "ffa050"], "p_mtable": [Vector3(0, -4.6, 0), "ffc070"], "p_chand": [Vector3(0, -0.6, 0), "ffb468"], "p_lamp": [Vector3(0, 3.4, 1.0), "ffb060"], "p_pole": [Vector3(0, 2.4, 0.9), "ffb060"], "p_bulbpole": [Vector3(0, 5, 0), "ffc070"], "p_lampw": [Vector3(0, 3.3, 0.75), "ffb868"], "p_housew": [Vector3(0, 2.6, 4.6), "ffb060"], "p_shopw": [Vector3(0, 2.6, 4.8), "ffb060"], "p_cauldron": [Vector3(0, 1.8, 0), "50ff90"], "p_shroom": [Vector3(0, 1.0, 0.6), "50ff90"], "p_bigcandle": [Vector3(0, 11, 0), "ffa850"]}
var map := ""
var track: Track
var clock := 0.0             # время заезда, по нему ходят помехи
var hz: Array = []           # {type, node, s, x, r, amp, per, ph, k}
var boxes: Array = []        # [позиция, сколько ещё нет, s, x]
var wisps: Array = []
var loose: Array = []         # огоньки, выбитые ударом: [имя, откуда, куда, сколько лежит, где сейчас, кто потерял]
var _world: Node3D
var _spin: Array = []
var _bm: Array[MultiMesh] = []
var _wm: MultiMesh
var _sky := Sky.new()
var _sun: DirectionalLight3D
var _rim: DirectionalLight3D
static var _mats := {}
static func create() -> RacePlace: var p := RacePlace.new(); p.id = "race"; return p
func _ready() -> void:
	info = {"doors": [], "gates": [], "rooms": []}; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/race_sky.gdshader"); sm.set_shader_parameter("noise", Gfx.noise()); _sky.sky_material = sm; _sky.process_mode = Sky.PROCESS_MODE_QUALITY; _sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY; env.sky = _sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.35; env.glow_enabled = true; env.glow_intensity = 0.7; env.glow_bloom = 0.05; env.glow_hdr_threshold = 1.05; env.fog_enabled = true; env.fog_aerial_perspective = 0.35; env.fog_sky_affect = 0.0; env.adjustment_enabled = true; env.adjustment_saturation = 1.18; env.adjustment_contrast = 1.06
	env.ssao_enabled = Gfx.high; env.ssao_radius = 0.8; env.ssao_intensity = 1.5; _sun = DirectionalLight3D.new(); _sun.shadow_enabled = true; _sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if Gfx.high else DirectionalLight3D.SHADOW_ORTHOGONAL; _sun.directional_shadow_max_distance = 80.0 if Gfx.high else 45.0; _sun.shadow_blur = 1.4; add_child(_sun); _rim = DirectionalLight3D.new(); _rim.light_specular = 0.3; add_child(_rim)
static func tmat(m: String, part: String) -> ShaderMaterial:
	var key := m + part
	if key in _mats: return _mats[key]
	var all := look(m); var q: Array = all.get(part, all.get(part.get_slice("_", 0), all.road)); var o := ShaderMaterial.new(); o.shader = load("res://shaders/track.gdshader"); o.set_shader_parameter("tex", load("res://art/tex/%s.res" % q[1])); o.set_shader_parameter("nrm", load("res://art/tex/%s_n.res" % q[1])); o.set_shader_parameter("noise", Gfx.noise()); o.set_shader_parameter("style", q[0])
	for i in 3: o.set_shader_parameter("c%d" % (i + 1), Color(q[2 + i]))
	for i in 4: o.set_shader_parameter(["scale", "rough", "bump", "glow"][i], q[5 + i])
	o.set_shader_parameter("sky_c", Color(all.sky[1])); if m == "swamp": o.set_shader_parameter("water", -1.1)
	_mats[key] = o; return o
signal chop(p: Vector3)      # великан рубанул
var giant: GiantCook
var _bed: AudioStreamPlayer    # звук места: лягушки, кухня, толпа
func load_map(m: String) -> void:
	if m == map: return
	if _bed: _bed.queue_free()
	_bed = Snd.bed({"frost": "b_w_fort", "yule": "b_w_village", "glacier": "b_w_peak"}.get(m, "b_" + m), -19.0, self); map = m; track = Track.read(m); if _world: remove_child(_world); _world.queue_free()
	giant = null
	_world = Node3D.new(); add_child(_world); hz.clear(); boxes.clear(); wisps.clear(); loose.clear(); _spin.clear(); _bm.clear(); clock = 0.0; var L: Dictionary = look(m); var s: Array = L.sky; var sm: ShaderMaterial = _sky.sky_material
	for i in 4: sm.set_shader_parameter(["top", "low", "mid", "moon"][i], Color(s[i]))
	Kit.surround(Color(s[1]).lightened(0.15), Color(s[2]), s[4]); sm.set_shader_parameter("moon_dir", s[4]); for i in 4: sm.set_shader_parameter(["size", "stars", "clouds", "milky"][i], s[5 + i])
	env.fog_light_color = Color(L.fog[0]); env.fog_density = L.fog[1]; env.ambient_light_color = Color(L.amb[0]); env.ambient_light_energy = L.amb[1]; _sun.light_color = Color(L.sun[0]); _sun.light_energy = L.sun[1]; _sun.rotation = L.sun[2]; _sun.light_cull_mask = 0xFFFFF & ~512; _rim.light_cull_mask = 0xFFFFF & ~512; _rim.light_color = Color(L.back[0]); _rim.light_energy = L.back[1]; _rim.rotation = Vector3(-0.35, L.sun[2].y + PI, 0)
	var g := MeshInstance3D.new(); g.mesh = load("res://art/trk_%s.res" % m); _world.add_child(g)
	for i in g.mesh.get_surface_count(): g.set_surface_override_material(i, tmat(m, g.mesh.surface_get_name(i).get_slice("|", 1)))
	_walls.clear(); _solid(g.mesh, [Transform3D()]); var it: Dictionary = track.info; var bx: Array = it.box
	if float(it.water) > -50.0: var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(bx[1] - bx[0], bx[3] - bx[2]) * 1.6; w.mesh = pm; w.position = Vector3((bx[0] + bx[1]) / 2, it.water, (bx[2] + bx[3]) / 2); w.material_override = Gfx.mat("water"); w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _world.add_child(w)
	for n: String in it.deco: _deco(n, it.deco[n])
	KartLook.dust_col = Color({"grave": "565a72", "swamp": "4c5a40", "kitchen": "d8c8b0", "carnival": "a88858", "moon": "8a90e0", "mad": "7a4a50"}.get(m, "e8f0ff"))
	for r: Array in it.ramps: _ramp(r)
	sm.set_shader_parameter("eye", 1.0 if m == "mad" else 0.0)
	for i in it.pads.size(): _pad(it.pads[i], m == "mad" and i % 2 == 1)
	for b: Array in it.boxes: boxes.append([track.place(b[0], b[1], 0.95), 0.0, b[0], b[1], b.size() > 2, b.size() <= 2 and boxes.size() % 4 == 2])   # последнее: двойной ящик
	for b: Array in it.wisps: wisps.append([track.place(b[0], b[1], 0.75), 0.0, b[0], b[1]])
	_bm = [_swarm("it_box", boxes.size()), _swarm("it_box", boxes.size())]; _wm = _swarm("", wisps.size() + LOOSE)
	for h: Array in it.hz: _hazard(h)
	var dust := Gfx.sparks(260, 9.0, Vector3(40, 9, 40), Vector3(1, 0.3, 0.2), 0.5, 0.09, Color({"grave": "8affb0", "swamp": "a0ff70", "kitchen": "ffe0a0", "carnival": "ff90d0", "moon": "c0d8ff", "mad": "ff5060"}.get(m, "ffffff")) * 1.3) if not m in WINTER else _flakes(); dust.name = "Dust"; _world.add_child(dust); dust.local_coords = false
func _flakes() -> GPUParticles3D: return Gfx.bits(900 if Gfx.high else 350, 4.0, Vector3(26, 7, 26), Vector3(0.25, -1, 0.1), 2.6, Vector2(0.075, 0.075), Color(0.92, 0.96, 1.0, 0.9), "dot", Vector3(0, -0.4, 0), 12.0)
var _walls: Array[Shape3D] = []
func _solid(m: Mesh, l: Array) -> void:   # стены только для камеры: слой 16, машины считают дорогу по кривой
	var sh := m.create_trimesh_shape(); if sh == null: return
	sh.backface_collision = true; _walls.append(sh); var b := StaticBody3D.new(); b.collision_layer = 16; b.collision_mask = 0; _world.add_child(b)
	for t: Transform3D in l: PhysicsServer3D.body_add_shape(b.get_rid(), sh.get_rid(), t)
func dust_at(p: Vector3) -> void: var n := _world.get_node_or_null("Dust") if _world else null; if n: n.position = p + Vector3(0, 5, 0)
func _swarm(n: String, c: int) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _mesh(n) if n else wisp(); mm.instance_count = c; var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 300, 800)); _world.add_child(o); return mm
const LOOSE := 40
func spill(id: String, i: int, w: int, s: float, x: float, from: Vector3) -> void:   # огонёк вылетает из машины и ложится на дорогу
	if loose.size() >= LOOSE: loose.pop_front()
	var a := TAU * (0.12 + i / 3.0) + s; var q := track.spot(w, s + cos(a) * 3.6); var to := q.p + q.r * clampf(x + sin(a) * 3.2, -q.hw + 0.9, q.hw - 0.9) + q.u * 0.75; loose.append(["%s_%d" % [id, i], from, to, 0.0, from, q.ground])
func _roll_loose(d: float) -> void:
	for i in LOOSE:
		if i >= loose.size(): _wm.set_instance_transform(wisps.size() + i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO)); continue
		var l: Array = loose[i]; l[3] += d; var u: float = clampf(l[3] / 0.6, 0.0, 1.0); var y := 7.6 * u * (1.0 - u); if u >= 1.0: var v: float = clampf((l[3] - 0.6) / 0.35, 0.0, 1.0); y = 2.0 * v * (1.0 - v)
		l[4] = (l[1] as Vector3).lerp(l[2], u) + Vector3(0, y, 0); if not l[5]: l[4] -= Vector3(0, 9.0 * l[3] * l[3], 0)
		var k: float = 0.85 if l[3] < 9.0 or fmod(l[3], 0.3) < 0.18 else 0.001; _wm.set_instance_transform(wisps.size() + i, Transform3D(Basis.from_scale(Vector3.ONE * k), l[4]))
	loose = loose.filter(func(l: Array) -> bool: return l[3] < (12.0 if l[5] else 1.2))
static func wisp() -> Mesh:   # синее пламя: квадрат лицом к камере
	if _wq == null: _wq = QuadMesh.new(); _wq.size = Vector2(1.15, 1.5); _wq.center_offset = Vector3(0, 0.12, 0); _wq.material = Gfx.mat("wispfire", {"noise": Gfx.noise()})
	return _wq
static var _wq: QuadMesh
static func _mesh(n: String) -> Mesh:
	var m: Mesh = load("res://art/%s.res" % n)
	for i in m.get_surface_count(): if m.surface_get_material(i) == null: m.surface_set_material(i, Kit.kart_mat(m.surface_get_name(i).get_slice("|", 1), not n.begins_with("it_")))
	return m
static func _tr(q: Array) -> Transform3D: return Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * float(q[4])), Vector3(q[0], q[1], q[2]))
func _deco(n: String, l: Array) -> void:
	var m := _mesh(n); var big := m.get_aabb().size.length(); if big > 3.0 and not n in SOFT and n != "p_cloud" and n != "p_start": var near: Array = l.filter(func(q: Array) -> bool: return _close(q, big)).map(func(q: Array) -> Transform3D: return _tr(q)); if near: _solid(m, near)
	var far := 55.0 if n == "p_tuft" else 0.0 if big > 7.0 else clampf(big * 45.0, 60.0, 190.0)
	if n in SPIN or n == "p_ferris":
		for q: Array in l:
			var o := MeshInstance3D.new(); o.mesh = m; o.transform = _tr(q); _world.add_child(o)
			if n == "p_ferris":
				var w := MeshInstance3D.new(); w.mesh = _mesh("p_ferrisw"); w.position.y = 15.0; o.add_child(w); _spin.append([w, Vector3(0, 0, 0.12)])
				for i in 12: var g := MeshInstance3D.new(); g.mesh = _mesh("p_gondola"); g.position = Vector3(cos(i * TAU / 12), sin(i * TAU / 12), 0) * 12.4; w.add_child(g); _spin.append([g, Vector3(0, 0, -0.12)])
			else: _spin.append([o, SPIN[n]])
	else:
		for c: Array in _group(l, 45.0 if n == "p_tuft" else 90.0 if l.size() > 12 else 1e5):
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = c.size(); var o := MultiMeshInstance3D.new(); var mid := Vector3.ZERO
			for q: Array in c: mid += Vector3(q[0], q[1], q[2]) / c.size()
			for i in c.size(): var t := _tr(c[i]); t.origin -= mid; mm.set_instance_transform(i, t)
			o.multimesh = mm; o.position = mid; _world.add_child(o); if far > 0.0: o.visibility_range_end = far + 60.0
			if n in SOFT or big < 3.0: o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if n in SOFT or not Gfx.high else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if n in LIT and Gfx.high:
		var k := 0
		for q: Array in l:
			k += 1; if n == "p_shroom" and k % 4: continue
			var o := OmniLight3D.new(); o.position = _tr(q) * (LIT[n][0] as Vector3); o.light_color = Color(LIT[n][1]); o.light_energy = 2.6; o.omni_range = 26.0 if n == "p_bigcandle" else 15.0 if n == "p_mtable" else 9.0; o.omni_attenuation = 1.2; o.light_specular = 0.5; o.distance_fade_enabled = true; o.distance_fade_begin = 45.0; o.distance_fade_length = 15.0; _world.add_child(o)
func _close(q: Array, big: float) -> bool:   # достанет ли до неё камера
	var r := (big * float(q[4]) * 0.6 + 16.0) ** 2; for w in track.ways: for i in range(0, w.n, 6): if Vector2(w.P[i].x - q[0], w.P[i].z - q[2]).length_squared() < r: return true
	return false
static func _group(l: Array, cell: float) -> Array:
	var d := {}
	for q: Array in l:
		var k := Vector2i(floori(q[0] / cell), floori(q[2] / cell)); if not k in d: d[k] = []
		d[k].append(q)
	return d.values()
func _slab(s0: float, s1: float, xc: float, hw: float, rise: Callable, m: ShaderMaterial) -> void:   # настил, который повторяет изгиб дороги: верх, бока, торцы
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := maxi(8, int((s1 - s0) / 0.5)); var v := []; var hs := []
	for i in n + 1:
		var u := i / float(n); var o := track.spot(0, lerpf(s0, s1, u)); var y: float = rise.call(u); hs.append(y); var row := []
		for q: Array in [[-1, -0.12], [-1, y], [1, y], [1, -0.12]]: row.append(o.p + o.r * (xc + q[0] * hw) + o.u * q[1])
		v.append(row)
	for i in n:
		for j in 3:
			st.set_smooth_group(j)
			for q: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var y: float = (s1 - s0) * (i + q[0]) / float(n); var h: float = hs[i + q[0]]; var up: float = [0.12 + h, 0.0][q[1]] if j == 0 else [0.0, 0.12 + h][q[1]]
				st.set_uv(Vector2(-hw if q[1] == 0 else hw, y) if j == 1 else Vector2(y, up)); st.set_uv2(Vector2(0.0 if j == 1 else 1.0, up)); st.add_vertex(v[i + q[0]][j + q[1]])
	for e in 2:
		st.set_smooth_group(5 + e); var k := n if e == 0 else 0
		for q: int in ([0, 1, 2, 0, 2, 3] if e == 0 else [0, 2, 1, 0, 3, 2]): st.set_uv(Vector2(-hw if q < 2 else hw, 0.0 if q in [0, 3] else hs[k])); st.set_uv2(Vector2(1.0, hs[k] + 0.12 if q in [0, 3] else 0.0)); st.add_vertex(v[k][q])
	st.generate_normals(); var o := MeshInstance3D.new(); o.mesh = st.commit(); o.material_override = m; _world.add_child(o)
func _ramp(r: Array) -> void:   # клин точно по физике трамплина
	var hw := track.ramp_w(r); var len := float(r[3]); _slab(float(r[0]) - len, float(r[0]), float(r[1]), hw, func(u: float) -> float: return u * float(r[4]) + 0.02, Gfx.mat("arrows", {"tex": load("res://art/tex/woodlight.res"), "nrm": load("res://art/tex/woodlight_n.res"), "base": Color("b07048"), "color": Color("ff9a28"), "half_w": hw, "len": len, "step_m": 1.35, "speed": 2.6}))
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color("6e3f26"); wood.albedo_texture = load("res://art/tex/woodlight.res"); wood.roughness = 0.6; var iron := StandardMaterial3D.new(); iron.albedo_color = Color("d9a03a"); iron.metallic = 0.8; iron.roughness = 0.35
	for sd: float in ([] if track.id == "mad" else [-1.0, 1.0]):   # в «Безумии» дорога гнётся, там без бортов
		# видно, где край и куда прыгать
		var last: Vector3; var n := 6
		for i in n + 1:
			var u := i / float(n); var o := track.spot(0, float(r[0]) - len * (1.0 - u)); var q := o.p + o.r * (float(r[1]) + sd * (hw - 0.05)) + o.u * (u * float(r[4]) + 0.07)
			if i: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.16, 0.16, last.distance_to(q) + 0.05); b.mesh = bm; b.material_override = wood; b.transform = Transform3D(Basis.looking_at(q - last, o.u), (q + last) / 2.0); _world.add_child(b)
			last = q
			if i in [0, n]:
				var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.10; cm.bottom_radius = 0.12; cm.height = u * float(r[4]) + 0.34; c.mesh = cm; c.material_override = wood; c.transform = Transform3D(Basis(o.r, o.u, -o.t), q + o.u * (0.24 - cm.height / 2.0)); _world.add_child(c)
				var k := MeshInstance3D.new(); var km := SphereMesh.new(); km.radius = 0.13; km.height = 0.26; k.mesh = km; k.material_override = iron; k.position = q + o.u * 0.30; _world.add_child(k)
func _pad(r: Array, bad := false) -> void:
	var c := Color("ff2038") if bad else Color("38ff8c"); _slab(float(r[0]) - 3.0, float(r[0]) + 3.0, float(r[1]), 1.9, func(_u: float) -> float: return 0.06, Gfx.mat("arrows", {"tex": load("res://art/tex/metal.res"), "nrm": load("res://art/tex/metal_n.res"), "base": Color("5a5e78"), "color": c, "half_w": 1.9, "len": 6.0, "step_m": 1.5, "speed": 6.0, "metal": 1.0}))
	var o := track.spot(0, r[0]); var h := Node3D.new(); h.transform = Transform3D(Basis(o.r, o.u, -o.t), o.p + o.r * float(r[1])); _world.add_child(h); h.set_meta("z", 1)
	if bad: var ey := Kit.kart("p_eyeball"); ey.scale = Vector3(1.1, 1.1, 0.14); ey.rotation.x = -PI / 2; h.add_child(ey)
	else: var g := Gfx.bits(16, 0.7, Vector3(1.6, 0.05, 2.6), Vector3(0, 0.25, -1), 7.0, Vector2(0.05, 0.7), c * 1.6, "streak"); g.position.y = 0.25; h.add_child(g)
func _hazard(h: Array) -> void:
	var n := Node3D.new(); _world.add_child(n); var o := track.spot(0, h[2]); var m: Node3D; var sc := float(h[8])
	if h[0] == "chop":   # тень ножа поперёк дороги, сам нож в руке великана
		m = MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(o.hw * 2.0 + 1.0, 3.4); m.mesh = q; m.material_override = Gfx.mat("chop"); (m.material_override as ShaderMaterial).set_shader_parameter("seed", float(h[7])); m.position.y = 0.08; sc = 1.0
		if giant == null: giant = GiantCook.new(); _world.add_child(giant); giant.position = Vector3(o.p.x - 8.0, -0.25, -100.5)
	elif h[1] == "hand": m = MeshInstance3D.new(); m.mesh = load("res://art/hand_open.res"); m.material_override = GhostHand.skin(); m.scale = Vector3.ONE * 5.0; m.rotation = Vector3(PI / 2, PI, 0)
	else: m = MeshInstance3D.new(); m.mesh = _mesh(h[1]); m.scale = Vector3.ONE * sc
	n.add_child(m); n.basis = Basis(o.r, o.u, -o.t); n.position = o.p
	if h[0] == "swing" and h[1] != "h_chand": var g := MeshInstance3D.new(); g.mesh = _mesh("h_gate"); g.basis = n.basis; g.position = o.p; _world.add_child(g)
	if h[0] == "fall":
		var c := MeshInstance3D.new(); var cm := TorusMesh.new(); cm.inner_radius = 1.5; cm.outer_radius = 1.8; c.mesh = cm; c.scale.y = 0.1; c.material_override = Kit.mat("gpink", false, false); n.add_child(c); c.name = "Mark"
	hz.append({"type": h[0], "node": n, "m": m, "s": float(h[2]), "x": float(h[3]), "r": float(h[4]), "amp": float(h[5]), "per": float(h[6]), "ph": float(h[7]), "k": h[1], "z": float(h[8]) if h.size() > 8 else 1.0, "now": [0.0, 0.0, -9.0]})
	if h[0] == "chop": hz[-1].at = o.p; giant.spots.append(hz[-1])
func _move_hz(h: Dictionary) -> void:   # где помеха сейчас: s, x, высота центра; -9 значит не мешает
	var t: float = clock + h.ph; var u := fposmod(t, h.per) / float(h.per); var n: Node3D = h.node; var m: Node3D = h.m
	match h.type:
		"chop":
			var q := GiantCook.phase(h, clock); var dn := GiantCook.down(q); (m as MeshInstance3D).material_override.set_shader_parameter("k", clampf((q - 0.14) / 0.26, 0.0, 1.0) if q < 0.41 else 0.0); h.now = [h.s, 0.0, 0.8 if dn else -9.0]
			if dn != h.get("dn", false): h.dn = dn; if dn: chop.emit(h.at)
		"cross": var x: float = h.amp * sin(u * TAU); m.position = Vector3(x, h.r, 0); m.rotation.z = -x / h.r; h.now = [h.s, x, h.r]
		"swing": var a := 0.95 * sin(u * TAU); n.position = track.spot(0, h.s).p; m.position = Vector3(9.5 * sin(a), 9.5 * (1.0 - cos(a)) + 0.15, 0); m.rotation.z = a; h.now = [h.s, 9.5 * sin(a), 1.1 + 9.5 * (1.0 - cos(a))]
		"pop": var k := smoothstep(0.0, 0.06, u - 0.45) * (1.0 - smoothstep(0.0, 0.08, u - 0.9)); m.position = Vector3(h.x, -3.6 * (1.0 - k) + (1.4 if h.k == "hand" else 0.0) + (0.12 if u > 0.33 and u < 0.45 else 0.0), 0); m.visible = u > 0.3; h.now = [h.s, h.x, 0.8 if k > 0.5 else -9.0]; if h.k == "hand": m.rotation.z = sin(t * 5.0) * 0.18
		"fall":
			var c := floori(t / h.per); var x: float = h.amp * sin(c * 2.4 + h.s); var y := lerpf(42.0, 0.9, u / 0.45) if u < 0.45 else 0.9; m.position = Vector3(x, y, 0); m.rotation.y = t * 3.0; m.visible = u < 0.88; m.scale = Vector3.ONE * 1.3 * h.z * (1.0 - smoothstep(0.8, 0.88, u)) + Vector3.ONE * 0.01; h.now = [h.s, x, 0.9 if u > 0.40 and u < 0.85 else -9.0]; var mk := n.get_node("Mark"); mk.position = Vector3(x, 0.08, 0); mk.visible = u < 0.45
		"run": var s: float = h.s - h.amp * (u - 0.5); var o := track.spot(0, s); n.position = o.p; n.basis = Basis(o.r, o.u, -o.t); m.position = Vector3(h.x, 0.0, 0); m.rotation.x = h.amp * u / 0.7; m.position = Vector3(h.x, 0.7, 0) - m.basis * Vector3(0, 1.9, 0) if h.k != "h_snowb" else Vector3(h.x, h.r, 0); m.visible = u > 0.03 and u < 0.97; h.now = [s, h.x, 0.7 if m.visible else -9.0]
const CRY := {"jack": "z_jack", "hand": "z_hand", "h_log": "z_log", "h_tent": "z_tent", "p_pin": "z_pin", "h_ball": "z_ball", "h_fork": "z_fork", "h_jack": "z_box", "h_pend": "z_pend", "h_bell": "z_pend", "p_star": "z_star", "giant": "z_chop", "h_pinw": "z_pin", "h_cabb": "z_ball", "h_applr": "z_ball", "p_eggg": "z_star", "h_chand": "z_chand", "h_eye": "z_eye", "h_arm": "z_arm", "h_snowb": "z_ball", "h_sman": "z_box", "h_baub": "z_pend", "h_icic": "z_star", "h_spike": "z_fork"}
func _cry(h: Dictionary, o: Array) -> void:   # помеха подаёт голос: выскочила, качнулась мимо, покатилась
	var a: Array = h.now; var go: bool = signf(a[1]) != signf(o[1]) if h.type in ["cross", "swing"] else o[2] < -1.0 and a[2] > -1.0
	if h.type == "fall": var u := fposmod(clock + h.ph, h.per) / float(h.per); go = u < h.get("u", 0.0); h.u = u
	if not go or not h.k in CRY: return
	var c := get_viewport().get_camera_3d(); if c and c.global_position.distance_to(h.node.global_position) < 42.0: var q := Snd.at(CRY[h.k], h.node, -3.0, randf_range(0.92, 1.08)); q.max_distance = 48.0; q.bus = "Fx"
const SIZE := {"jack": [0.6, 0.6], "hand": [1.1, 0.5], "h_bell": [1.4, 1.4], "h_log": [0.9, 1.5], "h_tent": [0.75, 0.75], "h_pinw": [3.7, 0.7], "h_cabb": [1.25, 1.25], "h_applr": [0.95, 0.95], "h_fork": [0.6, 0.3], "p_eggg": [1.0, 0.95], "h_jack": [0.8, 0.8], "h_ball": [0.95, 0.95], "h_pend": [1.05, 0.35], "p_star": [0.95, 0.9], "h_chand": [1.05, 1.05], "h_eye": [1.05, 1.05], "h_arm": [0.65, 0.65], "h_clock": [0.75, 1.1], "h_snowb": [1.15, 1.15], "h_sman": [0.8, 0.8], "h_baub": [1.1, 1.1], "h_icic": [0.95, 0.9], "h_spike": [0.8, 0.7]}   # половина ширины и длины по самой модели
func hz_hit(o: Track.Spot, y: float) -> bool:   # задела ли помеха машину
	if o.w: return false
	for h in hz:
		if h.now[2] < -1.0: continue
		var ds := fposmod(o.s - h.now[0] + track.length * 0.5, track.length) - track.length * 0.5; var sz: Array = SIZE.get(h.k, [h.r, h.r]); var wd: float = 99.0 if h.type == "chop" else float(sz[0]) + 0.5; var ln: float = h.r + 0.7 if h.type == "chop" else float(sz[1]) + 0.75
		if absf(ds) < ln and absf(o.x - h.now[1]) < wd and absf(y + 0.5 - h.now[2]) < h.r + 0.45: return true
	return false
func _process(d: float) -> void:
	_t += d; if _world == null: return
	clock += d; if giant: giant.tick(d, clock)
	for h in hz: var o: Array = h.now; _move_hz(h); _cry(h, o)
	for q: Array in _spin: q[0].rotate_object_local((q[1] as Vector3).normalized(), (q[1] as Vector3).length() * d)
	for i in boxes.size(): boxes[i][1] = maxf(0.0, boxes[i][1] - d); var k: float = 1.0 - smoothstep(0.0, 0.3, boxes[i][1]); _bm[0].set_instance_transform(i, Transform3D(Basis(Vector3(0.35, 1, 0.2).normalized(), _t * (1.2 if not boxes[i][4] else -2.6) + i).scaled(Vector3.ONE * maxf(k * (1.0 if not boxes[i][4] else 1.0 + 0.13 * sin(_t * 11.0)), 0.001)), boxes[i][0] + Vector3(0, 0.12 * sin(_t * 2.0 + i), 0)))
	for i in boxes.size(): var k: float = (1.0 - smoothstep(0.0, 0.3, boxes[i][1])) * (0.72 if boxes[i][5] else 0.0); _bm[1].set_instance_transform(i, Transform3D(Basis(Vector3(0.2, 1, 0.35).normalized(), -_t * 1.5 + i).scaled(Vector3.ONE * maxf(k, 0.001)), boxes[i][0] + Vector3(0, 1.25 + 0.12 * sin(_t * 2.0 + i), 0)))
	_roll_loose(d)
	for i in wisps.size(): wisps[i][1] = maxf(0.0, wisps[i][1] - d); var k: float = 1.0 - smoothstep(0.0, 0.3, wisps[i][1]); _wm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(k * 1.25, 0.001)), wisps[i][0] + Vector3(0, 0.10 * sin(_t * 3.0 + i), 0)))
func gate(_i: int, _s: bool) -> void: pass
func flicker(_s := 0.7) -> void: pass

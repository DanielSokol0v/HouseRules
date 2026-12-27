class_name Killers
# маньяки: все числа здесь. Новый маньяк это новая строка и модель
const ALL := {"butcher": {"name": "Мясник", "about": "Тяжёлый и терпеливый. Идёт чуть медленнее здорового бегуна, но не устаёт, а рывком догоняет зазевавшихся.",
	"walk": 3.2, "run": 4.95, "tall": 1.78, "eye": 1.62, "reach": 2.05, "cone": 0.50, "wind": 0.26, "cool": 1.9, "miss": 0.9, "wipe": 2.1, "wipe_k": 0.45, "miss_k": 0.62,
	"carry_k": 0.90, "bonus": 0.08, "bonus_t": 14.0, "dash": 8.6, "dash_t": 1.2, "dash_cool": 16.0, "dash_after": 1.5, "dash_k": 0.42, "door": 0.9, "pallet": 1.9, "vault": 1.4, "stun": 2.2, "lift": 1.0, "cage": 0.9, "peek": 0.8}}
# выжившие
const RUNNER := {"walk": 3.0, "run": 5.35, "hurt_k": 0.885, "part_k": 0.94, "crawl": 0.9, "boost": 1.28, "boost_t": 1.8, "bleed": 80.0, "cage1": 70.0, "cage2": 45.0, "wiggle": 17.0, "safe": 6.0}
const TIME := 720.0

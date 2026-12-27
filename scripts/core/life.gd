class_name Life
# здоровье одного человека. Меняет только хозяин комнаты; каждое изменение с номером, чтобы событие не сработало дважды
enum {OK, HURT, DOWN, CARRY, CAGE, DEAD, OUT}
const NAMES := ["цел", "ранен", "лежит", "несут", "в клетке", "выбыл", "сбежал"]
const CAN := {OK: [HURT, DOWN, CARRY, DEAD, OUT], HURT: [OK, DOWN, CARRY, DEAD, OUT], DOWN: [HURT, CARRY, DEAD], CARRY: [HURT, CAGE, DOWN, DEAD], CAGE: [HURT, DEAD], DEAD: [], OUT: []}
var st := OK
var seq := 0
var cages := 0               # сколько раз сидел
var t := 0.0                 # сколько осталось: лежать, висеть в клетке, вырываться
var safe := 0.0              # защита: ударить нельзя
var by := 0                  # кто несёт
func to(n: int, sec := 0.0) -> bool:
	if not n in CAN[st]: return false
	st = n; seq += 1; t = sec; return true
func able() -> bool: return st in [OK, HURT]
func gone() -> bool: return st in [DEAD, OUT]
func tick(d: float) -> bool:   # true когда время вышло
	safe = maxf(0.0, safe - d); if t <= 0.0: return false
	t -= d; return t <= 0.0

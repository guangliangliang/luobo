class_name MonsterData
extends Resource

const BOSS_DAMAGE_MULTIPLIER := 2
const BOSS_SPEED_BONUS_PERCENT := 25

@export var monster_name: String = ""
@export var monster_type: String = ""
@export var monster_category: String = ""
@export var max_health: int = 100
@export var move_speed: float = 80.0
@export var reward: int = 10
@export var body_color: Color = Color.GREEN
@export var body_radius: float = 12.0

func get_boss_health() -> int:
	return roundi(max_health * 1.5)

class_name MonsterData
extends Resource

const BOSS_DAMAGE_MULTIPLIER := 2
const BOSS_SPEED_BONUS_PERCENT := 25
const SHIELD_HEALTH := 30
const SUMMON_INTERVAL := 4.0
const SUMMON_LIMIT := 2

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

func ability_text() -> String:
	match monster_type:
		"shield_bandit":
			return "护盾先吸收%d点伤害，破盾后伤害照常。" % SHIELD_HEALTH
		"thief":
			return "途中隐身一次，可用范围伤害命中。"
		"boar":
			return "首次受伤后短暂冲锋，可用冰冻塔减速。"
		"black_bear":
			return "减速效果减半，仍可被冻结。"
		"bandit_leader":
			return "每%d秒召唤一名劫匪，最多%d次。" % [SUMMON_INTERVAL, SUMMON_LIMIT]
	return ""

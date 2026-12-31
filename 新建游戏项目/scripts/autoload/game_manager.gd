extends Node

signal gold_changed(new_gold: int)
signal village_health_changed(new_health: int, damage: int)
signal game_won
signal game_lost

enum Mode { NORMAL, LIMITED, FLAWLESS, SINGLE_TYPE, ENDLESS }

const TOWER_LIMITS := [2, 3, 3, 4, 4, 5, 5, 6]

var config: GameConfig
var tower_datas: Dictionary = {}
var monster_datas: Dictionary = {}
var level_datas: Dictionary = {}

var current_level_id: int = 1
var mode := Mode.NORMAL
var equipped_skills: Array[int] = [0, 1]
var is_preparing := false
var current_gold: int = 200
var village_health: int = 20
var max_village_health: int = 20
var kill_count: int = 0
var total_gold_earned: int = 0
var is_battle_active: bool = false
var last_result: Dictionary = {}
var perks: Dictionary[String, int] = {}
var _leaks_by_type: Dictionary[String, int] = {}
var _boss_leaks := 0

func _ready() -> void:
	_load_configs()

func _load_configs() -> void:
	config = load("res://config/game_config.tres")
	tower_datas.clear()
	monster_datas.clear()
	level_datas.clear()
	_load_tower_resources("res://resources/towers")
	_load_monster_resources("res://resources/monsters")
	_load_level_resources("res://resources/levels")

func _load_tower_resources(dir_path: String) -> void:
	for path: String in _get_resource_paths(dir_path):
		var res: TowerData = load(path) as TowerData
		if res:
			var key: String = res.tower_type if not res.tower_type.is_empty() else path.get_file().get_basename()
			tower_datas[key] = res

func _load_monster_resources(dir_path: String) -> void:
	for path: String in _get_resource_paths(dir_path):
		var res: MonsterData = load(path) as MonsterData
		if res:
			var key: String = res.monster_type if not res.monster_type.is_empty() else path.get_file().get_basename()
			monster_datas[key] = res

func _load_level_resources(dir_path: String) -> void:
	for path: String in _get_resource_paths(dir_path):
		var res: LevelData = load(path) as LevelData
		if res:
			level_datas[res.level_id] = res

func _get_resource_paths(dir_path: String) -> Array[String]:
	var result: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if not dir:
		return result
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			var resource_name: String = file_name
			if resource_name.ends_with(".remap"):
				resource_name = resource_name.substr(0, resource_name.length() - ".remap".length())
			if resource_name.ends_with(".tres"):
				var path: String = "%s/%s" % [dir_path, resource_name]
				if not result.has(path):
					result.append(path)
		file_name = dir.get_next()
	dir.list_dir_end()
	result.sort()
	return result

func mode_name(id: Mode) -> String:
	match id:
		Mode.LIMITED:
			return "限建 %d 塔" % TOWER_LIMITS[current_level_id - 1]
		Mode.FLAWLESS:
			return "无伤守村"
		Mode.SINGLE_TYPE:
			return "单一塔种"
		Mode.ENDLESS:
			return "无尽模式"
	return "普通模式"

func start_battle(level_id: int) -> void:
	current_level_id = level_id
	var level: LevelData = level_datas.get(level_id) as LevelData
	if not level:
		return
	current_gold = level.starting_gold
	is_preparing = true
	village_health = 1 if mode == Mode.FLAWLESS else level.village_health
	max_village_health = village_health
	kill_count = 0
	total_gold_earned = 0
	perks.clear()
	_leaks_by_type.clear()
	_boss_leaks = 0
	is_battle_active = true
	gold_changed.emit(current_gold)
	village_health_changed.emit(village_health, 0)

func add_gold(amount: int, count_as_earned: bool = true) -> void:
	current_gold += amount
	if count_as_earned and amount > 0:
		total_gold_earned += amount
	gold_changed.emit(current_gold)

func spend_gold(amount: int) -> bool:
	if current_gold < amount:
		return false
	current_gold -= amount
	gold_changed.emit(current_gold)
	return true

func on_monster_reached_end(monster_type: String, is_boss: bool) -> void:
	if not is_battle_active:
		return
	_leaks_by_type[monster_type] = _leaks_by_type.get(monster_type, 0) + 1
	var amount := config.monster_reach_penalty
	if is_boss:
		_boss_leaks += 1
		amount *= MonsterData.BOSS_DAMAGE_MULTIPLIER
	village_health = maxi(0, village_health - amount)
	village_health_changed.emit(village_health, amount)
	if village_health <= 0:
		is_battle_active = false
		game_lost.emit()

func on_monster_killed(reward: int) -> void:
	if not is_battle_active:
		return
	kill_count += 1
	add_gold(reward)

func tower_damage(data: TowerData, index: int) -> float:
	return roundf(data.damage[index] * (1.0 + 0.15 * perks.get("power", 0)))

func attack_interval(data: TowerData, index: int) -> float:
	return data.attack_interval[index] / (1.0 + 0.12 * perks.get("haste", 0))

func monster_reward(base: int, multiplier: float) -> int:
	return roundi(roundi(base * multiplier) * (1.0 + 0.20 * perks.get("bounty", 0)))

func get_tower_data(type: String) -> TowerData:
	return tower_datas.get(type) as TowerData

func get_monster_data(type: String) -> MonsterData:
	return monster_datas.get(type) as MonsterData

func get_level_data(id: int) -> LevelData:
	return level_datas.get(id) as LevelData

func set_result(won: bool, level_id: int, wave_number: int) -> void:
	last_result = {
		"won": won,
		"mode": mode,
		"mode_name": mode_name(mode),
		"kill_count": kill_count,
		"gold_earned": total_gold_earned,
		"level_id": level_id,
	}
	if not won:
		var leak_count := 0
		var leak_type := ""
		var most_leaks := 0
		for type in _leaks_by_type:
			var count := _leaks_by_type[type]
			leak_count += count
			if count > most_leaks:
				most_leaks = count
				leak_type = type
		last_result.merge({
			"wave_number": wave_number,
			"total_waves": 0 if mode == Mode.ENDLESS else get_level_data(level_id).waves.size(),
			"leak_count": leak_count,
			"leak_type": leak_type,
			"boss_leaks": _boss_leaks,
			"gold_left": current_gold,
		})

func get_upgrade_cost(tower_type: String, current_level: int) -> int:
	var td: TowerData = get_tower_data(tower_type)
	if not td or current_level >= td.upgrade_cost.size():
		return 0
	return td.upgrade_cost[current_level]

func refund_for(invested: int) -> int:
	return invested if is_preparing else int(invested * config.tower_sell_return_rate)

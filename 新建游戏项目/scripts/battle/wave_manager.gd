extends Node2D

signal wave_started(wave_index: int)
signal wave_completed(wave_index: int)
signal all_waves_completed

const ENDLESS_MONSTERS := [
	"wild_wolf", "robber", "thief", "boar", "mountain_bandit",
	"shield_bandit", "tiger", "brown_bear", "black_bear",
]
const ENDLESS_BOSSES := ["brown_bear", "tiger", "black_bear", "bandit_leader"]

var _level_data: LevelData
var _current_wave: int = -1
var _total_waves: int = 0
var _wave_active: bool = false
var _all_done: bool = false
var _endless := false
var _next_wave: WaveData
var _active_wave: WaveData

func setup(level_data: LevelData) -> void:
	_level_data = level_data
	_endless = GameManager.mode == GameManager.Mode.ENDLESS
	_total_waves = 0 if _endless else level_data.waves.size()
	_current_wave = -1
	_wave_active = false
	_all_done = false
	_next_wave = null
	_active_wave = null

func get_next_wave() -> WaveData:
	if not can_start_wave():
		return null
	if not _endless:
		return _level_data.waves[_current_wave + 1]
	if not _next_wave:
		_next_wave = _make_endless_wave(get_current_wave() + 1)
	return _next_wave

func get_active_wave() -> WaveData:
	return _active_wave

func _make_endless_wave(number: int) -> WaveData:
	var wave := WaveData.new()
	var depth := number - 1
	var total := mini(60, 12 + 2 * depth)
	wave.path_index = 0 if number == 1 else -1
	wave.is_boss = number % 5 == 0
	# 塔位建满后，生命增长需要逐渐超过伤害与攻速强化的叠加收益。
	wave.health_multiplier = 1.0 + 0.07 * depth + 0.00044 * depth * depth * depth
	wave.support_spawn_interval = maxf(0.22, 0.64 - 0.022 * depth)
	wave.spawn_interval = wave.support_spawn_interval
	if number <= 2:
		wave.monster_type = ENDLESS_MONSTERS[depth]
		wave.count = total
	elif wave.is_boss:
		wave.monster_type = ENDLESS_BOSSES.pick_random()
		wave.count = mini(4, 1 + floori(number / 5.0))
		wave.spawn_interval = 0.9
	else:
		var unlocked := mini(number, ENDLESS_MONSTERS.size())
		wave.monster_type = ENDLESS_MONSTERS[randi_range(0, unlocked - 1)]
		wave.count = ceili(total * 0.65)

	# 按整波预算折算赏金，避免随机抽到高赏金怪时经济失衡。
	var base_reward := GameManager.get_monster_data(wave.monster_type).reward * wave.count
	wave.support_count = total - wave.count
	if wave.support_count > 0:
		var escorts := ENDLESS_MONSTERS.slice(0, mini(number, 5))
		escorts.erase(wave.monster_type)
		wave.support_monster_type = escorts.pick_random()
		base_reward += GameManager.get_monster_data(wave.support_monster_type).reward * wave.support_count
	wave.reward_multiplier = (420.0 if wave.is_boss else 300.0) / base_reward
	return wave

func start_next_wave() -> void:
	if not can_start_wave():
		return
	_active_wave = get_next_wave()
	_next_wave = null
	_current_wave += 1
	_wave_active = true
	wave_started.emit(_current_wave)
	AudioManager.play_sfx("wave_start")

func on_wave_monsters_cleared() -> void:
	if not _wave_active:
		return
	_wave_active = false
	_active_wave = null
	wave_completed.emit(_current_wave)
	if not _endless and _current_wave >= _total_waves - 1:
		_all_done = true
		all_waves_completed.emit()

func get_current_wave() -> int:
	return _current_wave + 1

func get_current_wave_index() -> int:
	return _current_wave

func get_total_waves() -> int:
	return _total_waves

func is_wave_active() -> bool:
	return _wave_active

func is_all_done() -> bool:
	return _all_done

func can_start_wave() -> bool:
	return not _wave_active and (_endless or _current_wave + 1 < _total_waves)

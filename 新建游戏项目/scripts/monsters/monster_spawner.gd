extends Node2D

signal all_monsters_spawned
signal wave_complete
signal monster_count_changed(count: int)
signal boss_spawned(boss: PathFollow2D)

const MONSTER_SCENE: PackedScene = preload("res://scenes/Monster.tscn")
const MIN_SPAWN_INTERVAL := 0.18
const MAX_SUMMONS_PER_WAVE := 8

var _spawn_queue: Array[Dictionary] = []
var _spawn_index: int = 0
var _spawn_timer: float = 0.0
var _is_spawning: bool = false
var _active_monsters: Array[PathFollow2D] = []
var _current_wave_index: int = -1
var _path_curves: Array = []
var _path_nodes: Array[Path2D] = []
var _level_data: LevelData
var _all_spawned_emitted: bool = false
var _summon_count := 0
var _health_multiplier := 1.0

func setup(level_data: LevelData) -> void:
	_level_data = level_data
	_build_path_curves()
	_create_path_nodes()
	set_process(true)

func _build_path_curves() -> void:
	_path_curves.clear()
	for path_points: PackedVector2Array in _level_data.path_points:
		var curve: Curve2D = Curve2D.new()
		for point: Vector2 in path_points:
			curve.add_point(point)
		_path_curves.append(curve)

func _create_path_nodes() -> void:
	for path_node: Path2D in _path_nodes:
		if is_instance_valid(path_node):
			path_node.queue_free()
	_path_nodes.clear()
	for i in range(_path_curves.size()):
		var path: Path2D = Path2D.new()
		path.name = "MonsterPath%d" % i
		path.curve = _path_curves[i]
		add_child(path)
		_path_nodes.append(path)

func start_wave(wave_index: int, wave: WaveData = null) -> void:
	if not wave:
		if wave_index >= _level_data.waves.size():
			return
		wave = _level_data.waves[wave_index]
	_current_wave_index = wave_index
	_health_multiplier = wave.health_multiplier
	_is_spawning = true
	_all_spawned_emitted = false
	_summon_count = 0
	_spawn_queue.clear()
	_spawn_index = 0
	set_process(true)
	
	var path_indices := wave.get_path_indices(_path_curves.size())

	if wave.support_monster_type != "" and wave.support_count > 0:
		var front_support_count: int = ceili(float(wave.support_count) * 0.5)
		var back_support_count: int = wave.support_count - front_support_count
		_append_spawn_entries(wave.support_monster_type, front_support_count, wave.support_spawn_interval, path_indices, wave.reward_multiplier)
		_append_spawn_entries(wave.monster_type, wave.count, wave.spawn_interval, path_indices, wave.reward_multiplier, wave.is_boss)
		_append_spawn_entries(wave.support_monster_type, back_support_count, wave.support_spawn_interval, path_indices, wave.reward_multiplier)
	else:
		_append_spawn_entries(wave.monster_type, wave.count, wave.spawn_interval, path_indices, wave.reward_multiplier, wave.is_boss)
	
	_spawn_timer = 0.0
	_emit_monster_count_changed()

func _append_spawn_entries(monster_type: String, count: int, interval: float, path_indices: Array[int], reward_multiplier: float, is_boss: bool = false) -> void:
	if count <= 0 or path_indices.is_empty():
		return
	for i in range(count):
		_spawn_queue.append({
			"monster_type": monster_type,
			"path_index": path_indices[i % path_indices.size()],
			"interval": maxf(interval, MIN_SPAWN_INTERVAL),
			"reward_multiplier": reward_multiplier,
			"is_boss": is_boss,
		})

func get_active_count() -> int:
	return _active_monsters.size() + _get_remaining_spawn_count()

func get_current_wave() -> int:
	return _current_wave_index

func _process(delta: float) -> void:
	if not _is_spawning or not GameManager.is_battle_active:
		return
	
	if _get_remaining_spawn_count() <= 0:
		_emit_all_spawned_once()
		if _active_monsters.is_empty():
			_is_spawning = false
			wave_complete.emit()
		return
	
	_spawn_timer -= delta
	if _spawn_timer <= 0:
		var info: Dictionary = _spawn_queue[_spawn_index]
		_spawn_index += 1
		_spawn_monster(info.monster_type, info.path_index, info.reward_multiplier, info.is_boss)
		_emit_monster_count_changed()
		if _get_remaining_spawn_count() > 0:
			_spawn_timer = _spawn_queue[_spawn_index].interval
		else:
			_spawn_timer = 0
	
	if _get_remaining_spawn_count() <= 0 and _active_monsters.is_empty():
		_emit_all_spawned_once()
		_is_spawning = false
		wave_complete.emit()

func _emit_all_spawned_once() -> void:
	if _all_spawned_emitted:
		return
	_all_spawned_emitted = true
	all_monsters_spawned.emit()

func _spawn_monster(monster_type: String, path_index: int, reward_multiplier: float, is_boss: bool = false, summoner: PathFollow2D = null) -> void:
	if path_index >= _path_nodes.size():
		_emit_monster_count_changed()
		return
	var monster_data: MonsterData = GameManager.get_monster_data(monster_type)
	if not monster_data:
		_emit_monster_count_changed()
		return
	var wave_monster_data: MonsterData = monster_data.duplicate() as MonsterData
	wave_monster_data.max_health = roundi(monster_data.max_health * _health_multiplier)
	wave_monster_data.reward = GameManager.monster_reward(monster_data.reward, reward_multiplier)
	
	var follow: PathFollow2D = MONSTER_SCENE.instantiate()
	var path: Path2D = _path_nodes[path_index]
	path.add_child(follow)
	
	follow.is_boss = is_boss
	follow.setup(wave_monster_data, _level_data.path_points[path_index])
	if GameManager.perks.has("shatter"):
		follow.monster_died.connect(_on_frost_kill.bind(follow))
	if summoner:
		follow.progress = maxf(0.0, summoner.progress - 72.0)
		summoner.show_summon()
		follow.show_summon()
	elif monster_type == "bandit_leader":
		follow.summon_requested.connect(_on_summon_requested.bind(follow, path_index))
	if is_boss:
		boss_spawned.emit(follow)
	
	_active_monsters.append(follow)
	follow.tree_exiting.connect(_on_monster_removed.bind(follow))
	follow.monster_reached_end.connect(_on_monster_reached_end.bind(follow))

func _on_frost_kill(_reward: int, monster: PathFollow2D) -> void:
	if monster.slow_percent > 0.0:
		# 让当前伤害先结算，避免碎冰连锁击杀时递归进入死亡逻辑。
		burst.call_deferred(monster.global_position, 35.0, Color("#7de7ff"))

func burst(center: Vector2, damage: float, color: Color) -> void:
	var ring := Line2D.new()
	ring.default_color = color
	ring.width = 5
	ring.closed = true
	ring.z_index = 6
	for i in 24:
		ring.add_point(Vector2.from_angle(i * TAU / 24) * 90.0)
	add_child(ring)
	ring.global_position = center
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector2.ONE, 0.22).from(Vector2.ONE * 0.1)
	tween.parallel().tween_property(ring, "modulate:a", 0.0, 0.22)
	tween.tween_callback(ring.queue_free)
	for enemy in _active_monsters:
		if not enemy.is_dead and center.distance_squared_to(enemy.global_position) <= 90.0 * 90.0:
			enemy.take_damage(damage)

func _on_summon_requested(leader: PathFollow2D, path_index: int) -> void:
	if _summon_count >= MAX_SUMMONS_PER_WAVE or not _is_spawning or not GameManager.is_battle_active:
		return
	_summon_count += 1
	_spawn_monster("robber", path_index, 0.0, false, leader)
	_emit_monster_count_changed()

func _on_monster_removed(monster: PathFollow2D) -> void:
	_remove_active_monster(monster)

func _on_monster_reached_end(monster: PathFollow2D) -> void:
	_remove_active_monster(monster)

func is_wave_clear() -> bool:
	return _get_remaining_spawn_count() <= 0 and _active_monsters.is_empty()

func get_all_monsters() -> Array:
	return _active_monsters

func _get_remaining_spawn_count() -> int:
	return maxi(0, _spawn_queue.size() - _spawn_index)

func _emit_monster_count_changed() -> void:
	monster_count_changed.emit(get_active_count())

func _remove_active_monster(monster: PathFollow2D) -> void:
	if _active_monsters.has(monster):
		_active_monsters.erase(monster)
		_emit_monster_count_changed()

extends Node2D

var _level_data: LevelData
var _spawner: Node
var _wave_mgr: Node
var _build_mgr: Node
var _result_shown: bool = false

func setup(level_data: LevelData, spawner: Node, wave_mgr: Node, build_mgr: Node) -> void:
	_level_data = level_data
	_spawner = spawner
	_wave_mgr = wave_mgr
	_build_mgr = build_mgr
	
	_wave_mgr.all_waves_completed.connect(_on_all_waves_completed)
	GameManager.game_lost.connect(_on_game_lost)

func _on_all_waves_completed() -> void:
	if _result_shown:
		return
	_result_shown = true
	GameManager.is_battle_active = false
	AudioManager.play_bgm("victory", true)
	AudioManager.play_sfx("victory")
	_show_result(true)

func _on_game_lost() -> void:
	if _result_shown:
		return
	_result_shown = true
	AudioManager.play_bgm("defeat", true)
	AudioManager.play_sfx("defeat")
	_show_result(false)

func _show_result(won: bool) -> void:
	GameManager.set_result(won, _level_data.level_id, _wave_mgr.get_current_wave())
	if GameManager.mode == GameManager.Mode.ENDLESS:
		var lineup: Dictionary[String, int] = {}
		for tower in _build_mgr.get_built_towers():
			var type: String = tower.tower_data.tower_name
			lineup[type] = lineup.get(type, 0) + 1
		GameManager.last_result["lineup"] = lineup
	await get_tree().create_timer(1.5).timeout
	if won:
		SaveManager.unlock_next_level(_level_data.level_id)
	if GameManager.mode != GameManager.Mode.ENDLESS:
		SaveManager.update_best_score(GameManager.kill_count * 10 + GameManager.total_gold_earned)
	GameManager.is_battle_active = false
	get_tree().call_deferred("change_scene_to_file", "res://scenes/Result.tscn")

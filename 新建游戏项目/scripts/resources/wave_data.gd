class_name WaveData
extends Resource

@export var monster_type: String = "wild_wolf"
@export var count: int = 10
@export var spawn_interval: float = 0.8
@export var path_index: int = 0
@export var is_boss: bool = false
@export_range(0.0, 5.0, 0.01) var reward_multiplier: float = 1.0
@export var support_monster_type: String = ""
@export var support_count: int = 0
@export var support_spawn_interval: float = 0.55

var health_multiplier := 1.0

func get_path_indices(path_count: int) -> Array[int]:
	var indices: Array[int] = []
	if path_index >= 0 and path_index < path_count:
		indices.append(path_index)
	else:
		indices.assign(range(path_count))
	return indices

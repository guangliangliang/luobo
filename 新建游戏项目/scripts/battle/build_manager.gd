extends Node2D

signal build_spot_clicked(spot_index: int)
signal tower_placed(tower: Node2D, spot_index: int)

const TOWER_SCRIPT: GDScript = preload("res://scripts/towers/tower_base.gd")
const MAP_BOUNDS := Rect2(40.0, 40.0, 1200.0, 640.0)
const PATH_BUILD_MARGIN := 58.0
const TOWER_SPACING := 96.0
const VILLAGE_BLOCK_RADIUS := 92.0

var _build_spots: Array[Dictionary] = []
var _level_data: LevelData
var _built_towers: Dictionary = {}
var locked_tower_type := ""
var _next_spot_index: int = 0
var _preview_origin: Vector2
var _preview_radius: float = 0.0
var _covered_segments := PackedVector2Array()

func setup(level_data: LevelData) -> void:
	_level_data = level_data
	_build_spots.clear()
	_built_towers.clear()
	locked_tower_type = ""
	_next_spot_index = 0
	_generate_build_spots()

func get_build_spots() -> Array:
	return _build_spots

func get_built_towers() -> Array:
	return _built_towers.values()

func get_spot_index_for_tower(tower: Node2D) -> int:
	for spot_index: int in _built_towers:
		if _built_towers[spot_index] == tower:
			return spot_index
	return -1

func is_spot_occupied(spot_index: int) -> bool:
	var spot: Dictionary = _get_spot_by_index(spot_index)
	if spot.is_empty():
		return true
	return bool(spot.get("occupied", false))

func occupy_spot(spot_index: int, tower: Node2D) -> void:
	var spot: Dictionary = _get_spot_by_index(spot_index)
	if spot.is_empty():
		return
	spot["occupied"] = true
	_built_towers[spot_index] = tower

func free_spot(spot_index: int) -> void:
	var spot: Dictionary = _get_spot_by_index(spot_index)
	if not spot.is_empty():
		spot["occupied"] = false
	_built_towers.erase(spot_index)
	if GameManager.is_preparing and _built_towers.is_empty():
		locked_tower_type = ""

func build_restriction(tower_type: String) -> String:
	if GameManager.mode == GameManager.Mode.LIMITED and _built_towers.size() >= GameManager.TOWER_LIMITS[_level_data.level_id - 1]:
		return "已达建塔上限，可先拆塔"
	if locked_tower_type != "" and tower_type != locked_tower_type:
		return "本局只能建造" + GameManager.get_tower_data(locked_tower_type).tower_name
	return ""

func get_tower_at_spot(spot_index: int) -> Node2D:
	return _built_towers.get(spot_index)

func get_spot_index_at_position(pos: Vector2) -> int:
	for spot in _build_spots:
		if pos.distance_to(spot.position) < TOWER_SPACING * 0.5:
			return int(spot.index)
	return -1

func can_build_on_spot(spot_index: int) -> bool:
	var spot: Dictionary = _get_spot_by_index(spot_index)
	if spot.is_empty():
		return false
	return not bool(spot.get("occupied", false))

func can_build_at_position(pos: Vector2) -> bool:
	var spot_index: int = get_spot_index_at_position(pos)
	return can_build_on_spot(spot_index)

func preview_tower(pos: Vector2, tower_type: String) -> bool:
	_preview_origin = pos + TOWER_SCRIPT.get_attack_offset(tower_type)
	_preview_radius = GameManager.get_tower_data(tower_type).attack_range[0]
	_covered_segments.clear()
	for path: PackedVector2Array in _level_data.path_points:
		for i in range(path.size() - 1):
			# 将射程圆内的弦截取到当前路段，首尾可同时位于圆外。
			var start := path[i]
			var direction := start.direction_to(path[i + 1])
			var projection := (_preview_origin - start).dot(direction)
			var foot := start + direction * projection
			var half_squared := _preview_radius * _preview_radius - foot.distance_squared_to(_preview_origin)
			if half_squared <= 0.0:
				continue
			var half_length := sqrt(half_squared)
			var from_distance := maxf(0.0, projection - half_length)
			var to_distance := minf(start.distance_to(path[i + 1]), projection + half_length)
			if to_distance > from_distance:
				_covered_segments.append(start + direction * from_distance)
				_covered_segments.append(start + direction * to_distance)
	queue_redraw()
	return not _covered_segments.is_empty()

func clear_preview() -> void:
	_preview_radius = 0.0
	_covered_segments.clear()
	queue_redraw()

func _draw() -> void:
	if _preview_radius <= 0.0:
		return
	var color := Color("#ff5545") if _covered_segments.is_empty() else Color("#69ffcf")
	draw_circle(_preview_origin, _preview_radius, Color(color, 0.19))
	draw_arc(_preview_origin, _preview_radius, 0, TAU, 96, Color(0, 0, 0, 0.45), 6.0, true)
	draw_arc(_preview_origin, _preview_radius, 0, TAU, 96, color, 3.0, true)
	if not _covered_segments.is_empty():
		draw_multiline(_covered_segments, Color("#205442"), 14.0)
		draw_multiline(_covered_segments, color, 8.0)

func build_tower(spot_index: int, tower_type: String) -> Node2D:
	if not can_build_on_spot(spot_index):
		return null
	var spot: Dictionary = _get_spot_by_index(spot_index)
	if spot.is_empty():
		return null
	return build_tower_at_position(spot.position, tower_type)

func build_tower_at_position(pos: Vector2, tower_type: String) -> Node2D:
	if not build_restriction(tower_type).is_empty():
		return null
	var spot_index: int = get_spot_index_at_position(pos)
	if not can_build_on_spot(spot_index):
		return null
	var td: TowerData = GameManager.get_tower_data(tower_type)
	if not td:
		return null
	if not GameManager.spend_gold(td.cost):
		return null
	var spot: Dictionary = _get_spot_by_index(spot_index)
	pos = spot.position

	var tower: Node2D = Node2D.new()
	tower.set_script(TOWER_SCRIPT)
	tower.global_position = pos
	add_child(tower)
	tower.setup(tower_type, td)

	if GameManager.mode == GameManager.Mode.SINGLE_TYPE:
		locked_tower_type = tower_type
	occupy_spot(spot_index, tower)
	AudioManager.play_sfx("build")
	tower_placed.emit(tower, spot_index)

	return tower

func _generate_build_spots() -> void:
	if _level_data == null:
		return
	if _load_configured_build_spots():
		return
	var start_x: float = MAP_BOUNDS.position.x + TOWER_SPACING * 0.5
	var end_x: float = MAP_BOUNDS.end.x - TOWER_SPACING * 0.5
	var start_y: float = MAP_BOUNDS.position.y + TOWER_SPACING * 0.5
	var end_y: float = MAP_BOUNDS.end.y - TOWER_SPACING * 0.5
	var y: float = start_y
	while y <= end_y:
		var x: float = start_x
		while x <= end_x:
			var pos := Vector2(x, y)
			if _is_valid_build_position(pos):
				_build_spots.append({
					"index": _next_spot_index,
					"position": pos,
					"occupied": false,
				})
				_next_spot_index += 1
			x += TOWER_SPACING
		y += TOWER_SPACING

func _load_configured_build_spots() -> bool:
	if _level_data.build_spots.is_empty():
		return false
	for pos: Vector2 in _level_data.build_spots:
		_build_spots.append({
			"index": _next_spot_index,
			"position": pos,
			"occupied": false,
		})
		_next_spot_index += 1
	return true

func _is_valid_build_position(pos: Vector2) -> bool:
	if not MAP_BOUNDS.has_point(pos):
		return false
	if _level_data == null:
		return false
	if pos.distance_to(_level_data.village_position) < VILLAGE_BLOCK_RADIUS:
		return false
	for path_points: PackedVector2Array in _level_data.path_points:
		if _distance_to_path(pos, path_points) < (_level_data.path_width * 0.5 + PATH_BUILD_MARGIN):
			return false
	return true

func _get_spot_by_index(spot_index: int) -> Dictionary:
	for spot in _build_spots:
		if int(spot.get("index", -1)) == spot_index:
			return spot
	return {}

func _distance_to_path(pos: Vector2, path_points: PackedVector2Array) -> float:
	if path_points.is_empty():
		return INF
	var closest_distance: float = INF
	if path_points.size() == 1:
		return pos.distance_to(path_points[0])
	for i in range(path_points.size() - 1):
		var distance: float = Geometry2D.get_closest_point_to_segment(pos, path_points[i], path_points[i + 1]).distance_to(pos)
		if distance < closest_distance:
			closest_distance = distance
	return closest_distance

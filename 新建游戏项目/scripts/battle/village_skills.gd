extends Node2D

signal targeting_started

const SKILL_BAR := preload("res://scripts/ui/skill_bar.gd")
const ARROW_RADIUS := 130.0
const ARROW_DURATION := 3.0
const ARROW_INTERVAL := 0.5
const ARROW_DAMAGE := 15.0
const ICE_DURATION := 3.0
const GUARD_DURATION := 6.0
const GUARD_RADIUS := 42.0

var _spawner: Node
var _bar: Control
var _level: LevelData
var _active := false
var _cooldowns: Array[float] = [0.0, 0.0, 0.0]
var _target := -1
var _pointer := -1
var _aiming := false
var _valid := false
var _aim: Vector2
var _direction: Vector2
var _arrow_center: Vector2
var _arrows_left := 0.0
var _ice_left := 0.0
var _guard_left := 0.0
var _guard_center: Vector2
var _guard_axis: Vector2

func setup(spawner: Node, bar: Control, level: LevelData) -> void:
	_spawner = spawner
	_bar = bar
	_level = level
	z_index = 12
	# 先于怪物移动结算，避免村口的敌人在冻结生效前进村。
	process_priority = -1
	_bar.skill_pressed.connect(_on_skill_pressed)
	set_process(false)

func set_wave_active(value: bool) -> void:
	_active = value
	_bar.visible = value
	set_process(value)
	if not value:
		_arrows_left = 0.0
		_ice_left = 0.0
		_guard_left = 0.0
		cancel_targeting()

func cancel_targeting() -> void:
	_target = -1
	_pointer = -1
	_aiming = false
	_bar.set_target(-1)
	queue_redraw()

func shorten_cooldowns() -> void:
	for id in GameManager.equipped_skills:
		_cooldowns[id] *= 0.75
		_bar.set_cooldown(id, _cooldowns[id])

func _on_skill_pressed(id: int) -> void:
	if not _active or get_tree().paused or _cooldowns[id] > 0.0:
		return
	if id == _target:
		cancel_targeting()
		return
	targeting_started.emit()
	if id == 1:
		_cast(id)
	else:
		_target = id
		_pointer = -1
		_aiming = false
		_bar.set_target(id)
		queue_redraw()

func handle_input(event: InputEvent, map_pos: Vector2) -> bool:
	if not _active:
		return false
	if _bar.get_global_rect().has_point(event.position):
		if _aiming:
			_aiming = false
			_pointer = -1
			_bar.set_valid_target(true)
			queue_redraw()
		return true
	if _target < 0:
		return false
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return true
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if event is InputEventMouseMotion or event.index == _pointer:
			_aim_at(map_pos)
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
			if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
				cancel_targeting()
			return true
		var pointer: int = event.index if event is InputEventScreenTouch else -2
		if event.pressed:
			if _pointer < 0 or pointer == _pointer:
				_pointer = pointer
				_aim_at(map_pos)
		elif _pointer == pointer:
			_pointer = -1
			if not event.canceled:
				_aim_at(map_pos)
				if _valid:
					_cast(_target)
	return true

func _aim_at(pos: Vector2) -> void:
	var distance := INF
	var closest := Vector2.ZERO
	for path in _level.path_points:
		for i in range(1, path.size()):
			var point := Geometry2D.get_closest_point_to_segment(pos, path[i - 1], path[i])
			var d := point.distance_to(pos)
			if d < distance:
				distance = d
				closest = point
				_direction = path[i - 1].direction_to(path[i])
	_valid = distance <= (ARROW_RADIUS if _target == 0 else _level.path_width + 18)
	_aim = closest if _target == 2 and _valid else pos
	_aiming = true
	_bar.set_valid_target(_valid)
	queue_redraw()

func _cast(id: int) -> void:
	_cooldowns[id] = SKILL_BAR.cooldown(id)
	_bar.set_cooldown(id, _cooldowns[id])
	match id:
		0:
			_arrow_center = _aim
			_arrows_left = ARROW_DURATION
			AudioManager.play_sfx("attack_arrow")
		1:
			_ice_left = ICE_DURATION
			AudioManager.play_sfx("attack_ice")
		2:
			_guard_center = _aim
			_guard_axis = _direction.orthogonal()
			_guard_left = GUARD_DURATION
			AudioManager.play_sfx("build")
	cancel_targeting()

func _process(delta: float) -> void:
	for id in GameManager.equipped_skills:
		if _cooldowns[id] > 0.0:
			_cooldowns[id] = maxf(0.0, _cooldowns[id] - delta)
			_bar.set_cooldown(id, _cooldowns[id])
	if _arrows_left <= 0.0 and _ice_left <= 0.0 and _guard_left <= 0.0:
		return
	var before := _arrows_left
	_arrows_left = maxf(0.0, before - delta)
	var volleys := ceili(before / ARROW_INTERVAL) - ceili(_arrows_left / ARROW_INTERVAL)
	for enemy in _spawner.get_all_monsters():
		if enemy.is_dead:
			continue
		var pos: Vector2 = enemy.global_position
		var freeze := _ice_left
		if _guard_left > 0.0 and pos.distance_squared_to(_guard_center) <= GUARD_RADIUS * GUARD_RADIUS:
			freeze = maxf(freeze, _guard_left)
		if freeze > 0.0 and (enemy.slow_percent < 1.0 or enemy.slow_timer < freeze - 0.01):
			enemy.apply_freeze(freeze)
		if volleys > 0 and pos.distance_squared_to(_arrow_center) <= ARROW_RADIUS * ARROW_RADIUS:
			enemy.take_damage(ARROW_DAMAGE * volleys)
	_ice_left = maxf(0.0, _ice_left - delta)
	_guard_left = maxf(0.0, _guard_left - delta)
	queue_redraw()

func _draw() -> void:
	if _target >= 0:
		var color := Color("#ffe484") if _target == 0 else Color("#96ffbd")
		for path in _level.path_points:
			draw_polyline(path, Color(color, 0.25), _level.path_width, true)
		if _aiming:
			if not _valid:
				color = Color("#ff6548")
			var radius := ARROW_RADIUS if _target == 0 else GUARD_RADIUS
			draw_circle(_aim, radius, Color(color, 0.2))
			draw_arc(_aim, radius, 0, TAU, 64, color, 3.0, true)
			for i in range(4):
				var axis := Vector2.RIGHT.rotated(i * PI / 2)
				draw_line(_aim + axis * 5, _aim + axis * 18, color, 4.0, true)
	if _arrows_left > 0.0:
		_draw_arrows()
	if _ice_left > 0.0:
		_draw_snow()
	if _guard_left > 0.0:
		_draw_guards()

func _draw_arrows() -> void:
	var elapsed := ARROW_DURATION - _arrows_left
	var phase := fmod(elapsed, ARROW_INTERVAL) / ARROW_INTERVAL
	var gold := Color("#ffdf71")
	draw_circle(_arrow_center, ARROW_RADIUS, Color("#ff881620"))
	draw_arc(_arrow_center, ARROW_RADIUS, 0, TAU, 64, Color(gold, 0.8), 2.5, true)
	var direction := Vector2(-0.38, 0.93)
	var side := direction.orthogonal()
	for i in range(14):
		var angle := i * 2.4 + floorf(elapsed / ARROW_INTERVAL) * 1.31
		var spot := _arrow_center + Vector2.from_angle(angle) * sqrt((i + 0.5) / 14.0) * ARROW_RADIUS
		var t := clampf(phase * 1.5 - (i % 4) * 0.08, 0.0, 1.0)
		var tip := spot - direction * 160 * (1.0 - t * t)
		var tail := tip - direction * 28
		draw_line(tail, tip, Color("#6b3215"), 4, true)
		draw_line(tail - direction * 23, tip, Color("#fff3b9"), 1.8, true)
		draw_colored_polygon(PackedVector2Array([
			tip, tip - direction * 11 + side * 5, tip - direction * 11 - side * 5
		]), gold)
		if t == 1.0:
			draw_arc(spot, 3 + phase * 6, 0, TAU, 12, Color("#fff9b7"), 1.8, true)

func _draw_snow() -> void:
	var elapsed := ICE_DURATION - _ice_left
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var fade := minf(_ice_left * 2.5, 1.0)
	draw_rect(view, Color(0.26, 0.80, 1.0, (0.06 + 0.22 * maxf(0.0, 1.0 - elapsed * 3)) * fade))
	for i in range(66):
		var pos := view.position + Vector2(
			fmod(i * 471.1 + 18 * sin(i + elapsed * 3), view.size.x),
			fmod(i * 193.7 + (64 + i % 7 * 13) * elapsed, view.size.y)
		)
		var color := Color(0.92, 1.0, 1.0, 0.88 * fade)
		draw_circle(pos, 1.5 + i % 3, color)
		if i % 4 == 0:
			for j in range(3):
				var axis := Vector2.from_angle(elapsed + j * PI / 3) * 7
				draw_line(pos - axis, pos + axis, color, 2.0, true)

func _draw_guards() -> void:
	var gold := Color("#ffdc88")
	var wood := Color("#64321c")
	var left := _guard_center - _guard_axis * 37
	var right := _guard_center + _guard_axis * 37
	var up := Vector2.UP if absf(_guard_axis.x) > 0.5 else Vector2(-0.8, -0.6)
	var cross := up.orthogonal()
	draw_circle(_guard_center, GUARD_RADIUS, Color("#61f8a235"))
	draw_arc(_guard_center, GUARD_RADIUS, -PI / 2, -PI / 2 + TAU * _guard_left / GUARD_DURATION, 48, Color("#9fffb1"), 4, true)
	for i in range(-3, 4):
		var foot := _guard_center + _guard_axis * i * 11
		var top := foot + up * 25
		draw_line(foot, top, wood, 10, true)
		draw_line(foot, top, Color("#c07b3b"), 6, true)
		draw_colored_polygon(PackedVector2Array([top + up * 7, top + cross * 5, top - cross * 5]), gold)
	draw_line(left + up * 10, right + up * 10, wood, 8, true)
	draw_line(left + up * 11, right + up * 11, gold, 3, true)
	for foot in [left, right]:
		var head: Vector2 = foot + Vector2.UP * 33
		draw_line(foot + Vector2.LEFT * 10, head + Vector2(-10, -14), wood, 4, true)
		draw_circle(head, 12, wood)
		draw_circle(head, 10, Color("#ffc184"))
		draw_arc(head, 10, PI, TAU, 16, Color("#44885c"), 6, true)
		draw_line(head + Vector2(-14, -2), head + Vector2(14, -2), gold, 3, true)
		for side in [-1, 1]:
			draw_circle(head + Vector2(4 * side, 2), 1.7, wood)
		SKILL_BAR.draw_icon(self, 2, foot + Vector2.UP * 11, 14)

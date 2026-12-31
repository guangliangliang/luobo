extends Node2D

const JUMP_RANGE := 135.0
var _points := PackedVector2Array()
var _color: Color

func strike(origin: Vector2, first: Node2D, monsters: Array, damage: float, limit: int, color: Color) -> void:
	process_mode = PROCESS_MODE_PAUSABLE
	z_index = 9
	_color = color
	_points.append(to_local(origin))
	var hit: Array[Node2D] = []
	var target := first
	while target and hit.size() < limit:
		var pos := target.global_position
		_points.append(to_local(pos) + Vector2.UP * 8)
		hit.append(target)
		target.take_damage(damage)
		if hit.size() == limit:
			break
		if not GameManager.perks.has("conduction"):
			damage *= 0.85
		target = null
		var nearest := JUMP_RANGE * JUMP_RANGE
		for other in monsters:
			if other in hit or not other.is_targetable():
				continue
			var distance := pos.distance_squared_to(other.global_position)
			if distance <= nearest:
				nearest = distance
				target = other
	var fade := create_tween()
	fade.tween_interval(0.06)
	fade.tween_callback(queue_redraw)
	fade.tween_property(self, "modulate:a", 0.0, 0.15)
	fade.tween_callback(queue_free)

func _draw() -> void:
	var path := PackedVector2Array([_points[0]])
	for i in range(1, _points.size()):
		var a := _points[i - 1]
		var b := _points[i]
		var side := a.direction_to(b).orthogonal()
		var steps := maxi(2, ceili(a.distance_to(b) / 17.0))
		for j in range(1, steps):
			var offset := randf_range(2.0, 8.0) * (-1 if j % 2 else 1)
			path.append(a.lerp(b, float(j) / steps) + side * offset)
		path.append(b)
	draw_polyline(path, Color(_color, 0.30), 12, true)
	draw_polyline(path, _color.darkened(0.3), 5, true)
	draw_polyline(path, Color("#fffaff"), 2.5, true)
	for point in _points:
		draw_circle(point, 12, Color(_color, 0.45), true, -1, true)
		draw_circle(point, 5, Color.WHITE, true, -1, true)

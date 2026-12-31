extends Control

signal skill_pressed(id: int)

const SKILL_NAMES := ["万箭齐发", "冰天雪地", "村民增援"]
const COOLDOWNS := [24.0, 30.0, 28.0]
const COLORS := [Color("#b94a1d"), Color("#197ba8"), Color("#26775a")]

static func cooldown(id: int) -> float:
	return COOLDOWNS[id] * (0.75 if GameManager.perks.has("tactics") else 1.0)

var _buttons: Dictionary[int, Button] = {}
var _remaining: Array[float] = [0.0, 0.0, 0.0]
var _target := -1
var _hint: Label

func _ready() -> void:
	hide()
	process_mode = PROCESS_MODE_PAUSABLE
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_BOTTOM_RIGHT)
	offset_left = -248
	offset_right = -20
	offset_top = -110
	offset_bottom = -18
	for id in GameManager.equipped_skills:
		var button := Button.new()
		button.position.x = 120 * _buttons.size()
		button.size = Vector2(108, 92)
		button.focus_mode = FOCUS_NONE
		for state in ["normal", "hover", "pressed", "disabled"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#3f2416f5") if state == "normal" else Color("#694024")
			style.border_color = Color("#eaae5f") if state == "normal" else Color("#ffe790")
			if state == "disabled":
				style.bg_color = Color("#2a221df0")
				style.border_color = Color("#937453")
			style.set_corner_radius_all(16)
			style.set_border_width_all(3)
			style.shadow_size = 4
			style.shadow_offset = Vector2(0, 3)
			style.shadow_color = Color("#170b0666")
			button.add_theme_stylebox_override(state, style)
		_buttons[id] = button
		button.draw.connect(_draw_button.bind(id))
		button.pressed.connect(skill_pressed.emit.bind(id))
		add_child(button)

	_hint = Label.new()
	_hint.mouse_filter = MOUSE_FILTER_IGNORE
	_hint.position = Vector2(0, -41)
	_hint.size = Vector2(228, 35)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 19)
	_hint.add_theme_color_override("font_color", Color("#fff0bc"))
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#311b11ee")
	background.set_corner_radius_all(12)
	_hint.add_theme_stylebox_override("normal", background)
	_hint.hide()
	add_child(_hint)

func set_target(id: int) -> void:
	_target = id
	_hint.visible = id >= 0
	if id >= 0:
		set_valid_target(true)
	for button in _buttons.values():
		button.queue_redraw()

func set_valid_target(valid: bool) -> void:
	if valid:
		_hint.text = "按住瞄准，松开施放" if _target == 0 else "点击道路召集村民"
	else:
		_hint.text = "请瞄准道路"

func set_cooldown(id: int, remaining: float) -> void:
	var button := _buttons[id]
	button.disabled = remaining > 0.0
	if ceili(_remaining[id] * 5.0) != ceili(remaining * 5.0):
		button.queue_redraw()
	_remaining[id] = remaining

func _draw_button(id: int) -> void:
	var button := _buttons[id]
	var center := Vector2(54, 33)
	var font := button.get_theme_font("font")
	var selected := id == _target
	draw_icon(button, id, center, 25)
	if selected:
		button.draw_arc(center, 28, 0, TAU, 48, Color("#fff47b"), 3, true)
	if _remaining[id] > 0:
		button.draw_circle(center, 26, Color("#100f16c9"))
		var progress: float = 1.0 - _remaining[id] / cooldown(id)
		button.draw_arc(center, 26, -PI / 2, -PI / 2 + TAU * progress, 48, Color("#ffe294"), 3, true)
		button.draw_string(font, Vector2(0, 42), str(ceili(_remaining[id])), HORIZONTAL_ALIGNMENT_CENTER, 108, 24)
	var title: String = "取消施放" if selected else SKILL_NAMES[id]
	var color := Color("#fff47b") if selected else (Color("#c8b59e") if button.disabled else Color("#ffedbe"))
	button.draw_string(font, Vector2(0, 81), title, HORIZONTAL_ALIGNMENT_CENTER, 108, 19, color)

static func draw_icon(canvas: CanvasItem, id: int, center: Vector2, radius: float) -> void:
	var gold := Color("#ffda84")
	var white := Color("#fff6da")
	canvas.draw_circle(center, radius, gold, true, -1, true)
	canvas.draw_circle(center, radius * 0.92, COLORS[id], true, -1, true)
	canvas.draw_arc(center, radius * 0.83, 3.55, 5.95, 24, Color("#ffffff55"), radius * 0.07, true)
	match id:
		0:
			var axis := Vector2(-0.48, 0.88) * radius
			var side := axis.orthogonal()
			for i in range(-1, 2):
				var origin := center + side * i * 0.38
				var length := 0.74 if i == 0 else 0.54
				var tip := origin + axis * length
				var tail := origin - axis * length
				canvas.draw_line(tail, tip - axis * 0.15, white, radius * 0.075, true)
				canvas.draw_colored_polygon(PackedVector2Array([
					tip, tip - axis * 0.32 + side * 0.16, tip - axis * 0.32 - side * 0.16
				]), white)
				for s in [-1, 1]:
					canvas.draw_line(tail + axis * 0.22, tail + side * s * 0.11, gold, radius * 0.08, true)
		1:
			var ice := Color("#dcfbff")
			for i in range(6):
				var axis := Vector2.UP.rotated(i * TAU / 6) * radius
				canvas.draw_line(center, center + axis * 0.75, ice, radius * 0.10, true)
				for s in [-1, 1]:
					canvas.draw_line(center + axis * 0.35, center + axis * 0.58 + axis.orthogonal() * s * 0.20, ice, radius * 0.08, true)
			canvas.draw_circle(center, radius * 0.17, Color.WHITE)
		2:
			var shield := PackedVector2Array([
				Vector2(0, -0.65), Vector2(0.58, -0.42), Vector2(0.49, 0.24), Vector2(0, 0.71),
				Vector2(-0.49, 0.24), Vector2(-0.58, -0.42)
			])
			for i in range(shield.size()):
				shield[i] = center + shield[i] * radius
			canvas.draw_colored_polygon(shield, Color("#145045"))
			shield.append(shield[0])
			canvas.draw_polyline(shield, gold, radius * 0.10, true)
			canvas.draw_line(center + Vector2.UP * radius * 0.32, center + Vector2.DOWN * radius * 0.33, white, radius * 0.16, true)
			canvas.draw_line(center + Vector2.LEFT * radius * 0.31, center + Vector2.RIGHT * radius * 0.31, white, radius * 0.16, true)

extends Control

signal upgrade_pressed
signal sell_pressed
signal cancel_pressed

const PRIORITIES := ["最前", "血量最高", "最快"]
const GOLD_ICON: Texture2D = preload("res://assets/ui/icons/icon_gold.png")
const ICON_CLOSE: Texture2D = preload("res://assets/ui/icons/icon_close.svg")

var _tower: Node2D
var _title: Label
var _stats: Label
var _current: Label
var _arrows: Label
var _next: Label
var _priorities: Array[Button] = []
var _branch_row := HBoxContainer.new()
var _branches: Array[Button] = []
var _branch := -1
var _preview: TowerData
var _base_height: float
var _upgrade_btn: Button
var _sell_btn: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := _style("#1a1412f5", "#bd7833")
	frame.set_border_width_all(2)
	frame.content_margin_left = 16
	frame.content_margin_right = 16
	frame.content_margin_top = 9
	frame.content_margin_bottom = 14
	frame.shadow_color = Color(0, 0, 0, 0.42)
	frame.shadow_size = 10
	frame.shadow_offset = Vector2(0, 4)
	panel.add_theme_stylebox_override("panel", frame)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	_title = _label("#ffdc61")
	_title.add_theme_font_size_override("font_size", 23)
	header.add_child(_title)

	var close_btn := Button.new()
	close_btn.name = "SvgCloseButton"
	close_btn.custom_minimum_size = Vector2(44, 40)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.flat = true
	close_btn.icon = ICON_CLOSE
	close_btn.expand_icon = true
	close_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal", "pressed", "hover"]:
		close_btn.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	close_btn.pressed.connect(func(): cancel_pressed.emit())
	header.add_child(close_btn)

	var attributes := HBoxContainer.new()
	attributes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(attributes)
	_stats = _label("#f4dfbd")
	_current = _label("#82ffda")
	_current.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arrows = _label("#c39e69")
	_arrows.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_arrows.add_theme_color_override("font_outline_color", Color("#c39e69"))
	_arrows.add_theme_constant_override("outline_size", 1)
	_next = _label("#ffda69")
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for column in [_stats, _current, _arrows, _next]:
		attributes.add_child(column)

	_branch_row.add_theme_constant_override("separation", 8)
	vbox.add_child(_branch_row)
	var branches := ButtonGroup.new()
	for i in range(2):
		var option := _button("")
		option.custom_minimum_size.y = 66
		option.toggle_mode = true
		option.button_group = branches
		option.pressed.connect(_select_branch.bind(i))
		_branch_row.add_child(option)
		_branches.append(option)

	var priority_row := HBoxContainer.new()
	priority_row.add_theme_constant_override("separation", 6)
	vbox.add_child(priority_row)
	var caption := _label("#f4dfbd")
	caption.text = "优先攻击"
	caption.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	priority_row.add_child(caption)
	var group := ButtonGroup.new()
	var selected := _style("#754619", "#ffcb51")
	selected.set_border_width_all(2)
	for i in range(PRIORITIES.size()):
		var button := _button(PRIORITIES[i])
		button.custom_minimum_size.x = 100 if i == 1 else 76
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_stylebox_override("pressed", selected)
		button.add_theme_stylebox_override("hover_pressed", selected)
		button.add_theme_color_override("font_pressed_color", Color("#ffdf79"))
		button.pressed.connect(_select_priority.bind(i))
		priority_row.add_child(button)
		_priorities.append(button)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	vbox.add_child(action_row)
	_upgrade_btn = _button("")
	_upgrade_btn.add_theme_stylebox_override("normal", _style("#814112", "#f5c14d"))
	_upgrade_btn.add_theme_stylebox_override("disabled", _style("#302d2a", "#686256"))
	_upgrade_btn.add_theme_color_override("font_disabled_color", Color("#c5b9a5"))
	_upgrade_btn.pressed.connect(func():
		if _tower.can_upgrade():
			upgrade_pressed.emit()
		elif _tower.evolve(_branch):
			_preview = null
			refresh_info()
	)
	_sell_btn = _button("")
	_sell_btn.add_theme_color_override("font_color", Color("#ffac83"))
	_sell_btn.pressed.connect(func(): sell_pressed.emit())
	for button in [_upgrade_btn, _sell_btn]:
		button.custom_minimum_size.y = 54
		button.add_theme_font_size_override("font_size", 21)
		button.icon = GOLD_ICON
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 24)
		action_row.add_child(button)

func _label(color: String) -> Label:
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(color))
	label.add_theme_constant_override("line_spacing", 3)
	return label

func _style(background: String, border: String) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(background)
	style.border_color = Color(border)
	style.set_corner_radius_all(8)
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	return style

func _button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", Color("#fff0cc"))
	button.add_theme_stylebox_override("normal", _style("#292119", "#7a572e"))
	button.add_theme_stylebox_override("hover", _style("#513517", "#ffc64c"))
	button.add_theme_stylebox_override("pressed", _style("#61350e", "#ffd979"))
	return button

func _select_priority(index: int) -> void:
	_tower.target_priority = index

func _select_branch(index: int) -> void:
	_branch = index
	_preview = _tower.preview_evolution(index)
	refresh_info()

func show_for_tower(tower: Node2D, _pos: Vector2) -> void:
	_tower = tower
	_branch = -1
	_preview = null
	_priorities[tower.target_priority].button_pressed = true
	var names := PackedStringArray(["伤害", "射程", "攻击间隔"])
	if tower.tower_type == "cannon":
		names.append("溅射半径")
	elif tower.tower_type == "ice":
		names.append_array(PackedStringArray(["减速范围", "减速", "持续"]))
	elif tower.tower_type == "lightning":
		names.append("目标上限")
	_stats.text = "\n".join(names)
	_arrows.text = "→" + "\n→".repeat(names.size() - 1)
	_base_height = 194 + names.size() * 30
	for i in range(_branches.size()):
		var choice: Dictionary = tower.EVOLUTIONS[tower.tower_type][i]
		var button := _branches[i]
		button.set_pressed_no_signal(false)
		button.text = "%s\n%s" % [choice.name, choice.trait]
		var highlight := _style("#553619", choice.color.to_html())
		highlight.set_border_width_all(2)
		for state in ["pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(state, highlight)
			button.add_theme_color_override("font_" + state + "_color", choice.color)
	refresh_info()
	visible = true

func position_at_tower() -> void:
	var center := _tower.get_global_transform_with_canvas().origin
	var viewport := get_viewport_rect().size
	var gap: float = _tower.tower_data.attack_range.back() + 12.0
	var x := center.x + gap if center.x < viewport.x * 0.5 else center.x - gap - size.x
	position.x = clampf(x, 10, viewport.x - size.x - 10)
	position.y = clampf(center.y - size.y * 0.5, 100, viewport.y - size.y - 112)

func _stat_values(data: TowerData, index: int) -> String:
	var values := PackedStringArray([
		str(int(GameManager.tower_damage(data, index))),
		str(int(data.attack_range[index])),
		"%.2f秒" % GameManager.attack_interval(data, index),
	])
	if data.tower_type == "cannon" or data.tower_type == "ice":
		values.append(str(int(data.splash_radius[index])))
	if data.tower_type == "ice":
		values.append("%d%%" % roundi(data.slow_percent[index] * 100.0))
		values.append("%.1f秒" % data.slow_duration[index])
	elif data.tower_type == "lightning":
		values.append("%d个" % data.chain_targets[index])
	return "\n".join(values)

func refresh_info() -> void:
	if not is_instance_valid(_tower):
		hide_menu()
		return

	var data: TowerData = _tower.tower_data
	var level: int = _tower.tower_level
	var can_upgrade: bool = _tower.can_upgrade()
	var can_evolve: bool = _tower.can_evolve()
	_title.text = "%s  ·  %d级" % [data.tower_name, level]
	_current.text = _stat_values(data, level - 1)
	_arrows.visible = can_upgrade or _preview != null
	_next.visible = _arrows.visible
	_branch_row.visible = can_evolve
	_upgrade_btn.icon = GOLD_ICON
	if can_upgrade:
		_title.text += " → %d级" % (level + 1)
		_next.text = _stat_values(data, level)
		_upgrade_btn.disabled = GameManager.current_gold < _tower.get_upgrade_cost()
		_upgrade_btn.text = "升级  %d" % _tower.get_upgrade_cost()
	elif can_evolve:
		if _preview:
			_title.text += " → " + _preview.tower_name
			_next.text = _stat_values(_preview, level - 1)
		else:
			_title.text += "  选择进化方向"
		_upgrade_btn.disabled = not _preview or GameManager.current_gold < _tower.EVOLUTION_COST
		_upgrade_btn.text = "进化  %d" % _tower.EVOLUTION_COST
	else:
		_title.text = "%s  ·  %s" % [data.tower_name, _tower.evolution.trait]
		_upgrade_btn.disabled = true
		_upgrade_btn.icon = null
		_upgrade_btn.text = "已进化"
	_sell_btn.text = ("全额退还  %d" if GameManager.is_preparing else "出售  %d") % _tower.get_sell_value()
	size = Vector2(396, _base_height + (76 if can_evolve else 0))
	position_at_tower()

func get_tower() -> Node2D:
	return _tower

func hide_menu() -> void:
	_tower = null
	visible = false

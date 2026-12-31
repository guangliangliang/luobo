extends Control

signal tower_selected(tower_type: String)
signal preview_requested(tower_type: String)
signal cancel_pressed

const MENU_SIZE: Vector2 = Vector2(408, 280)
const TOWER_TYPES: Array[String] = ["arrow", "cannon", "ice", "lightning"]
const GOLD_ICON: Texture2D = preload("res://assets/ui/icons/icon_gold.png")
const ICON_CLOSE: Texture2D = preload("res://assets/ui/icons/icon_close.svg")

var _buttons: Dictionary = {}
var _cost_labels: Dictionary = {}
var _name_labels: Dictionary = {}
var _title: Label
var _confirm: Button
var _selected_type: String
var _in_range: bool
var build_manager: Node

func _ready() -> void:
	_setup_ui()

func _setup_ui() -> void:
	size = MENU_SIZE
	custom_minimum_size = MENU_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP

	var panel: PanelContainer = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.custom_minimum_size = MENU_SIZE
	panel.add_theme_stylebox_override("panel", _create_panel_stylebox())
	add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	header.custom_minimum_size = Vector2(0, 24)
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(header)

	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 21)
	_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	header.add_child(_title)

	var close_btn: Button = Button.new()
	close_btn.name = "SvgCloseButton"
	close_btn.custom_minimum_size = Vector2(42, 36)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_stylebox_override("normal", _create_transparent_stylebox())
	close_btn.add_theme_stylebox_override("hover", _create_transparent_stylebox())
	close_btn.add_theme_stylebox_override("pressed", _create_transparent_stylebox())
	_add_close_icon(close_btn)
	close_btn.pressed.connect(func(): cancel_pressed.emit())
	header.add_child(close_btn)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 8)
	vbox.add_child(hbox)

	for tower_type: String in TOWER_TYPES:
		var td: TowerData = GameManager.get_tower_data(tower_type)
		if not td:
			continue
		var button: Button = _create_tower_button(tower_type, td)
		hbox.add_child(button)
		_buttons[tower_type] = button

	_confirm = Button.new()
	_confirm.custom_minimum_size.y = 54
	_confirm.add_theme_font_size_override("font_size", 22)
	_confirm.add_theme_color_override("font_color", Color("#fff3bd"))
	_confirm.add_theme_color_override("font_disabled_color", Color("#ffab8c"))
	var style := _create_tower_button_stylebox(true, false)
	style.bg_color = Color("#814112")
	_confirm.add_theme_stylebox_override("normal", style)
	_confirm.add_theme_stylebox_override("hover", _create_tower_button_stylebox(true, false))
	_confirm.add_theme_stylebox_override("pressed", _create_tower_button_stylebox(false, false))
	_confirm.add_theme_stylebox_override("disabled", _create_tower_button_stylebox(false, true))
	_confirm.pressed.connect(func(): tower_selected.emit(_selected_type))
	vbox.add_child(_confirm)

func _create_tower_button(tower_type: String, td: TowerData) -> Button:
	var button: Button = Button.new()
	button.text = ""
	button.custom_minimum_size = Vector2(88, 146)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.add_theme_stylebox_override("normal", _create_tower_button_stylebox(false, false))
	button.add_theme_stylebox_override("hover", _create_tower_button_stylebox(true, false))
	var selected := _create_tower_button_stylebox(true, false)
	selected.set_border_width_all(3)
	selected.bg_color = Color("#69421e")
	button.add_theme_stylebox_override("pressed", selected)
	button.add_theme_stylebox_override("hover_pressed", selected)
	button.pressed.connect(_select_tower.bind(tower_type))

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 5
	vbox.offset_top = 5
	vbox.offset_right = -5
	vbox.offset_bottom = -5
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)
	button.add_child(vbox)

	var name_label: Label = Label.new()
	name_label.text = _tower_name(tower_type)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", Color(0.97, 0.91, 0.78))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(name_label)
	_name_labels[tower_type] = name_label

	var icon: TextureRect = TextureRect.new()
	icon.custom_minimum_size = Vector2(58, 54)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = _load_tower_icon(tower_type)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(icon)

	var role_label: Label = Label.new()
	role_label.text = _tower_role(tower_type)
	role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_label.add_theme_font_size_override("font_size", 15)
	role_label.add_theme_color_override("font_color", Color(0.64, 0.78, 0.92))
	role_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(role_label)

	var cost_badge: PanelContainer = PanelContainer.new()
	cost_badge.custom_minimum_size = Vector2(74, 24)
	cost_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cost_badge.add_theme_stylebox_override("panel", _create_cost_badge_stylebox())
	cost_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(cost_badge)

	var cost_row: HBoxContainer = HBoxContainer.new()
	cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cost_row.add_theme_constant_override("separation", 3)
	cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_badge.add_child(cost_row)

	var gold_icon: TextureRect = TextureRect.new()
	gold_icon.custom_minimum_size = Vector2(16, 16)
	gold_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gold_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold_icon.texture = GOLD_ICON
	gold_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_row.add_child(gold_icon)

	var cost_label: Label = Label.new()
	cost_label.text = "%d" % td.cost
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.add_theme_font_size_override("font_size", 18)
	cost_label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.02))
	cost_label.add_theme_constant_override("outline_size", 2)
	cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_row.add_child(cost_label)
	_cost_labels[tower_type] = cost_label

	return button

func _load_tower_icon(tower_type: String) -> Texture2D:
	var texture_path: String = ""
	match tower_type:
		"arrow":
			texture_path = "res://assets/towers/tower_lv1_transparent.png"
		"cannon":
			texture_path = "res://assets/towers/cannon_tower_lv1_transparent.png"
		"ice":
			texture_path = "res://assets/towers/ice_tower_lv1.png_transparent.png"
		"lightning":
			texture_path = "res://assets/towers/lightning_tower_lv1.png"
		_:
			return null
	return load(texture_path) as Texture2D

func _select_tower(tower_type: String) -> void:
	_selected_type = tower_type
	for type: String in _buttons:
		_buttons[type].set_pressed_no_signal(type == tower_type)
	preview_requested.emit(tower_type)

func set_coverage(in_range: bool) -> void:
	_in_range = in_range
	refresh_button_states()

func refresh_button_states() -> void:
	var selected: TowerData = GameManager.get_tower_data(_selected_type)
	_title.text = "%s  ·  射程 %d" % [selected.tower_name, selected.attack_range[0]]
	if _selected_type == "lightning":
		_title.text += "  ·  最多%d个目标" % selected.chain_targets[0]
	var restriction: String = build_manager.build_restriction(_selected_type)
	_confirm.disabled = not restriction.is_empty() or not _in_range or GameManager.current_gold < selected.cost
	if not restriction.is_empty():
		_confirm.text = restriction
	elif not _in_range:
		_confirm.text = "射程不足，不能覆盖道路"
	elif GameManager.current_gold < selected.cost:
		_confirm.text = "金币不足"
	else:
		_confirm.text = "建造%s  ·  %d 金币" % [selected.tower_name, selected.cost]
	for tower_type: String in _buttons:
		var td: TowerData = GameManager.get_tower_data(tower_type)
		if td:
			var can_afford: bool = GameManager.current_gold >= td.cost
			if _cost_labels.has(tower_type):
				var cost_label: Label = _cost_labels[tower_type]
				cost_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.25) if can_afford else Color(0.58, 0.58, 0.58))
			if _name_labels.has(tower_type):
				var name_label: Label = _name_labels[tower_type]
				name_label.add_theme_color_override("font_color", Color(0.97, 0.91, 0.78) if can_afford else Color(0.56, 0.56, 0.56))

func _tower_name(tower_type: String) -> String:
	match tower_type:
		"arrow":
			return "箭塔"
		"cannon":
			return "炮塔"
		"ice":
			return "冰塔"
		"lightning":
			return "雷电塔"
		_:
			return tower_type

func _tower_role(tower_type: String) -> String:
	match tower_type:
		"arrow":
			return "单体"
		"cannon":
			return "范围"
		"ice":
			return "范围减速"
		"lightning":
			return "连锁伤害"
		_:
			return ""

func _create_panel_stylebox() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.08, 0.07, 0.96)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.74, 0.47, 0.20)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 4)
	return style

func _create_tower_button_stylebox(hovered: bool, disabled: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	if disabled:
		style.bg_color = Color(0.15, 0.15, 0.15, 0.88)
		style.border_color = Color(0.30, 0.30, 0.30)
	elif hovered:
		style.bg_color = Color(0.26, 0.20, 0.12, 0.98)
		style.border_color = Color(1.0, 0.78, 0.30)
	else:
		style.bg_color = Color(0.16, 0.13, 0.10, 0.95)
		style.border_color = Color(0.48, 0.34, 0.18)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.content_margin_left = 6
	style.content_margin_top = 6
	style.content_margin_right = 6
	style.content_margin_bottom = 6
	return style

func _create_cost_badge_stylebox() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.06, 0.04, 0.84)
	style.corner_radius_top_left = 7
	style.corner_radius_top_right = 7
	style.corner_radius_bottom_left = 7
	style.corner_radius_bottom_right = 7
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.55, 0.38, 0.18)
	style.content_margin_left = 6
	style.content_margin_top = 2
	style.content_margin_right = 6
	style.content_margin_bottom = 2
	return style

func _create_close_stylebox(hovered: bool) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.40, 0.12, 0.08, 0.98) if hovered else Color(0.20, 0.12, 0.10, 0.92)
	style.corner_radius_top_left = 7
	style.corner_radius_top_right = 7
	style.corner_radius_bottom_left = 7
	style.corner_radius_bottom_right = 7
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.68, 0.42, 0.24)
	return style

func _create_transparent_stylebox() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_width_left = 0
	style.border_width_top = 0
	style.border_width_right = 0
	style.border_width_bottom = 0
	return style

func _add_close_icon(button: Button) -> void:
	var icon: TextureRect = TextureRect.new()
	icon.name = "SvgCloseIcon"
	icon.texture = ICON_CLOSE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 1
	icon.offset_top = 0
	icon.offset_right = -1
	icon.offset_bottom = 0
	button.add_child(icon)

func show_at(pos: Vector2) -> void:
	position_at(pos)
	for type: String in _buttons:
		var locked: bool = build_manager.locked_tower_type != "" and build_manager.locked_tower_type != type
		_buttons[type].disabled = locked
		_buttons[type].modulate = Color(0.45, 0.45, 0.45) if locked else Color.WHITE
	_select_tower("arrow" if build_manager.locked_tower_type == "" else build_manager.locked_tower_type)
	visible = true

func position_at(pos: Vector2) -> void:
	var screen_size: Vector2 = get_viewport_rect().size
	position.x = pos.x + 220 if pos.x < screen_size.x * 0.5 else pos.x - 220 - MENU_SIZE.x
	position.y = clampf(pos.y - MENU_SIZE.y * 0.5, 100.0, screen_size.y - MENU_SIZE.y - 112)

func hide_menu() -> void:
	visible = false

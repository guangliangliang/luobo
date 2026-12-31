extends Control

const MENU_BG: Texture2D = preload("res://assets/ui/menu/menu_bg_village.png")
const LOGO_TEXTURE: Texture2D = preload("res://assets/ui/menu/logo_village_defense.png")
const BUTTON_NORMAL: Texture2D = preload("res://assets/ui/buttons/button_menu_normal_cropped.png")
const BUTTON_HOVER: Texture2D = preload("res://assets/ui/buttons/button_menu_hover_cropped.png")
const BUTTON_PRESSED: Texture2D = preload("res://assets/ui/buttons/button_menu_pressed_cropped.png")
const LEVEL_CARD_NORMAL: Texture2D = preload("res://assets/ui/level_select/level_card_normal.png")
const LEVEL_CARD_HOVER: Texture2D = preload("res://assets/ui/level_select/level_card_hover.png")
const LEVEL_CARD_LOCKED: Texture2D = preload("res://assets/ui/level_select/level_card_locked.png")
const LEVEL_PREVIEW_SCENE: PackedScene = preload("res://scenes/LevelPreview.tscn")
const BACK_BUTTON_TEXTURE: Texture2D = preload("res://assets/ui/icons/icon_back_turn.svg")
const LEVEL_TEXT_NORMAL: Color = Color(0.28, 0.12, 0.02)
const LEVEL_TEXT_HOVER: Color = Color(0.18, 0.08, 0.01)
const LEVEL_TEXT_SELECTED: Color = Color(0.72, 0.26, 0.02)
const DRAG_THRESHOLD: float = 8.0
const PAGE_SWIPE_DISTANCE := 72.0
const LEVELS_PER_PAGE := 3
const CARD_WIDTH := 340
const CARD_GAP := 18
const PAGE_WIDTH := CARD_WIDTH * LEVELS_PER_PAGE + CARD_GAP * (LEVELS_PER_PAGE - 1)
const BACK_BUTTON_SIZE: Vector2 = Vector2(68, 68)
const BACK_BUTTON_MARGIN: float = 22.0

var _level_buttons: Dictionary = {}
var _level_window: Control
var _level_strip: HBoxContainer
var _previous_btn: Button
var _next_btn: Button
var _page_label: Label
var _page := 0
var _slide: Tween
var _dragging_levels: bool = false
var _drag_start_x: float = 0.0
var _drag_start_offset: float = 0.0
var _drag_moved: bool = false

func _ready() -> void:
	AudioManager.play_bgm("menu")
	_setup_ui()

func _setup_ui() -> void:
	anchors_preset = Control.PRESET_FULL_RECT

	var bg: TextureRect = TextureRect.new()
	bg.texture = MENU_BG
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.2)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var center: VBoxContainer = VBoxContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 20
	center.offset_bottom = -20
	center.add_theme_constant_override("separation", 10)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(center)

	var logo: TextureRect = TextureRect.new()
	logo.texture = LOGO_TEXTURE
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 140)
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(logo)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	center.add_child(row)
	_previous_btn = _page_button(-1)
	row.add_child(_previous_btn)
	_level_window = Control.new()
	_level_window.custom_minimum_size = Vector2(PAGE_WIDTH, 280)
	_level_window.clip_contents = true
	row.add_child(_level_window)
	_next_btn = _page_button(1)
	row.add_child(_next_btn)
	_level_strip = HBoxContainer.new()
	_level_strip.add_theme_constant_override("separation", 0)
	_level_window.add_child(_level_strip)

	var level_ids: Array = GameManager.level_datas.keys()
	level_ids.sort()
	var levels_hbox: HBoxContainer
	for level_id: int in level_ids:
		var level_data: LevelData = GameManager.get_level_data(level_id)
		if not level_data:
			continue
		if _level_buttons.size() % LEVELS_PER_PAGE == 0:
			levels_hbox = HBoxContainer.new()
			levels_hbox.custom_minimum_size = _level_window.custom_minimum_size
			levels_hbox.add_theme_constant_override("separation", CARD_GAP)
			levels_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
			_level_strip.add_child(levels_hbox)
		var btn: Button = Button.new()
		btn.text = ""
		btn.custom_minimum_size = Vector2(CARD_WIDTH, 260)
		_apply_level_button_style(btn)
		btn.pressed.connect(_on_level_pressed.bind(level_id))
		
		var card_container: Control = Control.new()
		card_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(card_container)
		
		var thumbnail: Control = _generate_level_thumbnail(level_data)
		thumbnail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		thumbnail.offset_left = 40
		thumbnail.offset_top = 30
		thumbnail.offset_right = -40
		thumbnail.offset_bottom = -70
		card_container.add_child(thumbnail)
		
		var level_name_label: Label = Label.new()
		level_name_label.text = "第%d关\n%s" % [level_id, level_data.level_name]
		level_name_label.add_theme_font_size_override("font_size", 24)
		level_name_label.add_theme_color_override("font_color", Color(0.3, 0.12, 0.02))
		level_name_label.add_theme_color_override("font_outline_color", Color(1.0, 0.9, 0.6))
		level_name_label.add_theme_constant_override("outline_size", 4)
		level_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		level_name_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		level_name_label.offset_top = 160
		level_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_container.add_child(level_name_label)
		
		levels_hbox.add_child(btn)
		_level_buttons[level_id] = btn

	_page_label = Label.new()
	_page_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_page_label.custom_minimum_size = Vector2(126, 48)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_page_label.add_theme_font_size_override("font_size", 26)
	_page_label.add_theme_color_override("font_color", Color("#ffebad"))
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("#381b09ed")
	plate.border_color = Color("#ca8f43")
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(24)
	_page_label.add_theme_stylebox_override("normal", plate)
	center.add_child(_page_label)
	_page = maxi(0, level_ids.find(GameManager.current_level_id)) / LEVELS_PER_PAGE
	_level_strip.position.x = -_page * PAGE_WIDTH
	_turn_page(0)
	add_child(_create_back_icon_button("返回菜单"))
	_update_buttons()

func _page_button(direction: int) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(76, 76)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#784017")
		if state == "hover":
			style.bg_color = Color("#a15b1e")
		elif state == "pressed":
			style.bg_color = Color("#4a240d")
		style.border_color = Color("#ffda74")
		style.set_border_width_all(4)
		style.set_corner_radius_all(38)
		style.shadow_color = Color("#301604bb")
		style.shadow_size = 4
		style.shadow_offset = Vector2(0, 3)
		button.add_theme_stylebox_override(state, style)
	var arrow := Line2D.new()
	arrow.position = button.custom_minimum_size * 0.5
	arrow.points = PackedVector2Array([Vector2(-8, -16), Vector2(9, 0), Vector2(-8, 16)])
	arrow.scale.x = direction
	arrow.width = 9
	arrow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	arrow.end_cap_mode = Line2D.LINE_CAP_ROUND
	arrow.joint_mode = Line2D.LINE_JOINT_ROUND
	arrow.default_color = Color("#ffe590")
	arrow.antialiased = true
	button.add_child(arrow)
	button.pressed.connect(_turn_page.bind(direction))
	return button

func _turn_page(direction: int) -> void:
	var count := _level_strip.get_child_count()
	_page = clampi(_page + direction, 0, count - 1)
	_page_label.text = "%d / %d" % [_page + 1, count]
	_previous_btn.disabled = _page == 0
	_next_btn.disabled = _page == count - 1
	for button in [_previous_btn, _next_btn]:
		button.modulate = Color(0.65, 0.65, 0.65, 0.65) if button.disabled else Color.WHITE
	if _slide and _slide.is_running():
		_slide.kill()
	var offset := -_page * PAGE_WIDTH
	if _level_strip.position.x != offset:
		_slide = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_slide.tween_property(_level_strip, "position:x", float(offset), 0.18)

func _create_back_icon_button(tooltip: String) -> Button:
	var button: Button = Button.new()
	button.text = ""
	button.tooltip_text = ""
	button.custom_minimum_size = BACK_BUTTON_SIZE
	button.size = BACK_BUTTON_SIZE
	button.position = Vector2(BACK_BUTTON_MARGIN, BACK_BUTTON_MARGIN)
	button.focus_mode = Control.FOCUS_NONE
	_apply_back_icon_button_style(button)
	button.pressed.connect(_on_back_pressed)

	var icon: TextureRect = TextureRect.new()
	icon.texture = BACK_BUTTON_TEXTURE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	button.add_child(icon)
	return button

func _apply_back_icon_button_style(button: Button) -> void:
	var empty_style: StyleBoxEmpty = StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty_style)
	button.add_theme_stylebox_override("hover", empty_style)
	button.add_theme_stylebox_override("pressed", empty_style)
	button.add_theme_stylebox_override("focus", empty_style)

func _apply_menu_button_style(button: Button, font_size: int) -> void:
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	var empty_style: StyleBoxEmpty = StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty_style)
	button.add_theme_stylebox_override("hover", empty_style)
	button.add_theme_stylebox_override("pressed", empty_style)
	button.add_theme_stylebox_override("focus", empty_style)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(1.0, 0.9, 0.48))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.62))
	button.add_theme_color_override("font_pressed_color", Color(0.95, 0.76, 0.35))
	button.add_theme_color_override("font_outline_color", Color(0.36, 0.12, 0.02, 0.95))
	button.add_theme_color_override("font_shadow_color", Color(0.2, 0.08, 0.02, 0.95))
	button.add_theme_constant_override("outline_size", 2)
	button.add_theme_constant_override("shadow_offset_x", 2)
	button.add_theme_constant_override("shadow_offset_y", 2)
	_add_menu_button_texture_background(button)

func _add_menu_button_texture_background(button: Button) -> void:
	var background: TextureRect = TextureRect.new()
	background.name = "ButtonTextureBackground"
	background.texture = BUTTON_NORMAL
	background.show_behind_parent = true
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(background)

	button.mouse_entered.connect(func():
		background.texture = BUTTON_HOVER
	)
	button.mouse_exited.connect(func():
		background.texture = BUTTON_NORMAL
	)
	button.button_down.connect(func():
		background.texture = BUTTON_PRESSED
	)
	button.button_up.connect(func():
		background.texture = BUTTON_HOVER if button.is_hovered() else BUTTON_NORMAL
	)

func _apply_level_button_style(button: Button) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", _make_level_card_style(LEVEL_CARD_NORMAL))
	button.add_theme_stylebox_override("hover", _make_level_card_style(LEVEL_CARD_HOVER))
	button.add_theme_stylebox_override("pressed", _make_level_card_style(LEVEL_CARD_HOVER))
	button.add_theme_stylebox_override("disabled", _make_level_card_style(LEVEL_CARD_LOCKED))
	button.add_theme_font_size_override("font_size", 26)
	button.add_theme_color_override("font_color", LEVEL_TEXT_NORMAL)
	button.add_theme_color_override("font_hover_color", LEVEL_TEXT_HOVER)
	button.add_theme_color_override("font_pressed_color", LEVEL_TEXT_SELECTED)
	button.add_theme_color_override("font_hover_pressed_color", LEVEL_TEXT_SELECTED)
	button.add_theme_color_override("font_disabled_color", Color(0.25, 0.24, 0.23))
	button.add_theme_color_override("font_outline_color", Color(1.0, 0.86, 0.48))
	button.add_theme_color_override("font_shadow_color", Color(1.0, 0.86, 0.48, 0.9))
	button.add_theme_constant_override("outline_size", 3)
	button.add_theme_constant_override("shadow_offset_x", 2)
	button.add_theme_constant_override("shadow_offset_y", 2)

func _make_level_card_style(texture: Texture2D) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	style.draw_center = true
	style.set_texture_margin(SIDE_LEFT, 34)
	style.set_texture_margin(SIDE_RIGHT, 34)
	style.set_texture_margin(SIDE_TOP, 30)
	style.set_texture_margin(SIDE_BOTTOM, 30)
	return style

func _update_buttons() -> void:
	for id: int in _level_buttons:
		var btn: Button = _level_buttons[id]
		if id <= SaveManager.unlock_level:
			btn.disabled = false
			btn.modulate = Color.WHITE
		else:
			btn.disabled = true
			btn.modulate = Color.WHITE

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
		return
	if (event is InputEventScreenTouch or event is InputEventScreenDrag) and event.index != 0:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.pressed:
			if _dragging_levels or not _level_window.get_global_rect().has_point(event.position):
				return
			_dragging_levels = true
			_drag_start_x = event.position.x
			_drag_start_offset = _level_strip.position.x
			_drag_moved = _slide != null and _slide.is_running()
			if _drag_moved:
				_slide.kill()
		elif _dragging_levels:
			_dragging_levels = false
			var distance: float = _drag_start_x - event.position.x
			_drag_moved = _drag_moved or absf(distance) > DRAG_THRESHOLD
			if _drag_moved:
				_turn_page(int(signf(distance)) if absf(distance) >= PAGE_SWIPE_DISTANCE else 0)
	elif _dragging_levels and (event is InputEventMouseMotion or event is InputEventScreenDrag):
		var delta_x: float = event.position.x - _drag_start_x
		if absf(delta_x) > DRAG_THRESHOLD:
			_drag_moved = true
		if _drag_moved:
			var first := -mini(_page + 1, _level_strip.get_child_count() - 1) * PAGE_WIDTH
			var last := -maxi(_page - 1, 0) * PAGE_WIDTH
			_level_strip.position.x = clampf(_drag_start_offset + delta_x, first, last)

func _on_level_pressed(level_id: int) -> void:
	if _drag_moved:
		return
	GameManager.current_level_id = level_id
	get_tree().call_deferred("change_scene_to_packed", LEVEL_PREVIEW_SCENE)

func _on_back_pressed() -> void:
	get_tree().call_deferred("change_scene_to_file", "res://scenes/MainMenu.tscn")

func _generate_level_thumbnail(level_data: LevelData) -> Control:
	var container: Control = Control.new()
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var padding_left: float = 20.0
	var padding_top: float = 15.0
	var padding_right: float = 20.0
	var padding_bottom: float = 15.0
	var map_width: float = 260.0 - padding_left - padding_right
	var map_height: float = 160.0 - padding_top - padding_bottom
	
	var original_width: float = 1280.0
	var original_height: float = 720.0
	var scale_x: float = map_width / original_width
	var scale_y: float = map_height / original_height
	var scale: float = min(scale_x, scale_y)
	
	for path_points: PackedVector2Array in level_data.path_points:
		if path_points.size() < 2:
			continue
		var line: Line2D = Line2D.new()
		line.width = level_data.path_width * scale
		line.default_color = level_data.path_color
		for point in path_points:
			var scaled_x: float = padding_left + point.x * scale
			var scaled_y: float = padding_top + point.y * scale
			line.add_point(Vector2(scaled_x, scaled_y))
		container.add_child(line)
	
	var village_icon: ColorRect = ColorRect.new()
	village_icon.color = Color(0.9, 0.3, 0.25, 1.0)
	village_icon.custom_minimum_size = Vector2(16, 16)
	var village_scaled_x: float = padding_left + level_data.village_position.x * scale
	var village_scaled_y: float = padding_top + level_data.village_position.y * scale
	village_icon.position = Vector2(village_scaled_x - 8, village_scaled_y - 8)
	container.add_child(village_icon)
	
	var village_icon_inner: ColorRect = ColorRect.new()
	village_icon_inner.color = Color(1.0, 0.8, 0.25, 1.0)
	village_icon_inner.custom_minimum_size = Vector2(8, 8)
	village_icon_inner.position = Vector2(village_scaled_x - 4, village_scaled_y - 4)
	container.add_child(village_icon_inner)
	
	return container

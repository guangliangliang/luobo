extends Control

signal pause_pressed
signal settings_pressed
signal speed_pressed
signal start_wave_pressed

const ICON_PAUSE: Texture2D = preload("res://assets/ui/icons/icon_pause.svg")
const ICON_PLAY: Texture2D = preload("res://assets/ui/icons/icon_play.svg")
const ICON_SETTINGS: Texture2D = preload("res://assets/ui/icons/icon_settings.svg")
const ICON_HEALTH: Texture2D = preload("res://assets/ui/icons/icon_health.png")

var sign_panel: PanelContainer
var _gold_label: Label
var _health_box: HBoxContainer
var _health_label: Label
var _wave_label: Label
var _perk_summary: Label
var _wave_preview: HBoxContainer
var _wave_info: Label
var _enemy_row: HBoxContainer
var _boss_panel: VBoxContainer
var _boss_title: Label
var _boss_bars: HBoxContainer
var _boss_count := 0
var _boss_spawned := 0
var _boss_remaining := 0
var _start_wave_btn: Button
var _pause_btn: Button
var _speed_btn: Button
var _settings_btn: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_ui()
	GameManager.gold_changed.connect(_on_gold_changed)

func _setup_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_perk_summary = _make_hud_label(Color("#ffdc85"))
	_perk_summary.set_anchors_preset(PRESET_CENTER_BOTTOM)
	_perk_summary.add_theme_font_size_override("font_size", 20)
	_perk_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_perk_summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_perk_summary.add_theme_stylebox_override("normal", _make_wood_sign_stylebox())
	_perk_summary.hide()
	add_child(_perk_summary)

	var top_center: CenterContainer = CenterContainer.new()
	top_center.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_center.offset_top = 8
	top_center.offset_bottom = 58
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_center.z_index = 100
	add_child(top_center)

	sign_panel = PanelContainer.new()
	sign_panel.add_theme_stylebox_override("panel", _make_wood_sign_stylebox())
	sign_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_center.add_child(sign_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 10)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign_panel.add_child(margin)

	var h_box: HBoxContainer = HBoxContainer.new()
	h_box.alignment = BoxContainer.ALIGNMENT_CENTER
	h_box.add_theme_constant_override("separation", 18)
	h_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(h_box)

	_gold_label = _make_hud_label(Color(1.0, 0.86, 0.25))
	h_box.add_child(_gold_label)

	_health_box = HBoxContainer.new()
	_health_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_health_box.custom_minimum_size = Vector2(170, 42)
	_health_box.add_theme_constant_override("separation", 6)
	_health_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_box.add_child(_health_box)

	var health_icon: TextureRect = _make_hud_icon(ICON_HEALTH)
	_health_box.add_child(health_icon)

	_health_label = _make_hud_label(Color(1.0, 0.38, 0.32))
	_health_label.custom_minimum_size = Vector2(108, 42)
	_health_box.add_child(_health_label)

	_wave_label = _make_hud_label(Color.WHITE)
	h_box.add_child(_wave_label)

	_boss_panel = VBoxContainer.new()
	_boss_panel.custom_minimum_size.x = 248
	_boss_panel.add_theme_constant_override("separation", 3)
	_boss_panel.hide()
	h_box.add_child(_boss_panel)
	_boss_title = _make_hud_label(Color("#ffdf82"))
	_boss_title.add_theme_font_size_override("font_size", 20)
	_boss_title.custom_minimum_size.y = 25
	_boss_panel.add_child(_boss_title)
	_boss_bars = HBoxContainer.new()
	_boss_bars.add_theme_constant_override("separation", 3)
	_boss_panel.add_child(_boss_bars)

	_wave_preview = HBoxContainer.new()
	_wave_preview.add_theme_constant_override("separation", 10)
	_wave_preview.visible = false
	h_box.add_child(_wave_preview)

	_wave_info = _make_hud_label(Color.WHITE)
	_wave_info.custom_minimum_size.x = 106
	_wave_info.add_theme_font_size_override("font_size", 20)
	_wave_preview.add_child(_wave_info)
	_enemy_row = HBoxContainer.new()
	_enemy_row.add_theme_constant_override("separation", 6)
	_wave_preview.add_child(_enemy_row)

	_start_wave_btn = _make_hud_button("开始迎敌")
	_start_wave_btn.flat = false
	_start_wave_btn.custom_minimum_size = Vector2(152, 54)
	_start_wave_btn.add_theme_font_size_override("font_size", 20)
	_start_wave_btn.add_theme_color_override("font_color", Color("#fff3bf"))
	_start_wave_btn.add_theme_color_override("font_disabled_color", Color("#c3b19a"))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := _make_wood_sign_stylebox()
		style.bg_color = Color("#233d21") if state == "pressed" else Color("#355b2b")
		style.border_color = Color("#fff3a7") if state == "hover" else Color("#efbd5d")
		if state == "disabled":
			style.bg_color = Color("#544734")
		style.content_margin_left = 8
		style.content_margin_right = 8
		style.content_margin_top = 0
		style.content_margin_bottom = 0
		style.shadow_size = 2
		_start_wave_btn.add_theme_stylebox_override(state, style)
	_start_wave_btn.pressed.connect(func(): start_wave_pressed.emit())
	_wave_preview.add_child(_start_wave_btn)

	_pause_btn = _make_hud_button("暂停")
	_apply_button_icon(_pause_btn, ICON_PAUSE)
	_pause_btn.pressed.connect(func(): pause_pressed.emit())
	h_box.add_child(_pause_btn)

	_speed_btn = _make_hud_button("1倍速")
	_speed_btn.custom_minimum_size = Vector2(98, 42)
	_speed_btn.pressed.connect(func(): speed_pressed.emit())
	h_box.add_child(_speed_btn)

	_settings_btn = _make_hud_button("设置")
	_apply_button_icon(_settings_btn, ICON_SETTINGS)
	_settings_btn.pressed.connect(func(): settings_pressed.emit())
	h_box.add_child(_settings_btn)

func _make_wood_sign_stylebox() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.47, 0.26, 0.11, 0.92)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.86, 0.56, 0.28)
	style.shadow_color = Color(0, 0, 0, 0.36)
	style.shadow_size = 9
	style.shadow_offset = Vector2(0, 4)
	return style

func _make_hud_label(color: Color) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(120, 42)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _make_hud_icon(texture: Texture2D) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2(40, 40)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

func _make_hud_button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.flat = true
	button.custom_minimum_size = Vector2(112, 42)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.9, 0.45))
	button.add_theme_color_override("font_pressed_color", Color(0.85, 0.95, 1.0))
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	button.add_theme_constant_override("shadow_offset_x", 2)
	button.add_theme_constant_override("shadow_offset_y", 2)
	button.focus_mode = Control.FOCUS_NONE
	return button

func _apply_button_icon(button: Button, icon: Texture2D) -> void:
	button.icon = icon
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override("h_separation", 8)
	button.add_theme_constant_override("icon_max_width", 22)

func update_gold(gold: int) -> void:
	if _gold_label:
		_gold_label.text = "金币: %d" % gold

func update_health(health: int) -> void:
	if _health_label:
		var max_health: int = maxi(GameManager.max_village_health, health)
		_health_label.text = "生命: %d/%d" % [health, max_health]

func update_wave(current: int, total: int) -> void:
	if _wave_label:
		_wave_label.text = "无尽 第%d波" % current if total == 0 else "波次: %d/%d" % [current, total]

func show_wave_preview(number: int, wave: WaveData, path_count: int, paths: Array[int]) -> void:
	_health_box.hide()
	_wave_label.hide()
	_wave_preview.show()
	var route := "单路"
	if paths.size() > 1:
		route = "两路" if paths.size() == 2 else "三路"
	elif path_count > 1:
		route = "上路" if paths[0] == 0 else ("下路" if paths[0] == path_count - 1 else "中路")
	_wave_info.text = "第%d波\n%s" % [number, ("首领 · " + route) if wave.is_boss else (route + "进攻")]
	_wave_info.add_theme_color_override("font_color", Color("#ffcd64") if wave.is_boss else Color.WHITE)
	_boss_panel.hide()
	_boss_count = wave.count if wave.is_boss else 0
	_add_enemy(wave.monster_type, wave.count, wave.is_boss)
	if wave.support_monster_type != "" and wave.support_count > 0:
		_add_enemy(wave.support_monster_type, wave.support_count)
	_start_wave_btn.text = "开始迎敌"

func _add_enemy(type: String, count: int, is_boss: bool = false) -> void:
	var texture: Texture2D = load("res://assets/monsters/%s/%s_icon.png" % [type, type])
	var icon := _make_hud_icon(texture)
	icon.custom_minimum_size = Vector2(48, 48)
	icon.flip_h = true
	_enemy_row.add_child(icon)
	var label := _make_hud_label(Color("#ffedbf"))
	label.custom_minimum_size.x = 52
	label.add_theme_font_size_override("font_size", 20)
	var enemy_name := GameManager.get_monster_data(type).monster_name
	if is_boss:
		var damage := GameManager.config.monster_reach_penalty * MonsterData.BOSS_DAMAGE_MULTIPLIER
		label.text = "%s x%d\n半血加速  村庄-%d" % [enemy_name, count, damage]
		label.add_theme_color_override("font_color", Color("#ffda77"))
	else:
		label.text = "%s\nx%d" % [enemy_name, count]
	_enemy_row.add_child(label)

func update_wave_countdown(seconds: int, bonus: int) -> void:
	_start_wave_btn.text = "%ds  提前开战\n奖励 %d 金币" % [seconds, bonus]

func hide_wave_preview() -> void:
	_wave_preview.hide()
	for child in _enemy_row.get_children():
		child.queue_free()
	_health_box.show()
	_wave_label.show()
	if _boss_count > 0:
		_boss_spawned = 0
		_boss_remaining = _boss_count
		_boss_title.text = "首领即将来袭  x%d" % _boss_count
		_boss_panel.show()
		var background := StyleBoxFlat.new()
		background.bg_color = Color("#381b17")
		background.set_corner_radius_all(4)
		background.set_border_width_all(1)
		background.border_color = Color("#f6c76b")
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("#ff5744")
		fill.set_corner_radius_all(3)
		for i in _boss_count:
			var bar := ProgressBar.new()
			bar.custom_minimum_size.y = 14
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.show_percentage = false
			bar.add_theme_stylebox_override("background", background)
			bar.add_theme_stylebox_override("fill", fill)
			bar.modulate.a = 0.45
			_boss_bars.add_child(bar)

func on_boss_spawned(boss: PathFollow2D) -> void:
	var bar := _boss_bars.get_child(_boss_spawned) as ProgressBar
	_boss_spawned += 1
	bar.modulate.a = 1.0
	bar.max_value = boss.max_health
	bar.value = boss.max_health
	if _boss_spawned == 1:
		_boss_title.text = "首领来袭  ·  %s" % boss.data.monster_name
		_boss_title.modulate = Color("#ff7045")
		_boss_title.create_tween().set_ignore_time_scale(true).tween_property(_boss_title, "modulate", Color.WHITE, 0.65)
	boss.boss_health_changed.connect(func(health: int):
		bar.value = health
		if health == 0:
			_boss_remaining -= 1
			if _boss_remaining == 0:
				_boss_panel.hide()
				for segment in _boss_bars.get_children():
					segment.queue_free()
	)

func update_monster_count(_count: int) -> void:
	pass

func update_pause_button(is_paused: bool) -> void:
	_perk_summary.visible = is_paused and not GameManager.perks.is_empty()
	if _perk_summary.visible:
		_perk_summary.text = preload("res://scripts/ui/perk_dialog.gd").summary()
		var font := _perk_summary.get_theme_font("font")
		var width := font.get_string_size(_perk_summary.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 56
		var half := minf(width * 0.5, 364)
		_perk_summary.offset_left = -half
		_perk_summary.offset_right = half
		_perk_summary.offset_top = -91 if width > 728 else -69
		_perk_summary.offset_bottom = -18
	_start_wave_btn.disabled = is_paused
	if _pause_btn:
		_pause_btn.text = "继续" if is_paused else "暂停"
		_pause_btn.icon = ICON_PLAY if is_paused else ICON_PAUSE

func update_speed_button(is_fast: bool) -> void:
	if _speed_btn:
		_speed_btn.text = "2倍速" if is_fast else "1倍速"
		_speed_btn.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45) if is_fast else Color.WHITE)

func _on_gold_changed(new_gold: int) -> void:
	update_gold(new_gold)

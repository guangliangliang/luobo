extends Control

const MENU_BG: Texture2D = preload("res://assets/ui/menu/menu_bg_village.png")
const BACK_BUTTON_TEXTURE: Texture2D = preload("res://assets/ui/icons/icon_back_turn.svg")
const ICON_PLAY: Texture2D = preload("res://assets/ui/icons/icon_play.svg")
const SKILL_BAR := preload("res://scripts/ui/skill_bar.gd")
const SKILLS := preload("res://scripts/battle/village_skills.gd")
const SKILL_EFFECTS := ["范围箭雨", "全场冻结", "村民拦路"]
const SKILL_DURATIONS := [SKILLS.ARROW_DURATION, SKILLS.ICE_DURATION, SKILLS.GUARD_DURATION]
const TOWER := preload("res://scripts/towers/tower_base.gd")
const BUTTON_NORMAL: Texture2D = preload("res://assets/ui/buttons/button_menu_normal_cropped.png")
const BUTTON_HOVER: Texture2D = preload("res://assets/ui/buttons/button_menu_hover_cropped.png")
const BUTTON_PRESSED: Texture2D = preload("res://assets/ui/buttons/button_menu_pressed_cropped.png")
const TOWER_TYPES: Array[String] = ["arrow", "cannon", "ice", "lightning"]
const MAP_SOURCE_SIZE: Vector2 = Vector2(1280, 720)
const CONTENT_MAX_WIDTH: float = 1180.0
const BACK_BUTTON_SIZE: Vector2 = Vector2(68, 68)
const BACK_BUTTON_MARGIN: float = 22.0
const DRAG_THRESHOLD: float = 8.0

var _level_data: LevelData
var _loadout: Array[int]
var _skill_buttons: Array[Button] = []
var _skill_count: Label
var _start_btn: Button
var _rule: Label
var _stats: Label
var _enemy_scroll: ScrollContainer
var _enemy_title: Label
var _enemy_list: VBoxContainer
var _dragging_enemy_scroll: bool = false
var _enemy_drag_start_y: float = 0.0
var _enemy_drag_start_scroll: int = 0
var _enemy_drag_moved: bool = false

func _ready() -> void:
	AudioManager.play_bgm("menu")
	_level_data = GameManager.get_level_data(GameManager.current_level_id)
	if not _level_data:
		get_tree().call_deferred("change_scene_to_file", "res://scenes/LevelSelect.tscn")
		return
	GameManager.mode = GameManager.Mode.NORMAL
	_loadout = GameManager.equipped_skills.duplicate()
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
	shade.color = Color(0, 0, 0, 0.34)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var root: VBoxContainer = VBoxContainer.new()
	root.anchor_left = 0.5
	root.anchor_right = 0.5
	root.anchor_bottom = 1.0
	root.offset_left = -CONTENT_MAX_WIDTH * 0.5
	root.offset_top = 18
	root.offset_right = CONTENT_MAX_WIDTH * 0.5
	root.offset_bottom = -18
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 12)
	root.add_child(header)

	var title: Label = Label.new()
	title.text = "第%d关  %s" % [_level_data.level_id, _level_data.level_name]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.x = 300
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.46))
	title.add_theme_color_override("font_outline_color", Color(0.24, 0.08, 0.02))
	title.add_theme_constant_override("outline_size", 5)
	header.add_child(title)

	var mode_group := ButtonGroup.new()
	for mode in GameManager.Mode.values():
		var button := _choice_button(Vector2(144, 64))
		button.text = GameManager.mode_name(mode)
		button.button_group = mode_group
		button.button_pressed = mode == GameManager.mode
		button.pressed.connect(_select_mode.bind(mode))
		header.add_child(button)

	var content: HBoxContainer = HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	root.add_child(content)

	var tower_panel: PanelContainer = _create_panel("可用防御塔", Vector2(250, 0))
	content.add_child(tower_panel)
	_fill_tower_panel(tower_panel)

	var map_panel: PanelContainer = _create_panel("地图预览", Vector2(520, 0))
	map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(map_panel)
	_fill_map_panel(map_panel)

	var enemy_panel: PanelContainer = _create_panel("来袭敌人", Vector2(310, 0))
	content.add_child(enemy_panel)
	_fill_enemy_panel(enemy_panel)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 12)
	root.add_child(footer)

	_skill_count = Label.new()
	_skill_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_count.custom_minimum_size.x = 130
	_skill_count.add_theme_font_size_override("font_size", 21)
	_skill_count.add_theme_color_override("font_color", Color("#ffe69b"))
	_skill_count.add_theme_color_override("font_outline_color", Color("#301a10"))
	_skill_count.add_theme_constant_override("outline_size", 6)
	footer.add_child(_skill_count)
	for id in SKILL_BAR.SKILL_NAMES.size():
		var button := _choice_button(Vector2(246, 92))
		button.draw.connect(_draw_skill.bind(button, id))
		button.pressed.connect(_toggle_skill.bind(id))
		footer.add_child(button)
		_skill_buttons.append(button)

	_start_btn = Button.new()
	_start_btn.text = "进入布阵"
	_start_btn.custom_minimum_size = Vector2(249, 82)
	_start_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_apply_menu_button_style(_start_btn, 24)
	_apply_button_icon(_start_btn, ICON_PLAY)
	_start_btn.pressed.connect(_on_start_pressed)
	footer.add_child(_start_btn)
	_refresh_skills()
	_select_mode(GameManager.mode)

	add_child(_create_back_icon_button("返回关卡"))

func _choice_button(min_size: Vector2) -> Button:
	var button := Button.new()
	button.custom_minimum_size = min_size
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", Color("#f1ddbb"))
	button.add_theme_color_override("font_pressed_color", Color("#ffe38e"))
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var selected: bool = state == "pressed" or state == "hover_pressed"
		var style := _create_panel_stylebox()
		style.bg_color = Color("#5d3514f8") if selected else Color("#24190ff2")
		style.border_color = Color("#ffcd57") if selected or state == "hover" else Color("#aa7138")
		style.set_border_width_all(3 if selected else 2)
		style.set_corner_radius_all(12)
		button.add_theme_stylebox_override(state, style)
	return button

func _select_mode(mode: GameManager.Mode) -> void:
	var was_endless := GameManager.mode == GameManager.Mode.ENDLESS
	GameManager.mode = mode
	var endless := mode == GameManager.Mode.ENDLESS
	if endless != was_endless:
		_refresh_enemies()
	var health := _level_data.village_health
	match mode:
		GameManager.Mode.NORMAL:
			_rule.text = "战前拆塔全额返还，三级可进化"
		GameManager.Mode.LIMITED:
			_rule.text = "同时在场的塔不超过 %d 座" % GameManager.TOWER_LIMITS[_level_data.level_id - 1]
		GameManager.Mode.FLAWLESS:
			health = 1
			_rule.text = "守住全部波次，不能漏过任何敌人"
		GameManager.Mode.SINGLE_TYPE:
			_rule.text = "只用一种塔，开战后锁定塔种"
		GameManager.Mode.ENDLESS:
			_rule.text = "敌人逐波增强，每5波迎战首领"
	_rule.text += "  ·  每3波强化三选一"
	var waves := "无尽" if endless else str(_level_data.waves.size())
	_stats.text = "初始金币 %d    村庄生命 %d    波次 %s" % [_level_data.starting_gold, health, waves]

func _draw_skill(button: Button, id: int) -> void:
	var font := button.get_theme_font("font")
	var selected := button.button_pressed
	SKILL_BAR.draw_icon(button, id, Vector2(36, 46), 25)
	button.draw_string(font, Vector2(72, 39), SKILL_BAR.SKILL_NAMES[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("#ffdf84") if selected else Color("#eadbbe"))
	var description := "%s%d秒 冷却%d秒" % [SKILL_EFFECTS[id], SKILL_DURATIONS[id], SKILL_BAR.COOLDOWNS[id]]
	button.draw_string(font, Vector2(72, 69), description, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f1dab7"))
	if selected:
		button.draw_circle(Vector2(222, 23), 13, Color("#ffe086"), true, -1, true)
		button.draw_polyline(PackedVector2Array([Vector2(215, 23), Vector2(220, 28), Vector2(229, 17)]), Color("#482b14"), 3, true)

func _toggle_skill(id: int) -> void:
	if _loadout.has(id):
		_loadout.erase(id)
	else:
		if _loadout.size() == 2:
			_loadout.pop_front()
		_loadout.append(id)
	_refresh_skills()

func _refresh_skills() -> void:
	for id in _skill_buttons.size():
		_skill_buttons[id].set_pressed_no_signal(_loadout.has(id))
	_start_btn.disabled = _loadout.size() != 2
	_skill_count.text = "出战技能\n再选 %d 个" % (2 - _loadout.size()) if _start_btn.disabled else "出战技能\n已选 2 / 2"
	_start_btn.modulate = Color(0.58, 0.58, 0.58) if _start_btn.disabled else Color.WHITE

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

func _create_panel(title_text: String, min_size: Vector2) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = min_size
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _create_panel_stylebox())

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.name = "Content"
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	title.add_theme_color_override("font_outline_color", Color(0.10, 0.05, 0.02))
	title.add_theme_constant_override("outline_size", 3)
	vbox.add_child(title)
	return panel

func _get_panel_content(panel: PanelContainer) -> VBoxContainer:
	var margin: MarginContainer = panel.get_child(0) as MarginContainer
	return margin.get_child(0) as VBoxContainer

func _fill_tower_panel(panel: PanelContainer) -> void:
	var vbox: VBoxContainer = _get_panel_content(panel)
	vbox.add_theme_constant_override("separation", 8)
	for tower_type: String in TOWER_TYPES:
		var tower_data: TowerData = GameManager.get_tower_data(tower_type)
		if not tower_data:
			continue
		vbox.add_child(_create_tower_row(tower_type, tower_data))

func _create_tower_row(tower_type: String, tower_data: TowerData) -> Control:
	var row: PanelContainer = PanelContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_stylebox_override("panel", _create_item_stylebox())

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 4)
	row.add_child(margin)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	margin.add_child(hbox)

	var icon: TextureRect = TextureRect.new()
	icon.custom_minimum_size = Vector2(56, 68)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = _load_tower_icon(tower_type)
	hbox.add_child(icon)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 1)
	hbox.add_child(info)

	var name_label: Label = _create_item_name_label("%s  %d金币" % [_tower_display_name(tower_type, tower_data), tower_data.cost])
	info.add_child(name_label)
	info.add_child(_create_stat_label(_tower_role(tower_type)))
	info.add_child(_create_stat_label("伤害 %.0f  射程 %.0f" % [tower_data.damage[0], tower_data.attack_range[0]]))
	var branches: Array = TOWER.EVOLUTIONS[tower_type]
	var evolution := _create_stat_label("%s / %s" % [branches[0].name, branches[1].name])
	evolution.add_theme_color_override("font_color", Color("#ffcf72"))
	info.add_child(evolution)
	return row

func _fill_enemy_panel(panel: PanelContainer) -> void:
	var vbox: VBoxContainer = _get_panel_content(panel)
	_enemy_title = vbox.get_child(0) as Label
	var scroll: ScrollContainer = ScrollContainer.new()
	_enemy_scroll = scroll
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	vbox.add_child(scroll)

	_enemy_list = VBoxContainer.new()
	_enemy_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_list.add_theme_constant_override("separation", 10)
	_enemy_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(_enemy_list)
	_refresh_enemies()

func _refresh_enemies() -> void:
	_enemy_title.text = "全部敌人 · 基础值" if GameManager.mode == GameManager.Mode.ENDLESS else "来袭敌人"
	_enemy_scroll.scroll_vertical = 0
	for row in _enemy_list.get_children():
		row.queue_free()
	for monster_type: String in _get_level_monster_types():
		var monster_data: MonsterData = GameManager.get_monster_data(monster_type)
		if not monster_data:
			continue
		_enemy_list.add_child(_create_enemy_row(monster_type, monster_data))

func _create_enemy_row(monster_type: String, monster_data: MonsterData) -> Control:
	var row: PanelContainer = PanelContainer.new()
	row.custom_minimum_size = Vector2(0, 104)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_stylebox_override("panel", _create_item_stylebox())

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(margin)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hbox)

	var icon: TextureRect = TextureRect.new()
	icon.custom_minimum_size = Vector2(58, 62)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = _load_monster_icon(monster_type)
	icon.flip_h = true
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(icon)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(info)

	var endless := GameManager.mode == GameManager.Mode.ENDLESS
	var is_boss := not endless and _level_data.is_boss_type(monster_type)
	var title := _monster_display_name(monster_type, monster_data)
	info.add_child(_create_item_name_label("首领 · " + title if is_boss else title))
	info.add_child(_create_stat_label("生命 %d" % (monster_data.get_boss_health() if is_boss else monster_data.max_health)))
	var reward := "浮动" if endless else _format_level_reward(monster_type, monster_data.reward)
	info.add_child(_create_stat_label("速度 %.0f  奖励 %s" % [monster_data.move_speed, reward]))
	if is_boss:
		var penalty := GameManager.config.monster_reach_penalty * MonsterData.BOSS_DAMAGE_MULTIPLIER
		info.add_child(_create_stat_label("半血加速  村庄-%d" % penalty))
	var ability_text := monster_data.ability_text()
	if not ability_text.is_empty():
		var ability := _create_stat_label(ability_text)
		ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ability.add_theme_color_override("font_color", Color("#ffcf72"))
		info.add_child(ability)
	elif not is_boss:
		info.add_child(_create_stat_label(_enemy_trait(monster_data)))
	return row

func _fill_map_panel(panel: PanelContainer) -> void:
	var vbox: VBoxContainer = _get_panel_content(panel)
	var map_frame: PanelContainer = PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_theme_stylebox_override("panel", _create_map_frame_stylebox())
	vbox.add_child(map_frame)

	var preview: Control = Control.new()
	preview.clip_contents = true
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_child(preview)
	preview.resized.connect(_redraw_map_preview.bind(preview))
	_redraw_map_preview(preview)

	_stats = _create_stat_label("")
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats.add_theme_font_size_override("font_size", 20)
	vbox.add_child(_stats)
	_rule = _create_stat_label("")
	_rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rule.add_theme_font_size_override("font_size", 19)
	_rule.add_theme_color_override("font_color", Color("#ffda73"))
	vbox.add_child(_rule)

func _redraw_map_preview(preview: Control) -> void:
	for child: Node in preview.get_children():
		child.queue_free()
	var area_size: Vector2 = preview.size
	if area_size.x <= 1 or area_size.y <= 1:
		return

	if _level_data.background_texture:
		var bg: TextureRect = TextureRect.new()
		bg.texture = _level_data.background_texture
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		preview.add_child(bg)
	else:
		var fallback_bg: ColorRect = ColorRect.new()
		fallback_bg.color = _level_data.bg_color
		fallback_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		preview.add_child(fallback_bg)

	var scale: float = minf(area_size.x / MAP_SOURCE_SIZE.x, area_size.y / MAP_SOURCE_SIZE.y)
	var origin: Vector2 = (area_size - MAP_SOURCE_SIZE * scale) * 0.5

	# 先绘制所有路径的边框
	for path_points: PackedVector2Array in _level_data.path_points:
		if path_points.size() < 2:
			continue
		var border: Line2D = Line2D.new()
		border.width = _level_data.path_width * scale + 8 * scale
		border.default_color = Color(0.35, 0.25, 0.15)
		border.joint_mode = Line2D.LINE_JOINT_ROUND
		border.begin_cap_mode = Line2D.LINE_CAP_ROUND
		border.end_cap_mode = Line2D.LINE_CAP_ROUND
		for point: Vector2 in path_points:
			border.add_point(origin + point * scale)
		preview.add_child(border)
	
	# 再绘制所有路径的主路线
	for path_points: PackedVector2Array in _level_data.path_points:
		if path_points.size() < 2:
			continue
		var line: Line2D = Line2D.new()
		line.width = _level_data.path_width * scale
		line.default_color = _level_data.path_color
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		for point: Vector2 in path_points:
			line.add_point(origin + point * scale)
		preview.add_child(line)

	for spot: Vector2 in _level_data.build_spots:
		var build_spot: ColorRect = ColorRect.new()
		build_spot.color = Color(0.18, 0.62, 0.22, 0.75)
		var spot_size: float = maxf(8.0, 26.0 * scale)
		build_spot.size = Vector2(spot_size, spot_size)
		build_spot.position = origin + spot * scale - build_spot.size * 0.5
		preview.add_child(build_spot)

	var village_marker: ColorRect = ColorRect.new()
	village_marker.color = Color(0.88, 0.24, 0.16, 0.95)
	var marker_size: float = maxf(14.0, 42.0 * scale)
	village_marker.size = Vector2(marker_size, marker_size)
	village_marker.position = origin + _level_data.village_position * scale - village_marker.size * 0.5
	preview.add_child(village_marker)

func _get_level_monster_types() -> Array[String]:
	var types: Array[String] = []
	if GameManager.mode == GameManager.Mode.ENDLESS:
		types.assign(GameManager.monster_datas.keys())
		return types
	for wave: WaveData in _level_data.waves:
		if not wave.monster_type.is_empty() and not types.has(wave.monster_type):
			types.append(wave.monster_type)
		if not wave.support_monster_type.is_empty() and not types.has(wave.support_monster_type):
			types.append(wave.support_monster_type)
	return types

func _format_level_reward(monster_type: String, base_reward: int) -> String:
	var rewards: Array[int] = []
	for wave: WaveData in _level_data.waves:
		if wave.monster_type == monster_type:
			rewards.append(_get_wave_reward(base_reward, wave.reward_multiplier))
		if wave.support_monster_type == monster_type:
			rewards.append(_get_wave_reward(base_reward, wave.reward_multiplier))
	if rewards.is_empty():
		return str(base_reward)
	rewards.sort()
	var min_reward: int = rewards[0]
	var max_reward: int = rewards[rewards.size() - 1]
	if min_reward == max_reward:
		return str(min_reward)
	return "%d-%d" % [min_reward, max_reward]

func _get_wave_reward(base_reward: int, reward_multiplier: float) -> int:
	return maxi(0, int(round(float(base_reward) * reward_multiplier)))

func _create_item_name_label(text_value: String) -> Label:
	var label: Label = Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.66))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _create_stat_label(text_value: String) -> Label:
	var label: Label = Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.82, 0.78, 0.68))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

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

func _load_monster_icon(monster_type: String) -> Texture2D:
	return load("res://assets/monsters/%s/%s_icon.png" % [monster_type, monster_type]) as Texture2D

func _tower_display_name(tower_type: String, tower_data: TowerData) -> String:
	if not tower_data.tower_name.is_empty():
		return tower_data.tower_name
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

func _monster_display_name(monster_type: String, monster_data: MonsterData) -> String:
	if not monster_data.monster_name.is_empty():
		return monster_data.monster_name
	return monster_type

func _tower_role(tower_type: String) -> String:
	match tower_type:
		"arrow":
			return "单体输出"
		"cannon":
			return "范围伤害"
		"ice":
			return "范围减速"
		"lightning":
			return "连锁伤害"
		_:
			return "防御塔"

func _enemy_trait(monster_data: MonsterData) -> String:
	if monster_data.max_health >= 160:
		return "特点 高生命"
	if monster_data.move_speed >= 115.0:
		return "特点 快速"
	if monster_data.reward >= 60:
		return "特点 高奖励"
	if not monster_data.monster_category.is_empty():
		return "类型 %s" % monster_data.monster_category
	return "特点 普通"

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

func _apply_button_icon(button: Button, icon: Texture2D) -> void:
	if button.get_node_or_null("ButtonTextureBackground"):
		_add_centered_button_content(button, icon)
		return
	button.icon = icon
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override("h_separation", 8)
	button.add_theme_constant_override("icon_max_width", 30)

func _add_centered_button_content(button: Button, icon: Texture2D) -> void:
	var label_text: String = button.text
	button.text = ""
	button.icon = null

	var content: HBoxContainer = HBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 8)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(content)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.texture = icon
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.custom_minimum_size = Vector2(30, 30)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_child(icon_rect)

	var label: Label = Label.new()
	label.text = label_text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.48))
	label.add_theme_color_override("font_outline_color", Color(0.36, 0.12, 0.02, 0.95))
	label.add_theme_color_override("font_shadow_color", Color(0.2, 0.08, 0.02, 0.95))
	label.add_theme_constant_override("outline_size", 2)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	content.add_child(label)

func _create_panel_stylebox() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.08, 0.06, 0.94)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.70, 0.45, 0.22)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 4)
	return style

func _create_item_stylebox() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.17, 0.13, 0.09, 0.92)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.48, 0.34, 0.18)
	return style

func _create_map_frame_stylebox() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.03, 0.96)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.36, 0.25, 0.13)
	return style

func _input(event: InputEvent) -> void:
	if not _enemy_scroll:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.pressed and _enemy_scroll.get_global_rect().has_point(mouse_event.position):
			_dragging_enemy_scroll = true
			_enemy_drag_moved = false
			_enemy_drag_start_y = mouse_event.position.y
			_enemy_drag_start_scroll = _enemy_scroll.scroll_vertical
		elif not mouse_event.pressed and _dragging_enemy_scroll:
			_dragging_enemy_scroll = false
	elif event is InputEventMouseMotion and _dragging_enemy_scroll:
		_drag_enemy_scroll((event as InputEventMouseMotion).position.y)
	elif event is InputEventScreenTouch:
		var touch_event: InputEventScreenTouch = event as InputEventScreenTouch
		if touch_event.pressed and _enemy_scroll.get_global_rect().has_point(touch_event.position):
			_dragging_enemy_scroll = true
			_enemy_drag_moved = false
			_enemy_drag_start_y = touch_event.position.y
			_enemy_drag_start_scroll = _enemy_scroll.scroll_vertical
		elif not touch_event.pressed and _dragging_enemy_scroll:
			_dragging_enemy_scroll = false
	elif event is InputEventScreenDrag and _dragging_enemy_scroll:
		_drag_enemy_scroll((event as InputEventScreenDrag).position.y)

func _drag_enemy_scroll(current_y: float) -> void:
	var delta_y: float = current_y - _enemy_drag_start_y
	if absf(delta_y) > DRAG_THRESHOLD:
		_enemy_drag_moved = true
	if _enemy_drag_moved:
		_enemy_scroll.scroll_vertical = max(0, _enemy_drag_start_scroll - int(delta_y))
		accept_event()

func _on_back_pressed() -> void:
	get_tree().call_deferred("change_scene_to_file", "res://scenes/LevelSelect.tscn")

func _on_start_pressed() -> void:
	GameManager.equipped_skills = _loadout.duplicate()
	get_tree().call_deferred("change_scene_to_file", "res://scenes/Battle.tscn")

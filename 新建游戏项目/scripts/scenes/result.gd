extends Control

const MENU_BG: Texture2D = preload("res://assets/ui/menu/menu_bg_village.png")
const LOGO_TEXTURE: Texture2D = preload("res://assets/ui/menu/logo_village_defense.png")
const BUTTON_NORMAL: Texture2D = preload("res://assets/ui/buttons/button_menu_normal_cropped.png")
const BUTTON_HOVER: Texture2D = preload("res://assets/ui/buttons/button_menu_hover_cropped.png")
const BUTTON_PRESSED: Texture2D = preload("res://assets/ui/buttons/button_menu_pressed_cropped.png")

var _result_data: Dictionary = {}
var _defeat_panel: PanelContainer
var _defeat_summary: Label
var _defeat_tip: Label

func _ready() -> void:
	_result_data = GameManager.last_result
	_play_result_bgm()
	_setup_ui()
	_update_display()

func set_result_data(data: Dictionary) -> void:
	_result_data = data
	_play_result_bgm()
	_update_display()

func _play_result_bgm() -> void:
	if not AudioManager:
		return
	AudioManager.play_bgm("victory" if _result_data.get("won", false) else "defeat", true)

func _setup_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg: TextureRect = TextureRect.new()
	bg.texture = MENU_BG
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.28)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var center: VBoxContainer = VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -360
	center.offset_top = -315
	center.offset_right = 360
	center.offset_bottom = 315
	center.add_theme_constant_override("separation", 8)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(center)

	var logo: TextureRect = TextureRect.new()
	logo.texture = LOGO_TEXTURE
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(350, 160)
	center.add_child(logo)

	var title: Label = Label.new()
	title.name = "ResultTitle"
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_shadow_color", Color(0.18, 0.08, 0.02, 0.95))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)

	var stats: Label = Label.new()
	stats.name = "StatsLabel"
	stats.add_theme_font_size_override("font_size", 24)
	stats.add_theme_color_override("font_color", Color(1.0, 0.9, 0.48))
	stats.add_theme_color_override("font_shadow_color", Color(0.2, 0.08, 0.02, 0.95))
	stats.add_theme_constant_override("shadow_offset_x", 2)
	stats.add_theme_constant_override("shadow_offset_y", 2)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(stats)

	_defeat_panel = PanelContainer.new()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#352014ed")
	panel_style.border_color = Color("#d49a49")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.set_content_margin_all(14)
	_defeat_panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(_defeat_panel)

	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 6)
	_defeat_panel.add_child(details)

	_defeat_summary = Label.new()
	_defeat_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_summary.add_theme_font_size_override("font_size", 24)
	_defeat_summary.add_theme_color_override("font_color", Color("#ffcd64"))
	details.add_child(_defeat_summary)

	_defeat_tip = Label.new()
	_defeat_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_defeat_tip.add_theme_font_size_override("font_size", 25)
	_defeat_tip.add_theme_color_override("font_color", Color("#fff4dc"))
	details.add_child(_defeat_tip)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	center.add_child(spacer)

	var btn_vbox: VBoxContainer = VBoxContainer.new()
	btn_vbox.add_theme_constant_override("separation", 10)
	btn_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(btn_vbox)

	var next_btn: Button = Button.new()
	next_btn.name = "NextBtn"
	next_btn.text = "下一关"
	_apply_result_button_style(next_btn)
	next_btn.pressed.connect(_on_next)
	btn_vbox.add_child(next_btn)

	var restart_btn: Button = Button.new()
	restart_btn.text = "重新开始"
	_apply_result_button_style(restart_btn)
	restart_btn.pressed.connect(_on_restart)
	btn_vbox.add_child(restart_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "返回关卡"
	_apply_result_button_style(menu_btn)
	menu_btn.pressed.connect(_on_level_select)
	btn_vbox.add_child(menu_btn)

func _apply_result_button_style(button: Button) -> void:
	button.custom_minimum_size = Vector2(228, 68)
	_apply_menu_button_style(button, 23)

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
	_add_button_texture_background(button)

func _add_button_texture_background(button: Button) -> void:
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

func _update_display() -> void:
	var won: bool = _result_data.get("won", false)
	var challenge: bool = _result_data.get("mode", GameManager.Mode.NORMAL) != GameManager.Mode.NORMAL
	var show_review := not won and _result_data.has("wave_number")
	var endless: bool = _result_data.get("mode") == GameManager.Mode.ENDLESS
	var kills: int = _result_data.get("kill_count", 0)
	var gold: int = _result_data.get("gold_earned", 0)
	var level_id: int = _result_data.get("level_id", 1)

	var title: Label = get_node_or_null("ResultTitle") as Label
	if not title:
		title = _find_child_recursive(self, "ResultTitle") as Label
	if title:
		if endless:
			title.text = "无尽模式  ·  守住 %d 波" % maxi(0, _result_data.wave_number - 1)
			title.add_theme_color_override("font_color", Color("#ffda73"))
		elif won:
			title.text = "%s  ·  挑战成功" % _result_data.mode_name if challenge else "胜利！"
			title.add_theme_color_override("font_color", Color(1.0, 0.9, 0.36))
		else:
			title.text = "第 %d / %d 波防守失败" % [_result_data.wave_number, _result_data.total_waves] if show_review else "失败"
			if challenge:
				title.text = "%s  ·  %s" % [_result_data.mode_name, title.text]
			title.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32))

	var stats: Label = _find_child_recursive(self, "StatsLabel") as Label
	if stats:
		if endless:
			stats.text = "第 %d 波失守     击杀 %d 只     获得金币 %d" % [_result_data.wave_number, kills, gold]
		elif show_review:
			stats.text = "漏怪 %d 只     击杀 %d 只     获得金币 %d" % [_result_data.leak_count, kills, gold]
		else:
			stats.text = "击杀数量: %d\n获得金币: %d" % [kills, gold]

	_defeat_panel.visible = show_review
	if endless:
		var formation := PackedStringArray()
		var lineup: Dictionary = _result_data.get("lineup", {})
		for type in lineup:
			formation.append("%s ×%d" % [type, lineup[type]])
		_defeat_summary.text = "最终阵容"
		_defeat_tip.text = "未建造防御塔" if formation.is_empty() else "    ".join(formation)
	elif show_review:
		var monster := GameManager.get_monster_data(_result_data.leak_type)
		var boss_leaks: int = _result_data.boss_leaks
		var gold_left: int = _result_data.gold_left
		_defeat_summary.text = "漏怪最多的是%s" % monster.monster_name
		if boss_leaks > 0:
			_defeat_summary.text += "   ·   漏过首领 %d 只" % boss_leaks
		_defeat_summary.text += "   ·   剩余金币 %d" % gold_left
		if _result_data.get("mode") == GameManager.Mode.FLAWLESS:
			_defeat_tip.text = "无伤挑战不能漏怪，留一个技能拦住最后冲向村庄的敌人。"
		elif _result_data.get("mode") == GameManager.Mode.SINGLE_TYPE:
			_defeat_tip.text = "开战前可全额拆掉所有塔，换一种塔试试。三级塔可以选择进化方向。"
		elif _result_data.get("mode") == GameManager.Mode.LIMITED:
			_defeat_tip.text = "塔位有限，优先守住弯道和交汇处，集中金币让三级塔进化。"
		elif boss_leaks > 0:
			_defeat_tip.text = "首领进村扣双倍生命。让冰冻塔和箭塔覆盖同一段路。"
		elif monster.move_speed >= 125.0:
			var ice_cost := GameManager.get_tower_data("ice").cost
			if gold_left >= ice_cost:
				_defeat_tip.text = "下次用 %d 金币在弯道建冰冻塔，给箭塔争取时间。" % ice_cost
			else:
				_defeat_tip.text = "在箭塔射程内用冰冻塔减速，拦住跑得快的敌人。"
		elif monster.max_health >= 120:
			_defeat_tip.text = "敌人血厚，优先升级能覆盖两段路的箭塔。"
		else:
			_defeat_tip.text = "在弯道用冰冻塔减速，再用炮塔同时打击多个敌人。"

	var next_btn: Button = _find_child_recursive(self, "NextBtn") as Button
	if next_btn:
		var max_level: int = GameManager.level_datas.size()
		next_btn.visible = won and level_id < max_level

func _find_child_recursive(node: Node, name: String) -> Node:
	if node.name == name:
		return node
	for child in node.get_children():
		var found: Node = _find_child_recursive(child, name)
		if found:
			return found
	return null

func _on_restart() -> void:
	GameManager.current_level_id = _result_data.get("level_id", 1)
	GameManager.mode = _result_data.get("mode", GameManager.Mode.NORMAL)
	get_tree().call_deferred("change_scene_to_file", "res://scenes/Battle.tscn")

func _on_level_select() -> void:
	get_tree().call_deferred("change_scene_to_file", "res://scenes/LevelSelect.tscn")

func _on_next() -> void:
	var next_id: int = _result_data.get("level_id", 1) + 1
	var max_level: int = GameManager.level_datas.size()
	if next_id <= max_level:
		GameManager.current_level_id = next_id
		get_tree().call_deferred("change_scene_to_file", "res://scenes/LevelPreview.tscn")

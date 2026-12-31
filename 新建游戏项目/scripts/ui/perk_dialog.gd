extends ColorRect

signal picked(id: String)

const SKILL_BAR := preload("res://scripts/ui/skill_bar.gd")
const OPTIONS := {
	"power": ["火力强化", "所有防御塔", "攻击伤害 +15%", "e28147", "res://assets/effects/projectiles/cannon_projectile.png"],
	"haste": ["快速装填", "所有防御塔", "攻击速度 +12%", "ed9663", 0],
	"hunt": ["首领猎手", "对首领造成的伤害", "提高 30%", "f79841", "res://assets/monsters/tiger/tiger_icon.png"],
	"bounty": ["村庄经济", "击杀敌人获得的金币", "增加 20%", "f5c054", "res://assets/ui/icons/icon_gold.png"],
	"tactics": ["战术大师", "两项出战技能", "冷却时间 -25%", "67dfb5", 2],
	"split": ["分裂箭", "箭塔每次射击", "额外攻击 1 个目标", "a0df78", "res://assets/towers/tower_lv2_transparent.png"],
	"burst": ["连锁爆炸", "炮弹击杀时再爆炸一次", "造成 50% 的炮击伤害", "ff9650", "res://assets/towers/cannon_tower_lv2_transparent.png"],
	"shatter": ["冰霜碎裂", "减速或冻结的敌人阵亡", "对周围造成 35 点伤害", "7de7ff", "res://assets/towers/ice_tower_lv2.png_transparent.png"],
	"conduction": ["超导闪电", "雷电塔每次跳跃", "伤害不再衰减", "cf99ff", "res://assets/towers/lightning_tower_lv2.png"],
}
const SPECIAL := {"arrow": "split", "cannon": "burst", "ice": "shatter", "lightning": "conduction"}

var _title: Label
var _cards: HBoxContainer
var _history: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color("#120c09d9")
	var stack := VBoxContainer.new()
	stack.set_anchors_preset(PRESET_CENTER)
	stack.offset_left = -540
	stack.offset_right = 540
	stack.offset_top = -310
	stack.offset_bottom = 310
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 14)
	add_child(stack)
	_title = _label(stack, 26, "#e8c297")
	_label(stack, 42, "#ffe390").text = "选择一项强化"
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 24)
	stack.add_child(_cards)
	_history = _label(stack, 21, "#ffebc2")
	_history.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hide()

func _label(parent: Control, font_size: int, tint: String) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(tint))
	parent.add_child(label)
	return label

func show_choices(wave: int, towers: Array) -> void:
	var pool := ["power", "haste", "hunt"]
	if GameManager.perks.get("bounty", 0) < 3:
		pool.append("bounty")
	if not GameManager.perks.has("tactics"):
		pool.append("tactics")
	var specific := []
	for tower in towers:
		var id: String = SPECIAL[tower.tower_type]
		if not GameManager.perks.has(id) and id not in specific:
			specific.append(id)
	pool.shuffle()
	specific.shuffle()
	var choices := pool.slice(0, 3)
	if not specific.is_empty():
		choices[0] = specific[0]
		choices.shuffle()
	_title.text = "已守住第 %d 波" % wave
	_history.text = "强化仅在本局生效" if GameManager.perks.is_empty() else summary()
	for card in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()
	for id in choices:
		var card := Button.new()
		card.name = id
		card.custom_minimum_size = Vector2(320, 342)
		card.focus_mode = FOCUS_NONE
		var tint := Color(OPTIONS[id][3])
		for state in ["normal", "hover", "pressed"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#2b1c15").lerp(tint, 0.05 if state == "normal" else 0.24)
			style.border_color = tint if state == "normal" else Color("#fff1ac")
			style.set_border_width_all(3)
			style.set_corner_radius_all(18)
			card.add_theme_stylebox_override(state, style)
		card.draw.connect(_draw_card.bind(card, id))
		card.pressed.connect(_pick.bind(id))
		_cards.add_child(card)
	show()

func _draw_card(card: Button, id: String) -> void:
	var data: Array = OPTIONS[id]
	var tint := Color(data[3])
	var center := Vector2(160, 83)
	var font := card.get_theme_font("font")
	card.draw_circle(center, 63, Color(tint, 0.12), true, -1, true)
	card.draw_arc(center, 63, 0, TAU, 48, Color(tint, 0.55), 2.0, true)
	if data[4] is int:
		SKILL_BAR.draw_icon(card, data[4], center, 44)
	else:
		var icon: Texture2D = load(data[4])
		var size := icon.get_size()
		var extent := 194.0 if id == "bounty" or id == "power" else 100.0
		size *= extent / maxf(size.x, size.y)
		card.draw_texture_rect(icon, Rect2(center - size / 2.0, size), false)
	card.draw_string(font, Vector2(0, 185), data[0], HORIZONTAL_ALIGNMENT_CENTER, 320, 30, tint)
	card.draw_string(font, Vector2(0, 226), data[1], HORIZONTAL_ALIGNMENT_CENTER, 320, 21, Color("#fff4df"))
	card.draw_string(font, Vector2(0, 257), data[2], HORIZONTAL_ALIGNMENT_CENTER, 320, 22, Color("#fff4df"))
	card.draw_line(Vector2(48, 279), Vector2(272, 279), Color(tint, 0.42), 2)
	var rank: int = GameManager.perks.get(id, 0)
	var action := "选择强化" if rank == 0 else "提升至 %d 级" % (rank + 1)
	card.draw_string(font, Vector2(0, 318), action, HORIZONTAL_ALIGNMENT_CENTER, 320, 22, Color("#ffdb79"))

func _pick(id: String) -> void:
	if not visible:
		return
	hide()
	GameManager.perks[id] = GameManager.perks.get(id, 0) + 1
	AudioManager.play_sfx("upgrade")
	picked.emit(id)

static func summary() -> String:
	var names := PackedStringArray()
	for id in GameManager.perks:
		var rank := GameManager.perks[id]
		names.append(OPTIONS[id][0] + ("×%d" % rank if rank > 1 else ""))
	return "本局强化    " + "  ·  ".join(names)

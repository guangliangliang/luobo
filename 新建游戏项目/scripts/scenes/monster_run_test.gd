extends Node2D

const BACKGROUND_TEXTURE: Texture2D = preload("res://assets/maps/background/grass_bg.png")
const MONSTER_SCRIPT: GDScript = preload("res://scripts/monsters/monster_base.gd")

const MONSTER_DATA_PATHS: Array[String] = [
	"res://resources/monsters/thief.tres",
	"res://resources/monsters/robber.tres",
	"res://resources/monsters/wild_wolf.tres",
	"res://resources/monsters/boar.tres",
	"res://resources/monsters/mountain_bandit.tres",
	"res://resources/monsters/shield_bandit.tres",
	"res://resources/monsters/tiger.tres",
	"res://resources/monsters/brown_bear.tres",
	"res://resources/monsters/black_bear.tres",
	"res://resources/monsters/bandit_leader.tres",
]

const TRACK_LEFT := 220.0
const TRACK_RIGHT_MARGIN := 84.0
const LANE_TOP := 122.0
const LANE_GAP := 56.0
const SPRITE_PREVIEW_SCALE := 1.32
const RUN_SPEED_MULTIPLIER := 2.35

var _runners: Array[Dictionary] = []
var _elapsed := 0.0
var _viewport_size := Vector2(1280, 720)

func _ready() -> void:
	_viewport_size = get_viewport_rect().size
	_create_preview_scene()
	set_process(true)

func _process(delta: float) -> void:
	_elapsed += delta
	var track_width: float = maxf(1.0, _viewport_size.x - TRACK_RIGHT_MARGIN - TRACK_LEFT)
	for runner: Dictionary in _runners:
		var sprite := runner["sprite"] as AnimatedSprite2D
		if not sprite:
			continue
		var distance: float = fposmod(_elapsed * float(runner["speed"]) + float(runner["offset"]), track_width)
		sprite.position.x = TRACK_LEFT + distance

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, _viewport_size), Color(0.10, 0.17, 0.13, 0.72))
	for i in range(MONSTER_DATA_PATHS.size()):
		var y: float = LANE_TOP + float(i) * LANE_GAP
		var row_rect := Rect2(16, y - 25, _viewport_size.x - 32, 48)
		var row_color := Color(0.18, 0.25, 0.17, 0.52) if i % 2 == 0 else Color(0.12, 0.18, 0.14, 0.52)
		draw_rect(row_rect, row_color)
		draw_line(Vector2(TRACK_LEFT, y + 13), Vector2(_viewport_size.x - TRACK_RIGHT_MARGIN, y + 13), Color(0.74, 0.61, 0.39, 0.45), 3.0)
		draw_line(Vector2(TRACK_LEFT, y + 17), Vector2(_viewport_size.x - TRACK_RIGHT_MARGIN, y + 17), Color(0.09, 0.06, 0.03, 0.22), 2.0)

func _create_preview_scene() -> void:
	_create_background()
	_create_header()
	_create_lanes()
	queue_redraw()

func _create_background() -> void:
	var bg := Sprite2D.new()
	bg.texture = BACKGROUND_TEXTURE
	bg.centered = true
	bg.position = _viewport_size * 0.5
	var scale_factor: float = maxf(_viewport_size.x / BACKGROUND_TEXTURE.get_width(), _viewport_size.y / BACKGROUND_TEXTURE.get_height())
	bg.scale = Vector2.ONE * scale_factor
	bg.modulate = Color(0.45, 0.55, 0.44, 1.0)
	bg.z_index = -20
	add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.05, 0.03, 0.38)
	shade.size = _viewport_size
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.z_index = -10
	add_child(shade)

func _create_header() -> void:
	var title := _make_label("Monster Run Test", 30, Color(1.0, 0.91, 0.58))
	title.position = Vector2(24, 18)
	title.size = Vector2(500, 44)
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.01, 0.95))
	title.add_theme_constant_override("outline_size", 3)
	add_child(title)

	var hint := _make_label("Run this scene directly to compare every walk cycle. ESC returns to the menu.", 16, Color(0.90, 0.84, 0.68))
	hint.position = Vector2(26, 62)
	hint.size = Vector2(760, 26)
	add_child(hint)

	var back_button := Button.new()
	back_button.text = "Back"
	back_button.position = Vector2(_viewport_size.x - 120, 22)
	back_button.size = Vector2(86, 42)
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.pressed.connect(_on_back_pressed)
	add_child(back_button)

func _create_lanes() -> void:
	var track_width: float = maxf(1.0, _viewport_size.x - TRACK_RIGHT_MARGIN - TRACK_LEFT)
	for i in range(MONSTER_DATA_PATHS.size()):
		var data := load(MONSTER_DATA_PATHS[i]) as MonsterData
		if not data:
			continue
		var y: float = LANE_TOP + float(i) * LANE_GAP
		_create_lane_label(data, y)
		_create_runner(data, y, track_width, i)

func _create_lane_label(data: MonsterData, y: float) -> void:
	var label := _make_label("%s  speed %.0f" % [data.monster_type, data.move_speed], 16, Color(0.96, 0.87, 0.62))
	label.position = Vector2(28, y - 20)
	label.size = Vector2(180, 34)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)

func _create_runner(data: MonsterData, y: float, track_width: float, index: int) -> void:
	var sprite := AnimatedSprite2D.new()
	var frames: SpriteFrames = MONSTER_SCRIPT._get_walk_frames(data.monster_type)
	sprite.sprite_frames = frames
	sprite.animation = "walk"
	sprite.position = Vector2(TRACK_LEFT, y)
	sprite.z_index = 5
	_apply_preview_scale(sprite, data, frames)
	add_child(sprite)
	sprite.play("walk")

	_runners.append({
		"sprite": sprite,
		"speed": maxf(90.0, data.move_speed * RUN_SPEED_MULTIPLIER),
		"offset": float(index) * track_width * 0.11,
	})

func _apply_preview_scale(sprite: AnimatedSprite2D, data: MonsterData, frames: SpriteFrames) -> void:
	if frames.get_frame_count("walk") <= 0:
		return
	var first_frame: Texture2D = frames.get_frame_texture("walk", 0)
	var visible_size: float = MONSTER_SCRIPT._get_visible_frame_max_size(data.monster_type, first_frame)
	var target_size: float = MONSTER_SCRIPT._get_sprite_target_size(data.monster_type) * SPRITE_PREVIEW_SCALE
	sprite.scale = Vector2.ONE * (target_size / maxf(1.0, visible_size))

func _make_label(text: String, font_size: int, font_color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label

func _on_back_pressed() -> void:
	get_tree().call_deferred("change_scene_to_file", "res://scenes/MainMenu.tscn")

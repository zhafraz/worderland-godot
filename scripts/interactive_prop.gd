extends StaticBody2D
class_name InteractiveProp

## Reusable interactive vocabulary prop with Y-Sort base alignment, proximity highlight, click/action trigger, and status badge.

signal player_proximity_changed(prop: InteractiveProp, in_range: bool)
signal interacted(prop: InteractiveProp)

const DEFAULT_FEET_Y_OFFSET: float = 63.5
const ICON_STAR_PATH: String = "res://assets/icons/bintang_1.png"
const ICON_CHECK_PATH: String = "res://assets/icons/centang_hijau.png"
const STAR_DISPLAY_SIZE: float = 54.0
const CHECK_DISPLAY_SIZE: float = 28.0

@export var word_id: String = ""
@export var sprite_scale: Vector2 = Vector2.ONE
@export var y_sort_feet_offset: float = DEFAULT_FEET_Y_OFFSET
@export var has_collision: bool = true
@export var collision_size: Vector2 = Vector2.ZERO
@export var interaction_padding: float = 36.0
@export var interaction_offset_y: float = 0.0
@export var require_proximity_for_click: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collision: CollisionShape2D = $CollisionShape2D
@onready var interact_area: Area2D = $InteractArea
@onready var interact_collision: CollisionShape2D = $InteractArea/CollisionShape2D
@onready var status_badge: Sprite2D = $StatusBadge
@onready var prompt_label: Label = $PromptLabel

var _game_manager: Node = null
var _player_in_range: bool = false
var _is_hovered: bool = false
var _highlight_tween: Tween = null
var _badge_base_y: float = 0.0
var _bob_time: float = 0.0
var _star_texture: Texture2D = null
var _check_texture: Texture2D = null


func _ready() -> void:
	_game_manager = get_node_or_null("/root/GameManager")
	_load_status_textures()
	_setup_visual_and_shapes()
	_connect_signals()
	_refresh_status()


func _load_status_textures() -> void:
	if ResourceLoader.exists(ICON_STAR_PATH):
		_star_texture = ResourceLoader.load(ICON_STAR_PATH) as Texture2D
	if ResourceLoader.exists(ICON_CHECK_PATH):
		_check_texture = ResourceLoader.load(ICON_CHECK_PATH) as Texture2D


func _process(delta: float) -> void:
	if status_badge != null and not _is_solved():
		_bob_time += delta * 3.0
		status_badge.position.y = _badge_base_y + sin(_bob_time) * 3.5


func _setup_visual_and_shapes() -> void:
	var tex: Texture2D = null
	if _game_manager != null and _game_manager.has_method("get_prop_texture"):
		tex = _game_manager.call("get_prop_texture", word_id) as Texture2D

	var tex_size: Vector2 = Vector2(180.0, 180.0)
	if tex != null:
		sprite.texture = tex
		tex_size = tex.get_size()

	sprite.scale = sprite_scale
	var scaled_size: Vector2 = tex_size * sprite_scale

	# Align bottom of sprite with Mahira's Y-Sort feet baseline so depth sorting is natural.
	sprite.position = Vector2(0.0, y_sort_feet_offset - scaled_size.y * 0.5)

	# Bottom-half collision box for natural walk-behind / walk-in-front Y-Sort feel.
	if has_collision:
		var col_w: float = collision_size.x if collision_size.x > 0.0 else maxf(scaled_size.x * 0.78, 28.0)
		var col_h: float = collision_size.y if collision_size.y > 0.0 else maxf(scaled_size.y * 0.34, 20.0)
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = Vector2(col_w, col_h)
		body_collision.shape = rect_shape
		body_collision.position = Vector2(0.0, y_sort_feet_offset - col_h * 0.5)
		body_collision.disabled = false
	else:
		body_collision.disabled = true

	# Proximity & click area covers the full prop plus comfortable approach margin.
	var area_shape := RectangleShape2D.new()
	area_shape.size = Vector2(
		scaled_size.x + interaction_padding * 2.0,
		scaled_size.y + interaction_padding * 2.0 + absf(interaction_offset_y)
	)
	interact_collision.shape = area_shape
	interact_collision.position = sprite.position + Vector2(0.0, interaction_offset_y * 0.5)

	# Position status badge at top-right corner of the sprite.
	_badge_base_y = sprite.position.y - scaled_size.y * 0.42
	status_badge.position = Vector2(scaled_size.x * 0.40, _badge_base_y)

	# Prompt label tucked neatly below the base.
	if prompt_label != null:
		prompt_label.position = Vector2(-55.0, y_sort_feet_offset + 6.0)
		prompt_label.visible = false


func _connect_signals() -> void:
	interact_area.body_entered.connect(_on_interact_area_body_entered)
	interact_area.body_exited.connect(_on_interact_area_body_exited)
	interact_area.input_event.connect(_on_interact_area_input_event)
	interact_area.mouse_entered.connect(_on_mouse_entered)
	interact_area.mouse_exited.connect(_on_mouse_exited)

	if _game_manager != null:
		if _game_manager.has_signal("word_unlocked"):
			_game_manager.connect("word_unlocked", _on_word_unlocked)
		if _game_manager.has_signal("progress_reset"):
			_game_manager.connect("progress_reset", _on_progress_reset)
		if _game_manager.has_signal("popup_state_changed"):
			_game_manager.connect("popup_state_changed", _on_popup_state_changed)


func _on_interact_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		if _is_solved():
			return
		_player_in_range = true
		_update_highlight()
		player_proximity_changed.emit(self, true)


func _on_interact_area_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = false
		_update_highlight()
		player_proximity_changed.emit(self, false)


func _on_interact_area_input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if _is_solved():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if require_proximity_for_click and not _player_in_range:
				return
			trigger_interaction()


func _on_mouse_entered() -> void:
	if _is_solved():
		return
	_is_hovered = true
	_update_highlight()


func _on_mouse_exited() -> void:
	_is_hovered = false
	_update_highlight()


func _on_word_unlocked(unlocked_id: String) -> void:
	if unlocked_id == word_id:
		_refresh_status()


func _on_progress_reset() -> void:
	_refresh_status()


func _on_popup_state_changed(_is_open: bool) -> void:
	_update_highlight()


func _is_solved() -> bool:
	if _game_manager != null and _game_manager.has_method("is_word_unlocked"):
		return bool(_game_manager.call("is_word_unlocked", word_id))
	return false


func _refresh_status() -> void:
	var solved: bool = _is_solved()
	if interact_area != null:
		interact_area.input_pickable = not solved
	if solved:
		_player_in_range = false
		_is_hovered = false
	_update_highlight()

	if status_badge == null:
		return
	var target_tex: Texture2D = _check_texture if solved else _star_texture
	if target_tex != null:
		status_badge.texture = target_tex
		var tex_max: float = maxf(target_tex.get_size().x, target_tex.get_size().y)
		var target_px: float = CHECK_DISPLAY_SIZE if solved else STAR_DISPLAY_SIZE
		var s: float = target_px / maxf(tex_max, 1.0)
		status_badge.scale = Vector2(s, s)
	if solved:
		status_badge.position.y = _badge_base_y


func _update_highlight() -> void:
	var solved: bool = _is_solved()
	var active: bool = (not solved) and (_player_in_range or _is_hovered)
	if prompt_label != null:
		prompt_label.visible = (not solved) and _player_in_range and not (_game_manager != null and bool(_game_manager.get("is_popup_open")))

	if _highlight_tween != null and _highlight_tween.is_valid():
		_highlight_tween.kill()

	var target_scale: Vector2 = sprite_scale * (1.06 if active else 1.0)
	var target_modulate: Color = Color(1.1, 1.07, 0.98, 1.0) if active else Color.WHITE

	_highlight_tween = create_tween()
	_highlight_tween.set_parallel(true)
	_highlight_tween.tween_property(sprite, "scale", target_scale, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_highlight_tween.tween_property(sprite, "modulate", target_modulate, 0.14)


func is_player_in_range() -> bool:
	return _player_in_range and not _is_solved()


func interact() -> void:
	trigger_interaction()


func trigger_interaction() -> void:
	if _is_solved():
		return
	if _game_manager != null and bool(_game_manager.get("is_popup_open")):
		return
	if word_id.is_empty():
		return
	interacted.emit(self)
	if _game_manager != null and _game_manager.has_method("request_quiz"):
		_game_manager.call("request_quiz", word_id)

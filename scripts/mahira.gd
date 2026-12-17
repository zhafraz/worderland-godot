extends CharacterBody2D

@export var speed: float = 170.0

@export_group("Kalibrasi Idle")
@export var idle_scale_multiplier: float = 1.0
@export var idle_offset: Vector2 = Vector2.ZERO

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var base_scale: Vector2 = Vector2.ONE
var base_offset: Vector2 = Vector2.ZERO
var last_anim: String = "walk_down"
var virtual_dir: Vector2 = Vector2.ZERO
var _game_manager: Node = null

func _ready() -> void:
	add_to_group("player")
	_game_manager = get_node_or_null("/root/GameManager")
	base_scale = anim.scale
	base_offset = anim.offset
	_play_idle()

func set_virtual_direction(dir: Vector2) -> void:
	virtual_dir = dir.limit_length(1.0)

func _physics_process(_delta: float) -> void:
	if _game_manager != null and bool(_game_manager.get("is_popup_open")):
		velocity = Vector2.ZERO
		_play_idle()
		return

	var dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dpad_dir: Vector2 = virtual_dir
	if dpad_dir == Vector2.ZERO and _game_manager != null:
		var gm_dir: Variant = _game_manager.get("virtual_move_dir")
		if gm_dir is Vector2:
			dpad_dir = gm_dir
	if dpad_dir != Vector2.ZERO:
		dir = (dir + dpad_dir).limit_length(1.0)

	velocity = dir * speed
	move_and_slide()

	if dir == Vector2.ZERO:
		_play_idle()
	else:
		_play_walk(dir)

func _play_walk(dir: Vector2) -> void:
	anim.scale = base_scale
	anim.offset = base_offset

	if abs(dir.x) >= abs(dir.y):
		last_anim = "walk_right" if dir.x > 0 else "walk_left"
	elif dir.y > 0:
		last_anim = "walk_down"
	else:
		last_anim = "walk_up"

	if anim.sprite_frames and anim.sprite_frames.has_animation(last_anim):
		anim.play(last_anim)

func _play_idle() -> void:
	anim.scale = base_scale * idle_scale_multiplier
	anim.offset = base_offset + idle_offset

	if not anim.sprite_frames:
		return

	var dir_idle := last_anim.replace("walk_", "idle_")
	if anim.sprite_frames.has_animation(dir_idle):
		anim.play(dir_idle)
	elif anim.sprite_frames.has_animation("idle_down"):
		anim.play("idle_down")
	else:
		anim.stop()
		anim.frame = 0

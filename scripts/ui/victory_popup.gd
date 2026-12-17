extends Control

## Festive victory modal shown after collecting all 12 vocabulary stars and closing the final quiz.

signal kamusku_requested()
signal popup_closed()

const HOUSE_WORLD_SCENE: String = "res://scenes/HouseWorld.tscn"
const MAIN_MENU_SCENE: String = "res://scenes/MainMenu.tscn"
const FALLBACK_PROUD_PORTRAIT: String = "res://assets/portraits/04_bangga_sukses.png"
const STAR_RATING_PATHS: Dictionary = {
	1: "res://assets/icons/bintang_1.png",
	2: "res://assets/icons/bintang_2.png",
	3: "res://assets/icons/bintang_3.png",
}

@onready var card_root: Control = $CenterContainer/CardRoot
@onready var btn_close: TextureButton = $CenterContainer/CardRoot/BtnClose
@onready var stars_wrapper: Control = $CenterContainer/CardRoot/ContentMargin/MainVBox/StarsWrapper
@onready var stars_texture: TextureRect = $CenterContainer/CardRoot/ContentMargin/MainVBox/StarsWrapper/StarsTexture
@onready var portrait_rect: TextureRect = $CenterContainer/CardRoot/ContentMargin/MainVBox/PortraitCircle/PortraitRect
@onready var score_label: Label = $CenterContainer/CardRoot/ContentMargin/MainVBox/ScoreBadge/MarginContainer/HBoxContainer/ScoreLabel
@onready var subtitle_label: Label = $CenterContainer/CardRoot/ContentMargin/MainVBox/SubtitleLabel
@onready var btn_play_again: Button = $CenterContainer/CardRoot/ContentMargin/MainVBox/ButtonsRow/BtnPlayAgain
@onready var btn_kamusku: Button = $CenterContainer/CardRoot/ContentMargin/MainVBox/ButtonsRow/BtnKamusku
@onready var btn_main_menu: Button = $CenterContainer/CardRoot/ContentMargin/MainVBox/ButtonsRow/BtnMainMenu
@onready var confetti: CPUParticles2D = $ConfettiParticles

var _game_manager: Node = null
var _tween: Tween = null
var _stars_tween: Tween = null
var _button_tweens: Dictionary = {}


func _ready() -> void:
	_game_manager = get_node_or_null("/root/GameManager")
	visible = false
	confetti.emitting = false
	_load_portrait()
	_setup_buttons()

	card_root.resized.connect(func() -> void: card_root.pivot_offset = card_root.size * 0.5)
	stars_wrapper.resized.connect(func() -> void: stars_wrapper.pivot_offset = stars_wrapper.size * 0.5)


func _setup_buttons() -> void:
	btn_close.pressed.connect(close_popup)
	btn_play_again.pressed.connect(_on_play_again_pressed)
	btn_kamusku.pressed.connect(_on_kamusku_pressed)
	btn_main_menu.pressed.connect(_on_main_menu_pressed)

	btn_close.pivot_offset = btn_close.size * 0.5
	btn_close.mouse_entered.connect(_animate_control_scale.bind(btn_close, Vector2(1.08, 1.08), 0.1))
	btn_close.mouse_exited.connect(_animate_control_scale.bind(btn_close, Vector2.ONE, 0.1))

	for btn: Button in [btn_play_again, btn_kamusku, btn_main_menu]:
		btn.pivot_offset = btn.size * 0.5
		btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
		btn.mouse_entered.connect(_animate_control_scale.bind(btn, Vector2(1.05, 1.05), 0.12))
		btn.mouse_exited.connect(_animate_control_scale.bind(btn, Vector2.ONE, 0.12))
		btn.button_down.connect(_animate_control_scale.bind(btn, Vector2(0.95, 0.95), 0.08))
		btn.button_up.connect(func() -> void:
			_animate_control_scale(btn, Vector2(1.05, 1.05) if btn.is_hovered() else Vector2.ONE, 0.1)
		)


func _animate_control_scale(ctrl: Control, target_scale: Vector2, duration: float) -> void:
	if _button_tweens.has(ctrl):
		var old_tw: Tween = _button_tweens[ctrl] as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", target_scale, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_button_tweens[ctrl] = tw


func _load_portrait() -> void:
	var tex: Texture2D = null
	if _game_manager != null and _game_manager.has_method("get_portrait_texture"):
		tex = _game_manager.call("get_portrait_texture", "proud") as Texture2D
	if tex == null and ResourceLoader.exists(FALLBACK_PROUD_PORTRAIT):
		tex = ResourceLoader.load(FALLBACK_PROUD_PORTRAIT) as Texture2D
	if tex != null:
		portrait_rect.texture = tex


func open_popup() -> void:
	if _game_manager == null:
		_game_manager = get_node_or_null("/root/GameManager")
	if _game_manager != null:
		var score: int = int(_game_manager.call("get_score"))
		var total: int = int(_game_manager.call("get_total_words"))
		var wrongs: int = int(_game_manager.get("wrong_count"))
		var stars: int = int(_game_manager.call("calculate_star_rating")) if _game_manager.has_method("calculate_star_rating") else 3

		var star_path: String = str(STAR_RATING_PATHS.get(stars, STAR_RATING_PATHS[3]))
		if ResourceLoader.exists(star_path):
			stars_texture.texture = ResourceLoader.load(star_path) as Texture2D

		score_label.text = "%d / %d Bintang Terkumpul • Salah: %d" % [score, total, wrongs]
		if stars >= 3:
			subtitle_label.text = "Luar biasa! Kamu menguasai semua kosa kata dengan sangat teliti!"
		else:
			subtitle_label.text = "Hebat! Coba lagi dengan lebih sedikit salah untuk meraih 3 Bintang!"

		if _game_manager.has_method("set_popup_open"):
			_game_manager.call("set_popup_open", true)
		if _game_manager.has_method("play_sfx_victory"):
			_game_manager.call("play_sfx_victory")
		elif _game_manager.has_method("play_sfx"):
			_game_manager.call("play_sfx", "victory")

	visible = true
	card_root.pivot_offset = card_root.size * 0.5
	card_root.scale = Vector2(0.86, 0.86)
	modulate = Color(1, 1, 1, 0)

	stars_wrapper.pivot_offset = stars_wrapper.size * 0.5
	stars_wrapper.scale = Vector2(0.35, 0.35)

	confetti.restart()
	confetti.emitting = true

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "modulate", Color.WHITE, 0.22)
	_tween.tween_property(card_root, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if _stars_tween != null and _stars_tween.is_valid():
		_stars_tween.kill()
	_stars_tween = create_tween()
	_stars_tween.tween_interval(0.1)
	_stars_tween.tween_property(stars_wrapper, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_play_again_pressed() -> void:
	if _game_manager != null:
		if _game_manager.has_method("play_sfx"):
			_game_manager.call("play_sfx", "click")
		if _game_manager.has_method("reset_progress"):
			_game_manager.call("reset_progress")
	confetti.emitting = false
	visible = false
	if ResourceLoader.exists(HOUSE_WORLD_SCENE):
		get_tree().change_scene_to_file(HOUSE_WORLD_SCENE)


func _on_kamusku_pressed() -> void:
	if _game_manager != null and _game_manager.has_method("play_sfx"):
		_game_manager.call("play_sfx", "click")
	kamusku_requested.emit()


func _on_main_menu_pressed() -> void:
	if _game_manager != null:
		if _game_manager.has_method("play_sfx"):
			_game_manager.call("play_sfx", "click")
		if _game_manager.has_method("set_popup_open"):
			_game_manager.call("set_popup_open", false)
	confetti.emitting = false
	visible = false
	if ResourceLoader.exists(MAIN_MENU_SCENE):
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func close_popup() -> void:
	if not visible:
		return
	if _game_manager != null and _game_manager.has_method("play_sfx"):
		_game_manager.call("play_sfx", "click")

	confetti.emitting = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "modulate", Color(1, 1, 1, 0), 0.14)
	_tween.tween_property(card_root, "scale", Vector2(0.92, 0.92), 0.14)
	_tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	confetti.emitting = false
	visible = false
	modulate = Color.WHITE
	card_root.scale = Vector2.ONE
	stars_wrapper.scale = Vector2.ONE
	_release_popup_lock()
	popup_closed.emit()


func _release_popup_lock() -> void:
	if _game_manager == null or not _game_manager.has_method("set_popup_open"):
		return
	var any_other_open: bool = false
	if get_parent() != null:
		for sib: Node in get_parent().get_children():
			if sib != self and sib is Control and (sib as Control).visible and sib.has_method("close_popup"):
				any_other_open = true
				break
	if not any_other_open:
		_game_manager.call("set_popup_open", false)

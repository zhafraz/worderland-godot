extends CanvasLayer

## In-game HUD managing top badges, D-Pad movement, Pause menu, and the 4 gameplay pop-ups.

const HOUSE_WORLD_SCENE: String = "res://scenes/HouseWorld.tscn"
const MAIN_MENU_SCENE: String = "res://scenes/MainMenu.tscn"
const ICON_SPEAKER_ON: String = "res://assets/icons/speaker_on.png"
const ICON_SPEAKER_MUTE: String = "res://assets/icons/speaker_mute.png"

@onready var score_label: Label = $HUDRoot/TopLeftBar/ScoreBadge/MarginContainer/HBoxContainer/ScoreLabel
@onready var wrong_badge: PanelContainer = $HUDRoot/TopLeftBar/WrongBadge
@onready var wrong_label: Label = $HUDRoot/TopLeftBar/WrongBadge/MarginContainer/HBoxContainer/WrongLabel
@onready var btn_kamusku: Button = $HUDRoot/TopLeftBar/BtnKamusku
@onready var room_label: Label = $HUDRoot/TopRightBar/RoomBadge/MarginContainer/RoomLabel
@onready var btn_audio: Button = $HUDRoot/TopRightBar/BtnAudio
@onready var audio_icon: TextureRect = $HUDRoot/TopRightBar/BtnAudio/AudioIcon
@onready var btn_settings: Button = $HUDRoot/TopRightBar/BtnSettings

@onready var btn_up: Button = $HUDRoot/DPadContainer/BtnUp
@onready var btn_down: Button = $HUDRoot/DPadContainer/BtnDown
@onready var btn_left: Button = $HUDRoot/DPadContainer/BtnLeft
@onready var btn_right: Button = $HUDRoot/DPadContainer/BtnRight

@onready var pause_popup: Control = $HUDRoot/PausePopup
@onready var btn_pause_close: TextureButton = $HUDRoot/PausePopup/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HeaderRow/BtnClose
@onready var btn_pause_mute: Button = $HUDRoot/PausePopup/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/BtnPauseMute
@onready var btn_resume: Button = $HUDRoot/PausePopup/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/BtnResume
@onready var btn_restart: Button = $HUDRoot/PausePopup/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/BtnRestart
@onready var btn_main_menu: Button = $HUDRoot/PausePopup/CenterContainer/PanelContainer/MarginContainer/VBoxContainer/BtnMainMenu

@onready var intro_popup: Control = $HUDRoot/IntroPopup
@onready var quiz_popup: Control = $HUDRoot/QuizPopup
@onready var collection_popup: Control = $HUDRoot/WordCollectionPopup
@onready var victory_popup: Control = $HUDRoot/VictoryPopup

var _game_manager: Node = null
var _speaker_on_tex: Texture2D = null
var _speaker_mute_tex: Texture2D = null
var _dpad_pressed: Dictionary = {"up": false, "down": false, "left": false, "right": false}
var _victory_shown_for_completion: bool = false
var _wrong_tween: Tween = null


func _ready() -> void:
	_game_manager = get_node_or_null("/root/GameManager")
	_load_icons()
	_connect_hud_controls()
	_connect_game_manager()
	_refresh_score()
	_refresh_wrong_count()
	_refresh_room()
	_refresh_audio_icon()
	pause_popup.visible = false
	wrong_badge.resized.connect(func() -> void: wrong_badge.pivot_offset = wrong_badge.size * 0.5)

	call_deferred("_maybe_open_intro")


func _load_icons() -> void:
	if ResourceLoader.exists(ICON_SPEAKER_ON):
		_speaker_on_tex = ResourceLoader.load(ICON_SPEAKER_ON) as Texture2D
	if ResourceLoader.exists(ICON_SPEAKER_MUTE):
		_speaker_mute_tex = ResourceLoader.load(ICON_SPEAKER_MUTE) as Texture2D


func _connect_hud_controls() -> void:
	btn_kamusku.pressed.connect(_on_kamusku_pressed)
	btn_audio.pressed.connect(_on_audio_pressed)
	btn_settings.pressed.connect(_open_pause_popup)

	btn_pause_close.pressed.connect(_close_pause_popup)
	btn_resume.pressed.connect(_close_pause_popup)
	btn_pause_mute.pressed.connect(_on_audio_pressed)
	btn_restart.pressed.connect(_on_restart_pressed)
	btn_main_menu.pressed.connect(_on_main_menu_pressed)

	_bind_dpad_button(btn_up, "up")
	_bind_dpad_button(btn_down, "down")
	_bind_dpad_button(btn_left, "left")
	_bind_dpad_button(btn_right, "right")

	if quiz_popup.has_signal("quiz_closed"):
		quiz_popup.connect("quiz_closed", _on_quiz_closed)
	if victory_popup.has_signal("kamusku_requested"):
		victory_popup.connect("kamusku_requested", _on_victory_kamusku_requested)


func _bind_dpad_button(btn: Button, dir_key: String) -> void:
	btn.button_down.connect(_set_dpad_state.bind(dir_key, true))
	btn.button_up.connect(_set_dpad_state.bind(dir_key, false))
	btn.mouse_exited.connect(_set_dpad_state.bind(dir_key, false))


func _set_dpad_state(dir_key: String, pressed: bool) -> void:
	_dpad_pressed[dir_key] = pressed
	var vec := Vector2.ZERO
	if bool(_dpad_pressed["left"]):
		vec.x -= 1.0
	if bool(_dpad_pressed["right"]):
		vec.x += 1.0
	if bool(_dpad_pressed["up"]):
		vec.y -= 1.0
	if bool(_dpad_pressed["down"]):
		vec.y += 1.0
	if _game_manager != null:
		_game_manager.set("virtual_move_dir", vec.normalized() if vec != Vector2.ZERO else Vector2.ZERO)


func _connect_game_manager() -> void:
	if _game_manager == null:
		return
	if _game_manager.has_signal("score_changed"):
		_game_manager.connect("score_changed", _on_score_changed)
	if _game_manager.has_signal("wrong_count_changed"):
		_game_manager.connect("wrong_count_changed", _on_wrong_count_changed)
	if _game_manager.has_signal("room_changed"):
		_game_manager.connect("room_changed", _on_room_changed)
	if _game_manager.has_signal("audio_mute_changed"):
		_game_manager.connect("audio_mute_changed", _on_audio_mute_changed)
	if _game_manager.has_signal("quiz_requested"):
		_game_manager.connect("quiz_requested", _on_quiz_requested)
	if _game_manager.has_signal("progress_reset"):
		_game_manager.connect("progress_reset", _on_progress_reset)
	if _game_manager.has_signal("popup_state_changed"):
		_game_manager.connect("popup_state_changed", _on_popup_state_changed)


func _maybe_open_intro() -> void:
	if _game_manager == null:
		return
	var intro_shown: bool = bool(_game_manager.get("intro_shown"))
	var score: int = int(_game_manager.call("get_score")) if _game_manager.has_method("get_score") else 0
	if not intro_shown and score == 0 and intro_popup.has_method("open_popup"):
		intro_popup.call("open_popup")


func _on_score_changed(current_score: int, total_words: int) -> void:
	score_label.text = "%d / %d" % [current_score, total_words]


func _refresh_score() -> void:
	if _game_manager != null and _game_manager.has_method("get_score"):
		var score: int = int(_game_manager.call("get_score"))
		var total: int = int(_game_manager.call("get_total_words"))
		score_label.text = "%d / %d" % [score, total]


func _on_wrong_count_changed(new_count: int) -> void:
	wrong_label.text = "Salah: %d" % new_count
	if new_count > 0:
		_animate_wrong_badge()


func _refresh_wrong_count() -> void:
	var count: int = int(_game_manager.get("wrong_count")) if _game_manager != null else 0
	wrong_label.text = "Salah: %d" % count


func _animate_wrong_badge() -> void:
	wrong_badge.pivot_offset = wrong_badge.size * 0.5
	if _wrong_tween != null and _wrong_tween.is_valid():
		_wrong_tween.kill()
	_wrong_tween = create_tween()
	_wrong_tween.tween_property(wrong_badge, "scale", Vector2(1.14, 1.14), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_wrong_tween.parallel().tween_property(wrong_badge, "rotation", -0.06, 0.06)
	_wrong_tween.tween_property(wrong_badge, "rotation", 0.06, 0.06)
	_wrong_tween.tween_property(wrong_badge, "rotation", 0.0, 0.06)
	_wrong_tween.parallel().tween_property(wrong_badge, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE)


func _on_room_changed(room_name: String) -> void:
	room_label.text = room_name


func _refresh_room() -> void:
	if _game_manager != null:
		room_label.text = str(_game_manager.get("current_room"))


func _on_audio_pressed() -> void:
	if _game_manager != null and _game_manager.has_method("toggle_mute"):
		_game_manager.call("toggle_mute")
	if _game_manager != null and _game_manager.has_method("play_sfx"):
		_game_manager.call("play_sfx", "click")
	_refresh_audio_icon()


func _on_audio_mute_changed(_muted: bool) -> void:
	_refresh_audio_icon()


func _refresh_audio_icon() -> void:
	var muted: bool = _game_manager != null and bool(_game_manager.get("is_muted"))
	audio_icon.texture = _speaker_mute_tex if muted else _speaker_on_tex
	btn_pause_mute.text = "Audio: Mati (Klik untuk Nyalakan)" if muted else "Audio: Nyala (Klik untuk Bisukan)"


func _on_kamusku_pressed() -> void:
	if _game_manager != null and bool(_game_manager.get("is_popup_open")):
		if not victory_popup.visible:
			return
	if _game_manager != null and _game_manager.has_method("play_sfx"):
		_game_manager.call("play_sfx", "click")
	if collection_popup.has_method("open_popup"):
		collection_popup.call("open_popup")


func _on_quiz_requested(word_id: String) -> void:
	if quiz_popup.has_method("open_quiz"):
		quiz_popup.call("open_quiz", word_id)


func _on_quiz_closed(_word_id: String, _unlocked_now: bool) -> void:
	if _game_manager != null and _game_manager.has_method("is_all_unlocked"):
		if bool(_game_manager.call("is_all_unlocked")) and not _victory_shown_for_completion:
			_victory_shown_for_completion = true
			if victory_popup.has_method("open_popup"):
				victory_popup.call("open_popup")


func _on_victory_kamusku_requested() -> void:
	if collection_popup.has_method("open_popup"):
		collection_popup.call("open_popup")


func _on_progress_reset() -> void:
	_victory_shown_for_completion = false
	_refresh_score()
	_refresh_wrong_count()
	_refresh_room()


func _on_popup_state_changed(is_open: bool) -> void:
	if is_open:
		for k: String in _dpad_pressed.keys():
			_dpad_pressed[k] = false


func _open_pause_popup() -> void:
	if _game_manager != null and bool(_game_manager.get("is_popup_open")) and not pause_popup.visible:
		return
	if _game_manager != null:
		if _game_manager.has_method("play_sfx"):
			_game_manager.call("play_sfx", "click")
		if _game_manager.has_method("set_popup_open"):
			_game_manager.call("set_popup_open", true)
	_refresh_audio_icon()
	pause_popup.visible = true


func _close_pause_popup() -> void:
	if not pause_popup.visible:
		return
	if _game_manager != null and _game_manager.has_method("play_sfx"):
		_game_manager.call("play_sfx", "click")
	pause_popup.visible = false
	if _game_manager != null and _game_manager.has_method("set_popup_open"):
		var any_other_open: bool = intro_popup.visible or quiz_popup.visible or collection_popup.visible or victory_popup.visible
		if not any_other_open:
			_game_manager.call("set_popup_open", false)


func _on_restart_pressed() -> void:
	if _game_manager != null:
		if _game_manager.has_method("play_sfx"):
			_game_manager.call("play_sfx", "click")
		if _game_manager.has_method("reset_progress"):
			_game_manager.call("reset_progress")
	pause_popup.visible = false
	if ResourceLoader.exists(HOUSE_WORLD_SCENE):
		get_tree().change_scene_to_file(HOUSE_WORLD_SCENE)


func _on_main_menu_pressed() -> void:
	if _game_manager != null:
		if _game_manager.has_method("play_sfx"):
			_game_manager.call("play_sfx", "click")
		if _game_manager.has_method("set_popup_open"):
			_game_manager.call("set_popup_open", false)
	pause_popup.visible = false
	if ResourceLoader.exists(MAIN_MENU_SCENE):
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)

extends Control

## In-game vocabulary collection popup showing 12 cards (locked with padlock & ??? or unlocked with image, English/Indonesian, and pronunciation).

signal popup_closed()

const LOCK_ICON_PATH: String = "res://assets/icons/gembok.png"
const SPEAKER_ICON_PATH: String = "res://assets/icons/speaker_on.png"
const OUTLINE_COLOR: Color = Color("#5C3D36")

@onready var panel: PanelContainer = $CenterContainer/PanelContainer
@onready var progress_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HeaderRow/ProgressBadge/ProgressLabel
@onready var btn_close: TextureButton = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HeaderRow/BtnClose
@onready var cards_grid: GridContainer = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/CardsGrid

var _game_manager: Node = null
var _lock_tex: Texture2D = null
var _speaker_tex: Texture2D = null
var _tween: Tween = null


func _ready() -> void:
	_game_manager = get_node_or_null("/root/GameManager")
	visible = false
	if ResourceLoader.exists(LOCK_ICON_PATH):
		_lock_tex = ResourceLoader.load(LOCK_ICON_PATH) as Texture2D
	if ResourceLoader.exists(SPEAKER_ICON_PATH):
		_speaker_tex = ResourceLoader.load(SPEAKER_ICON_PATH) as Texture2D

	btn_close.pressed.connect(close_popup)
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size * 0.5)

	if _game_manager != null:
		if _game_manager.has_signal("word_unlocked"):
			_game_manager.connect("word_unlocked", func(_wid: String) -> void: _rebuild_grid())
		if _game_manager.has_signal("progress_reset"):
			_game_manager.connect("progress_reset", _rebuild_grid)


func open_popup() -> void:
	if _game_manager == null:
		_game_manager = get_node_or_null("/root/GameManager")
	_rebuild_grid()

	if _game_manager != null and _game_manager.has_method("set_popup_open"):
		_game_manager.call("set_popup_open", true)

	visible = true
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.88, 0.88)
	modulate = Color(1, 1, 1, 0)

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "modulate", Color.WHITE, 0.2)
	_tween.tween_property(panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _rebuild_grid() -> void:
	for child: Node in cards_grid.get_children():
		child.queue_free()

	if _game_manager == null or not _game_manager.has_method("get_all_words"):
		return

	var words: Array = _game_manager.call("get_all_words") as Array
	var score: int = int(_game_manager.call("get_score"))
	var total: int = int(_game_manager.call("get_total_words"))
	progress_label.text = "%d / %d Terbuka" % [score, total]

	for entry_var: Variant in words:
		var entry: Dictionary = entry_var as Dictionary
		var word_id: String = str(entry.get("id", ""))
		var unlocked: bool = bool(_game_manager.call("is_word_unlocked", word_id))
		cards_grid.add_child(_create_word_card(entry, unlocked))


func _create_word_card(entry: Dictionary, unlocked: bool) -> PanelContainer:
	var word_id: String = str(entry.get("id", ""))
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(210, 146)

	var style := StyleBoxFlat.new()
	style.bg_color = Color("#FFFBF0") if unlocked else Color("#EFE7DA")
	style.border_color = OUTLINE_COLOR
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	card.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	var img := TextureRect.new()
	img.custom_minimum_size = Vector2(64, 58)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if unlocked:
		img.texture = _game_manager.call("get_prop_texture", word_id) as Texture2D
	else:
		img.texture = _lock_tex
		img.modulate = Color(1, 1, 1, 0.85)
	vbox.add_child(img)

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	title.text = str(entry.get("english", "")) if unlocked else "???"
	vbox.add_child(title)

	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.text = str(entry.get("indonesian", "")) if unlocked else str(entry.get("room", ""))
	vbox.add_child(sub)

	if unlocked:
		var btn_speak := Button.new()
		btn_speak.custom_minimum_size = Vector2(0, 28)
		btn_speak.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn_speak.theme_type_variation = &"PastelYellowButton"
		btn_speak.add_theme_font_size_override("font_size", 12)
		btn_speak.text = "Dengar"
		btn_speak.icon = _speaker_tex
		btn_speak.expand_icon = true
		btn_speak.pressed.connect(func() -> void:
			if _game_manager != null and _game_manager.has_method("play_word_audio"):
				_game_manager.call("play_word_audio", word_id)
		)
		vbox.add_child(btn_speak)

	return card


func close_popup() -> void:
	if not visible:
		return
	if _game_manager != null and _game_manager.has_method("play_sfx"):
		_game_manager.call("play_sfx", "click")

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "modulate", Color(1, 1, 1, 0), 0.14)
	_tween.tween_property(panel, "scale", Vector2(0.92, 0.92), 0.14)
	_tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	visible = false
	modulate = Color.WHITE
	panel.scale = Vector2.ONE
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

extends Control

## Vocabulary quiz modal popup with dynamic Mahira portraits, colored speech bubble, +1 star reward badge, and non-fading correct styling.

signal quiz_closed(word_id: String, unlocked_now: bool)

const ICON_CHECK_PATH: String = "res://assets/icons/centang_hijau.png"
const OUTLINE_COLOR: Color = Color("#5C3D36")
const BUBBLE_NORMAL_BG: Color = Color("#FFFDF7")
const BUBBLE_CORRECT_BG: Color = Color("#ECFDF5")
const BUBBLE_WRONG_BG: Color = Color("#FEF2F2")
const CORRECT_BTN_BG: Color = Color("#B8E6C9")

@onready var card_root: Control = $CenterContainer/CardRoot
@onready var header_label: Label = $CenterContainer/CardRoot/ContentMargin/VBoxContainer/HeaderLabel
@onready var btn_close: TextureButton = $CenterContainer/CardRoot/BtnClose
@onready var portrait_rect: TextureRect = $CenterContainer/CardRoot/ContentMargin/VBoxContainer/CharacterRow/PortraitRect
@onready var feedback_bubble: PanelContainer = $CenterContainer/CardRoot/ContentMargin/VBoxContainer/CharacterRow/FeedbackBubble
@onready var feedback_label: Label = $CenterContainer/CardRoot/ContentMargin/VBoxContainer/CharacterRow/FeedbackBubble/FeedbackLabel
@onready var reward_badge: PanelContainer = $CenterContainer/CardRoot/ContentMargin/VBoxContainer/CharacterRow/RewardBadge
@onready var prop_image: TextureRect = $CenterContainer/CardRoot/ContentMargin/VBoxContainer/ContentRow/PropCard/MarginContainer/VBoxContainer/PropImage
@onready var indonesian_label: Label = $CenterContainer/CardRoot/ContentMargin/VBoxContainer/ContentRow/PropCard/MarginContainer/VBoxContainer/IndonesianLabel
@onready var btn_audio: Button = $CenterContainer/CardRoot/ContentMargin/VBoxContainer/ContentRow/PropCard/MarginContainer/VBoxContainer/BtnAudio
@onready var choice_buttons: Array[Button] = [
	$CenterContainer/CardRoot/ContentMargin/VBoxContainer/ContentRow/ChoicesColumn/BtnChoice0,
	$CenterContainer/CardRoot/ContentMargin/VBoxContainer/ContentRow/ChoicesColumn/BtnChoice1,
	$CenterContainer/CardRoot/ContentMargin/VBoxContainer/ContentRow/ChoicesColumn/BtnChoice2,
]
@onready var btn_continue: Button = $CenterContainer/CardRoot/ContentMargin/VBoxContainer/FooterRow/BtnContinue

var _game_manager: Node = null
var _current_word_id: String = ""
var _correct_answer: String = ""
var _answered_correctly: bool = false
var _unlocked_this_session: bool = false
var _check_icon: Texture2D = null
var _correct_btn_style: StyleBoxFlat = null
var _bubble_style: StyleBoxFlat = null
var _tween: Tween = null
var _reward_tween: Tween = null
var _hover_tweens: Dictionary = {}


func _ready() -> void:
	_game_manager = get_node_or_null("/root/GameManager")
	visible = false
	reward_badge.visible = false
	_load_icons_and_styles()
	_setup_buttons()

	card_root.resized.connect(func() -> void: card_root.pivot_offset = card_root.size * 0.5)
	reward_badge.resized.connect(func() -> void: reward_badge.pivot_offset = reward_badge.size * 0.5)


func _load_icons_and_styles() -> void:
	if ResourceLoader.exists(ICON_CHECK_PATH):
		_check_icon = ResourceLoader.load(ICON_CHECK_PATH) as Texture2D

	_correct_btn_style = StyleBoxFlat.new()
	_correct_btn_style.bg_color = CORRECT_BTN_BG
	_correct_btn_style.border_color = OUTLINE_COLOR
	_correct_btn_style.set_border_width_all(4)
	_correct_btn_style.set_corner_radius_all(18)
	_correct_btn_style.content_margin_left = 16.0
	_correct_btn_style.content_margin_top = 8.0
	_correct_btn_style.content_margin_right = 16.0
	_correct_btn_style.content_margin_bottom = 8.0
	_correct_btn_style.shadow_color = Color(0.360784, 0.239216, 0.211765, 0.24)
	_correct_btn_style.shadow_size = 3
	_correct_btn_style.shadow_offset = Vector2(0, 3)

	var base_bubble := feedback_bubble.get_theme_stylebox("panel") as StyleBoxFlat
	_bubble_style = base_bubble.duplicate() as StyleBoxFlat if base_bubble != null else StyleBoxFlat.new()
	feedback_bubble.add_theme_stylebox_override("panel", _bubble_style)


func _setup_buttons() -> void:
	btn_close.pressed.connect(close_popup)
	btn_continue.pressed.connect(close_popup)
	btn_audio.pressed.connect(_on_audio_pressed)

	btn_close.pivot_offset = btn_close.size * 0.5
	btn_close.resized.connect(func() -> void: btn_close.pivot_offset = btn_close.size * 0.5)
	btn_close.mouse_entered.connect(_animate_scale.bind(btn_close, Vector2(1.08, 1.08), 0.1))
	btn_close.mouse_exited.connect(_animate_scale.bind(btn_close, Vector2.ONE, 0.1))

	_bind_hover_press(btn_continue)
	_bind_hover_press(btn_audio)

	for i: int in range(choice_buttons.size()):
		var btn: Button = choice_buttons[i]
		btn.pressed.connect(_on_choice_pressed.bind(i))
		_bind_hover_press(btn)


func _bind_hover_press(ctrl: Control) -> void:
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.resized.connect(func() -> void: ctrl.pivot_offset = ctrl.size * 0.5)
	ctrl.mouse_entered.connect(func() -> void:
		if ctrl is Button and (ctrl as Button).disabled:
			return
		_animate_scale(ctrl, Vector2(1.04, 1.04), 0.1)
	)
	ctrl.mouse_exited.connect(func() -> void:
		_animate_scale(ctrl, Vector2.ONE, 0.1)
	)
	if ctrl is BaseButton:
		var bb := ctrl as BaseButton
		bb.button_down.connect(func() -> void:
			if ctrl is Button and (ctrl as Button).disabled:
				return
			_animate_scale(ctrl, Vector2(0.96, 0.96), 0.08)
		)
		bb.button_up.connect(func() -> void:
			var target := Vector2(1.04, 1.04) if ctrl.is_hovered() and not (ctrl is Button and (ctrl as Button).disabled) else Vector2.ONE
			_animate_scale(ctrl, target, 0.1)
		)


func _animate_scale(ctrl: Control, target: Vector2, duration: float) -> void:
	if _hover_tweens.has(ctrl):
		var old_tw: Tween = _hover_tweens[ctrl] as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", target, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hover_tweens[ctrl] = tw


func open_quiz(word_id: String) -> void:
	if _game_manager == null:
		_game_manager = get_node_or_null("/root/GameManager")
	if _game_manager == null or not _game_manager.has_method("get_word_data"):
		return
	if _game_manager.has_method("is_word_unlocked") and bool(_game_manager.call("is_word_unlocked", word_id)):
		return

	var data: Dictionary = _game_manager.call("get_word_data", word_id) as Dictionary
	if data.is_empty():
		return

	_current_word_id = word_id
	_correct_answer = str(data.get("english", ""))
	_answered_correctly = false
	_unlocked_this_session = false

	var room_name: String = str(data.get("room", ""))
	header_label.text = "%s • Kuis Kosa Kata" % room_name
	indonesian_label.text = str(data.get("indonesian", ""))

	var prop_tex: Texture2D = _game_manager.call("get_prop_texture", word_id) as Texture2D
	prop_image.texture = prop_tex

	_set_portrait("normal")
	_set_bubble_bg(BUBBLE_NORMAL_BG)
	feedback_label.text = "Apa bahasa Inggris dari benda ini? Pilih jawaban yang benar ya!"
	reward_badge.visible = false

	var options: Array[String] = [_correct_answer]
	var distractors: Array = data.get("distractors", []) as Array
	for d: Variant in distractors:
		options.append(str(d))
	options.shuffle()

	for i: int in range(choice_buttons.size()):
		var btn: Button = choice_buttons[i]
		btn.disabled = false
		btn.scale = Vector2.ONE
		btn.modulate = Color.WHITE
		btn.icon = null
		btn.remove_theme_stylebox_override("disabled")
		btn.remove_theme_color_override("font_disabled_color")
		btn.text = options[i] if i < options.size() else ""
		btn.visible = i < options.size()

	btn_continue.visible = false
	btn_continue.scale = Vector2.ONE

	if _game_manager.has_method("set_popup_open"):
		_game_manager.call("set_popup_open", true)

	visible = true
	card_root.pivot_offset = card_root.size * 0.5
	card_root.scale = Vector2(0.88, 0.88)
	modulate = Color(1, 1, 1, 0)

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "modulate", Color.WHITE, 0.2)
	_tween.tween_property(card_root, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_portrait(mood: String) -> void:
	if _game_manager != null and _game_manager.has_method("get_portrait_texture"):
		var tex: Texture2D = _game_manager.call("get_portrait_texture", mood) as Texture2D
		if tex != null:
			portrait_rect.texture = tex


func _set_bubble_bg(bg_color: Color) -> void:
	if _bubble_style != null:
		_bubble_style.bg_color = bg_color


func _on_audio_pressed() -> void:
	if _game_manager != null and _game_manager.has_method("play_word_audio"):
		_game_manager.call("play_word_audio", _current_word_id)


func _on_choice_pressed(index: int) -> void:
	if _answered_correctly:
		return
	var btn: Button = choice_buttons[index]
	var chosen: String = btn.text

	if chosen == _correct_answer:
		_answered_correctly = true
		_set_portrait("happy")
		_set_bubble_bg(BUBBLE_CORRECT_BG)

		if _game_manager != null:
			if _game_manager.has_method("unlock_word"):
				_unlocked_this_session = bool(_game_manager.call("unlock_word", _current_word_id))
			if _game_manager.has_method("play_sfx_correct"):
				_game_manager.call("play_sfx_correct")
			elif _game_manager.has_method("play_sfx"):
				_game_manager.call("play_sfx", "correct")
			if _game_manager.has_method("play_word_audio"):
				_game_manager.call("play_word_audio", _current_word_id)

		if _unlocked_this_session:
			feedback_label.text = "Hebat! \"%s\" artinya \"%s\"!" % [_correct_answer, indonesian_label.text]
			_show_reward_badge()
		else:
			feedback_label.text = "Wah, kamu masih ingat! \"%s\" artinya \"%s\"!" % [_correct_answer, indonesian_label.text]
			reward_badge.visible = false

		for b: Button in choice_buttons:
			b.disabled = true
			b.scale = Vector2.ONE
			if b == btn:
				b.modulate = Color.WHITE
				b.add_theme_stylebox_override("disabled", _correct_btn_style)
				b.add_theme_color_override("font_disabled_color", OUTLINE_COLOR)
				if _check_icon != null:
					b.icon = _check_icon
					b.expand_icon = true
					b.add_theme_constant_override("icon_max_width", 28)
					b.add_theme_constant_override("h_separation", 10)
			else:
				b.modulate = Color(1, 1, 1, 0.45)

		btn_continue.visible = true
	else:
		_set_portrait("confused")
		_set_bubble_bg(BUBBLE_WRONG_BG)
		if _game_manager != null:
			var already_unlocked: bool = _game_manager.has_method("is_word_unlocked") and bool(_game_manager.call("is_word_unlocked", _current_word_id))
			if not already_unlocked and _game_manager.has_method("add_wrong_attempt"):
				_game_manager.call("add_wrong_attempt")
			if _game_manager.has_method("play_sfx_wrong"):
				_game_manager.call("play_sfx_wrong")
			elif _game_manager.has_method("play_sfx"):
				_game_manager.call("play_sfx", "wrong")
		feedback_label.text = "Belum tepat nih! Tidak apa-apa, ayo coba pilih jawaban yang lain!"
		btn.disabled = true
		btn.scale = Vector2.ONE
		btn.modulate = Color(1, 0.85, 0.85, 0.65)


func _show_reward_badge() -> void:
	reward_badge.visible = true
	reward_badge.pivot_offset = reward_badge.size * 0.5
	reward_badge.scale = Vector2(0.35, 0.35)
	if _reward_tween != null and _reward_tween.is_valid():
		_reward_tween.kill()
	_reward_tween = create_tween()
	_reward_tween.tween_property(reward_badge, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
	_tween.tween_property(card_root, "scale", Vector2(0.92, 0.92), 0.14)
	_tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	visible = false
	modulate = Color.WHITE
	card_root.scale = Vector2.ONE
	reward_badge.visible = false
	_release_popup_lock()
	quiz_closed.emit(_current_word_id, _unlocked_this_session)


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

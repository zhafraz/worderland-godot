extends Control

## Location selection screen allowing players to enter Rumah or preview upcoming locked areas.

const MAIN_MENU_SCENE: String = "res://scenes/MainMenu.tscn"
const ICON_LOCK_PATH: String = "res://assets/icons/gembok.png"
const OUTLINE_COLOR: Color = Color("#5C3D36")

const LOCATIONS: Array[Dictionary] = [
	{
		"id": "rumah",
		"title": "RUMAH",
		"thumbnail_path": "res://assets/ui/thumb_rumah.jpeg",
		"unlocked": true,
		"scene_path": "res://scenes/HouseWorld.tscn",
		"status_text": "TERSEDIA",
	},
	{
		"id": "museum",
		"title": "MUSEUM",
		"thumbnail_path": "res://assets/ui/thumb_museum.jpeg",
		"unlocked": false,
		"scene_path": "",
		"status_text": "SEGERA HADIR",
	},
	{
		"id": "sekolah",
		"title": "SEKOLAH",
		"thumbnail_path": "res://assets/ui/thumb_sekolah.jpeg",
		"unlocked": false,
		"scene_path": "",
		"status_text": "SEGERA HADIR",
	},
]

@onready var btn_back: Button = $HeaderRow/BtnBack
@onready var main_panel: Control = $CenterArea/MainPanel
@onready var cards_hbox: HBoxContainer = $CenterArea/MainPanel/InnerMargin/CardsHBox
@onready var toast_panel: PanelContainer = $ToastPanel
@onready var toast_label: Label = $ToastPanel/MarginContainer/ToastLabel

var _game_manager: Node = null
var _fredoka_font: Font = null
var _lock_tex: Texture2D = null
var _hover_tweens: Dictionary = {}
var _toast_tween: Tween = null


func _ready() -> void:
	_game_manager = get_node_or_null("/root/GameManager")
	_load_shared_resources()
	toast_panel.visible = false
	toast_panel.modulate = Color(1, 1, 1, 0)

	btn_back.pressed.connect(_on_back_pressed)
	_bind_hover_press(btn_back)

	_rebuild_location_cards()
	_play_entrance_animation()


func _load_shared_resources() -> void:
	if ResourceLoader.exists("res://assets/fonts/Fredoka-Bold.ttf"):
		_fredoka_font = ResourceLoader.load("res://assets/fonts/Fredoka-Bold.ttf") as Font
	if ResourceLoader.exists(ICON_LOCK_PATH):
		_lock_tex = ResourceLoader.load(ICON_LOCK_PATH) as Texture2D


func _rebuild_location_cards() -> void:
	for child: Node in cards_hbox.get_children():
		child.queue_free()

	for loc: Dictionary in LOCATIONS:
		cards_hbox.add_child(_create_location_card(loc))


func _create_location_card(loc: Dictionary) -> PanelContainer:
	var unlocked: bool = bool(loc.get("unlocked", false))
	var title_text: String = str(loc.get("title", ""))
	var thumb_path: String = str(loc.get("thumbnail_path", ""))
	var scene_path: String = str(loc.get("scene_path", ""))
	var status_text: String = str(loc.get("status_text", "SEGERA HADIR"))

	var card := PanelContainer.new()
	card.name = "Card_" + str(loc.get("id", ""))
	card.custom_minimum_size = Vector2(322, 444)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("#FFFDF7") if unlocked else Color("#F3ECE2")
	card_style.border_color = OUTLINE_COLOR
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(22)
	card_style.shadow_color = Color(0.25, 0.16, 0.14, 0.22)
	card_style.shadow_size = 4
	card_style.shadow_offset = Vector2(0, 4)
	card.add_theme_stylebox_override("panel", card_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	margin.add_child(vbox)

	# Rounded clipped thumbnail frame
	var thumb_frame := Panel.new()
	thumb_frame.custom_minimum_size = Vector2(0, 232)
	thumb_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	thumb_frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var thumb_mask_style := StyleBoxFlat.new()
	thumb_mask_style.bg_color = Color.WHITE
	thumb_mask_style.set_corner_radius_all(16)
	thumb_frame.add_theme_stylebox_override("panel", thumb_mask_style)
	vbox.add_child(thumb_frame)

	var thumb_rect := TextureRect.new()
	thumb_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	thumb_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not thumb_path.is_empty() and ResourceLoader.exists(thumb_path):
		thumb_rect.texture = ResourceLoader.load(thumb_path) as Texture2D
	if not unlocked:
		thumb_rect.modulate = Color(0.45, 0.45, 0.5, 1.0)
	thumb_frame.add_child(thumb_rect)

	var thumb_border := Panel.new()
	thumb_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	thumb_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border_style := StyleBoxFlat.new()
	border_style.draw_center = false
	border_style.border_color = OUTLINE_COLOR
	border_style.set_border_width_all(3)
	border_style.set_corner_radius_all(16)
	thumb_border.add_theme_stylebox_override("panel", border_style)
	thumb_frame.add_child(thumb_border)

	if not unlocked and _lock_tex != null:
		var lock_center := CenterContainer.new()
		lock_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_frame.add_child(lock_center)

		var lock_icon := TextureRect.new()
		lock_icon.custom_minimum_size = Vector2(64, 64)
		lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_icon.texture = _lock_tex
		lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_center.add_child(lock_icon)

	# Location title
	var title_lbl := Label.new()
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.text = title_text
	title_lbl.add_theme_color_override("font_color", OUTLINE_COLOR)
	if _fredoka_font != null:
		title_lbl.add_theme_font_override("font", _fredoka_font)
	title_lbl.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title_lbl)

	# Uniform status pill ("TERSEDIA" vs "SEGERA HADIR")
	var pill := PanelContainer.new()
	pill.name = "StatusPill"
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color("#DCFCE7") if unlocked else Color("#E5E7EB")
	pill_style.border_color = OUTLINE_COLOR
	pill_style.set_border_width_all(2)
	pill_style.set_corner_radius_all(16)
	pill_style.content_margin_left = 14.0
	pill_style.content_margin_top = 4.0
	pill_style.content_margin_right = 14.0
	pill_style.content_margin_bottom = 4.0
	pill.add_theme_stylebox_override("panel", pill_style)
	vbox.add_child(pill)

	var status_lbl := Label.new()
	status_lbl.name = "StatusLabel"
	status_lbl.text = status_text
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.add_theme_color_override("font_color", OUTLINE_COLOR)
	if _fredoka_font != null:
		status_lbl.add_theme_font_override("font", _fredoka_font)
	status_lbl.add_theme_font_size_override("font_size", 14)
	pill.add_child(status_lbl)

	# Action button
	var action_btn := Button.new()
	action_btn.name = "ActionButton"
	action_btn.custom_minimum_size = Vector2(0, 48)
	action_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _fredoka_font != null:
		action_btn.add_theme_font_override("font", _fredoka_font)
	action_btn.add_theme_font_size_override("font_size", 18)
	action_btn.add_theme_color_override("font_color", OUTLINE_COLOR)

	if unlocked:
		action_btn.text = "MASUK"
		_apply_button_colors(action_btn, Color("#B8E6C9"), Color("#CBEFD8"))
		action_btn.pressed.connect(_on_enter_location.bind(scene_path))
	else:
		action_btn.text = "TERKUNCI"
		_apply_button_colors(action_btn, Color("#E5E0D8"), Color("#EDE9E2"))
		action_btn.pressed.connect(_on_locked_location_pressed.bind(title_text))

	_bind_hover_press(action_btn)
	vbox.add_child(action_btn)

	return card


func _apply_button_colors(btn: Button, normal_bg: Color, hover_bg: Color) -> void:
	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = normal_bg
	normal_sb.border_color = OUTLINE_COLOR
	normal_sb.border_width_left = 3
	normal_sb.border_width_top = 3
	normal_sb.border_width_right = 3
	normal_sb.border_width_bottom = 5
	normal_sb.set_corner_radius_all(18)
	normal_sb.shadow_color = Color(0.25, 0.16, 0.14, 0.2)
	normal_sb.shadow_size = 3
	normal_sb.shadow_offset = Vector2(0, 3)

	var hover_sb := normal_sb.duplicate() as StyleBoxFlat
	hover_sb.bg_color = hover_bg

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("pressed", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("focus", normal_sb)


func _bind_hover_press(ctrl: Control) -> void:
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.resized.connect(func() -> void: ctrl.pivot_offset = ctrl.size * 0.5)
	ctrl.mouse_entered.connect(_animate_scale.bind(ctrl, Vector2(1.04, 1.04), 0.11))
	ctrl.mouse_exited.connect(_animate_scale.bind(ctrl, Vector2.ONE, 0.11))
	if ctrl is BaseButton:
		var bb := ctrl as BaseButton
		bb.button_down.connect(_animate_scale.bind(ctrl, Vector2(0.95, 0.95), 0.08))
		bb.button_up.connect(func() -> void:
			_animate_scale(ctrl, Vector2(1.04, 1.04) if ctrl.is_hovered() else Vector2.ONE, 0.1)
		)


func _animate_scale(ctrl: Control, target_scale: Vector2, duration: float) -> void:
	if _hover_tweens.has(ctrl):
		var old_tw: Tween = _hover_tweens[ctrl] as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", target_scale, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_hover_tweens[ctrl] = tw


func _play_entrance_animation() -> void:
	main_panel.pivot_offset = main_panel.size * 0.5
	main_panel.scale = Vector2(0.94, 0.94)
	main_panel.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(main_panel, "modulate", Color.WHITE, 0.24)
	tw.tween_property(main_panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _play_click_sfx() -> void:
	if _game_manager != null and _game_manager.has_method("play_sfx"):
		_game_manager.call("play_sfx", "click")


func _on_back_pressed() -> void:
	_play_click_sfx()
	if ResourceLoader.exists(MAIN_MENU_SCENE):
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_enter_location(scene_path: String) -> void:
	_play_click_sfx()
	if not scene_path.is_empty() and ResourceLoader.exists(scene_path):
		get_tree().change_scene_to_file(scene_path)


func _on_locked_location_pressed(location_title: String) -> void:
	_play_click_sfx()
	var pretty_name: String = location_title.capitalize()
	_show_toast("Area %s sedang disiapkan!" % pretty_name)


func _show_toast(message: String) -> void:
	toast_label.text = message
	toast_panel.visible = true
	toast_panel.modulate = Color(1, 1, 1, 0)

	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast_panel, "modulate", Color.WHITE, 0.16)
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(toast_panel, "modulate", Color(1, 1, 1, 0), 0.25)
	_toast_tween.tween_callback(func() -> void: toast_panel.visible = false)

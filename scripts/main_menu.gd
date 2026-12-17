extends Control

## Main Menu controller handling button animations, navigation, audio toggle, and pastel info modals.

const HOUSE_WORLD_SCENE: String = "res://scenes/HouseWorld.tscn"
const ROOM_SELECT_SCENE: String = "res://scenes/RoomSelectMenu.tscn"
const KAMUSKU_MENU_SCENE: String = "res://scenes/KamuskuMenu.tscn"

const OUTLINE_COLOR: Color = Color("#5C3D36")
const CREAM_BG: Color = Color("#FFFBF0")
const MUTED_BG: Color = Color("#F5D0D6")

@onready var logo_rect: TextureRect = $LogoWorderland
@onready var mahira_rect: TextureRect = $MahiraMenu
@onready var btn_mulai: TextureButton = $MenuPanel/MarginContainer/VBoxContainer/BtnMulai
@onready var btn_ruangan: TextureButton = $MenuPanel/MarginContainer/VBoxContainer/BtnRuangan
@onready var btn_kamusku: TextureButton = $MenuPanel/MarginContainer/VBoxContainer/BtnKamusku
@onready var btn_keluar: TextureButton = $MenuPanel/MarginContainer/VBoxContainer/BtnKeluar
@onready var btn_audio: Button = $TopRightHUD/BtnAudio
@onready var btn_settings: Button = $TopRightHUD/BtnSettings
@onready var audio_icon: Control = $TopRightHUD/BtnAudio/AudioIcon
@onready var settings_icon: Control = $TopRightHUD/BtnSettings/SettingsIcon
@onready var modal_overlay: ColorRect = $ModalOverlay
@onready var modal_title: Label = $ModalOverlay/CenterContainer/ModalPanel/MarginContainer/VBoxContainer/ModalTitle
@onready var modal_body: Label = $ModalOverlay/CenterContainer/ModalPanel/MarginContainer/VBoxContainer/ModalBody
@onready var modal_mute_row: HBoxContainer = $ModalOverlay/CenterContainer/ModalPanel/MarginContainer/VBoxContainer/MuteRow
@onready var btn_modal_mute: Button = $ModalOverlay/CenterContainer/ModalPanel/MarginContainer/VBoxContainer/MuteRow/BtnModalMute
@onready var btn_modal_close: Button = $ModalOverlay/CenterContainer/ModalPanel/MarginContainer/VBoxContainer/BtnModalClose

var _game_manager: Node = null
var _logo_base_y: float = 0.0
var _mahira_base_y: float = 0.0
var _button_tweens: Dictionary = {}


func _ready() -> void:
	_game_manager = get_node_or_null("/root/GameManager")
	modal_overlay.visible = false

	_setup_animations()
	_setup_menu_buttons()
	_setup_hud_buttons()
	_connect_game_manager()
	_refresh_audio_visual()

	if _game_manager != null and _game_manager.has_method("play_bgm"):
		_game_manager.call("play_bgm", "bgm_worderland")


func _setup_animations() -> void:
	_logo_base_y = logo_rect.position.y
	var logo_tween := create_tween()
	logo_tween.set_loops()
	logo_tween.tween_property(logo_rect, "position:y", _logo_base_y - 7.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	logo_tween.tween_property(logo_rect, "position:y", _logo_base_y + 3.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_mahira_base_y = mahira_rect.position.y
	mahira_rect.pivot_offset = Vector2(mahira_rect.size.x * 0.5, mahira_rect.size.y)
	mahira_rect.resized.connect(func() -> void:
		mahira_rect.pivot_offset = Vector2(mahira_rect.size.x * 0.5, mahira_rect.size.y)
	)
	var mahira_tween := create_tween()
	mahira_tween.set_loops()
	mahira_tween.set_parallel(true)
	mahira_tween.tween_property(mahira_rect, "position:y", _mahira_base_y - 4.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	mahira_tween.tween_property(mahira_rect, "scale", Vector2(1.015, 0.985), 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	mahira_tween.chain().set_parallel(true)
	mahira_tween.tween_property(mahira_rect, "position:y", _mahira_base_y, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	mahira_tween.tween_property(mahira_rect, "scale", Vector2.ONE, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _setup_menu_buttons() -> void:
	var buttons: Array[TextureButton] = [btn_mulai, btn_ruangan, btn_kamusku, btn_keluar]
	for btn: TextureButton in buttons:
		_update_button_pivot(btn)
		btn.resized.connect(_update_button_pivot.bind(btn))
		btn.mouse_entered.connect(_animate_button_scale.bind(btn, Vector2(1.05, 1.05), 0.12))
		btn.mouse_exited.connect(_animate_button_scale.bind(btn, Vector2.ONE, 0.12))
		btn.button_down.connect(_animate_button_scale.bind(btn, Vector2(0.96, 0.96), 0.08))
		btn.button_up.connect(_on_button_up.bind(btn))

	btn_mulai.pressed.connect(_on_mulai_pressed)
	btn_ruangan.pressed.connect(_on_ruangan_pressed)
	btn_kamusku.pressed.connect(_on_kamusku_pressed)
	btn_keluar.pressed.connect(_on_keluar_pressed)


func _setup_hud_buttons() -> void:
	for btn: Button in [btn_audio, btn_settings]:
		btn.pivot_offset = btn.size * 0.5
		btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
		btn.mouse_entered.connect(_animate_control_scale.bind(btn, Vector2(1.08, 1.08), 0.1))
		btn.mouse_exited.connect(_animate_control_scale.bind(btn, Vector2.ONE, 0.1))
		btn.button_down.connect(_animate_control_scale.bind(btn, Vector2(0.94, 0.94), 0.08))
		btn.button_up.connect(_animate_control_scale.bind(btn, Vector2(1.08, 1.08) if btn.is_hovered() else Vector2.ONE, 0.08))

	btn_audio.pressed.connect(_on_audio_pressed)
	btn_settings.pressed.connect(_on_settings_pressed)
	btn_modal_mute.pressed.connect(_on_audio_pressed)
	btn_modal_close.pressed.connect(_close_modal)

	audio_icon.draw.connect(_draw_audio_icon)
	settings_icon.draw.connect(_draw_settings_icon)
	audio_icon.queue_redraw()
	settings_icon.queue_redraw()


func _connect_game_manager() -> void:
	if _game_manager != null and _game_manager.has_signal("audio_mute_changed"):
		_game_manager.connect("audio_mute_changed", _on_audio_mute_changed)


func _update_button_pivot(btn: Control) -> void:
	btn.pivot_offset = btn.size * 0.5


func _on_button_up(btn: TextureButton) -> void:
	var target: Vector2 = Vector2(1.05, 1.05) if btn.is_hovered() else Vector2.ONE
	_animate_button_scale(btn, target, 0.1)


func _animate_button_scale(btn: Control, target_scale: Vector2, duration: float) -> void:
	_animate_control_scale(btn, target_scale, duration)


func _animate_control_scale(ctrl: Control, target_scale: Vector2, duration: float) -> void:
	if _button_tweens.has(ctrl):
		var old_tween: Tween = _button_tweens[ctrl] as Tween
		if old_tween != null and old_tween.is_valid():
			old_tween.kill()
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", target_scale, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_button_tweens[ctrl] = tw


func _play_click_sfx() -> void:
	if _game_manager != null and _game_manager.has_method("play_sfx"):
		_game_manager.call("play_sfx", "click")


func _on_mulai_pressed() -> void:
	_play_click_sfx()
	if _game_manager != null and _game_manager.has_method("reset_progress"):
		_game_manager.call("reset_progress")
	if ResourceLoader.exists(HOUSE_WORLD_SCENE):
		get_tree().change_scene_to_file(HOUSE_WORLD_SCENE)


func _on_ruangan_pressed() -> void:
	_play_click_sfx()
	if ResourceLoader.exists(ROOM_SELECT_SCENE):
		get_tree().change_scene_to_file(ROOM_SELECT_SCENE)
	else:
		_show_modal("Pilih Ruangan", "Area baru seperti Museum segera hadir!", false)


func _on_kamusku_pressed() -> void:
	_play_click_sfx()
	if ResourceLoader.exists(KAMUSKU_MENU_SCENE):
		get_tree().change_scene_to_file(KAMUSKU_MENU_SCENE)
	else:
		_show_modal("Kamusku", "Menu Kamusku sedang disiapkan!", false)


func _on_keluar_pressed() -> void:
	_play_click_sfx()
	get_tree().quit()


func _on_audio_pressed() -> void:
	if _game_manager != null and _game_manager.has_method("toggle_mute"):
		_game_manager.call("toggle_mute")
	_play_click_sfx()
	_refresh_audio_visual()


func _on_settings_pressed() -> void:
	_play_click_sfx()
	_show_modal(
		"Pengaturan",
		"Kontrol Bermain:\n• WASD / Panah: Jalan\n• Spasi / E / Klik Benda: Belajar Kosakata",
		true
	)


func _on_audio_mute_changed(_muted: bool) -> void:
	_refresh_audio_visual()


func _refresh_audio_visual() -> void:
	var muted: bool = false
	if _game_manager != null:
		muted = bool(_game_manager.get("is_muted"))

	var style := btn_audio.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	if style != null:
		style.bg_color = MUTED_BG if muted else CREAM_BG
		btn_audio.add_theme_stylebox_override("normal", style)
		btn_audio.add_theme_stylebox_override("hover", style)
		btn_audio.add_theme_stylebox_override("pressed", style)

	btn_modal_mute.text = "Audio: Mati (Klik untuk Nyalakan)" if muted else "Audio: Nyala (Klik untuk Bisukan)"
	audio_icon.queue_redraw()


func _show_modal(title_text: String, body_text: String, show_mute_controls: bool) -> void:
	modal_title.text = title_text
	modal_body.text = body_text
	modal_mute_row.visible = show_mute_controls
	_refresh_audio_visual()
	modal_overlay.visible = true


func _close_modal() -> void:
	_play_click_sfx()
	modal_overlay.visible = false


func _draw_audio_icon() -> void:
	var muted: bool = _game_manager != null and bool(_game_manager.get("is_muted"))
	var c: Vector2 = audio_icon.size * 0.5
	# Speaker body + horn
	var speaker_poly := PackedVector2Array([
		c + Vector2(-10, -4),
		c + Vector2(-4, -4),
		c + Vector2(3, -10),
		c + Vector2(3, 10),
		c + Vector2(-4, 4),
		c + Vector2(-10, 4),
	])
	audio_icon.draw_colored_polygon(speaker_poly, Color("#CBE6FA"))
	var outline := speaker_poly.duplicate()
	outline.append(speaker_poly[0])
	audio_icon.draw_polyline(outline, OUTLINE_COLOR, 2.5, true)

	if muted:
		audio_icon.draw_line(c + Vector2(6, -5), c + Vector2(13, 5), Color("#E05A5A"), 3.0, true)
		audio_icon.draw_line(c + Vector2(13, -5), c + Vector2(6, 5), Color("#E05A5A"), 3.0, true)
	else:
		audio_icon.draw_arc(c + Vector2(3, 0), 6.0, -0.7, 0.7, 10, OUTLINE_COLOR, 2.3, true)
		audio_icon.draw_arc(c + Vector2(3, 0), 10.0, -0.7, 0.7, 10, OUTLINE_COLOR, 2.3, true)


func _draw_settings_icon() -> void:
	var c: Vector2 = settings_icon.size * 0.5
	var teeth: int = 8
	var outer_r: float = 12.0
	var inner_r: float = 8.5
	var pts := PackedVector2Array()
	for i: int in range(teeth * 2):
		var a0: float = float(i) * (TAU / float(teeth * 2)) - 0.14
		var a1: float = float(i) * (TAU / float(teeth * 2)) + 0.14
		var r: float = outer_r if i % 2 == 0 else inner_r
		pts.append(c + Vector2(cos(a0), sin(a0)) * r)
		pts.append(c + Vector2(cos(a1), sin(a1)) * r)
	settings_icon.draw_colored_polygon(pts, Color("#CBE6FA"))
	var outline := pts.duplicate()
	outline.append(pts[0])
	settings_icon.draw_polyline(outline, OUTLINE_COLOR, 2.2, true)
	settings_icon.draw_circle(c, 4.2, CREAM_BG)
	settings_icon.draw_arc(c, 4.2, 0.0, TAU, 16, OUTLINE_COLOR, 2.2, true)

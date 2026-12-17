extends Control

## Introductory modal popup displayed once when entering HouseWorld with zero progress.

signal popup_closed()

const FALLBACK_PORTRAIT: String = "res://assets/portraits/01_normal_sapaan.png"

@onready var overlay: ColorRect = $Overlay
@onready var panel: PanelContainer = $CenterContainer/PanelContainer
@onready var portrait_rect: TextureRect = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/BodyRow/PortraitRect
@onready var btn_start: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/BtnStart
@onready var btn_close: TextureButton = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HeaderRow/BtnClose

var _game_manager: Node = null
var _tween: Tween = null


func _ready() -> void:
	_game_manager = get_node_or_null("/root/GameManager")
	visible = false
	_load_portrait()
	btn_start.pressed.connect(close_popup)
	btn_close.pressed.connect(close_popup)
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size * 0.5)


func _load_portrait() -> void:
	var tex: Texture2D = null
	if _game_manager != null and _game_manager.has_method("get_portrait_texture"):
		tex = _game_manager.call("get_portrait_texture", "normal") as Texture2D
	if tex == null and ResourceLoader.exists(FALLBACK_PORTRAIT):
		tex = ResourceLoader.load(FALLBACK_PORTRAIT) as Texture2D
	if tex != null:
		portrait_rect.texture = tex


func open_popup() -> void:
	if _game_manager != null:
		_game_manager.set("intro_shown", true)
		if _game_manager.has_method("set_popup_open"):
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

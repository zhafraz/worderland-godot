extends Node2D

## Main playable house world managing room zones, Mahira camera limits, and nearby InteractiveProp interactions.

signal active_prop_changed(prop: StaticBody2D)
signal prop_interacted(word_id: String)

const InteractivePropScript = preload("res://scripts/interactive_prop.gd")

const MAP_WIDTH: int = 1672
const MAP_HEIGHT: int = 941
const CAMERA_ZOOM: Vector2 = Vector2(1.0, 1.0)

@onready var floor_sprite: Sprite2D = $FloorSprite
@onready var y_sort_container: Node2D = $YSortContainer
@onready var mahira: CharacterBody2D = $YSortContainer/Mahira
@onready var room_zones: Node2D = $RoomZones

var _game_manager: Node = null
var _nearby_props: Array[StaticBody2D] = []
var _active_prop: StaticBody2D = null
var _all_props: Array[StaticBody2D] = []


func _ready() -> void:
	_game_manager = get_node_or_null("/root/GameManager")
	_configure_camera()
	_setup_room_zones()
	_setup_props()
	_connect_game_manager()

	if _game_manager != null and _game_manager.has_method("set_current_room"):
		_game_manager.call("set_current_room", "Kamar Tidur")


func _connect_game_manager() -> void:
	if _game_manager == null:
		return
	if _game_manager.has_signal("word_unlocked"):
		_game_manager.connect("word_unlocked", _on_word_unlocked)


func _unhandled_input(event: InputEvent) -> void:
	if _game_manager != null and bool(_game_manager.get("is_popup_open")):
		return
	if event.is_action_pressed("interact"):
		if interact_with_active_prop():
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _nearby_props.size() > 1:
		_refresh_active_prop()


func _configure_camera() -> void:
	if mahira == null:
		return
	var cam: Camera2D = mahira.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	var map_w: int = MAP_WIDTH
	var map_h: int = MAP_HEIGHT
	if floor_sprite != null and floor_sprite.texture != null:
		var map_size: Vector2 = floor_sprite.texture.get_size() * floor_sprite.scale
		map_w = int(roundf(map_size.x))
		map_h = int(roundf(map_size.y))
	cam.zoom = CAMERA_ZOOM
	cam.limit_left = int(roundf(floor_sprite.position.x)) if floor_sprite != null else 0
	cam.limit_top = int(roundf(floor_sprite.position.y)) if floor_sprite != null else 0
	cam.limit_right = cam.limit_left + map_w
	cam.limit_bottom = cam.limit_top + map_h
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0


func _setup_room_zones() -> void:
	if room_zones == null:
		return
	var zone_map: Dictionary = {
		"KamarTidurZone": "Kamar Tidur",
		"RuangTamuZone": "Ruang Tamu",
		"DapurZone": "Dapur",
		"KamarMandiZone": "Kamar Mandi",
	}
	for zone_node_name: String in zone_map:
		var area: Area2D = room_zones.get_node_or_null(zone_node_name) as Area2D
		if area != null:
			var room_label: String = str(zone_map[zone_node_name])
			area.body_entered.connect(_on_room_zone_body_entered.bind(room_label))


func _setup_props() -> void:
	_all_props.clear()
	if y_sort_container == null:
		return
	for child: Node in y_sort_container.get_children():
		if child is InteractivePropScript:
			var prop: StaticBody2D = child as StaticBody2D
			_all_props.append(prop)
			prop.connect("player_proximity_changed", _on_prop_proximity_changed)
			prop.connect("interacted", _on_prop_interacted)


func _on_room_zone_body_entered(body: Node2D, room_name: String) -> void:
	if not body.is_in_group("player"):
		return
	if _game_manager != null and _game_manager.has_method("set_current_room"):
		_game_manager.call("set_current_room", room_name)


func _on_prop_proximity_changed(prop: StaticBody2D, in_range: bool) -> void:
	if in_range and not _is_prop_solved(prop):
		if not _nearby_props.has(prop):
			_nearby_props.append(prop)
	else:
		_nearby_props.erase(prop)
	_refresh_active_prop()


func _on_word_unlocked(unlocked_id: String) -> void:
	for i: int in range(_nearby_props.size() - 1, -1, -1):
		var p: StaticBody2D = _nearby_props[i]
		if not is_instance_valid(p) or str(p.get("word_id")) == unlocked_id or _is_prop_solved(p):
			_nearby_props.remove_at(i)
	_refresh_active_prop()


func _is_prop_solved(prop: StaticBody2D) -> bool:
	if prop == null or not is_instance_valid(prop) or _game_manager == null:
		return false
	if _game_manager.has_method("is_word_unlocked"):
		return bool(_game_manager.call("is_word_unlocked", str(prop.get("word_id"))))
	return false


func _on_prop_interacted(prop: StaticBody2D) -> void:
	var word_id: String = str(prop.get("word_id"))
	prop_interacted.emit(word_id)


func _refresh_active_prop() -> void:
	var best: StaticBody2D = null
	var best_dist: float = INF
	for prop: StaticBody2D in _nearby_props:
		if not is_instance_valid(prop) or _is_prop_solved(prop):
			continue
		var dist: float = mahira.global_position.distance_squared_to(prop.global_position) if mahira != null else 0.0
		if dist < best_dist:
			best_dist = dist
			best = prop

	if _active_prop != best:
		_active_prop = best
		active_prop_changed.emit(_active_prop)


func get_active_prop() -> StaticBody2D:
	return _active_prop


func get_all_props() -> Array[StaticBody2D]:
	return _all_props.duplicate()


func interact_with_active_prop() -> bool:
	if _active_prop == null or not is_instance_valid(_active_prop):
		return false
	if _is_prop_solved(_active_prop):
		_nearby_props.erase(_active_prop)
		_refresh_active_prop()
		return false
	if _active_prop.has_method("trigger_interaction"):
		_active_prop.call("trigger_interaction")
		return true
	return false

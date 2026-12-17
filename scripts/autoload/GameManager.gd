extends Node

## Autoload singleton managing vocabulary data, asset paths, player progress, global signals, and safe audio playback.

signal word_unlocked(word_id: String)
signal score_changed(current_score: int, total_words: int)
signal room_changed(room_name: String)
signal game_completed()
signal popup_state_changed(is_open: bool)
signal audio_mute_changed(is_muted: bool)
signal progress_reset()
signal quiz_requested(word_id: String)
signal wrong_count_changed(new_count: int)

const AUDIO_EXTENSIONS: PackedStringArray = [".ogg", ".wav", ".mp3"]
const BGM_WORDERLAND_PATH: String = "res://assets/audio/bgm/bgm_worderland.mp3"
const SFX_CORRECT_PATH: String = "res://assets/audio/sfx/benar.mp3"
const SFX_WRONG_PATH: String = "res://assets/audio/sfx/salah.mp3"
const SFX_VICTORY_PATH: String = "res://assets/audio/sfx/menang.mp3"
const SFX_CLICK_PATH: String = "res://assets/audio/sfx/klik.mp3"
const BGM_NORMAL_VOLUME_DB: float = -13.0
const BGM_DUCK_VOLUME_DB: float = -24.0

const ENVIRONMENT_PATHS: Dictionary = {
	"house_floor": "res://assets/environment/house_floor_empty.png",
	"main_menu_bg": "res://assets/environment/main_menu_bg.png",
}

const PORTRAIT_PATHS: Dictionary = {
	"normal": "res://assets/portraits/01_normal_sapaan.png",
	"happy": "res://assets/portraits/02_senang_jawaban_benar.png",
	"confused": "res://assets/portraits/03_bingung_coba_lagi.png",
	"proud": "res://assets/portraits/04_bangga_sukses.png",
}

const VOCABULARY_DATA: Array[Dictionary] = [
	{
		"id": "bed",
		"room": "Kamar Tidur",
		"english": "Bed",
		"indonesian": "Kasur",
		"distractors": ["Sofa", "Table"],
		"prop_texture_path": "res://assets/props/01_bed_kasur.png",
	},
	{
		"id": "pillow",
		"room": "Kamar Tidur",
		"english": "Pillow",
		"indonesian": "Bantal",
		"distractors": ["Blanket", "Bed"],
		"prop_texture_path": "res://assets/props/02_pillow_bantal.png",
	},
	{
		"id": "bookshelf",
		"room": "Kamar Tidur",
		"english": "Bookshelf",
		"indonesian": "Rak Buku",
		"distractors": ["Wardrobe", "Desk"],
		"prop_texture_path": "res://assets/props/03_bookshelf_rak_buku.png",
	},
	{
		"id": "toy_box",
		"room": "Kamar Tidur",
		"english": "Toy Box",
		"indonesian": "Kotak Mainan",
		"distractors": ["Pillow", "Carpet"],
		"prop_texture_path": "res://assets/props/04_toy_box_kotak_mainan.png",
	},
	{
		"id": "sofa",
		"room": "Ruang Tamu",
		"english": "Sofa",
		"indonesian": "Sofa",
		"distractors": ["Chair", "Bed"],
		"prop_texture_path": "res://assets/props/05_sofa.png",
	},
	{
		"id": "table",
		"room": "Ruang Tamu",
		"english": "Table",
		"indonesian": "Meja Tamu",
		"distractors": ["Television", "Clock"],
		"prop_texture_path": "res://assets/props/06_table_meja_tamu.png",
	},
	{
		"id": "television",
		"room": "Ruang Tamu",
		"english": "Television",
		"indonesian": "Televisi",
		"distractors": ["Lamp", "Mirror"],
		"prop_texture_path": "res://assets/props/07_television_televisi.png",
	},
	{
		"id": "clock",
		"room": "Ruang Tamu",
		"english": "Clock",
		"indonesian": "Jam Dinding",
		"distractors": ["Window", "Picture"],
		"prop_texture_path": "res://assets/props/08_clock_jam_dinding.png",
	},
	{
		"id": "dining_table",
		"room": "Dapur",
		"english": "Dining Table",
		"indonesian": "Meja Makan",
		"distractors": ["Stove", "Sink"],
		"prop_texture_path": "res://assets/props/09_dining_table_meja_makan.png",
	},
	{
		"id": "refrigerator",
		"room": "Dapur",
		"english": "Refrigerator",
		"indonesian": "Kulkas",
		"distractors": ["Oven", "Cupboard"],
		"prop_texture_path": "res://assets/props/10_refrigerator_kulkas.png",
	},
	{
		"id": "bathtub",
		"room": "Kamar Mandi",
		"english": "Bathtub",
		"indonesian": "Bak Mandi",
		"distractors": ["Sink", "Shower"],
		"prop_texture_path": "res://assets/props/11_bathtub_bak_mandi.png",
	},
	{
		"id": "sink",
		"room": "Kamar Mandi",
		"english": "Sink",
		"indonesian": "Wastafel",
		"distractors": ["Bathtub", "Mirror"],
		"prop_texture_path": "res://assets/props/12_sink_wastafel.png",
	},
]

var unlocked_ids: Array[String] = []
var wrong_count: int = 0
var current_room: String = "Kamar Tidur"
var is_popup_open: bool = false
var is_muted: bool = false
var intro_shown: bool = false
var virtual_move_dir: Vector2 = Vector2.ZERO

var _word_lookup: Dictionary = {}
var sfx_player: AudioStreamPlayer
var bgm_player: AudioStreamPlayer
var word_player: AudioStreamPlayer
var click_player: AudioStreamPlayer
var _bgm_duck_tween: Tween = null


func _ready() -> void:
	_build_word_lookup()
	_setup_audio_players()
	_apply_audio_mute()
	play_bgm("bgm_worderland")


func _exit_tree() -> void:
	if _bgm_duck_tween != null and _bgm_duck_tween.is_valid():
		_bgm_duck_tween.kill()
	for p: AudioStreamPlayer in [bgm_player, sfx_player, word_player, click_player]:
		if p != null:
			p.stop()
			p.stream = null


func _build_word_lookup() -> void:
	_word_lookup.clear()
	for entry: Dictionary in VOCABULARY_DATA:
		var word_id: String = str(entry.get("id", ""))
		if not word_id.is_empty():
			_word_lookup[word_id] = entry


func _setup_audio_players() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SfxPlayer"
	add_child(sfx_player)

	word_player = AudioStreamPlayer.new()
	word_player.name = "WordPlayer"
	add_child(word_player)

	click_player = AudioStreamPlayer.new()
	click_player.name = "ClickPlayer"
	add_child(click_player)

	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BgmPlayer"
	bgm_player.volume_db = BGM_NORMAL_VOLUME_DB
	bgm_player.finished.connect(_on_bgm_finished)
	add_child(bgm_player)


func _on_bgm_finished() -> void:
	if bgm_player != null and bgm_player.stream != null and not is_muted:
		bgm_player.play()


func get_all_words() -> Array[Dictionary]:
	return VOCABULARY_DATA.duplicate(true)


func get_words_by_room(room_name: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in VOCABULARY_DATA:
		if str(entry.get("room", "")) == room_name:
			result.append(entry.duplicate(true))
	return result


func _ensure_lookup() -> void:
	if _word_lookup.is_empty():
		_build_word_lookup()


func get_word_data(word_id: String) -> Dictionary:
	_ensure_lookup()
	if _word_lookup.has(word_id):
		return (_word_lookup[word_id] as Dictionary).duplicate(true)
	return {}


func get_prop_texture_path(word_id: String) -> String:
	_ensure_lookup()
	if _word_lookup.has(word_id):
		var path: String = str((_word_lookup[word_id] as Dictionary).get("prop_texture_path", ""))
		if not path.is_empty() and ResourceLoader.exists(path):
			return path
	return ""


func get_prop_texture(word_id: String) -> Texture2D:
	var path: String = get_prop_texture_path(word_id)
	if path.is_empty():
		return null
	var res: Resource = ResourceLoader.load(path)
	return res as Texture2D


func get_portrait_path(mood: String) -> String:
	if PORTRAIT_PATHS.has(mood):
		var path: String = str(PORTRAIT_PATHS[mood])
		if ResourceLoader.exists(path):
			return path
	return ""


func get_portrait_texture(mood: String) -> Texture2D:
	var path: String = get_portrait_path(mood)
	if path.is_empty():
		return null
	var res: Resource = ResourceLoader.load(path)
	return res as Texture2D


func is_word_unlocked(word_id: String) -> bool:
	return unlocked_ids.has(word_id)


func unlock_word(word_id: String) -> bool:
	_ensure_lookup()
	if not _word_lookup.has(word_id) or is_word_unlocked(word_id):
		return false
	unlocked_ids.append(word_id)
	word_unlocked.emit(word_id)
	var current_score: int = get_score()
	var total: int = get_total_words()
	score_changed.emit(current_score, total)
	if current_score >= total:
		game_completed.emit()
	return true


func get_score() -> int:
	return unlocked_ids.size()


func get_total_words() -> int:
	return VOCABULARY_DATA.size()


func is_all_unlocked() -> bool:
	return get_score() >= get_total_words()


func add_wrong_attempt() -> void:
	wrong_count += 1
	wrong_count_changed.emit(wrong_count)


func calculate_star_rating() -> int:
	if wrong_count <= 2:
		return 3
	if wrong_count <= 5:
		return 2
	return 1


func set_current_room(room_name: String) -> void:
	if current_room == room_name:
		return
	current_room = room_name
	room_changed.emit(current_room)


func set_popup_open(open: bool) -> void:
	if is_popup_open == open:
		return
	is_popup_open = open
	if is_popup_open:
		virtual_move_dir = Vector2.ZERO
	popup_state_changed.emit(is_popup_open)


func request_quiz(word_id: String) -> void:
	_ensure_lookup()
	if _word_lookup.has(word_id):
		quiz_requested.emit(word_id)


func reset_progress() -> void:
	unlocked_ids.clear()
	wrong_count = 0
	current_room = "Kamar Tidur"
	intro_shown = false
	virtual_move_dir = Vector2.ZERO
	set_popup_open(false)
	score_changed.emit(0, get_total_words())
	wrong_count_changed.emit(0)
	room_changed.emit(current_room)
	progress_reset.emit()


func set_muted(muted: bool) -> void:
	if is_muted == muted:
		return
	is_muted = muted
	_apply_audio_mute()
	audio_mute_changed.emit(is_muted)


func toggle_mute() -> void:
	set_muted(not is_muted)


func _apply_audio_mute() -> void:
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, is_muted)
	if bgm_player != null:
		bgm_player.stream_paused = is_muted
		if not is_muted and bgm_player.stream != null and not bgm_player.playing:
			bgm_player.play()


func play_word_audio(word_id: String) -> bool:
	if is_muted:
		return false
	if word_player != null:
		word_player.volume_db = 0.0
	var folders: PackedStringArray = ["res://assets/audio/words/", "res://assets/audio/"]
	return _play_first_existing_audio(word_player, folders, word_id)


func play_sfx_correct() -> bool:
	return _play_sfx_file(SFX_CORRECT_PATH, -1.0)


func play_sfx_wrong() -> bool:
	return _play_sfx_file(SFX_WRONG_PATH, -1.0)


func play_sfx_click() -> bool:
	if is_muted or click_player == null:
		return false
	if not ResourceLoader.exists(SFX_CLICK_PATH):
		return false
	var stream: AudioStream = ResourceLoader.load(SFX_CLICK_PATH) as AudioStream
	if stream == null:
		return false
	click_player.stream = stream
	click_player.volume_db = -5.0
	click_player.play()
	return true


func play_sfx_victory() -> bool:
	if is_muted or sfx_player == null:
		return false
	if not ResourceLoader.exists(SFX_VICTORY_PATH):
		return false
	var stream: AudioStream = ResourceLoader.load(SFX_VICTORY_PATH) as AudioStream
	if stream == null:
		return false
	sfx_player.stream = stream
	sfx_player.volume_db = 0.0
	sfx_player.play()
	_duck_bgm_temporarily(maxf(stream.get_length(), 1.2))
	return true


func play_sfx(sfx_name: String) -> bool:
	if is_muted:
		return false
	match sfx_name:
		"correct":
			return play_sfx_correct()
		"wrong":
			return play_sfx_wrong()
		"victory":
			return play_sfx_victory()
		"click", "klik":
			return play_sfx_click()
	if sfx_player != null:
		sfx_player.volume_db = -1.0
	var folders: PackedStringArray = ["res://assets/audio/sfx/", "res://assets/audio/"]
	return _play_first_existing_audio(sfx_player, folders, sfx_name)


func play_bgm(track_name: String = "bgm_worderland") -> bool:
	if bgm_player == null:
		return false
	var folders: PackedStringArray = ["res://assets/audio/bgm/", "res://assets/audio/"]
	var stream: AudioStream = _find_audio_stream(folders, track_name)
	if stream == null and ResourceLoader.exists(BGM_WORDERLAND_PATH):
		stream = ResourceLoader.load(BGM_WORDERLAND_PATH) as AudioStream
	if stream == null:
		return false
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	if bgm_player.stream == stream and bgm_player.playing:
		return true
	bgm_player.stream = stream
	bgm_player.volume_db = BGM_NORMAL_VOLUME_DB
	bgm_player.stream_paused = is_muted
	if not is_muted:
		bgm_player.play()
	return true


func stop_bgm() -> void:
	if bgm_player != null and bgm_player.playing:
		bgm_player.stop()


func _play_sfx_file(res_path: String, vol_db: float) -> bool:
	if is_muted or sfx_player == null:
		return false
	if not ResourceLoader.exists(res_path):
		return false
	var stream: AudioStream = ResourceLoader.load(res_path) as AudioStream
	if stream == null:
		return false
	sfx_player.stream = stream
	sfx_player.volume_db = vol_db
	sfx_player.play()
	return true


func _duck_bgm_temporarily(duration_sec: float) -> void:
	if bgm_player == null or not bgm_player.playing:
		return
	if _bgm_duck_tween != null and _bgm_duck_tween.is_valid():
		_bgm_duck_tween.kill()
	var hold_time: float = clampf(duration_sec - 0.5, 0.6, 3.0)
	_bgm_duck_tween = create_tween()
	_bgm_duck_tween.tween_property(bgm_player, "volume_db", BGM_DUCK_VOLUME_DB, 0.16)
	_bgm_duck_tween.tween_interval(hold_time)
	_bgm_duck_tween.tween_property(bgm_player, "volume_db", BGM_NORMAL_VOLUME_DB, 0.55)


func _play_first_existing_audio(player: AudioStreamPlayer, folders: PackedStringArray, base_name: String) -> bool:
	if player == null or base_name.is_empty():
		return false
	var stream: AudioStream = _find_audio_stream(folders, base_name)
	if stream == null:
		return false
	player.stream = stream
	player.play()
	return true


func _find_audio_stream(folders: PackedStringArray, base_name: String) -> AudioStream:
	for folder: String in folders:
		for ext: String in AUDIO_EXTENSIONS:
			var path: String = "%s%s%s" % [folder, base_name, ext]
			if ResourceLoader.exists(path):
				var res: Resource = ResourceLoader.load(path)
				if res is AudioStream:
					return res as AudioStream
	return null

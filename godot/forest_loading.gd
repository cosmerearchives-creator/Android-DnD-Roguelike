extends CanvasLayer
# Remains visible across scene transitions; holds imported scenery resources.
const ASSETS := ["res://assets/pine.glb", "res://assets/broadleaf.glb", "res://assets/boulder.glb"]
var cache: Dictionary = {}
var requested: Dictionary = {}
var entry_paths: Array[String] = []
var background := ColorRect.new()
var title := Label.new()
var subtitle := Label.new()
var bar := ProgressBar.new()
var panel := CenterContainer.new()
# Persistent music survives menu/creator/world scene transitions without an
# additional autoload or a second player. Original MP3 bytes remain untouched.
const MENU_SONG_PATH := "res://audio/menu_song.mp3"
const ADVENTURE_SONG_PATH := "res://audio/adventure_song_1.mp3"
var _music_cache:Dictionary={}

# Lazy resource loading avoids first-import preload races in fresh Linux CI.
# Godot exports MP3 as imported AudioStreamMP3; FileAccess cannot read the
# source path inside an exported PCK. Imported data retains the original audio.
func _original_music(path:String)->AudioStreamMP3:
	if _music_cache.has(path):return _music_cache[path] as AudioStreamMP3
	var result:AudioStreamMP3=ResourceLoader.load(path) as AudioStreamMP3
	if result==null or result.data.is_empty():
		push_error("Missing or empty original MP3 resource: "+path)
		return null
	result.loop=true
	_music_cache[path]=result
	return result
const MUSIC_VOLUME_DB := -26.0
var music_player: AudioStreamPlayer
var music_context := ""
const AUDIO_PREFS := "user://audio_preferences.cfg"
var _audio_muted:bool=false
signal mute_changed(muted:bool)

func is_muted()->bool:
	return _audio_muted

func set_muted(value:bool)->void:
	_audio_muted=value
	# Mute the master bus before any music or game sound starts; persist this
	# same preference across menu, creator and world scene transitions.
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"),_audio_muted)
	if is_instance_valid(music_player):music_player.volume_db=-80.0 if _audio_muted else MUSIC_VOLUME_DB
	var cfg:=ConfigFile.new()
	cfg.set_value("audio","muted",_audio_muted)
	cfg.save(AUDIO_PREFS)
	mute_changed.emit(_audio_muted)

func toggle_mute()->void:
	set_muted(not _audio_muted)

func play_menu_music() -> void:
	_play_music("menu", _original_music(MENU_SONG_PATH))

func play_world_music() -> void:
	_play_music("world", _original_music(ADVENTURE_SONG_PATH))

func _play_music(context: String, track: AudioStreamMP3) -> void:
	if track==null:return
	if music_context==context and is_instance_valid(music_player) and music_player.playing:return
	if not is_instance_valid(music_player):
		music_player=AudioStreamPlayer.new()
		music_player.name="ForestMusic"
		music_player.process_mode=Node.PROCESS_MODE_ALWAYS
		add_child(music_player)
	music_context=context
	music_player.stop()
	track.loop=true
	music_player.stream=track
	# Apply the saved mute *before* play(): Godot clears stream_paused
	# when playback begins. The master bus also mutes game sound effects.
	music_player.volume_db=-80.0 if _audio_muted else MUSIC_VOLUME_DB
	music_player.play()

func _ready() -> void:
	var cfg:=ConfigFile.new()
	if cfg.load(AUDIO_PREFS)==OK:
		_audio_muted=bool(cfg.get_value("audio","muted",false))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"),_audio_muted)
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	background.color = Color(0.035, 0.065, 0.065, 1.0)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vertical := VBoxContainer.new()
	vertical.custom_minimum_size.x = 460.0
	vertical.add_theme_constant_override("separation", 20)
	panel.add_child(vertical)
	title.text = "FORESTS OF HELL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	vertical.add_child(title)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.text = "Preparing the forest..."
	vertical.add_child(subtitle)
	bar.custom_minimum_size.y = 24
	bar.max_value = 100
	bar.value = 0
	vertical.add_child(bar)
	hide()

func begin() -> void:
	bar.value = 0
	subtitle.text = "Preparing the forest..."
	show()

func report(fraction: float, message: String) -> void:
	if not visible: return
	bar.value = clampf(fraction * 100.0, 0.0, 100.0)
	subtitle.text = message

func finish() -> void:
	bar.value = 100
	hide()
	for path in entry_paths:
		cache.erase(path)
		requested.erase(path)
	entry_paths.clear()

func prefetch_entry(paths: Array[String]) -> void:
	entry_paths = paths

func prefetch_assets() -> void:
	for path: String in ASSETS:
		_prefetch(path)

func _prefetch(path: String, use_sub_threads: bool = true) -> void:
	if cache.has(path) or requested.has(path): return
	# The dummy render driver cannot reliably allocate scene resources from
	# worker threads. Actual desktop and Android drivers still prefetch.
	if DisplayServer.get_name() == "headless":
		cache[path] = load(path)
		return
	if ResourceLoader.load_threaded_request(path, "", use_sub_threads) == OK:
		requested[path] = true
	else:
		push_warning("Forest prefetch unavailable for " + path)
		cache[path] = load(path)

func _asset_progress(path: String) -> float:
	if cache.has(path): return 1.0
	if not requested.has(path): return 0.0
	var progress: Array = []
	var state := ResourceLoader.load_threaded_get_status(path, progress)
	match state:
		ResourceLoader.THREAD_LOAD_LOADED:
			cache[path] = ResourceLoader.load_threaded_get(path)
			return 1.0
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			cache[path] = load(path)
			return 1.0
	return clampf(float(progress[0]), 0.0, 0.99) if not progress.is_empty() else 0.0

func assets_progress(scene_ready: bool = true) -> float:
	var ready_count := 0.0
	for path: String in ASSETS:
		ready_count += _asset_progress(path)
	if scene_ready and ready_count >= ASSETS.size():
		# Serialize the selected avatar resources after initial scenery. Their
		# texture and mesh dependencies can allocate large buffers on phones.
		for path in entry_paths:
			_prefetch(path, false)
			var fraction := _asset_progress(path)
			ready_count += fraction
			if fraction < 1.0: break
	return ready_count / float(ASSETS.size() + entry_paths.size())

func all_assets_ready() -> bool:
	for path in ASSETS + entry_paths:
		if not cache.has(path): return false
	return true

func get_scenery(path: String) -> PackedScene:
	if cache.has(path): return cache[path] as PackedScene
	var scene := load(path) as PackedScene
	if scene: cache[path] = scene
	return scene

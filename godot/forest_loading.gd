extends CanvasLayer
# Remains visible across scene transitions. Resource caches are cleared when
# crossing into the hub so unrelated scenery cannot remain pinned in memory.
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
var loading_scene_target:String=""
var _scene_transition_pending:bool=false
var _scene_transition_error:int=OK
signal scene_transition_failed(path:String,code:int)

## Keep the existing autoload loading UI on screen BEFORE creating resource-heavy
## character selection or native hub. The source models, rigs, and scene logic
## are never duplicated, replaced or compressed.
func transition_to_scene(path:String,description:String)->void:
	if _scene_transition_pending or visible:
		return
	if not ResourceLoader.exists(path):
		push_error("FOREST_LOADING_NO_SCENE "+path)
		return
	_scene_transition_pending=true
	_scene_transition_error=OK
	loading_scene_target=path
	if path=="res://world_hub.tscn":
		# The hub uses its own scenery and only the selected player model.
		# Previous forest prefetch references must not survive this transition.
		cache.clear()
		requested.clear()
		entry_paths.clear()
	begin()
	report(0.02,description)
	_open_scene_after_visible.call_deferred(path,description)

func _open_scene_after_visible(path:String,description:String)->void:
	# Showing a control and immediately constructing a heavy scene in the
	# same frame appears as a freeze; allow real draw frames first.
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name()=="headless":
		# Godot's Dummy renderer cannot allocate imported mesh resources
		# safely on a worker thread. Preserve our existing headless tests.
		report(0.85,"Preparing "+description.to_lower()+"...")
		var headless_result:int=get_tree().change_scene_to_file(path)
		_scene_transition_pending=false
		if headless_result!=OK:_scene_transition_failed(path,headless_result)
		return
	# Android has a measured LOW_MEMORY termination at hub entry. Avoid
	# parallel resource workers while its large scene dependencies are acquired.
	var use_sub_threads:bool=not OS.has_feature("android")
	var request:int=ResourceLoader.load_threaded_request(path,"PackedScene",use_sub_threads)
	if request!=OK:
		push_warning("FOREST_LOADING_THREADED_FALLBACK "+path+" code="+str(request))
		report(0.85,"Preparing "+description.to_lower()+"...")
		await get_tree().process_frame
		var fallback_result:int=get_tree().change_scene_to_file(path)
		_scene_transition_pending=false
		if fallback_result!=OK:_scene_transition_failed(path,fallback_result)
		return
	while _scene_transition_pending and loading_scene_target==path:
		var progress:Array=[]
		var state:int=ResourceLoader.load_threaded_get_status(path,progress)
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			var resource:=ResourceLoader.load_threaded_get(path) as PackedScene
			if resource==null:
				_scene_transition_failed(path,ERR_FILE_CORRUPT)
				return
			report(0.90,"Building "+description.to_lower()+"...")
			await get_tree().process_frame
			var result:int=get_tree().change_scene_to_packed(resource)
			_scene_transition_pending=false
			if result!=OK:_scene_transition_failed(path,result)
			else:print("FOREST_LOADING_SCENE_OPEN ",path)
			return
		if state in [ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
			_scene_transition_failed(path,ERR_CANT_OPEN)
			return
		var loaded:float=clampf(float(progress[0]),0.0,1.0) if not progress.is_empty() else 0.0
		report(0.04+0.80*loaded,description+"  %d%%" % int(loaded*100.0))
		await get_tree().process_frame

func _scene_transition_failed(path:String,error:int)->void:
	_scene_transition_error=error
	_scene_transition_pending=false
	# Remain on the prior screen and display an actionable failure.
	loading_scene_target=""
	report(0.0,"Could not load "+path.get_file()+" (code "+str(error)+")")
	push_error("FOREST_LOADING_SCENE_FAILED "+path+" code="+str(error))
	scene_transition_failed.emit(path,error)
	# Do not permanently cover the previous menu if loading fails.
	_dismiss_failed_scene.call_deferred()

func _dismiss_failed_scene()->void:
	await get_tree().create_timer(1.0,true).timeout
	if _scene_transition_error!=OK and not _scene_transition_pending:
		finish()

func finish_scene_when_ready(path:String)->void:
	if loading_scene_target!=path:
		return
	report(1.0,"Ready")
	await get_tree().process_frame
	await get_tree().process_frame
	if loading_scene_target==path:
		print("FOREST_LOADING_SCENE_READY ",path)
		finish()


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
	background.color = Color("#0c1015")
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
	var serif:Font=ThemeDB.fallback_font
	if ResourceLoader.exists("res://hud_serif.ttf", "Font"):
		serif=load("res://hud_serif.ttf") as Font
	title.add_theme_font_override("font",serif)
	title.add_theme_font_size_override("font_size",42)
	title.add_theme_color_override("font_color",Color("#d7b68d"))
	vertical.add_child(title)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.text = "Preparing the forest..."
	subtitle.add_theme_font_override("font",serif)
	subtitle.add_theme_font_size_override("font_size",23)
	subtitle.add_theme_color_override("font_color",Color("#f8f0e4"))
	vertical.add_child(subtitle)
	bar.custom_minimum_size.y = 28
	bar.max_value = 100
	bar.value = 0
	bar.add_theme_font_override("font",serif)
	bar.add_theme_color_override("font_color",Color("#f8f0e4"))
	var progress_border:=StyleBoxFlat.new()
	progress_border.bg_color=Color("#12191d")
	progress_border.border_color=Color("#b7a072")
	progress_border.set_border_width_all(2)
	progress_border.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background",progress_border)
	var progress_fill:=StyleBoxFlat.new()
	progress_fill.bg_color=Color("#a6855d")
	progress_fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill",progress_fill)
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
	loading_scene_target=""
	_scene_transition_pending=false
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

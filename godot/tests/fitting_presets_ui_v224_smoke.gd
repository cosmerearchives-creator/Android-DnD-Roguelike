extends SceneTree
## Presets are independent of fitted weapon defaults and source GLBs.
const PRESETS=preload("res://equipment_fitting_presets.gd")
const FIT=preload("res://weapon_fit_profiles.gd")
const SHARED=preload("res://humanoid_shared_animations.gd")
const A="__foh_v224_smoke_preset_A__"
const B="__foh_v224_smoke_preset_B__"

func _initialize()->void:call_deferred("_run")

func _run()->void:
	var scene:=load("res://equipment_fitting_room.tscn") as PackedScene
	assert(scene!=null)
	var room:=scene.instantiate()
	root.add_child(room)
	await process_frame
	assert(room.controls.size()==7 and room.wrist_controls.size()==3)
	assert(room.preset_picker!=null and room.preset_name!=null)
	for axis in ["X","Y","Z","Pitch","Yaw","Roll","Scale"]:
		var knob:=room.controls[axis] as HSlider
		assert(knob!=null,"Position MUST be a slider: "+axis)
		assert(knob.custom_minimum_size.y>=40)
		var num:=knob.get_meta("foh_numeric_readout") as LineEdit
		assert(num!=null and num.custom_minimum_size.x>=100)
	for axis in ["Pitch","Yaw","Roll"]:
		assert(room.wrist_controls[axis] is HSlider,"Wrist MUST use a slider")
	assert(room._label("Measure").get_theme_font_size("font_size")>=24)
	assert(room.preset_picker.get_theme_font_size("font_size")>=23)
	assert(PRESETS.MAX_PRESETS>=20)
	var original:Dictionary=room._capture_preview_snapshot()
	assert(original.has("position") and original.has("rotation") and original.has("scale") and original.size()==3)
	# Start from a controlled preview; direct slider moves preserve precision.
	room._pause_during_fitting()
	(room.controls["X"] as HSlider).value=0.245
	(room.controls["Yaw"] as HSlider).value=33.0
	(room.controls["Scale"] as HSlider).value=1.25
	room.wrist_enabled.button_pressed=true
	(room.wrist_controls["Roll"] as HSlider).value=-21.0
	room.grip_enabled.button_pressed=true
	(room.grip_controls["Index"] as HSlider).value=87.0
	room.camera.position+=Vector3(0.3,0.4,0.0)
	room.camera.size=1.71
	room._seek(0.6)
	room.animator.pause()
	room._paused=true
	room.speed.value=1.45
	for key in [A,B]:
		if PRESETS.names().has(key):assert(PRESETS.delete_preset(key).is_empty())
	var a:Dictionary=room._capture_preview_snapshot()
	assert(is_equal_approx(a.position.x,0.245) and is_equal_approx(a.rotation.y,33.0))
	assert(not a.has("grip") and not a.has("weapon") and not a.has("camera_position"))
	assert(PRESETS.save_new(A,a).is_empty())
	assert(not PRESETS.save_new(A,a).is_empty(),"Must reject accidental overwrite")
	assert(PRESETS.load_preset(A).has("position"))
	var b:Dictionary=a.duplicate(true)
	b.position=Vector3(-0.7,0.1,0.0)
	b.rotation=Vector3(0.0,-95.0,10.0)
	assert(PRESETS.save_new(B,b).is_empty())
	room._refresh_preset_picker(A)
	room._load_selected_preset()
	assert(room._working_snapshot.has("position"),"Loading should capture unsaved working position")
	assert(is_equal_approx(room.controls["X"].value,0.245))
	assert(is_equal_approx(room.wrist_controls["Roll"].value,-21.0))
	assert(is_equal_approx(room.camera.size,1.71))
	assert(is_equal_approx(room.speed.value,1.45))
	room._refresh_preset_picker(B)
	room._load_selected_preset()
	assert(is_equal_approx(room.controls["X"].value,-0.7))
	assert(is_equal_approx(room.controls["Yaw"].value,-95.0))
	assert(is_equal_approx(room.speed.value,1.45),"Presets may not change animation speed")
	assert(is_equal_approx(room.wrist_controls["Roll"].value,-21.0),"Presets may not change wrist grip")
	assert(room.camera.position.distance_to(a.get("camera_position",room.camera.position))<0.001)
	assert(room._working_snapshot.has("position"),"Original unsaved position should survive comparisons")
	var newer:Dictionary=room._capture_preview_snapshot()
	newer.scale=1.40
	assert(PRESETS.update_preset(B,newer).is_empty())
	assert(is_equal_approx(float(PRESETS.load_preset(B).scale),1.40))
	room._restore_working_preset()
	assert(room._working_snapshot.is_empty())
	assert(is_equal_approx(float(room.controls["X"].value),a.position.x))
	assert(is_equal_approx(float(room.controls["Yaw"].value),a.rotation.y))
	assert(is_equal_approx(room.camera.size,1.71),"Camera unchanged when applying position presets")
	assert(PRESETS.delete_preset(A).is_empty())
	assert(PRESETS.delete_preset(B).is_empty())
	assert(not PRESETS.names().has(A) and not PRESETS.names().has(B))
	print("FITTING_PRESETS_UI_V224_OK 10 wide sliders, named persistence, duplicate protection, transferable position-only presets, unchanged grip/camera/animation and restore unsaved")
	room.queue_free()
	quit(0)

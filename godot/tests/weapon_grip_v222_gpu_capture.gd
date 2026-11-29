extends SceneTree
const W=preload("res://weapon_catalog.gd")
const SHARED=preload("res://humanoid_shared_animations.gd")
var modification_events:int=0
func _initialize()->void:call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1600,900)
	var scene:=load("res://equipment_fitting_room.tscn") as PackedScene
	assert(scene!=null)
	var ui:=scene.instantiate()
	root.add_child(ui)
	await process_frame
	ui._weapon_changed(ui.weapon_keys.find("battleaxe"))
	ui.animator.pause()
	ui._paused=true
	var attachment:=ui.model.find_child(W.ATTACHMENT_NAME,true,false) as BoneAttachment3D
	assert(attachment!=null)
	var skeleton:=SHARED.find_skeleton(ui.model)
	var modifier:=skeleton.get_node_or_null("WeaponHandGrip") as SkeletonModifier3D
	assert(modifier!=null)
	modifier.modification_processed.connect(func():modification_events+=1)
	for i in range(8):await process_frame
	var target:=attachment.global_position
	ui.camera.size=0.55
	ui.camera.position=target+Vector3(0.0,0.12,1.4)
	ui.camera.look_at(target)
	ui._grip_preset("Open")
	for i in range(12):await process_frame
	var save_path:="G:/ChatGPT Projects/Forests of Hell/Grip Release Prep/grip_open.png"
	assert(root.get_texture().get_image().save_png(save_path)==OK)
	ui._grip_preset("Tight")
	for i in range(12):await process_frame
	assert(modifier.active)
	assert(modification_events>0,"Modifier did not receive post-animation callbacks")
	save_path="G:/ChatGPT Projects/Forests of Hell/Grip Release Prep/grip_tight.png"
	assert(root.get_texture().get_image().save_png(save_path)==OK)
	for i in range(120):await process_frame
	assert(root.get_texture().get_image().save_png("G:/ChatGPT Projects/Forests of Hell/Grip Release Prep/grip_tight_late.png")==OK)
	print("GRIP_GPU_V222_OK post-animation events=",modification_events," open/tight/late original hand pose comparison screenshots")
	ui.queue_free()
	quit(0)

extends CanvasLayer
## First-person consciousness is addressed by human-form Vae. Story scenes
## run on a high-priority overlay while gameplay remains fully paused.
const VAELITH="res://assets/astral_preview_local/violet_astral_enchantress_source.glb"
const SHIFTER="res://assets/origin_preview_local/unknown_shifter_source.glb"
const RETARGET=preload("res://origin_idle_retarget.gd")
const GOLD=Color("#d2ae74")
var dialogue:Array[String]=[]
var ending:Callable
var cinematic:bool=true
var index:int=0
var canvas:Control
var text_label:RichTextLabel
var next_button:Button
var portrait:SubViewportContainer
var portrait_model:Node3D
var portrait_camera:Camera3D
var light:OmniLight3D

func configure(lines:Array[String],on_complete:Callable,show_cinematic:bool=true)->void:
	dialogue=lines.duplicate()
	ending=on_complete
	cinematic=show_cinematic
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=150

func _ready()->void:
	if dialogue.is_empty():
		push_error("STORY_CINEMATIC: missing approved dialogue")
		queue_free()
		return
	canvas=Control.new()
	canvas.name="StoryDialogueLayer"
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter=Control.MOUSE_FILTER_STOP
	canvas.process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(canvas)
	if cinematic:
		var black:=ColorRect.new()
		black.name="StoryBlackout"
		black.color=Color.BLACK
		canvas.add_child(black)
		black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_create_vae_portrait()
	var panel:=PanelContainer.new()
	panel.name="StoryDialoguePanel"
	panel.anchor_left=0.10
	panel.anchor_right=0.90
	panel.anchor_top=0.72 if cinematic else 0.64
	panel.anchor_bottom=0.98
	canvas.add_child(panel)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#080b0e")
	style.border_color=GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(9)
	style.content_margin_left=22
	style.content_margin_right=22
	style.content_margin_top=13
	style.content_margin_bottom=12
	panel.add_theme_stylebox_override("panel",style)
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",7)
	panel.add_child(column)
	var speaker:=Label.new()
	speaker.text="Vae"
	speaker.name="StorySpeaker"
	speaker.add_theme_color_override("font_color",GOLD)
	speaker.add_theme_font_size_override("font_size",23)
	column.add_child(speaker)
	text_label=RichTextLabel.new()
	text_label.name="StoryDialogueText"
	text_label.bbcode_enabled=false
	text_label.fit_content=false
	text_label.scroll_active=false
	text_label.size_flags_vertical=Control.SIZE_EXPAND_FILL
	text_label.add_theme_color_override("default_color",Color("#f3e6cc"))
	text_label.add_theme_font_size_override("normal_font_size",20)
	column.add_child(text_label)
	var buttons:=HBoxContainer.new()
	buttons.alignment=BoxContainer.ALIGNMENT_END
	column.add_child(buttons)
	next_button=Button.new()
	next_button.name="NextStoryLine"
	next_button.text="Continue"
	next_button.custom_minimum_size=Vector2(155,46)
	next_button.process_mode=Node.PROCESS_MODE_ALWAYS
	next_button.pressed.connect(_advance)
	buttons.add_child(next_button)
	_present()
	get_tree().paused=true
	next_button.grab_focus()

func _create_vae_portrait()->void:
	portrait=SubViewportContainer.new()
	portrait.name="HumanVaePortrait"
	portrait.anchor_left=0.20
	portrait.anchor_right=0.80
	portrait.anchor_top=0.015
	portrait.anchor_bottom=0.71
	portrait.stretch=true
	portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.add_child(portrait)
	var view:=SubViewport.new()
	view.name="PortraitWorld"
	view.size=Vector2i(768,480)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	portrait.add_child(view)
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_COLOR
	environment.environment.background_color=Color.BLACK
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color("#c1a99c")
	environment.environment.ambient_light_energy=0.22
	view.add_child(environment)
	portrait_model=(load(VAELITH) as PackedScene).instantiate() as Node3D
	portrait_model.name="ExistingHumanFormVae"
	view.add_child(portrait_model)
	# The original Vae GLB faces toward local +X, not +Z. Eight GPU-rendered
	# angle samples confirm -90 degrees brings her face toward the +Z camera.
	# Keep the rotation on the scene root so Idle_10 and the original rig stay intact.
	portrait_model.rotation_degrees.y=-90.0
	var head:=Vector3(0,1.6,0)
	var skeleton:=portrait_model.find_child("Skeleton3D",true,false) as Skeleton3D
	if skeleton!=null:
		for bone in ["mixamorig_Head","Head","mixamorig_HeadTop_End"]:
			var i:int=skeleton.find_bone(bone)
			if i>=0:
				var position:Vector3=skeleton.to_global(skeleton.get_bone_global_pose(i).origin)
				if position.y>0.5 and position.y<3.5:head=position
				break
	var shifter:Node3D=(load(SHIFTER) as PackedScene).instantiate()
	view.add_child(shifter)
	var report:Dictionary=RETARGET.install(portrait_model,shifter)
	shifter.queue_free()
	if bool(report.get("ok",false)):
		var anim:=portrait_model.find_child("AnimationPlayer",true,false) as AnimationPlayer
		if anim!=null and anim.has_animation("origin_retarget/Idle_10"):anim.play("origin_retarget/Idle_10")
	portrait_camera=Camera3D.new()
	portrait_camera.name="StoryPortraitCamera"
	portrait_camera.current=true
	portrait_camera.fov=44.0
	portrait_camera.position=head+Vector3(0,0,3.0)
	view.add_child(portrait_camera)
	portrait_camera.look_at(head)
	light=OmniLight3D.new()
	light.name="VaeSpotlight"
	light.position=head+Vector3(0.8,1.0,1.7)
	light.light_energy=0.0
	light.omni_range=8.0
	view.add_child(light)
	var tween:=create_tween().set_parallel(true)
	tween.tween_property(light,"light_energy",2.6,1.65)
	tween.tween_property(portrait_camera,"position",head+Vector3(0,0,1.75),3.4)
	print("STORY_VAE_CINEMATIC_MODEL_READY ",VAELITH)

func _present()->void:
	if not is_instance_valid(text_label):return
	text_label.text=dialogue[index]
	next_button.text="Continue" if index<dialogue.size()-1 else "Finish"

func _advance()->void:
	if index<dialogue.size()-1:
		index+=1
		_present()
		return
	get_tree().paused=false
	queue_free()
	if ending.is_valid():ending.call_deferred()

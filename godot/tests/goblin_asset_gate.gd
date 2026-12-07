extends SceneTree
const ACTOR=preload("res://bounty_goblin_actor.gd")
const EXPECTED={"razorclaw": {"source": "Meshy_AI_Goblin_Razorclaw_20261207_animate.glb", "sha256": "c6a8f65780dda09c0159b8b46e1e74b01c286093e26e2c8de8f16d41990cd5ca", "joints": [{"name": "mixamorig:Hips", "parent": ""}, {"name": "mixamorig:Spine", "parent": "mixamorig:Hips"}, {"name": "mixamorig:Spine1", "parent": "mixamorig:Spine"}, {"name": "mixamorig:Spine2", "parent": "mixamorig:Spine1"}, {"name": "mixamorig:Neck", "parent": "mixamorig:Spine2"}, {"name": "mixamorig:Head", "parent": "mixamorig:Neck"}, {"name": "mixamorig:HeadTop_End", "parent": "mixamorig:Head"}, {"name": "headfront", "parent": "mixamorig:Head"}, {"name": "mixamorig:LeftShoulder", "parent": "mixamorig:Spine2"}, {"name": "mixamorig:LeftArm", "parent": "mixamorig:LeftShoulder"}, {"name": "mixamorig:LeftForeArm", "parent": "mixamorig:LeftArm"}, {"name": "mixamorig:LeftHand", "parent": "mixamorig:LeftForeArm"}, {"name": "mixamorig:LeftHandMiddle4", "parent": "mixamorig:LeftHand"}, {"name": "mixamorig:RightShoulder", "parent": "mixamorig:Spine2"}, {"name": "mixamorig:RightArm", "parent": "mixamorig:RightShoulder"}, {"name": "mixamorig:RightForeArm", "parent": "mixamorig:RightArm"}, {"name": "mixamorig:RightHand", "parent": "mixamorig:RightForeArm"}, {"name": "mixamorig:RightHandMiddle4", "parent": "mixamorig:RightHand"}, {"name": "mixamorig:LeftUpLeg", "parent": "mixamorig:Hips"}, {"name": "mixamorig:LeftLeg", "parent": "mixamorig:LeftUpLeg"}, {"name": "mixamorig:LeftFoot", "parent": "mixamorig:LeftLeg"}, {"name": "mixamorig:LeftToeBase", "parent": "mixamorig:LeftFoot"}, {"name": "mixamorig:LeftToe_End", "parent": "mixamorig:LeftToeBase"}, {"name": "mixamorig:RightUpLeg", "parent": "mixamorig:Hips"}, {"name": "mixamorig:RightLeg", "parent": "mixamorig:RightUpLeg"}, {"name": "mixamorig:RightFoot", "parent": "mixamorig:RightLeg"}, {"name": "mixamorig:RightToeBase", "parent": "mixamorig:RightFoot"}, {"name": "mixamorig:RightToe_End", "parent": "mixamorig:RightToeBase"}], "textures": [{"name": "texture_0_normal", "size": [2048, 2048], "png_sha256": "7c6233a7e0c781bd816825243f9241d7b9e5e101bb3e8cdbd8066319ab8c76b4", "pixels_sha256": "888c8bd7b3bb7b742925b1dddebc116043211ff3f32332ee8ede2290bb84a805"}, {"name": "texture_0", "size": [2048, 2048], "png_sha256": "abe1a77a2f8e849ffa0a493c0487bd98adabcc8400ddada83864022d772e8b18", "pixels_sha256": "6617bc9828aecd2c872200339d8315511fff45e2956499708f5d83ad17c30074"}, {"name": "texture_0_metallic-texture_0_roughness", "size": [2048, 2048], "png_sha256": "087a948b2696f8a502ff307eee0252d7ec4432e7b7f4ed53a530977c30ca8abd", "pixels_sha256": "164396ec15904f863390762c678f73eb57effecfeb50bf57f43f53f0d29077c2"}]}, "ironclaw_queen": {"source": "Meshy_AI_Ironclaw_Goblin_Queen_20261207_animate.glb", "sha256": "d5ec30f6bcf8cfbf9a147afc54059fef1c1e417476d78d187c1d8a9ba4e051f1", "joints": [{"name": "mixamorig:Hips", "parent": ""}, {"name": "mixamorig:Spine", "parent": "mixamorig:Hips"}, {"name": "mixamorig:Spine1", "parent": "mixamorig:Spine"}, {"name": "mixamorig:Spine2", "parent": "mixamorig:Spine1"}, {"name": "mixamorig:Neck", "parent": "mixamorig:Spine2"}, {"name": "mixamorig:Head", "parent": "mixamorig:Neck"}, {"name": "mixamorig:HeadTop_End", "parent": "mixamorig:Head"}, {"name": "headfront", "parent": "mixamorig:Head"}, {"name": "mixamorig:LeftShoulder", "parent": "mixamorig:Spine2"}, {"name": "mixamorig:LeftArm", "parent": "mixamorig:LeftShoulder"}, {"name": "mixamorig:LeftForeArm", "parent": "mixamorig:LeftArm"}, {"name": "mixamorig:LeftHand", "parent": "mixamorig:LeftForeArm"}, {"name": "mixamorig:LeftHandMiddle4", "parent": "mixamorig:LeftHand"}, {"name": "mixamorig:RightShoulder", "parent": "mixamorig:Spine2"}, {"name": "mixamorig:RightArm", "parent": "mixamorig:RightShoulder"}, {"name": "mixamorig:RightForeArm", "parent": "mixamorig:RightArm"}, {"name": "mixamorig:RightHand", "parent": "mixamorig:RightForeArm"}, {"name": "mixamorig:RightHandMiddle4", "parent": "mixamorig:RightHand"}, {"name": "mixamorig:LeftUpLeg", "parent": "mixamorig:Hips"}, {"name": "mixamorig:LeftLeg", "parent": "mixamorig:LeftUpLeg"}, {"name": "mixamorig:LeftFoot", "parent": "mixamorig:LeftLeg"}, {"name": "mixamorig:LeftToeBase", "parent": "mixamorig:LeftFoot"}, {"name": "mixamorig:LeftToe_End", "parent": "mixamorig:LeftToeBase"}, {"name": "mixamorig:RightUpLeg", "parent": "mixamorig:Hips"}, {"name": "mixamorig:RightLeg", "parent": "mixamorig:RightUpLeg"}, {"name": "mixamorig:RightFoot", "parent": "mixamorig:RightLeg"}, {"name": "mixamorig:RightToeBase", "parent": "mixamorig:RightFoot"}, {"name": "mixamorig:RightToe_End", "parent": "mixamorig:RightToeBase"}], "textures": [{"name": "texture_0_normal", "size": [2048, 2048], "png_sha256": "2810f912cbde7f9b9ea6750a46a1e62af22a718571d0ede940d14c454098db79", "pixels_sha256": "61c847ba5136907e0c10136c09f8025c873143b3d6a5bd148953d78129cd59e5"}, {"name": "texture_0", "size": [2048, 2048], "png_sha256": "54f19e35c0e6c5c49c0b144cca5479ab76b7685cd7f20946430b0094cebbc58c", "pixels_sha256": "4a39529b418d9bf3c21767a94177d4c0f41d78ba996cd4838cfb63fd56fe33ba"}, {"name": "texture_0_metallic-texture_0_roughness", "size": [2048, 2048], "png_sha256": "48c83f2cbc014e5d9853c77a30dcd68f17360374f4bdc73f90d78dc8f575027c", "pixels_sha256": "490b211b4bca1f2b81277507bdcd6e392cfdd55b00c1e7ee75d8d1613214f2b7"}]}}
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("GOBLIN_ASSET_FAIL ",why)
func mapped(rig:Skeleton3D,name:String)->int:
	for candidate in [name,name.replace(":","_"),name.replace(":","")]:
		var i=rig.find_bone(candidate)
		if i>=0:return i
	return -1
func digest(data:PackedByteArray)->String:
	var context=HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(data)
	return context.finish().hex_encode()
func shot(name:String)->void:
	if DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("FOH_BOUNTY_QA")+"/"+name+".png")
func run()->void:
	var stage=Node3D.new()
	root.add_child(stage)
	var enemies=preload("res://enemy_spawner.gd").new()
	stage.add_child(enemies)
	enemies.set_physics_process(false)
	for variant in 2:
		var id="ironclaw_queen" if variant==0 else "razorclaw"
		var expected:Dictionary=EXPECTED[id]
		var body:CharacterBody3D=ACTOR.spawn(enemies,variant,Vector3(-0.85 if variant==0 else 0.85,0,0),variant)
		check(body!=null,id+" spawn")
		if body==null:quit(1);return
		var rig:Skeleton3D=body.find_child("Skeleton3D",true,false)
		var source:Node3D=(load(ACTOR.MODELS[variant]) as PackedScene).instantiate()
		var reference:Skeleton3D=source.find_child("Skeleton3D",true,false)
		check(rig.get_bone_count()==28,id+" all 28 joints")
		var mapped_bones:Array=[]
		for joint in expected.joints:
			var bone=mapped(rig,joint.name)
			check(bone>=0,id+" supplied joint "+joint.name)
			if bone<0:continue
			mapped_bones.append(bone)
			check(rig.get_bone_parent(bone)==(-1 if joint.parent=="" else mapped(rig,joint.parent)),id+" hierarchy "+joint.name)
			check(rig.get_bone_rest(bone).is_equal_approx(reference.get_bone_rest(bone)),id+" unchanged imported rest "+joint.name)
		check(mapped_bones.size()==28,id+" full source mapping")
		var anim:AnimationPlayer=body.find_child("AnimationPlayer",true,false)
		for clip in ["Walking","Running","Triple_Combo_Attack"]:
			check(anim.get_animation(clip).get_track_count()==56,id+" all source channels "+clip)
		for mesh in body.find_children("*","MeshInstance3D",true,false):
			check(mesh.skin!=null and mesh.skin.get_bind_count()==28,id+" full skin binding")
			for bind in mesh.skin.get_bind_count():check(rig.find_bone(mesh.skin.get_bind_name(bind))>=0,id+" valid skin target")
			for surface in mesh.mesh.get_surface_count():
				var material:StandardMaterial3D=mesh.get_active_material(surface)
				check(material!=null,id+" material")
				check(material.normal_enabled and material.normal_texture!=null,id+" normal channel")
				check(material.metallic_texture!=null and material.roughness_texture!=null,id+" metallic/roughness channels")
				var textures=[material.normal_texture,material.albedo_texture,material.metallic_texture]
				for t in 3:
					var image:Image=textures[t].get_image()
					check(image.get_width()==2048 and image.get_height()==2048,id+" full resolution map "+str(t))
					if image.is_compressed():image.decompress()
					image.convert(Image.FORMAT_RGBA8)
					check(digest(image.get_data().slice(0,2048*2048*4))==expected.textures[t].pixels_sha256,id+" source pixels retained map "+str(t))
				var arrays:Array=mesh.mesh.surface_get_arrays(surface)
				var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
				var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
				var influences:int=bones.size()/arrays[Mesh.ARRAY_VERTEX].size()
				for v in arrays[Mesh.ARRAY_VERTEX].size():
					var total:float=0.0
					for influence in influences:
						var index:int=v*influences+influence
						total+=weights[index]
						if weights[index]>0.0:check(bones[index]>=0 and bones[index]<28,id+" weight target")
					check(absf(total-1.0)<0.02,id+" normalized skin weights")
		source.free()
		print("GOBLIN_ASSET_OK ",id," bones=",rig.get_bone_count()," clips=",anim.get_animation_list())
	var floor=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(6,6)
	floor.mesh=plane
	stage.add_child(floor)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-45,-25,0)
	stage.add_child(sun)
	var env=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color(0.12,0.14,0.16)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color.WHITE
	env.environment.ambient_light_energy=0.65
	stage.add_child(env)
	var cam=Camera3D.new()
	stage.add_child(cam)
	cam.position=Vector3(0,1.4,-4.3)
	cam.look_at(Vector3(0,0.72,0))
	cam.current=true
	await shot("goblin-models-idle")
	for mob in enemies.mobs:
		ACTOR.animate(mob,"attack")
		mob.animator.seek(0.8,true)
		mob.animator.pause()
	await shot("goblin-models-attack")
	print("GOBLIN_ASSET_GATE_RESULT failures=",failures)
	quit(0 if failures.is_empty() else 1)

extends SceneTree
## Builds assets/ogres/*_playable.scn: each supplied ogre with the animations it
## needs, moved over from the Mixamo-named human clips. The supplied .glb files
## are only read. Run again after changing this file or mixamo_retarget.gd:
##   godot --headless --path . -s tools/bake_ogres.gd
const RETARGET:=preload("res://mixamo_retarget.gd")
const SHIFTER:="res://assets/origin_preview_local/unknown_shifter_source.glb"
const AASIMAR:="res://assets/origin_preview_local/unknown_aasimar_source.glb"
## Mixamo bone -> bone in each ogre's rig (the character's left side is +X).
const AXE_MAP:={"Hips":"Bone_000","Spine":"Bone_003","Spine1":"Bone_002","Spine2":"Bone_001","Neck":"Bone_021","Head":"Bone_020",
	"LeftShoulder":"Bone_015","LeftArm":"Bone_014","LeftForeArm":"Bone_013","LeftHand":"Bone_012",
	"RightShoulder":"Bone_019","RightArm":"Bone_018","RightForeArm":"Bone_017","RightHand":"Bone_016",
	"LeftUpLeg":"Bone_007","LeftLeg":"Bone_006","LeftFoot":"Bone_005","LeftToeBase":"Bone_004",
	"RightUpLeg":"Bone_011","RightLeg":"Bone_010","RightFoot":"Bone_009","RightToeBase":"Bone_008"}
const BOULDER_MAP:={"Hips":"Bone_000","Spine":"Bone_001","Spine1":"Bone_035","Spine2":"Bone_034",
	"LeftShoulder":"Bone_045","LeftArm":"Bone_044","LeftForeArm":"Bone_049","LeftHand":"Bone_055",
	"RightShoulder":"Bone_047","RightArm":"Bone_046","RightForeArm":"Bone_052","RightHand":"Bone_057",
	"LeftUpLeg":"Bone_043","LeftLeg":"Bone_042","LeftFoot":"Bone_041","LeftToeBase":"Bone_040",
	"RightUpLeg":"Bone_039","RightLeg":"Bone_038","RightFoot":"Bone_037","RightToeBase":"Bone_036"}
## clip name -> [source file, source clip, looping, stays on the spot, arms]
## arms: "" both arms follow the source; "hold" they stay on the weapon; "twin"
## the left arm repeats the right arm, so both hands stay on one two-handed weapon.
const CLIPS_AXE:={"Idle":[SHIFTER,"Idle_03",true,true,"hold"],"Walk":[SHIFTER,"Walking",true,true,"hold"],"Run":[SHIFTER,"Running",true,true,"hold"],
	"Attack":[AASIMAR,"Right_Hand_Sword_Slash",false,true,"twin"]}
const ARMS:=["LeftShoulder","LeftArm","LeftForeArm","LeftHand","RightShoulder","RightArm","RightForeArm","RightHand"]
const LEFT_ARM:=["LeftShoulder","LeftArm","LeftForeArm","LeftHand"]
const TWIN:={"Bone_015":"Bone_019","Bone_014":"Bone_018","Bone_013":"Bone_017","Bone_012":"Bone_016"}
## The axe is one piece of the mesh, joined to both hands. Every vertex of the
## handle and the blade goes to the right hand, so it stays whole.
const AXE_CENTRE:=Vector3(-0.143,0.844,0.802)
const AXE_AXIS:=Vector3(0.886,-0.066,0.46)
const AXE_HEAD_BONE:="Bone_023"
const AXE_HOLDER:="Bone_016"
const HAND_BONES:=["Bone_012","Bone_016","Bone_022","Bone_024","Bone_025","Bone_026","Bone_027","Bone_029","Bone_030","Bone_031","Bone_032","Bone_033"]
const CLIPS_BOULDER:={"Idle":[SHIFTER,"Idle_03",true,true,""],"Walk":[SHIFTER,"Walking",true,true,""],"Run":[SHIFTER,"Running",true,true,""],
	"Attack":[SHIFTER,"Punch_Combo_1",false,true,""],"Throw":[SHIFTER,"Female_Crouch_Pick_Throw_Forward",false,true,""]}
const OGRES:=[
	["res://assets/ogres/axe_ogre.glb","res://assets/ogres/axe_ogre_playable.scn",AXE_MAP,CLIPS_AXE,"AxeOgre"],
	["res://assets/ogres/boulder_ogre.glb","res://assets/ogres/boulder_ogre_playable.scn",BOULDER_MAP,CLIPS_BOULDER,"BoulderOgre"]]

func _init()->void:_run.call_deferred()

func _own(node:Node,top:Node)->void:
	for child in node.get_children():
		child.owner=top
		child.scene_file_path=""
		_own(child,top)

func _bind_names(skin:Skin,rig:Skeleton3D)->PackedStringArray:
	var names:=PackedStringArray()
	for i in skin.get_bind_count():
		var named:=str(skin.get_bind_name(i))
		names.append(named if named!="" else rig.get_bone_name(skin.get_bind_bone(i)))
	return names

func _lock_axe(mesh_node:MeshInstance3D,rig:Skeleton3D)->void:
	var names:=_bind_names(mesh_node.skin,rig)
	var holder:=names.find(AXE_HOLDER)
	var axis:=AXE_AXIS.normalized()
	var source:=mesh_node.mesh as ArrayMesh
	var result:=ArrayMesh.new()
	var moved:=0
	for surface in source.get_surface_count():
		var arrays:=source.surface_get_arrays(surface)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var per:=bones.size()/points.size()
		for v in points.size():
			var best:=0
			for k in per:
				if weights[v*per+k]>weights[v*per+best]:best=k
			var name:=names[bones[v*per+best]]
			var is_axe:=name==AXE_HEAD_BONE
			if not is_axe and name in HAND_BONES:
				var offset:=points[v]-AXE_CENTRE
				var along:=offset.dot(axis)
				is_axe=(offset-axis*along).length()<0.065 and along>-0.65 and along<0.96
			if is_axe:
				for k in per:
					bones[v*per+k]=0
					weights[v*per+k]=0.0
				bones[v*per]=holder
				weights[v*per]=1.0
				moved+=1
		arrays[Mesh.ARRAY_BONES]=bones
		arrays[Mesh.ARRAY_WEIGHTS]=weights
		var flags:int=source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
		result.surface_set_material(surface,source.surface_get_material(surface))
	mesh_node.mesh=result
	print("AXE vertices locked to the right hand: ",moved)

func _run()->void:
	var sources:={}
	for entry in OGRES:
		var model:Node3D=(load(entry[0]) as PackedScene).instantiate()
		var rig:=model.find_child("Skeleton3D",true,false) as Skeleton3D
		var rig_path:=str(model.get_path_to(rig))
		var library:=AnimationLibrary.new()
		for name in entry[3]:
			var spec:Array=entry[3][name]
			if not sources.has(spec[0]):
				var figure:Node3D=(load(spec[0]) as PackedScene).instantiate()
				sources[spec[0]]=[figure,figure.find_child("Skeleton3D",true,false),figure.find_child("AnimationPlayer",true,false)]
			var src:Array=sources[spec[0]]
			var source_clip:Animation=(src[2] as AnimationPlayer).get_animation(spec[1])
			if source_clip==null:push_error("missing clip "+spec[1]);continue
			var use:Dictionary=entry[2].duplicate()
			var copy:Dictionary={}
			if str(spec[4])=="hold":
				for arm in ARMS:use.erase(arm)
			elif str(spec[4])=="twin":
				for arm in LEFT_ARM:use.erase(arm)
				copy=TWIN
			var made:=RETARGET.convert(rig,RETARGET.offset(rig,model),rig_path,src[1],RETARGET.offset(src[1],src[0]),source_clip,use,spec[2],spec[3],0.0,copy)
			library.add_animation(name,made)
			print("CLIP ",entry[4]," ",name," <- ",spec[1]," ",snappedf(made.length,0.01),"s")
		if entry[4]=="AxeOgre":
			for part in model.find_children("*","MeshInstance3D",true,false):
				if (part as MeshInstance3D).skin!=null:_lock_axe(part,rig)
		for old in model.find_children("*","AnimationPlayer",true,false):
			old.get_parent().remove_child(old)
			old.free()
		var player:=AnimationPlayer.new()
		player.name="AnimationPlayer"
		model.add_child(player)
		player.add_animation_library("",library)
		model.name=entry[4]
		model.scene_file_path=""
		_own(model,model)
		var packed:=PackedScene.new()
		packed.pack(model)
		print("BAKE ",entry[1]," ",ResourceSaver.save(packed,entry[1],ResourceSaver.FLAG_COMPRESS))
		model.free()
	quit()

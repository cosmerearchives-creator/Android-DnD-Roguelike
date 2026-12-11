extends SceneTree
## Builds assets/gnome_staff/gnome_playable.scn from the supplied rigged-staff
## gnome: the bone names the game expects, with her animations stored inside.
## The supplied files are only read. Run again after changing the animations:
##   godot --headless --path . -s tools/bake_gnome_playable.gd
const SUPPLIED:="res://assets/gnome_staff/gnome_staff_rigged.glb"
const OUT:="res://assets/gnome_staff/gnome_playable.scn"
const CLIPS:=preload("res://gnome_staff_animations.gd")
## Bench animations used on the character select screen.
const SEATING:="res://assets/origin_preview_local/unknown_gnome_sitting_source.glb"
const SEAT_CLIPS:=["Sit_and_Doze_Off","Stand_to_Sit_Transition_M","Sit_to_standTransition_Female_2"]

## Her colour texture, used to tell skin from wood where hand meets staff.
const COLOUR:="res://assets/gnome_staff/gnome_staff_rigged_texture_0.png"

func _init()->void:_run.call_deferred()

## The supplied mesh joins her fingers to the staff. This gives every triangle
## to one side or the other, so the staff can slide or be put away cleanly.
func _separate_staff(mesh_node:MeshInstance3D,rig:Skeleton3D)->void:
	var skin:=mesh_node.skin
	var hand_bind:=-1
	var staff_binds:={}
	var staff_bone:=rig.find_bone(CLIPS.STAFF_BONE)
	for i in skin.get_bind_count():
		var bone:int=rig.find_bone(skin.get_bind_name(i)) if str(skin.get_bind_name(i))!="" else skin.get_bind_bone(i)
		if bone==rig.get_bone_parent(staff_bone):hand_bind=i
		var up:=bone
		while up>=0:
			if up==staff_bone:
				staff_binds[i]=true
				break
			up=rig.get_bone_parent(up)
	var image:=Image.load_from_file(ProjectSettings.globalize_path(COLOUR))
	var source:=mesh_node.mesh as ArrayMesh
	var result:=ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays:=source.surface_get_arrays(surface)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var per:=bones.size()/points.size()
		var share:=PackedFloat32Array()
		share.resize(points.size())
		for v in points.size():
			for k in per:
				if staff_binds.has(bones[v*per+k]):share[v]+=weights[v*per+k]
		var made:={} # [old vertex, is staff] -> new vertex
		var order:PackedInt32Array=[] # old vertex for each new one
		var side:PackedByteArray=[]
		var new_indices:PackedInt32Array=[]
		for t in range(0,indices.size(),3):
			var tri:=[indices[t],indices[t+1],indices[t+2]]
			var centre:Vector3=(points[tri[0]]+points[tri[1]]+points[tri[2]])/3.0
			var average:float=(share[tri[0]]+share[tri[1]]+share[tri[2]])/3.0
			var is_staff:=average>0.5
			# Beyond her arm's reach above and below the fist, everything is staff.
			if centre.x<-0.26 and (centre.y>0.815 or centre.y<0.66):is_staff=true
			var touched:float=maxf(share[tri[0]],maxf(share[tri[1]],share[tri[2]]))
			if touched>0.01 and centre.y>0.68 and centre.y<0.815 and centre.x<-0.29:
				var uv:Vector2=(uvs[tri[0]]+uvs[tri[1]]+uvs[tri[2]])/3.0
				var colour:=image.get_pixel(clampi(int(fposmod(uv.x,1.0)*image.get_width()),0,image.get_width()-1),clampi(int(fposmod(uv.y,1.0)*image.get_height()),0,image.get_height()-1))
				var skin_colour:=colour.r>0.62 and colour.g>0.38
				var from_shaft:=Vector2(centre.x+0.332,centre.z+0.001).length()
				# Pale carving just above her fist can pass for skin.
				if centre.y>0.772 and centre.x<-0.3 and from_shaft<0.06:continue
				# Wood hugging the shaft is dropped; a clean length replaces it.
				if not skin_colour and (from_shaft<0.018 or (from_shaft<0.034 and centre.x<-0.316)):continue
				is_staff=false
			for old in tri:
				var key:=Vector2i(old,1 if is_staff else 0)
				if not made.has(key):
					made[key]=order.size()
					order.append(old)
					side.append(1 if is_staff else 0)
				new_indices.append(made[key])
		var out:=[]
		out.resize(Mesh.ARRAY_MAX)
		for kind in Mesh.ARRAY_MAX:
			if arrays[kind]==null or kind==Mesh.ARRAY_INDEX:continue
			var data=arrays[kind]
			var stride:int=data.size()/points.size()
			var copy=data.duplicate()
			copy.resize(order.size()*stride)
			for v in order.size():
				for k in stride:copy[v*stride+k]=data[order[v]*stride+k]
			out[kind]=copy
		var out_bones:PackedInt32Array=out[Mesh.ARRAY_BONES]
		var out_weights:PackedFloat32Array=out[Mesh.ARRAY_WEIGHTS]
		for v in order.size():
			var total:=0.0
			for k in per:
				var slot:=v*per+k
				var on_staff:=staff_binds.has(out_bones[slot])
				if side[v]==1 and not on_staff:out_weights[slot]=0.0
				elif side[v]==0 and on_staff:out_bones[slot]=hand_bind
				total+=out_weights[slot]
			if total<0.001:
				# A staff triangle corner with no staff weight yet.
				for k in per:out_weights[v*per+k]=0.0
				out_bones[v*per]=_staff_bind(skin,rig,CLIPS.STAFF_BONE)
				out_weights[v*per]=1.0
			else:
				for k in per:out_weights[v*per+k]/=total
		out[Mesh.ARRAY_BONES]=out_bones
		out[Mesh.ARRAY_WEIGHTS]=out_weights
		_add_shaft(out,new_indices,arrays,share,per,_staff_bind(skin,rig,CLIPS.STAFF_BONE))
		out[Mesh.ARRAY_INDEX]=new_indices
		var flags:int=source.surface_get_format(surface)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out,[],{},flags)
		result.surface_set_material(surface,source.surface_get_material(surface))
		print("SPLIT surface ",surface," verts ",points.size()," -> ",order.size())
	mesh_node.mesh=result

## A length of staff where her fist used to be part of it. Its wood is taken
## from the longest plain triangle of the shaft below her hand.
func _add_shaft(out:Array,indices:PackedInt32Array,old:Array,share:PackedFloat32Array,per:int,bind:int)->void:
	var points:PackedVector3Array=old[Mesh.ARRAY_VERTEX]
	var uvs:PackedVector2Array=old[Mesh.ARRAY_TEX_UV]
	var old_indices:PackedInt32Array=old[Mesh.ARRAY_INDEX]
	var wood:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
	var longest:=0.0
	for t in range(0,old_indices.size(),3):
		var tri:=[old_indices[t],old_indices[t+1],old_indices[t+2]]
		var low:=INF
		var high:=-INF
		var plain:=true
		for v in tri:
			low=minf(low,points[v].y)
			high=maxf(high,points[v].y)
			if share[v]<0.99:plain=false
		if plain and high<0.68 and high-low>longest:
			longest=high-low
			wood=[uvs[tri[0]],uvs[tri[1]],uvs[tri[2]]]
	var verts:PackedVector3Array=out[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=out[Mesh.ARRAY_NORMAL]
	var out_uvs:PackedVector2Array=out[Mesh.ARRAY_TEX_UV]
	var tangents=out[Mesh.ARRAY_TANGENT]
	var bones:PackedInt32Array=out[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=out[Mesh.ARRAY_WEIGHTS]
	var first:=verts.size()
	const SIDES:=8
	const RINGS:=7
	for ring in RINGS:
		var h:=float(ring)/(RINGS-1)
		var y:=lerpf(0.655,0.845,h)
		for s in SIDES+1:
			var angle:=TAU*s/SIDES
			var out_dir:=Vector3(cos(angle),0,sin(angle))
			verts.append(Vector3(-0.333,y,-0.001)+out_dir*0.0135)
			normals.append(out_dir)
			var along:=0.1+0.8*h
			var across:float=pingpong(float(s)/SIDES*2.0,1.0)*(1.0-along)
			out_uvs.append(wood[0]+(wood[1]-wood[0])*along+(wood[2]-wood[0])*across)
			if tangents!=null:
				var side_dir:=Vector3(-sin(angle),0,cos(angle))
				for value in [side_dir.x,side_dir.y,side_dir.z,1.0]:tangents.append(value)
			for k in per:
				bones.append(bind if k==0 else 0)
				weights.append(1.0 if k==0 else 0.0)
	for ring in RINGS-1:
		for s in SIDES:
			var a:=first+ring*(SIDES+1)+s
			var b:=a+SIDES+1
			indices.append_array([a,a+1,b,a+1,b+1,b])
	out[Mesh.ARRAY_VERTEX]=verts
	out[Mesh.ARRAY_NORMAL]=normals
	out[Mesh.ARRAY_TEX_UV]=out_uvs
	out[Mesh.ARRAY_TANGENT]=tangents
	out[Mesh.ARRAY_BONES]=bones
	out[Mesh.ARRAY_WEIGHTS]=weights

func _staff_bind(skin:Skin,rig:Skeleton3D,name:String)->int:
	for i in skin.get_bind_count():
		if str(skin.get_bind_name(i))==name or (str(skin.get_bind_name(i))=="" and skin.get_bind_bone(i)==rig.find_bone(name)):return i
	return 0

func _own(node:Node,top:Node)->void:
	for child in node.get_children():
		child.owner=top
		child.scene_file_path=""
		_own(child,top)

func _run()->void:
	var model:Node3D=(load(SUPPLIED) as PackedScene).instantiate()
	var rig:=model.find_child("Skeleton3D",true,false) as Skeleton3D
	var runtime:AnimationPlayer=CLIPS.install(model)
	var names:={}
	for bone in CLIPS.MAP:names[bone]="mixamorig_"+CLIPS.MAP[bone][0]
	names[CLIPS.STAFF_BONE]="gnome_staff"
	var rig_path:=str(model.get_path_to(rig))
	var main:=AnimationLibrary.new()
	var idles:=AnimationLibrary.new()
	var poses:Animation
	for clip in runtime.get_animation_list():
		var copy:Animation=runtime.get_animation(clip).duplicate(true)
		for track in copy.get_track_count():
			var bone:=str(copy.track_get_path(track).get_subname(0))
			copy.track_set_path(track,NodePath(rig_path+":"+str(names.get(bone,bone))))
		if clip=="Idle":
			poses=copy
			main.add_animation("Idle_03",copy)
			for name in ["Idle_03","Idle_10","Idle_4"]:idles.add_animation(name,copy)
		else:main.add_animation(clip,copy)
	idles.set_meta("authored",true)
	var seats:=AnimationLibrary.new()
	var sitter:Node3D=(load(SEATING) as PackedScene).instantiate()
	var sit_rig:=sitter.find_child("Skeleton3D",true,false) as Skeleton3D
	var sit_player:=sitter.find_child("AnimationPlayer",true,false) as AnimationPlayer
	for clip in SEAT_CLIPS:
		var made:Animation=CLIPS._convert(rig,CLIPS._offset(rig,model),rig_path,sit_rig,CLIPS._offset(sit_rig,sitter),sit_player.get_animation(clip),clip)
		made.loop_mode=Animation.LOOP_LINEAR if clip=="Sit_and_Doze_Off" else Animation.LOOP_NONE
		for track in made.get_track_count():
			var bone:=str(made.track_get_path(track).get_subname(0))
			made.track_set_path(track,NodePath(rig_path+":"+str(names.get(bone,bone))))
		seats.add_animation(clip,made)
	seats.set_meta("authored",true)
	sitter.free()
	model.remove_child(runtime)
	runtime.free()
	for old in model.find_children("*","AnimationPlayer",true,false):
		old.get_parent().remove_child(old)
		old.free()
	for part in model.find_children("*","MeshInstance3D",true,false):
		if (part as MeshInstance3D).skin!=null:_separate_staff(part,rig)
	# Rename bones, and the skin entries that refer to them by name.
	for bone in rig.get_bone_count():
		var name:=rig.get_bone_name(bone)
		if names.has(name):rig.set_bone_name(bone,names[name])
	for part in model.find_children("*","MeshInstance3D",true,false):
		var mesh:=part as MeshInstance3D
		if mesh.skin!=null:
			var skin:Skin=mesh.skin.duplicate()
			for i in skin.get_bind_count():
				var bound:=str(skin.get_bind_name(i))
				if names.has(bound):skin.set_bind_name(i,names[bound])
			mesh.skin=skin
	# Stand in the idle pose even when nothing is playing (inventory portrait).
	for track in poses.get_track_count():
		var bone:=rig.find_bone(str(poses.track_get_path(track).get_subname(0)))
		if bone<0:continue
		if poses.track_get_type(track)==Animation.TYPE_ROTATION_3D:rig.set_bone_pose_rotation(bone,poses.track_get_key_value(track,0))
		elif poses.track_get_type(track)==Animation.TYPE_POSITION_3D:rig.set_bone_pose_position(bone,poses.track_get_key_value(track,0))
	var player:=AnimationPlayer.new()
	player.name="AnimationPlayer"
	model.add_child(player)
	player.add_animation_library("",main)
	player.add_animation_library("origin_retarget",idles)
	player.add_animation_library("origin_seating",seats)
	model.name="GnomePlayable"
	model.scene_file_path=""
	_own(model,model)
	var packed:=PackedScene.new()
	packed.pack(model)
	print("BAKE ",ResourceSaver.save(packed,OUT,ResourceSaver.FLAG_COMPRESS)," bones=",rig.get_bone_count()," clips=",main.get_animation_list())
	model.free()
	quit()

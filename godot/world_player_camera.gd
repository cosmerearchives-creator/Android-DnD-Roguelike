extends Node
## Existing player behavior extracted without changing world tick order.
var game:Node3D

func _ready()->void:
	game=get_parent()

var first_person_meshes:Array[Dictionary]=[]

func _camera_character_height()->float:
	# Keep the existing adjustable-body path unchanged for original creator
	# characters. Only predefined source avatars bypass those appearance scales.
	if not is_instance_valid(game.player):return 1.70
	var collider=game.player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var capsule=collider.shape as CapsuleShape3D if collider!=null else null
	var fallback:float=capsule.height if capsule!=null else 1.70
	if not game._is_predefined_origin():
		return fallback
	var visual=game.player.get_node_or_null("CharacterVisual") as Node3D
	if visual==null:return fallback
	# The original supplied 28-bone rig is the authority for character size.
	# Bone names and rest poses are never changed. Head is used over hair/hat,
	# staff and equipment meshes so accessories cannot elevate the camera.
	var skeleton=visual.find_child("Skeleton3D",true,false) as Skeleton3D
	if skeleton!=null:
		for name in ["mixamorig_Head","mixamorig_HeadTop_End","Head"]:
			var index:int=skeleton.find_bone(name)
			if index>=0:
				var head:Vector3=game.player.to_local(skeleton.to_global(skeleton.get_bone_global_pose(index).origin))
				if is_finite(head.y) and head.y>0.30 and head.y<3.50:
					return head.y+0.12
	# A conservative fallback only if the source head bone is unavailable:
	# the visible original skinned geometry, excluding child equipment meshes.
	var top:float=0.0
	for node in visual.find_children("*","MeshInstance3D",true,false):
		var instance=node as MeshInstance3D
		if instance==null or instance.skin==null:continue
		for corner in 8:
			var bound:Vector3=game.player.to_local(instance.to_global(instance.get_aabb().get_endpoint(corner)))
			top=maxf(top,bound.y)
	if top>0.30 and top<3.50:return top
	return fallback

func _camera_eye_height()->float:
	if not is_instance_valid(game.player):return 1.57
	if game._is_predefined_origin():
		# Eyes are slightly below the original head-top / head joint.
		return clampf(_camera_character_height()-0.10,0.38,2.7)
	return 1.57*game.APPEARANCE.body_scale(game.APPEARANCE.settings()).y

func _camera_third_person_focus_height()->float:
	if game._is_predefined_origin():
		# Shoulder / upper-torso framing; eyes are used for first person only.
		return clampf(_camera_character_height()*0.68,0.28,2.0)
	return _camera_eye_height()

func _save_camera_preferences() -> void:
	var preferences= game.get_node_or_null("/root/DesktopFullscreen")
	if preferences != null:
		preferences.save_camera(game.first_person,game.camera_angle,game.camera_ortho_size,game.pc_camera_distance,game.camera_fov)

func set_first_person(enabled: bool) -> void:
	game.first_person = enabled
	_save_camera_preferences()
	game.camera.projection = Camera3D.PROJECTION_PERSPECTIVE if enabled or game.pc_mode else Camera3D.PROJECTION_ORTHOGONAL
	if is_instance_valid(game.hud) and not game.pc_mode:
		game.hud.mobile_first_person=enabled
		game.hud.queue_redraw()
	# Originals are restored when returning to third person. Character rigs,
	# textures and animation resources are never altered on disk.
	for entry in first_person_meshes:
		if is_instance_valid(entry.instance):
			(entry.instance as MeshInstance3D).mesh = entry.original
	if not enabled: return
	if not first_person_meshes.is_empty():
		for entry in first_person_meshes:
			if is_instance_valid(entry.instance):
				(entry.instance as MeshInstance3D).mesh = entry.filtered
		return
	var model= game.player.get_node_or_null("CharacterVisual")
	if model == null: return
	for child in model.find_children("*","MeshInstance3D",true,false):
		var instance= child as MeshInstance3D
		if instance == null or instance.mesh == null: continue
		var source_mesh= instance.mesh as ArrayMesh
		if source_mesh == null: continue
		var truncated= _first_person_body_mesh(source_mesh)
		if truncated == null: continue
		first_person_meshes.append({"instance":instance,"original":instance.mesh,"filtered":truncated})
		instance.mesh = truncated

func _first_person_body_mesh(original: ArrayMesh) -> ArrayMesh:
	# Both human models use one skinned mesh, so hiding a separate Head
	# MeshInstance would also hide the chest, legs and feet. Keep skinned
	# surfaces intact except triangles in the head/face above 1.43m.
	var result= ArrayMesh.new()
	for surface in original.get_surface_count():
		if original.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES: return null
		var arrays= original.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indexes: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if indexes.is_empty(): return null
		var kept= PackedInt32Array()
		for i in range(0,indexes.size(),3):
			if i+2>=indexes.size(): break
			var a: int = indexes[i]
			var b: int = indexes[i+1]
			var c: int = indexes[i+2]
			if points[a].y < 1.43 and points[b].y < 1.43 and points[c].y < 1.43:
				kept.append_array(PackedInt32Array([a,b,c]))
		arrays[Mesh.ARRAY_INDEX] = kept
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		result.surface_set_material(surface,original.surface_get_material(surface))
	return result

## Room kept between the camera and the ground.
const GROUND_CLEAR:=0.3

## Where the camera can be without going under the ground: if the line from the character to
## where it wants to be dips below, it stops short on that same line, so the aim is unchanged.
func above_ground(focus:Vector3,wanted:Vector3)->Vector3:
	if game.procedural_expedition_mode:
		# The Wilds' terrain height is known everywhere.
		var last:=0.0
		for i in range(1,41):
			var along:=i/40.0
			if _under(focus.lerp(wanted,along)):
				var low:=last
				var high:=along
				for step in 7:
					var middle:=(low+high)*0.5
					if _under(focus.lerp(wanted,middle)):high=middle
					else:low=middle
				return focus.lerp(wanted,low)
			last=along
		return wanted
	# Elsewhere, ask the physics floor. Walls are left alone.
	if not game.is_inside_tree():return wanted
	var query:=PhysicsRayQueryParameters3D.create(game.to_global(focus),game.to_global(wanted+Vector3.DOWN*GROUND_CLEAR),1)
	if game.player is CollisionObject3D:query.exclude=[game.player.get_rid()]
	var hit:Dictionary=game.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit.normal as Vector3).y<0.6:return wanted
	var floor_at:Vector3=game.to_local(hit.position)
	return floor_at.lerp(focus,0.05)+Vector3.UP*GROUND_CLEAR

func _under(at:Vector3)->bool:
	return at.y<preload("res://procedural_expedition_data.gd").height_at(at.x,at.z)+GROUND_CLEAR

func update_camera()->void:
	if game.pc_mode or game.first_person:
		game.camera.v_offset = 0.0
		game.camera.h_offset = 0.0
		var cam_eye=game.player.position+Vector3.UP*game._camera_eye_height()
		var cam_focus=game.player.position+Vector3.UP*game._camera_third_person_focus_height()
		var orbit= Vector3(0,0,game.pc_camera_distance).rotated(Vector3.RIGHT,-game.camera_pitch).rotated(Vector3.UP,game.camera_yaw)
		# First-person eye height follows the current source model's original
		# head bone. Third-person orbit follows upper torso rather than a fixed
		# human-size appearance setting, preserving distance, pitch and yaw.
		game.camera.position = cam_eye - Vector3(0,0,0.30).rotated(Vector3.UP,game.camera_yaw) if game.first_person else cam_focus + orbit
		game.camera.rotation = Vector3(-game.camera_pitch,game.camera_yaw,0)
	else:
		var pitch= deg_to_rad(game.camera_angle)
		game.camera.position = game.player.position + Vector3(0,20*sin(pitch),20*cos(pitch)).rotated(Vector3.UP,game.yaw)
		game.camera.rotation = Vector3(-pitch,game.yaw,0)
	if not game.first_person:
		game.camera.position=above_ground(game.player.position+Vector3.UP*game._camera_third_person_focus_height(),game.camera.position)
	# Landscape gameplay stays centered, like desktop. The translucent mobile
	# controls occupy only the bottom edge rather than a portrait-height footer.
	if not game.pc_mode:
		game.camera.v_offset = 0.0
		game.camera.h_offset = 0.0
	if game.class_effect_active("Harmless Tremor"):
		game.camera.v_offset=0.018*sin(float(game.class_spell_effects["Harmless Tremor"])*14.0)

func handle_mouse(event:InputEvent)->bool:
	if event is InputEventMouseButton:
		var mouse:InputEventMouseButton=event
		if mouse.pressed and not game.menu_panel.visible and not is_instance_valid(game.inventory_panel) and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var increment= -0.5 if mouse.button_index==MOUSE_BUTTON_WHEEL_UP else 0.5
			if game.first_person:
				game.camera_fov = clampf(game.camera_fov + increment*4.0,55.0,95.0)
				game.camera.fov = game.camera_fov
			else:
				game.pc_camera_distance = clampf(game.pc_camera_distance+increment,2.0,15.0)
			game._save_camera_preferences()
			game.get_viewport().set_input_as_handled()
			return true
	if event is InputEventMouseMotion and game.mouse_looking:
		game.camera_yaw -= event.relative.x * game.MOUSE_SENSITIVITY
		game.camera_pitch = clampf(game.camera_pitch+event.relative.y*game.MOUSE_SENSITIVITY,deg_to_rad(-75),deg_to_rad(85))
		game.get_viewport().set_input_as_handled()
		return true
	return false

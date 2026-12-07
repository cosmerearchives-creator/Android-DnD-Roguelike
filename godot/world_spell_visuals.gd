extends Node
## Owns spell presentation and persistent visual resources, never combat spending.
## Geometry remains in world space under the world root; no new rendering layer.
const CANTRIP_VFX=preload("res://cantrip_cast_vfx.gd")
const SACRED_FLAME_VFX=preload("res://sacred_flame_visual.gd")
var game:Node3D
var _spell_aim_outline:MeshInstance3D
var fog_cloud_visual:MeshInstance3D
var faerie_fire_lights:Array[OmniLight3D]=[]

func _ready()->void:
	game=get_parent()

func _preview_spell_point(point: Vector3) -> void:
	var spell= game.pending_ground_spell
	if not game._spell_point_is_valid(spell, point):
		game._spell_aim_point = null
		if is_instance_valid(_spell_aim_outline): _spell_aim_outline.hide()
		return
	if game._spell_aim_point is Vector3 and game._spell_aim_point.distance_squared_to(point) < 0.02: return
	game._spell_aim_point = point
	if not is_instance_valid(_spell_aim_outline):
		_spell_aim_outline = MeshInstance3D.new()
		_spell_aim_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spell_aim_outline.mesh = ImmediateMesh.new()
		var outline_material= StandardMaterial3D.new()
		outline_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		outline_material.vertex_color_use_as_albedo = true
		_spell_aim_outline.material_override = outline_material
		game.add_child(_spell_aim_outline)
	_spell_aim_outline.show()
	var surface= _spell_aim_outline.mesh as ImmediateMesh
	surface.clear_surfaces()
	var warns= (spell == "Sleep" and game.player.global_position.distance_to(point) <= 20.0 * game.FOOT) or (spell == "Grease" and game.CLASS_CASTING.in_grease(game.player.global_position, point, game.FOOT))
	var outline_color= Color("#ff8b67") if warns else Color("#f3d577")
	var vertices= PackedVector3Array()
	var center= point + Vector3.UP * 0.06
	if spell in ["Burning Hands", "Thunderwave"]:
		var view= game._spell_direction(point)
		var forward= Vector3(view.x, 0, view.y) * 15.0 * game.FOOT
		var side= Vector3(-view.y, 0, view.x) * 7.5 * game.FOOT
		center = game.player.global_position + Vector3.UP * 0.06
		if spell == "Burning Hands":
			vertices = PackedVector3Array([center, center + forward + side, center + forward - side, center])
		else:
			vertices = PackedVector3Array([center + side, center + forward + side, center + forward - side, center - side, center + side])
	elif spell in ["Grease", "Faerie Fire", "Create or Destroy Water"]:
		var side= 5.0 * game.FOOT if spell == "Grease" else 10.0 * game.FOOT if spell=="Faerie Fire" else game._water_area_half_width(game._spell_slot_level(spell))
		for offset in [Vector3(-side,0,-side), Vector3(side,0,-side), Vector3(side,0,side), Vector3(-side,0,side), Vector3(-side,0,-side)]:
			vertices.append(center + offset)
	else:
		var radius= 20.0 * game.FOOT if spell == "Sleep" else 20.0 * game.FOOT * maxi(1, game._spell_slot_level(spell)) if spell == "Fog Cloud" else 5.0 * game.FOOT
		for segment in 33:
			var angle= TAU * segment / 32.0
			vertices.append(center + Vector3(cos(angle),0,sin(angle)) * radius)
	surface.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	surface.surface_set_color(outline_color)
	for vertex in vertices: surface.surface_add_vertex(vertex)
	surface.surface_end()
	if warns:
		_spell_preview_ring(surface, game.player.global_position, Color("#ffb568"))
		game._show_combat_notice("This area can affect you. You can still cast.")
	if not is_instance_valid(game.enemies) or spell not in ["Sleep", "Grease", "Burning Hands", "Thunderwave"]: return
	for mob in game.enemies.mobs:
		var hostile: CharacterBody3D = mob.get("body")
		if not game.enemies.target_is_alive(hostile): continue
		var position= hostile.global_position
		var inside= false
		match spell:
			"Sleep": inside = position.distance_to(point) <= 20.0 * game.FOOT
			"Grease": inside = game.CLASS_CASTING.in_grease(position, point, game.FOOT)
			_:
				var offset= position - game.player.global_position
				inside = absf(offset.y) <= 15.0 * game.FOOT and game.CLASS_CASTING.in_self_area(spell,
					Vector2(offset.x, offset.z), game._spell_direction(point), game.FOOT)
				inside = inside and not game._line_blocked(game.player, hostile) and game._can_attack_target(hostile)
		if inside: _spell_preview_ring(surface, position, Color("#ee776a"))

func _spell_preview_ring(surface: ImmediateMesh, point: Vector3, color: Color) -> void:
	surface.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	surface.surface_set_color(color)
	for segment in 13:
		var angle= TAU * segment / 12.0
		surface.surface_add_vertex(point + Vector3(cos(angle) * 0.45, 0.09, sin(angle) * 0.45))
	surface.surface_end()

func _move_spell_preview(screen_position: Vector2) -> void:
	var point: Variant = game._spell_ground_point(screen_position)
	if point is Vector3: _preview_spell_point(point)

func _clear_faerie_fire()->void:
	for light in faerie_fire_lights:
		if not is_instance_valid(light):continue
		var parent=light.get_parent()
		if parent!=null:parent.remove_child(light)
		light.queue_free()
	faerie_fire_lights.clear()

func _mark_faerie_fire(body:Node3D)->void:
	var light=OmniLight3D.new()
	light.name="FaerieFireLight"
	light.position=Vector3.UP*0.8
	light.light_color=Color("#b09af1")
	light.light_energy=0.65
	light.omni_range=10.0*game.FOOT
	body.add_child(light)
	faerie_fire_lights.append(light)

func _sync_fog_cloud_visual()->void:
	var active=str(game.player_concentration.get("spell",""))=="Fog Cloud" and game.player_concentration.has("point")
	if not active or not game._spell_area_visible(game.player_concentration.point):
		if is_instance_valid(fog_cloud_visual):
			fog_cloud_visual.queue_free()
			fog_cloud_visual=null
		return
	if not is_instance_valid(fog_cloud_visual):
		fog_cloud_visual=MeshInstance3D.new()
		var mesh=SphereMesh.new()
		mesh.radial_segments=20
		mesh.rings=10
		fog_cloud_visual.mesh=mesh
		var material=StandardMaterial3D.new()
		material.albedo_color=Color(0.67,0.72,0.76,0.63)
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
		fog_cloud_visual.material_override=material
		fog_cloud_visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		game.add_child(fog_cloud_visual)
	var sphere= fog_cloud_visual.mesh as SphereMesh
	sphere.radius = float(game.player_concentration.get("radius", 20.0 * game.FOOT))
	sphere.height = 2.0 * sphere.radius
	fog_cloud_visual.global_position=game.player_concentration.point

func _play_sacred_flame_visual(target:CharacterBody3D,saved:bool,damage:int=0,cast_number:int=0)->void:
	if not is_instance_valid(target):return
	var effect:Node3D=SACRED_FLAME_VFX.new()
	effect.name="SacredFlameVFX_%d" % cast_number
	# Configure the damage/save result BEFORE _ready builds the 3D label,
	# colors and audio. Otherwise the first frame can display -0 RADIANT.
	effect.configure(target,saved,damage)
	game.add_child(effect)

func _play_cantrip_visual(spell:String,target:CharacterBody3D=null,damage_type:String="")->void:
	if not is_instance_valid(game.player):return
	var origin:Vector3=game.player.global_position+Vector3.UP*1.15
	var destination:Vector3=origin
	if is_instance_valid(target):
		destination=target.global_position+Vector3.UP*0.9
	var effect:Node3D=CANTRIP_VFX.new()
	effect.name="CantripVFX_"+spell.replace(" ","")
	effect.configure(spell,origin,destination,is_instance_valid(target),damage_type)
	game.add_child(effect)

func _play_spell_area_visual(spell:String,point:Vector3)->void:
	var radii:Dictionary={"Sleep":20.0,"Fog Cloud":20.0,"Grease":5.0,"Faerie Fire":10.0,"Create or Destroy Water":15.0,"Burning Hands":15.0,"Thunderwave":7.5,"Thaumaturgy":3.0}
	var effect=CANTRIP_VFX.new()
	effect.name="AreaVFX_"+spell.replace(" ","")
	effect.configure(spell,game.player.global_position,point,false,"",float(radii.get(spell,5.0))*game.FOOT)
	game.add_child(effect)

func clear_preview()->void:
	if is_instance_valid(_spell_aim_outline):_spell_aim_outline.queue_free()
	_spell_aim_outline=null

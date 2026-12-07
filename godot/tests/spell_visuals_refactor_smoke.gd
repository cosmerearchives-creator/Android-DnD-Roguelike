extends Node3D
const CAST=preload("res://class_spellcasting.gd")
var failures:Array[String]=[]
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("run")
func check(value:bool,reason:String)->void:
	if not value:failures.append(reason)
func run()->void:
	var world=get_node("Room")
	for i in 120:
		await get_tree().process_frame
		if world.enemies!=null and world.enemies.mobs.size()==1:break
	world.set_physics_process(false)
	world.enemies.set_physics_process(false)
	world.enemies.set_process(false)
	var target:CharacterBody3D=world.enemies.mobs[0].body
	var actions:Dictionary=world.player_actions.duplicate(true)
	var mana:int=CAST.remaining(world.rest_state,CAST.MANA)
	var point:Vector3=world.player.global_position+Vector3(2,0,-3)
	world.pending_ground_spell="Grease"
	world._preview_spell_point(point)
	check(is_instance_valid(world._spell_aim_outline) and world._spell_aim_outline.visible,"ground preview constructed")
	check(world._spell_aim_outline==world.spell_visuals._spell_aim_outline,"preview owned by new module")
	var preview:MeshInstance3D=world._spell_aim_outline
	world._preview_spell_point(Vector3(999,0,999))
	check(not preview.visible and world._spell_aim_point==null,"invalid point hides preview")
	world._preview_spell_point(point)
	check(world._spell_aim_outline==preview and preview.visible,"preview reused on valid aim")
	world._cancel_ground_spell()
	check(world._spell_aim_outline==null and world.pending_ground_spell.is_empty(),"cancel clears preview immediately")
	await get_tree().process_frame
	check(not is_instance_valid(preview),"preview node freed")
	world._mark_faerie_fire(target)
	check(world._faerie_fire_marks(target) and world.faerie_fire_lights.size()==1,"Faerie Fire visibility marker preserved")
	check(world.faerie_fire_lights==world.spell_visuals.faerie_fire_lights,"Faerie light ownership")
	world._clear_faerie_fire()
	check(not world._faerie_fire_marks(target) and world.faerie_fire_lights.is_empty(),"Faerie light cleanup immediate")
	world.player_concentration={"spell":"Fog Cloud","point":point,"radius":6.096}
	world._sync_fog_cloud_visual()
	var fog:MeshInstance3D=world.fog_cloud_visual
	check(fog!=null and fog==world.spell_visuals.fog_cloud_visual,"fog owned by module")
	check(is_equal_approx(fog.mesh.radius,6.096) and fog.global_position.is_equal_approx(point),"fog geometry preserved")
	world.player_concentration.point=point+Vector3.RIGHT
	world._sync_fog_cloud_visual()
	check(world.fog_cloud_visual==fog and fog.global_position.is_equal_approx(point+Vector3.RIGHT),"fog visual reused and moved")
	world.player_concentration.clear()
	world._sync_fog_cloud_visual()
	check(world.fog_cloud_visual==null,"concentration end clears fog")
	await get_tree().process_frame
	check(not is_instance_valid(fog),"fog node freed")
	world._play_cantrip_visual("Chromatic Orb",target,"cold")
	var projectile=world.get_node_or_null("CantripVFX_ChromaticOrb")
	check(projectile!=null and projectile.damage_type=="cold" and projectile.end_point==target.global_position+Vector3.UP*0.9,"spell identity and damage-type configuration")
	world._play_spell_area_visual("Sleep",point)
	var area=world.get_node_or_null("AreaVFX_Sleep")
	check(area!=null and is_equal_approx(area.area_radius,20.0*world.FOOT),"area radius preserved")
	world._play_sacred_flame_visual(target,true,0,7)
	var sacred=world.get_node_or_null("SacredFlameVFX_7")
	check(sacred!=null and sacred._saved and sacred._damage==0,"Sacred Flame saved result configured before ready")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("C:/Users/thebl/Documents/ChatGPT/Android DnD Roguelike/Local Development QA/World Spell Visuals Refactor/spell-effects.png")
	await get_tree().create_timer(0.4).timeout
	check(is_instance_valid(projectile) and is_instance_valid(area),"impacts persist through 0.4 seconds")
	await get_tree().create_timer(0.7).timeout
	check(not is_instance_valid(projectile) and not is_instance_valid(area) and not is_instance_valid(sacred),"temporary effects cleaned up")
	check(world.player_actions==actions and CAST.remaining(world.rest_state,CAST.MANA)==mana,"presentation spends no action or mana")
	print("SPELL_VISUALS_REFACTOR_RESULT failures=",failures)
	get_tree().quit(0 if failures.is_empty() else 1)

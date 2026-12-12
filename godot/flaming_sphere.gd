extends Node3D
## The Cleric's Flaming Sphere: damages creatures beside it every round while concentration holds.
var game:Node
var dc:int=10
var since_tick:=0.0

static func conjure(owner_game:Node,at:Vector3,save_dc:int)->void:
	var old:=owner_game.get_node_or_null("FlamingSphere")
	if old!=null:
		owner_game.remove_child(old)
		old.queue_free()
	var sphere:=Node3D.new()
	sphere.set_script(preload("res://flaming_sphere.gd"))
	sphere.name="FlamingSphere"
	sphere.game=owner_game
	sphere.dc=save_dc
	owner_game.add_child(sphere)
	sphere.global_position=at+Vector3(0.0,0.7,0.0)

func _ready()->void:
	var ball:=MeshInstance3D.new()
	var mesh:=SphereMesh.new()
	mesh.radius=0.7
	mesh.height=1.4
	ball.mesh=mesh
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(1.0,0.45,0.1)
	material.emission_enabled=true
	material.emission=Color(1.0,0.4,0.05)
	material.emission_energy_multiplier=2.5
	ball.material_override=material
	add_child(ball)
	var glow:=OmniLight3D.new()
	glow.light_color=Color(1.0,0.5,0.15)
	glow.light_energy=2.0
	glow.omni_range=8.0
	add_child(glow)

func _process(delta:float)->void:
	if not is_instance_valid(game) or str(game.player_concentration.get("spell",""))!="Flaming Sphere":
		queue_free()
		return
	since_tick+=delta
	if since_tick>=game.ACTIONS.ROUND_SECONDS:
		since_tick=0.0
		for mob in game.enemies.mobs.duplicate():
			var body:CharacterBody3D=mob.body
			if game.enemies.target_is_alive(body) and game.enemies.flat_distance(global_position,body.global_position)<=6.0*game.FOOT:_burn(body)

func _burn(body:CharacterBody3D)->void:
	var strike:Dictionary={"damage_dice":2,"damage_sides":6,"damage_bonus":0,"attack_type":"fire","saving_throw":"DEX","save_dc":dc,"half_damage_on_save":true,"melee":false,"spell":"Flaming Sphere"}
	var result:Dictionary=game.enemies.damage_target(body,strike)
	game._show_combat_notice("Flaming Sphere burns %s for %d" % [str(result.get("kind","a creature")),int(result.get("damage",0))])

## Bonus action: roll up to 30 ft toward the target and ram it.
func ram(target:CharacterBody3D)->void:
	var to_target:Vector3=target.global_position-global_position
	to_target.y=0.0
	var gap:float=to_target.length()
	var step:float=minf(30.0*game.FOOT,maxf(0.0,gap-5.0*game.FOOT))
	if gap>0.01:global_position+=to_target.normalized()*step
	if game.enemies.flat_distance(global_position,target.global_position)<=6.0*game.FOOT:_burn(target)
	else:game._show_combat_notice("The sphere rolls closer but cannot reach")

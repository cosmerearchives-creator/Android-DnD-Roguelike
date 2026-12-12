extends Node3D
## An Artificer's Eldritch Cannon (Artillerist) or Steel Defender (Battle Smith).
## Hostile creatures that find one nearer than the player fight it. They last an hour or until destroyed.
var game:Node
var kind:="cannon"
var mode:="Flamethrower"
var since_strike:=0.0
var age:=0.0
var hp:=10
var max_hp:=10
var ac:=15
var label:Label3D

static func conjure(owner_game:Node,what:String,how:String)->void:
	var node_name:="ArtificerCannon" if what=="cannon" else "ArtificerDefender"
	var old:=owner_game.get_node_or_null(node_name)
	if old!=null:
		owner_game.remove_child(old)
		old.queue_free()
	var unit:=Node3D.new()
	unit.set_script(preload("res://artificer_companion.gd"))
	unit.name=node_name
	unit.game=owner_game
	unit.kind=what
	unit.mode=how
	owner_game.add_child(unit)
	var forward:Vector3=-owner_game.player.global_transform.basis.z
	unit.global_position=owner_game.player.global_position+forward*(4.0*owner_game.FOOT)

func _ready()->void:
	if kind=="cannon":
		max_hp=5*_level()
		ac=18
	else:
		max_hp=maxi(1,2+_intelligence()+5*_level())
		ac=15
	hp=max_hp
	if is_instance_valid(game.enemies):game.enemies.decoys.append(self)
	label=Label3D.new()
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=0.01
	label.font_size=40
	label.outline_size=8
	label.no_depth_test=true
	label.position.y=1.7
	add_child(label)
	_refresh_label()
	var body:=MeshInstance3D.new()
	var mesh:Mesh=CylinderMesh.new() if kind=="cannon" else BoxMesh.new()
	if kind=="cannon":
		(mesh as CylinderMesh).top_radius=0.35
		(mesh as CylinderMesh).bottom_radius=0.5
		(mesh as CylinderMesh).height=0.9
	else:
		(mesh as BoxMesh).size=Vector3(0.8,1.1,1.4)
	body.mesh=mesh
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(0.55,0.5,0.42) if kind=="cannon" else Color(0.45,0.5,0.6)
	material.metallic=0.8
	material.roughness=0.4
	body.material_override=material
	body.position.y=0.5
	add_child(body)

func _exit_tree()->void:
	if is_instance_valid(game) and is_instance_valid(game.enemies):game.enemies.decoys.erase(self)

func _refresh_label()->void:
	label.text="%s %d/%d" % ["Cannon" if kind=="cannon" else "Steel Defender",hp,max_hp]

## A hostile creature attacked this companion.
func take_hit(damage:int,attacker:String,landed:bool)->void:
	if not landed or damage<=0:
		game._show_combat_notice("%s misses the %s" % [attacker,"cannon" if kind=="cannon" else "Steel Defender"])
		return
	hp=maxi(0,hp-damage)
	_refresh_label()
	if hp<=0:
		game._show_combat_notice("%s destroyed by %s" % ["Eldritch Cannon" if kind=="cannon" else "Steel Defender",attacker])
		queue_free()
	else:game._show_combat_notice("%s hits the %s for %d (%d left)" % [attacker,"cannon" if kind=="cannon" else "Steel Defender",damage,hp])

func _intelligence()->int:
	return game.CORE.modifier(int(game.player_character.get("scores",{}).get("INT",10)))

func _level()->int:
	return int(game.player_character.get("level",1))

func _attack_bonus()->int:
	return game.CORE.proficiency_bonus(_level())+_intelligence()

func _nearest(max_ft:float)->CharacterBody3D:
	return game.enemies.nearest_target(global_position,max_ft*game.FOOT)

func _process(delta:float)->void:
	if not is_instance_valid(game) or not is_instance_valid(game.player):
		queue_free()
		return
	age+=delta
	if age>=3600.0:
		queue_free()
		return
	if kind!="defender":return
	var foe:=_nearest(60.0)
	var anchor:Vector3=game.player.global_position
	var step:float=6.0*delta
	if foe!=null and game.enemies.flat_distance(global_position,foe.global_position)<=60.0*game.FOOT and game.enemies.flat_distance(game.player.global_position,foe.global_position)<=40.0*game.FOOT:
		anchor=foe.global_position
	var to_anchor:Vector3=anchor-global_position
	to_anchor.y=0.0
	var stop:float=1.4 if anchor==foe_position(foe) else 2.5
	if to_anchor.length()>stop:global_position+=to_anchor.normalized()*minf(step,to_anchor.length()-stop)
	global_position.y=game.player.global_position.y if foe==null else foe.global_position.y
	since_strike+=delta
	if since_strike>=game.ACTIONS.ROUND_SECONDS and foe!=null and game.enemies.flat_distance(global_position,foe.global_position)<=6.0*game.FOOT:
		since_strike=0.0
		strike(foe)

func foe_position(foe:CharacterBody3D)->Vector3:
	return foe.global_position if foe!=null else Vector3.INF

## Steel Defender: force-empowered rend, 1d8 + proficiency bonus force damage.
func strike(foe:CharacterBody3D)->void:
	var attack:Dictionary={"attack_bonus":_attack_bonus(),"damage_dice":1,"damage_sides":8,"damage_bonus":game.CORE.proficiency_bonus(_level()),"attack_type":"force","melee":true,"conditions":[],"spell":"Force-Empowered Rend"}
	var result:Dictionary=game.enemies.damage_target(foe,attack)
	if bool(result.get("hit",false)):game._show_combat_notice("Steel Defender hits for %d" % int(result.get("damage",0)))
	else:game._show_combat_notice("Steel Defender misses")

## Eldritch Cannon: fired by the artificer's bonus action.
func fire()->void:
	match mode:
		"Flamethrower":
			var hit:=0
			var total:=0
			var facing:=_nearest(15.0)
			if facing==null:
				game._show_combat_notice("Nothing within 15 ft of the cannon")
				return
			var aim:Vector3=(facing.global_position-global_position)
			aim.y=0.0
			aim=aim.normalized()
			var burst:Dictionary={"damage_dice":2,"damage_sides":8,"damage_bonus":0,"attack_type":"fire","saving_throw":"DEX","save_dc":8+game.CORE.proficiency_bonus(_level())+_intelligence(),"half_damage_on_save":true,"melee":false,"spell":"Eldritch Cannon"}
			burst["shared_damage"]=game.COMBAT.damage_roll(game.rng,burst)
			for mob in game.enemies.mobs.duplicate():
				var body:CharacterBody3D=mob.body
				if not game.enemies.target_is_alive(body):continue
				var offset:Vector3=body.global_position-global_position
				offset.y=0.0
				if offset.length()>15.0*game.FOOT or (offset.length()>0.05 and offset.normalized().dot(aim)<0.5):continue
				var result:Dictionary=game.enemies.damage_target(body,burst.duplicate())
				hit+=1
				total+=int(result.get("damage",0))
			game._show_combat_notice("Flamethrower: %d creatures, %d fire damage" % [hit,total])
		"Force Ballista":
			var target:=_nearest(120.0)
			if target==null:
				game._show_combat_notice("No target within 120 ft of the cannon")
				return
			var shot:Dictionary={"attack_bonus":_attack_bonus(),"damage_dice":2,"damage_sides":8,"damage_bonus":0,"attack_type":"force","melee":false,"conditions":[],"spell":"Eldritch Cannon"}
			var result2:Dictionary=game.enemies.damage_target(target,shot)
			if bool(result2.get("hit",false)):
				var away:Vector3=target.global_position-global_position
				away.y=0.0
				if away.length_squared()>0.001 and game.enemies.target_is_alive(target):target.move_and_collide(away.normalized()*(5.0*game.FOOT))
				game._show_combat_notice("Force Ballista hits for %d" % int(result2.get("damage",0)))
			else:game._show_combat_notice("Force Ballista misses")
		"Protector":
			if game.enemies.flat_distance(global_position,game.player.global_position)>10.0*game.FOOT:
				game._show_combat_notice("The cannon is more than 10 ft away")
				return
			var thp:int=maxi(1,game.COMBAT.damage_roll(game.rng,{"damage_dice":1,"damage_sides":8,"damage_bonus":_intelligence()}))
			game.player_temp_hp=maxi(game.player_temp_hp,thp)
			game._show_combat_notice("Protector: %d temporary HP" % thp)

extends RefCounted
## What each spell in more_spells.gd does once it has been cast and paid for.
const M=preload("res://more_spells.gd")
const WIZARD=preload("res://wizard_school.gd")

static func _orb(color:Color,radius:float,squash:float=1.0,two_sided:bool=false)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	var mesh:=SphereMesh.new()
	mesh.radius=radius
	mesh.height=radius*2.0*squash
	node.mesh=mesh
	var material:=StandardMaterial3D.new()
	material.albedo_color=color
	if color.a<1.0:material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if two_sided:material.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

static func _figure(color:Color,height:float=1.7,radius:float=0.35)->MeshInstance3D:
	var node:=_orb(color,0.1)
	var mesh:=CapsuleMesh.new()
	mesh.height=height
	mesh.radius=radius
	node.mesh=mesh
	return node

static func _free(node:Variant)->void:
	if is_instance_valid(node):node.queue_free()

static func _resize(body:Variant,factor:float)->void:
	if not is_instance_valid(body):return
	var visual:=(body as Node).get_node_or_null("CharacterVisual") as Node3D
	if visual==null:return
	if not visual.has_meta("natural_scale"):visual.set_meta("natural_scale",visual.scale)
	visual.scale=(visual.get_meta("natural_scale") as Vector3)*factor

static func _pacify(game:Node,target:CharacterBody3D,spell:String,seconds:float)->void:
	var mob:Dictionary=game.enemies.mob_for_target(target)
	if mob.is_empty():return
	mob["pacified"]=spell
	mob["awareness"]="unaware"
	if spell!="Calm Emotions":game.enemies.apply_target_condition(target,"charmed",spell,seconds)

static func _unpacify(game:Variant,target:Variant,spell:String)->void:
	if not is_instance_valid(game) or not is_instance_valid(target):return
	var mob:Dictionary=game.enemies.mob_for_target(target)
	if mob.is_empty() or str(mob.get("pacified",""))!=spell:return
	mob.erase("pacified")
	game.enemies.clear_target_condition(target,"charmed",spell)

## A readied smite spell has landed on `target`.
static func smite(game:Node,spell:String,target:CharacterBody3D,save_dc:int)->void:
	game.remove_meta("spell_smite")
	var alive:bool=game.enemies.target_is_alive(target)
	match spell:
		"Searing Smite":
			if not alive:
				game.end_concentration()
				return
			game._show_combat_notice("Searing Smite: the target burns")
			M.each_round(game,spell,func()->bool:
				if not game.enemies.target_is_alive(target):return false
				M.hurt(game,target,1,6,"fire","Searing Smite")
				return game.enemies.target_is_alive(target) and not M.saves(game,target,"CON",save_dc))
		"Thunderous Smite":
			game.enemies.register_spell_noise(game.player.global_position)
			game.end_concentration()
			if alive and not M.saves(game,target,"STR",save_dc):
				target.move_and_collide(M.facing(game,target)*(10.0*game.FOOT))
				game.enemies.apply_target_condition(target,"prone","Thunderous Smite")
				game._show_combat_notice("Thunderous Smite: thrown back and knocked down")
		"Wrathful Smite":
			if not alive or M.saves(game,target,"WIS",save_dc):
				game.end_concentration()
				return
			game.enemies.apply_target_condition(target,"frightened","player",60.0)
			game._show_combat_notice("Wrathful Smite: frightened")
			M.each_round(game,spell,func()->bool:
				if not game.enemies.target_is_alive(target):return false
				var mob:Dictionary=game.enemies.mob_for_target(target)
				if not game.ACTIONS.available(mob.get("actions",{}),mob.get("conditions",[])):return true
				# The creature spends its action on a Wisdom check to steel itself.
				mob["actions"]=game.ACTIONS.spend(mob.get("actions",{}))
				return int(game.CORE.roll_d20(game.rng,game.CORE.modifier(int(mob.get("stats",{}).get("wisdom",10))),false,true).total)<save_dc,
				func()->void:
					if is_instance_valid(target):game.enemies.clear_target_condition(target,"frightened","player"))

static func resolve(game:Node,spell:String,form:String,target:CharacterBody3D,save_dc:int)->void:
	var mob:Dictionary=game.enemies.mob_for_target(target) if is_instance_valid(target) else {}
	match spell:
		"Dancing Lights":place_lights(game,M.aim(game,120.0,30.0))
		"Thorn Whip":
			game._play_cantrip_visual(spell,target,"piercing")
			var hit:bool=game._resolve_player_strike(target,{"attack_bonus":M.attack_bonus(game),"damage_dice":1,"damage_sides":6,"damage_bonus":0,"attack_type":"piercing","melee":true,"spell":spell,"spell_level":0})
			if hit and game.enemies.target_is_alive(target) and str(mob.get("stats",{}).get("size","Medium")) not in ["Huge","Gargantuan"]:
				var gap:float=game.enemies.flat_distance(game.player.global_position,target.global_position)
				target.move_and_collide(-M.facing(game,target)*minf(10.0*game.FOOT,maxf(0.0,gap-4.0*game.FOOT)))
		"Charm Person":
			game._play_cantrip_visual(spell,target,"psychic")
			if M.saves(game,target,"WIS",save_dc,M.fighting(mob)):game._show_combat_notice("Charm Person: resisted")
			else:
				_pacify(game,target,spell,3600.0)
				M.each_round(game,spell,Callable(),_unpacify.bind(game,target,spell),3600.0,false)
				game._show_combat_notice("Charm Person (DC %d): it sees you as a friend" % save_dc)
		"Color Spray":_color_spray(game)
		"Silent Image":_silent_image(game)
		"Tasha's Hideous Laughter":
			game._play_cantrip_visual(spell,target,"psychic")
			if int(mob.get("stats",{}).get("intelligence",10))<=4 or M.saves(game,target,"WIS",save_dc):
				game.end_concentration()
				game._show_combat_notice("Hideous Laughter: no effect")
				return
			mob["conditions"]=game.CONDITIONS.add_condition(mob.get("conditions",[]),"incapacitated","Hideous Laughter",60.0,"WIS",save_dc,true)
			game.enemies.apply_target_condition(target,"prone","Hideous Laughter")
			game._show_combat_notice("Hideous Laughter (DC %d): helpless with laughter" % save_dc)
			M.each_round(game,spell,func()->bool:return game.enemies.target_is_alive(target) and M.laughing(game.enemies.mob_for_target(target),game.CONDITIONS),
				func()->void:
					if is_instance_valid(target):game.enemies.clear_target_condition(target,"incapacitated","Hideous Laughter"),60.0,true,0.5)
		"Detect Evil and Good":
			game._update_divine_sense(0.0)
			game._show_combat_notice("Detect Evil and Good: %d sensed" % game.divine_sense_markers.size())
		"Heroism":
			var brave:=func()->bool:
				game.player_temp_hp=maxi(game.player_temp_hp,maxi(1,M.ability_modifier(game)))
				game.player_conditions=game.CONDITIONS.remove_condition(game.player_conditions,"frightened")
				game._update_combat_hud()
				return true
			brave.call()
			M.each_round(game,spell,brave,func()->void:
				if is_instance_valid(game):game.player_temp_hp=0)
			game._show_combat_notice("Heroism: %d temporary HP each round" % maxi(1,M.ability_modifier(game)))
		"Searing Smite","Thunderous Smite","Wrathful Smite":
			game.set_meta("spell_smite",spell)
			game._show_combat_notice(spell+" ready for your next weapon hit")
		"Catapult":
			game._play_cantrip_visual(spell,target,"bludgeoning")
			var thrown:Dictionary=game.enemies.damage_target(target,{"damage_dice":3,"damage_sides":8,"damage_bonus":0,"attack_type":"bludgeoning","saving_throw":"DEX","save_dc":save_dc,"melee":false,"spell":spell,"spell_level":1})
			game._show_combat_notice("Catapult (DC %d): %s" % [save_dc,"dodged" if bool(thrown.get("saved",false)) else "%d damage" % int(thrown.get("damage",0))])
		"Snare":_snare(game,save_dc)
		"Tasha's Caustic Brew":_caustic_brew(game,save_dc)
		"Blindness/Deafness":
			game._play_cantrip_visual(spell,target,"necrotic")
			if M.immune(mob,"blinded") or M.saves(game,target,"CON",save_dc):game._show_combat_notice("Blindness: resisted")
			else:
				mob["conditions"]=game.CONDITIONS.add_condition(mob.get("conditions",[]),"blinded",spell,60.0,"CON",save_dc,true)
				game._show_combat_notice("Blindness (DC %d): blinded" % save_dc)
		"Blur":game._show_combat_notice("Blur: attacks against you have disadvantage")
		"Cloud of Daggers":_cloud_of_daggers(game)
		"Continual Flame":
			game.class_spell_effects[spell]=1.0e9
			game._sync_spell_light()
			game._show_combat_notice("Continual Flame lit")
		"Crown of Madness":_crown(game,target,save_dc)
		"Darkness","Silence":
			var chosen:CharacterBody3D=game._selected_enemy((60.0 if spell=="Darkness" else 120.0)*game.FOOT)
			zone(game,spell,chosen.global_position if is_instance_valid(chosen) else M.ahead(game,30.0) if spell=="Darkness" else game.player.global_position)
		"Enlarge/Reduce":_resize_spell(game,form,target,mob,save_dc)
		"Gust of Wind":_gust(game,save_dc)
		"Magic Weapon":game._show_combat_notice("Magic Weapon: +1 to hit and damage")
		"Melf's Acid Arrow":_acid_arrow(game,target)
		"Mirror Image":_mirror_image(game)
		"Phantasmal Force":
			game._play_cantrip_visual(spell,target,"psychic")
			if M.saves(game,target,"INT",save_dc):
				game.end_concentration()
				game._show_combat_notice("Phantasmal Force: disbelieved")
				return
			game._show_combat_notice("Phantasmal Force (DC %d): it believes" % save_dc)
			M.each_round(game,spell,func()->bool:
				if not game.enemies.target_is_alive(target):return false
				M.hurt(game,target,1,6,"psychic","Phantasmal Force")
				if not game.enemies.target_is_alive(target):return false
				# Half the time it uses its action to study the phantom (Investigation check).
				if game.rng.randf()<0.5:return true
				mob["actions"]=game.ACTIONS.spend(mob.get("actions",{}))
				return game.rng.randi_range(1,20)+game.CORE.modifier(int(mob.get("stats",{}).get("intelligence",10)))<save_dc)
		"Ray of Enfeeblement":
			game._play_cantrip_visual(spell,target,"necrotic")
			var struck:bool=game._resolve_player_strike(target,{"attack_bonus":M.attack_bonus(game),"damage_dice":0,"damage_sides":1,"damage_bonus":0,"attack_type":"necrotic","melee":false,"disadvantage":game._has_adjacent_ranged_threat(),"spell":spell,"spell_level":2})
			if not struck:
				game.end_concentration()
				return
			mob["enfeebled"]=true
			game._show_combat_notice("Ray of Enfeeblement: its blows are weakened")
			M.each_round(game,spell,func()->bool:return game.enemies.target_is_alive(target) and not M.saves(game,target,"CON",save_dc),func()->void:mob.erase("enfeebled"))
		"Rope Trick":
			game.class_spell_effects[spell]=3600.0
			game._show_combat_notice("Rope Trick: you can take a short rest here, enemies or not")
		"Suggestion":
			game._play_cantrip_visual(spell,target,"psychic")
			if M.saves(game,target,"WIS",save_dc):
				game.end_concentration()
				game._show_combat_notice("Suggestion: ignored")
				return
			mob["turned_left"]=true
			mob["command_active"]="Flee"
			mob["command_left"]=28800.0
			mob.erase("command_pending")
			game._show_combat_notice("Suggestion (DC %d): it walks away" % save_dc)
			M.each_round(game,spell,func()->bool:return game.enemies.target_is_alive(target) and mob.has("turned_left"),func()->void:
				for key in ["turned_left","command_active","command_left"]:mob.erase(key),28800.0,true,0.5)
		"Calm Emotions":_calm(game,save_dc)
		"Enhance Ability":
			game.set_meta("enhanced",form)
			if form=="Bear's Endurance":
				game.player_temp_hp=maxi(game.player_temp_hp,game.rng.randi_range(1,6)+game.rng.randi_range(1,6))
				M.each_round(game,spell,Callable(),func()->void:
					if is_instance_valid(game):game.player_temp_hp=0,3600.0)
			game._show_combat_notice(form)
		"Prayer of Healing":
			var healing:int=game.rng.randi_range(1,8)+game.rng.randi_range(1,8)+M.ability_modifier(game)
			var before:int=game.player_hp
			game.player_hp=mini(game._effective_player_max_hp(),game.player_hp+maxi(1,healing))
			game._show_combat_notice("Prayer of Healing restored %d HP" % (game.player_hp-before))

## Darkness and Silence: an area that lasts while concentration holds.
static func zone(game:Node,spell:String,at:Vector3)->void:
	game.player_concentration["point"]=at
	var feet:float=15.0 if spell=="Darkness" else 20.0
	var shell:=_orb(Color(0,0,0,0.9) if spell=="Darkness" else Color(0.65,0.75,0.9,0.12),feet*game.FOOT,1.0,true)
	shell.name=spell+"Zone"
	game.add_child(shell)
	shell.global_position=at
	M.each_round(game,spell,Callable(),_free.bind(shell),600.0)
	game._show_combat_notice(spell+" falls")

static func place_lights(game:Node,at:Vector3)->void:
	var old:Node=game.get_node_or_null("DancingLights")
	if old!=null:
		# Moving the lights keeps the spell that holds them running.
		old.global_position=at+Vector3.UP*1.6
		for index in old.get_meta("sources",[]):game.unregister_light_source(int(index))
		old.set_meta("sources",_light_spots(game,old))
		game._show_combat_notice("Dancing Lights move")
		return
	var group:=Node3D.new()
	group.name="DancingLights"
	game.add_child(group)
	group.global_position=at+Vector3.UP*1.6
	for i in 4:
		var orb:=_orb(Color(1.0,0.9,0.6),0.09)
		orb.position=Vector3(cos(TAU*i/4.0),0.15*(i%2),sin(TAU*i/4.0))*1.6
		group.add_child(orb)
	var glow:=OmniLight3D.new()
	glow.omni_range=7.0
	glow.light_energy=0.8
	glow.light_color=Color(1.0,0.88,0.62)
	group.add_child(glow)
	group.set_meta("sources",_light_spots(game,group))
	M.each_round(game,"Dancing Lights",Callable(),func()->void:
		if not is_instance_valid(group):return
		if is_instance_valid(game):
			for index in group.get_meta("sources",[]):game.unregister_light_source(int(index))
		group.name="DancingLightsOut"
		group.queue_free())
	game._show_combat_notice("Dancing Lights")

static func _light_spots(game:Node,group:Node3D)->Array:
	var sources:Array=[]
	for orb in group.get_children():
		if orb is MeshInstance3D:sources.append(game.register_light_source("Dancing Light",(orb as Node3D).global_position-Vector3.UP*0.6))
	return sources

static func _color_spray(game:Node)->void:
	var target:CharacterBody3D=game._selected_enemy(15.0*game.FOOT)
	var way:=M.facing(game,target)
	game._play_spell_area_visual("Color Spray",game.player.global_position+way*(7.5*game.FOOT))
	var pool:=0
	for die in 6:pool+=game.rng.randi_range(1,10)
	var found:Array=[]
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.body
		if not game.enemies.target_is_alive(body) or M.immune(mob,"blinded"):continue
		if game.CONDITIONS.has_condition(mob.get("conditions",[]),"blinded") or game.CONDITIONS.has_condition(mob.get("conditions",[]),"unconscious"):continue
		var offset:Vector3=body.global_position-game.player.global_position
		if not game.CLASS_CASTING.in_self_area("Burning Hands",Vector2(offset.x,offset.z),Vector2(way.x,way.z),game.FOOT) or game._line_blocked(game.player,body):continue
		found.append({"hp":int(mob.hp),"body":body})
	found.sort_custom(func(a,b):return int(a.hp)<int(b.hp))
	var count:=0
	for entry in found:
		if int(entry.hp)>pool:break
		pool-=int(entry.hp)
		game.enemies.apply_target_condition(entry.body,"blinded","Color Spray",2.0*M.ROUND)
		count+=1
	game._show_combat_notice("Color Spray: %d blinded" % count)

static func _silent_image(game:Node)->void:
	var point:Vector3=M.ahead(game,45.0)
	var image:=_figure(Color(0.75,0.45,1.0,0.5),3.2,0.8)
	image.name="SilentImage"
	game.add_child(image)
	image.global_position=point+Vector3.UP*1.6
	var wise:Array=[]
	game._show_combat_notice("Silent Image: %d creatures take notice" % WIZARD.lure(game,point,false,true))
	M.each_round(game,"Silent Image",func()->bool:
		for mob in game.enemies.mobs:
			if is_instance_valid(mob.body) and mob.body not in wise and game.enemies.flat_distance(point,mob.body.global_position)<=6.0*game.FOOT:wise.append(mob.body)
		WIZARD.lure(game,point,false,true,wise)
		return true,_free.bind(image),600.0)

static func _snare(game:Node,save_dc:int)->void:
	var at:Vector3=game.player.global_position
	var ring:=_orb(Color(0.85,0.75,0.4,0.18),5.0*game.FOOT,0.02)
	ring.name="SnareTrap"
	game.add_child(ring)
	ring.global_position=at+Vector3.UP*0.04
	game._show_combat_notice("Snare laid (DC %d)" % save_dc)
	M.each_round(game,"Snare",func()->bool:
		for mob in game.enemies.mobs:
			var body:CharacterBody3D=mob.body
			if not game.enemies.target_is_alive(body) or game.enemies.flat_distance(at,body.global_position)>5.0*game.FOOT:continue
			if M.saves(game,body,"DEX",save_dc):game._show_combat_notice("%s slips the snare" % str(mob.kind))
			else:
				mob["conditions"]=game.CONDITIONS.add_condition(mob.get("conditions",[]),"restrained","Snare",28800.0,"DEX",save_dc,true)
				game._show_combat_notice("%s is caught in the snare" % str(mob.kind))
			return false
		return true,_free.bind(ring),28800.0,false,0.3)

static func _caustic_brew(game:Node,save_dc:int)->void:
	var target:CharacterBody3D=game._selected_enemy(30.0*game.FOOT)
	var way:=M.facing(game,target)
	game._play_cantrip_visual("Tasha's Caustic Brew",target,"acid")
	var coated:Array=[]
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.body
		if not game.enemies.target_is_alive(body):continue
		var offset:Vector3=body.global_position-game.player.global_position
		offset.y=0.0
		var depth:float=offset.dot(way)
		if depth<0.0 or depth>30.0*game.FOOT or (offset-way*depth).length()>2.5*game.FOOT+0.3 or game._line_blocked(game.player,body):continue
		if not M.saves(game,body,"DEX",save_dc):coated.append(body)
	game._show_combat_notice("Caustic Brew (DC %d): %d covered in acid" % [save_dc,coated.size()])
	if coated.is_empty():
		game.end_concentration()
		return
	M.each_round(game,"Tasha's Caustic Brew",func()->bool:
		for body in coated.duplicate():
			if game.enemies.target_is_alive(body):M.hurt(game,body,2,4,"acid","Caustic Brew")
			if not game.enemies.target_is_alive(body):
				coated.erase(body)
				continue
			# A creature that cannot reach you uses its action to scrape the acid off.
			var mob:Dictionary=game.enemies.mob_for_target(body)
			if game.enemies.flat_distance(body.global_position,game.player.global_position)>float(mob.stats.get("reach_ft",5))*game.FOOT and game.ACTIONS.available(mob.get("actions",{}),mob.get("conditions",[])):
				mob["actions"]=game.ACTIONS.spend(mob.get("actions",{}))
				coated.erase(body)
		return not coated.is_empty())

static func _cloud_of_daggers(game:Node)->void:
	var at:Vector3=M.aim(game,60.0,20.0)
	var cloud:=_orb(Color(0.8,0.85,0.95,0.35),2.5*game.FOOT)
	cloud.name="CloudOfDaggers"
	game.add_child(cloud)
	cloud.global_position=at+Vector3.UP*0.9
	var wait:={}
	var slash:=func()->bool:
		for mob in game.enemies.mobs.duplicate():
			var body:CharacterBody3D=mob.body
			if not game.enemies.target_is_alive(body):continue
			var id:int=body.get_instance_id()
			wait[id]=float(wait.get(id,0.0))-0.5
			if float(wait[id])>0.0 or game.enemies.flat_distance(at,body.global_position)>2.5*game.FOOT+0.35:continue
			wait[id]=M.ROUND
			M.hurt(game,body,4,4,"slashing","Cloud of Daggers")
		return true
	slash.call()
	M.each_round(game,"Cloud of Daggers",slash,_free.bind(cloud),60.0,true,0.5)

static func _crown(game:Node,target:CharacterBody3D,save_dc:int)->void:
	var spell:="Crown of Madness"
	game._play_cantrip_visual(spell,target,"psychic")
	if M.saves(game,target,"WIS",save_dc):
		game.end_concentration()
		game._show_combat_notice("Crown of Madness: resisted")
		return
	_pacify(game,target,spell,60.0)
	game._show_combat_notice("Crown of Madness (DC %d): it turns on its allies" % save_dc)
	M.each_round(game,spell,func()->bool:
		if not game.enemies.target_is_alive(target):return false
		# Holding the crown takes the caster's action each round.
		game.player_actions=game.ACTIONS.spend(game.player_actions)
		var mob:Dictionary=game.enemies.mob_for_target(target)
		var stats:Dictionary=mob.stats
		for other in game.enemies.mobs.duplicate():
			var body:CharacterBody3D=other.body
			if body==target or not game.enemies.target_is_alive(body):continue
			if game.enemies.flat_distance(body.global_position,target.global_position)>float(stats.get("reach_ft",5))*game.FOOT+0.4:continue
			game.enemies._set_anim(mob,"attack")
			var roll:Dictionary=game.COMBAT.attack_roll(game.rng,int(stats.attack_bonus),int(other.stats.ac))
			var dealt:=0
			if bool(roll.hit):
				dealt=int(game.enemies.damage_target(body,{"automatic_hit":true,"shared_damage":game.COMBAT.damage_roll(game.rng,stats,bool(roll.critical)),"attack_type":str(stats.attack_type),"melee":true}).get("damage",0))
			game._show_combat_notice("%s strikes %s for %d" % [str(mob.kind),str(other.kind),dealt] if bool(roll.hit) else "%s swings at %s and misses" % [str(mob.kind),str(other.kind)])
			break
		return not M.saves(game,target,"WIS",save_dc),_unpacify.bind(game,target,spell))

static func _resize_spell(game:Node,form:String,target:CharacterBody3D,mob:Dictionary,save_dc:int)->void:
	var spell:="Enlarge/Reduce"
	if form!="Reduce":
		game.set_meta("enlarged",true)
		_resize(game.player,1.3)
		M.each_round(game,spell,Callable(),func()->void:
			if is_instance_valid(game):
				game.set_meta("enlarged",false)
				_resize(game.player,1.0))
		game._show_combat_notice("Enlarged: +1d4 weapon damage")
		return
	game.set_meta("enlarged",false)
	if M.saves(game,target,"CON",save_dc):
		game.end_concentration()
		game._show_combat_notice("Reduce: resisted")
		return
	mob["reduced"]=true
	_resize(target,0.6)
	M.each_round(game,spell,func()->bool:return game.enemies.target_is_alive(target),func()->void:
		mob.erase("reduced")
		_resize(target,1.0))
	game._show_combat_notice("Reduce (DC %d): it shrinks" % save_dc)

static func _mirror_image(game:Node)->void:
	var spell:="Mirror Image"
	game.class_spell_effects[spell]=60.0
	game.set_meta("mirror_images",3)
	var old:Node=game.player.get_node_or_null("MirrorImages")
	if old!=null:
		old.name="MirrorImagesOld"
		old.queue_free()
	var copies:=Node3D.new()
	copies.name="MirrorImages"
	for spot in [Vector3(-0.9,0.85,0.1),Vector3(0.9,0.85,0.1),Vector3(0.0,0.85,-0.9)]:
		var copy:=_figure(Color(0.65,0.8,1.0,0.28))
		copy.position=spot
		copies.add_child(copy)
	game.player.add_child(copies)
	M.each_round(game,spell,func()->bool:return is_instance_valid(copies) and game.class_effect_active("Mirror Image"),_free.bind(copies),60.0,false,0.5)
	game._show_combat_notice("Mirror Image: three copies")

static func _calm(game:Node,save_dc:int)->void:
	var spell:="Calm Emotions"
	var center:Vector3=M.aim(game,60.0,10.0)
	var calmed:Array=[]
	for other in game.enemies.mobs:
		var body:CharacterBody3D=other.body
		if not game.enemies.target_is_alive(body) or game.enemies.flat_distance(center,body.global_position)>20.0*game.FOOT:continue
		if not M.extra().humanoid(game,body) or M.saves(game,body,"CHA",save_dc):continue
		_pacify(game,body,spell,60.0)
		calmed.append(body)
	for condition in ["charmed","frightened"]:game.player_conditions=game.CONDITIONS.remove_condition(game.player_conditions,condition)
	game._refresh_condition_icons()
	M.each_round(game,spell,Callable(),func()->void:
		for body in calmed:_unpacify(game,body,spell))
	game._show_combat_notice("Calm Emotions (DC %d): %d calmed" % [save_dc,calmed.size()])

static func _gust(game:Node,save_dc:int)->void:
	var wait:={}
	var blow:=func()->bool:
		var way:=M.facing(game)
		for mob in game.enemies.mobs:
			var body:CharacterBody3D=mob.body
			if not game.enemies.target_is_alive(body):continue
			var offset:Vector3=body.global_position-game.player.global_position
			offset.y=0.0
			var depth:float=offset.dot(way)
			if depth<0.0 or depth>60.0*game.FOOT or (offset-way*depth).length()>5.0*game.FOOT+0.3:continue
			mob["gust_left"]=0.7
			var id:int=body.get_instance_id()
			wait[id]=float(wait.get(id,0.0))-0.5
			if float(wait[id])>0.0:continue
			wait[id]=M.ROUND
			if not M.saves(game,body,"STR",save_dc):body.move_and_collide(way*(15.0*game.FOOT))
		return true
	blow.call()
	M.each_round(game,"Gust of Wind",blow,Callable(),60.0,true,0.5)
	game._show_combat_notice("Gust of Wind (DC %d)" % save_dc)

static func _acid_arrow(game:Node,target:CharacterBody3D)->void:
	var spell:="Melf's Acid Arrow"
	game._play_cantrip_visual(spell,target,"acid")
	if game._resolve_player_strike(target,{"attack_bonus":M.attack_bonus(game),"damage_dice":4,"damage_sides":4,"damage_bonus":0,"attack_type":"acid","melee":false,"disadvantage":game._has_adjacent_ranged_threat(),"spell":spell,"spell_level":2}):
		if game.enemies.target_is_alive(target):
			M.each_round(game,"Acid Arrow",func()->bool:
				M.hurt(game,target,2,4,"acid","Acid Arrow")
				return false,Callable(),M.ROUND*2.0,false)
	elif game.enemies.target_is_alive(target):
		var splash:int=0
		for die in 4:splash+=game.rng.randi_range(1,4)
		var result:Dictionary=game.enemies.damage_target(target,{"automatic_hit":true,"shared_damage":int(splash/2),"attack_type":"acid","melee":false,"spell":spell,"spell_level":2})
		game._show_combat_notice("Acid Arrow splashes for %d" % int(result.get("damage",0)))

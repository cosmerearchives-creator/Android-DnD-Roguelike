extends RefCounted
## Wizard arcane traditions (2014 PHB), chosen at level 2 through subclass_choice.gd.
const REST=preload("res://rest_rules.gd")
const PORTENT:="wizard_portent"
const CATALOG=preload("res://combat_action_catalog.gd")
const SCHOOLS:=[
	["School of Abjuration","Arcane Ward: casting an abjuration spell (level 1+) raises a ward that soaks damage for you. Casting more abjuration spells mends it."],
	["School of Conjuration","Minor Conjuration: conjure a three-foot crate for an hour. It blocks movement and sight, so it makes cover."],
	["School of Divination","Portent: two d20 are foretold after each long rest. Spend one to replace your next attack roll."],
	["School of Enchantment","Hypnotic Gaze: a creature within 5 ft that fails a Wisdom save is charmed and incapacitated for six seconds. Damage breaks it."],
	["School of Evocation","Sculpt Spells: creatures you have charmed are spared from your area evocation spells (Burning Hands, Thunderwave)."],
	["School of Illusion","Improved Minor Illusion: a sound, an image, or both at once, drawing creatures to investigate."],
	["School of Necromancy","Grim Harvest: when your spell kills a creature that is not undead, you heal twice the spell's level (three times for necromancy spells)."],
	["School of Transmutation","Minor Alchemy. The game has no materials to transmute yet, so this school has no effect in play for now."]]

static func school(game:Node)->String:
	return str(game.player_character.get("subclass","")) if game._hero_class=="Wizard" else ""

static func level(game:Node)->int:
	return int(game.player_character.get("level",1))

static func intelligence_mod(game:Node)->int:
	return game.CORE.modifier(int(game.player_character.get("scores",{}).get("INT",10)))

## Spell save DC: 8 + proficiency + Intelligence.
static func save_dc(game:Node)->int:
	return 8+game.CORE.proficiency_bonus(level(game))+intelligence_mod(game)

static func register(state:Dictionary,wizard_level:int,school_name:String)->void:
	if school_name=="School of Divination" and wizard_level>=2:REST.register_resource(state,PORTENT,2,"long")

# ---- Abjuration: Arcane Ward ----
static func ward(game:Node)->Dictionary:
	if not game.has_meta("arcane_ward"):game.set_meta("arcane_ward",{"hp":0,"made":false})
	return game.get_meta("arcane_ward")

static func ward_max(game:Node)->int:
	return maxi(1,2*level(game)+intelligence_mod(game))

## A leveled spell was cast: raise or mend the ward when it is an abjuration spell.
static func on_spell_cast(game:Node,spell:String,spell_level:int)->void:
	if school(game)!="School of Abjuration" or level(game)<2 or spell_level<1:return
	if str(CATALOG.SCHOOLS.get(spell,""))!="Abjuration":return
	var w:=ward(game)
	if not bool(w.made):
		w.made=true
		w.hp=ward_max(game)
		game._show_combat_notice("Arcane Ward: %d HP" % int(w.hp))
	else:
		w.hp=mini(ward_max(game),int(w.hp)+2*spell_level)
		game._show_combat_notice("Arcane Ward mended to %d HP" % int(w.hp))

## Damage the ward absorbs; returns what is left to hit the wizard.
static func absorb(game:Node,damage:int)->int:
	if school(game)!="School of Abjuration" or damage<=0:return damage
	var w:=ward(game)
	var soaked:int=mini(int(w.hp),damage)
	if soaked>0:
		w.hp=int(w.hp)-soaked
		game._show_combat_notice("Arcane Ward soaks %d (%d left)" % [soaked,int(w.hp)])
	return damage-soaked

# ---- Divination: Portent ----
static func portent_dice(game:Node)->Array:
	if school(game)!="School of Divination" or level(game)<2:return []
	var left:int=game.CLASS_CASTING.remaining(game.rest_state,PORTENT)
	var dice:Array=game.rest_state.get("portent_dice",[])
	if dice.size()!=left:
		while dice.size()>left:dice.pop_back()
		while dice.size()<left:dice.append(game.rng.randi_range(1,20))
		game.rest_state["portent_dice"]=dice
		game._persist_rest_state()
	return dice

# ---- Necromancy: Grim Harvest ----
static func on_spell_kill(game:Node,spell:String,spell_level:int,target:CharacterBody3D,undead:bool)->void:
	if school(game)!="School of Necromancy" or level(game)<2 or spell_level<1 or undead:return
	var per:int=3 if str(CATALOG.SCHOOLS.get(spell,""))=="Necromancy" else 2
	var before:int=game.player_hp
	game.player_hp=mini(game._effective_player_max_hp(),game.player_hp+per*spell_level)
	if game.player_hp>before:game._show_combat_notice("Grim Harvest: +%d HP" % (game.player_hp-before))

# ---- Actions ----
static func use(game:Node,id:String)->void:
	if game.player_hp<=0:return
	if use_illusion_or_conjuration(game,id):
		game._save_combat_status()
		game._update_combat_hud()
		return
	if id=="Portent":
		var dice:Array=portent_dice(game)
		if dice.is_empty() or game.has_meta("portent_roll"):
			game._show_combat_notice("No Portent die to spend" if dice.is_empty() else "A Portent die is already waiting")
			return
		# The best die is foretold for the attack roll.
		var value:int=int(dice.max())
		dice.erase(value)
		game.rest_state["portent_dice"]=dice
		game.REST.spend_resource(game.rest_state,PORTENT)
		game._persist_rest_state()
		game.set_meta("portent_roll",value)
		game._show_combat_notice("Portent: your next attack roll will be %d" % value)
	elif id=="Hypnotic Gaze":
		var target:CharacterBody3D=game._selected_enemy(6.0*game.FOOT)
		if not game.ACTIONS.available(game.player_actions,game.player_conditions,"action"):
			game._show_combat_notice("No action available")
			return
		if not is_instance_valid(target) or game.enemies.flat_distance(game.player.global_position,target.global_position)>6.0*game.FOOT:
			game._show_combat_notice("Hypnotic Gaze needs a target within 5 ft")
			return
		game._spend_primary_action()
		var mob:Dictionary=game.enemies.mob_for_target(target)
		if mob.is_empty():return
		if game.enemies._mob_saves_against_spell(mob,"WIS",save_dc(game)):
			game._show_combat_notice("Hypnotic Gaze: the target resists")
		else:
			game.enemies.apply_target_condition(target,"charmed","Hypnotic Gaze",game.ACTIONS.ROUND_SECONDS)
			game.enemies.apply_target_condition(target,"incapacitated","Hypnotic Gaze",game.ACTIONS.ROUND_SECONDS)
			game._show_combat_notice("Hypnotic Gaze: charmed and incapacitated")
		game._reveal_attack_noise()
	game._save_combat_status()
	game._update_combat_hud()

## A portent die waiting for the next attack roll (consumed by the caller).
static func take_portent_roll(game:Node)->int:
	if not game.has_meta("portent_roll"):return 0
	var value:int=int(game.get_meta("portent_roll"))
	game.remove_meta("portent_roll")
	return value

# ---- Long rest ----
static func on_long_rest(game:Node)->void:
	var w:=ward(game)
	w.hp=0
	w.made=false
	game.rest_state.erase("portent_dice")
	game._persist_rest_state()

# ---- Conjuration: Minor Conjuration; Illusion: Minor Illusion ----
const STEALTH=preload("res://stealth_rules.gd")

static func has_minor_illusion(game:Node)->bool:
	var record:Dictionary=game.player_character
	return school(game)=="School of Illusion" or str(record.get("subrace",""))=="Forest Gnome" or str(record.get("origin_id",""))=="unknown_gnome"

static func catalog(character:Dictionary)->Array:
	var out:Array=[]
	if int(character.get("level",1))<1:return out
	var name:String=str(character.get("subclass",""))
	var illusion:bool=name=="School of Illusion" and int(character.get("level",1))>=2
	if illusion or str(character.get("subrace",""))=="Forest Gnome" or str(character.get("origin_id",""))=="unknown_gnome":
		out.append({"id":"Minor Illusion: Sound","category":"action","Mana Cost":"0","Range/Area":"30 ft.","Cost":"Action","School":"Illusion","Counter":"—","Damage":"—","description":"Create a sound at a point 30 ft ahead. Creatures within 30 ft of it that hear it come to investigate. Lasts a minute.","kind":"school"})
		out.append({"id":"Minor Illusion: Image","category":"action","Mana Cost":"0","Range/Area":"30 ft.","Cost":"Action","School":"Illusion","Counter":"—","Damage":"—","description":"Create a still image 30 ft ahead. Creatures within 60 ft that can see it come to investigate. Lasts a minute.","kind":"school"})
	if illusion:
		out.append({"id":"Minor Illusion: Sound and Image","category":"action","Mana Cost":"0","Range/Area":"30 ft.","Cost":"Action","School":"Illusion","Counter":"—","Damage":"—","description":"Improved Minor Illusion: one illusion with both sound and image, drawing in everything that hears or sees it.","kind":"school"})
	if name=="School of Conjuration" and int(character.get("level",1))>=2:
		out.append({"id":"Minor Conjuration","category":"action","Mana Cost":"0","Range/Area":"3 ft.","Cost":"Action","School":"Conjuration","Counter":"—","Damage":"—","description":"Conjure a three-foot crate in front of you for one hour. It blocks movement and sight, so it works as cover. Only one at a time.","kind":"school"})
	return out

static func _forward_point(game:Node,feet:float)->Vector3:
	var forward:Vector3=-game.player.global_transform.basis.z
	forward.y=0.0
	return game.player.global_position+forward.normalized()*(feet*game.FOOT)

static func _blocked_between(game:Node,from:Vector3,to:Vector3)->bool:
	var query:=PhysicsRayQueryParameters3D.create(from+Vector3.UP*1.2,to+Vector3.UP*1.2)
	query.collision_mask&=~4
	return not game.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

static func _figment(game:Node,point:Vector3,seconds:float)->void:
	var old:Node=game.get_node_or_null("MinorIllusion")
	if old!=null:
		game.remove_child(old)
		old.queue_free()
	var figure:=MeshInstance3D.new()
	figure.name="MinorIllusion"
	var mesh:=CapsuleMesh.new()
	mesh.radius=0.35
	mesh.height=1.7
	figure.mesh=mesh
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(0.55,0.7,1.0,0.35)
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled=true
	material.emission=Color(0.4,0.55,1.0)
	figure.material_override=material
	game.add_child(figure)
	figure.global_position=point+Vector3(0.0,0.85,0.0)
	game.get_tree().create_timer(seconds).timeout.connect(func():if is_instance_valid(figure):figure.queue_free())

## Draw creatures to a point: those that hear the sound or see the image go to investigate it.
static func lure(game:Node,point:Vector3,sound:bool,image:bool)->int:
	var drawn:=0
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.body
		if not game.enemies.target_is_alive(body) or bool(mob.get("training_dummy",false)):continue
		var feet:float=game.enemies.flat_distance(body.global_position,point)/game.FOOT
		var deaf:bool=game.CONDITIONS.has_condition(mob.get("conditions",[]),"deafened")
		var blocked:bool=_blocked_between(game,body.global_position,point)
		var heard:bool=sound and not deaf and feet<=(15.0 if blocked else 30.0)
		var seen:bool=image and feet<=60.0 and not blocked
		if not heard and not seen:continue
		mob["last_known"]=point
		mob["awareness"]=STEALTH.next_awareness(str(mob.get("awareness","unaware")),false,true)
		mob["awareness_timer"]=STEALTH.AWARENESS_SECONDS
		drawn+=1
	return drawn

static func use_illusion_or_conjuration(game:Node,id:String)->bool:
	if not id.begins_with("Minor "):return false
	if not game.ACTIONS.available(game.player_actions,game.player_conditions,"action"):
		game._show_combat_notice("No action available")
		return true
	if id=="Minor Conjuration":
		game._spend_primary_action()
		var old:Node=game.get_node_or_null("ConjuredCrate")
		if old!=null:
			game.remove_child(old)
			old.queue_free()
		var crate:=StaticBody3D.new()
		crate.name="ConjuredCrate"
		var shape:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3.ONE*0.9
		shape.shape=box
		crate.add_child(shape)
		var visual:=MeshInstance3D.new()
		var cube:=BoxMesh.new()
		cube.size=Vector3.ONE*0.9
		visual.mesh=cube
		var wood:=StandardMaterial3D.new()
		wood.albedo_color=Color(0.45,0.3,0.16)
		visual.material_override=wood
		crate.add_child(visual)
		game.add_child(crate)
		crate.global_position=_forward_point(game,4.0)+Vector3(0.0,0.45,0.0)
		game.get_tree().create_timer(3600.0).timeout.connect(func():if is_instance_valid(crate):crate.queue_free())
		game._show_combat_notice("Minor Conjuration: a crate appears")
		return true
	game._spend_primary_action()
	var point:Vector3=_forward_point(game,30.0)
	var sound:bool=id in ["Minor Illusion: Sound","Minor Illusion: Sound and Image"]
	var image:bool=id in ["Minor Illusion: Image","Minor Illusion: Sound and Image"]
	if image:_figment(game,point,60.0)
	var drawn:=lure(game,point,sound,image)
	game._show_combat_notice("%s: %d creatures investigate" % [id,drawn])
	return true

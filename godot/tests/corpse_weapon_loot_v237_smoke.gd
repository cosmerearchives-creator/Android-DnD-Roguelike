extends SceneTree
## Random enemy weapon and corpse loot regression without changing player saves.
const SPAWNER=preload("res://enemy_spawner.gd")
const WEAPONS=preload("res://weapon_catalog.gd")
const INVENTORY=preload("res://inventory_data.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var hero:=CharacterBody3D.new()
	root.add_child(hero)
	var spawner=SPAWNER.new()
	root.add_child(spawner)
	spawner.set_physics_process(false)
	spawner.player=hero
	spawner.rng.seed=237
	var seen:Dictionary={}
	for i in range(100):
		var selection:Dictionary=spawner.random_hostile_weapon()
		var id:String=str(selection.get("id",""))
		var variant:int=int(selection.get("variant",-1))
		if not SPAWNER.LOOTABLE_FAMILIES.has(WEAPONS.family(id)):
			printerr("Invalid randomized weapon family: ",id)
			quit(1);return
		if variant<0 or variant>=WEAPONS.variants(id).size():
			printerr("Invalid randomized weapon variant: ",id,variant)
			quit(2);return
		if not INVENTORY.ITEM_DATA.ITEMS.has(id):
			printerr("Weapon is not in the player inventory catalog: ",id)
			quit(3);return
		seen[id]=true
	if seen.size()<8:
		printerr("Enemy weapon randomization insufficient: ",seen.size())
		quit(4);return
	spawner.scenes[SPAWNER.HOSTILE_MODEL]=load(SPAWNER.HOSTILE_MODEL)
	spawner._spawn(SPAWNER.HOSTILE_MODEL,SPAWNER.HOSTILE_KIND)
	if spawner.mobs.size()!=1:
		printerr("Could not spawn armed hostile")
		quit(5);return
	var mob:Dictionary=spawner.mobs[0]
	var body:CharacterBody3D=mob.body
	var weapon:String=str(mob.weapon)
	var variant:int=int(mob.weapon_variant)
	if not is_instance_valid(body.find_child(WEAPONS.ATTACHMENT_NAME,true,false)):
		printerr("Spawned enemy missing weapon model")
		quit(6);return
	var attached:Node=body.find_child(WEAPONS.ATTACHMENT_NAME,true,false)
	if str(attached.get_meta("weapon_item_id",""))!=weapon or int(attached.get_meta("weapon_variant",-1))!=variant:
		printerr("Spawned weapon model variant mismatch")
		quit(7);return
	var active_anim:AnimationPlayer=mob.animator
	if not is_instance_valid(active_anim) or not active_anim.has_animation(WEAPONS.attack_clip(weapon)):
		printerr("Selected enemy attack animation is unavailable: ",weapon)
		quit(8);return
	spawner._defeat_index(0)
	if spawner.mobs.size()!=0 or spawner.corpses.size()!=1 or not is_instance_valid(body):
		printerr("Defeated hostile did not become a corpse")
		quit(9);return
	if body.collision_layer!=0 or body.collision_mask!=0:
		printerr("Corpse still obstructs characters")
		quit(10);return
	var retrieved:Dictionary=spawner.corpse_weapon(body)
	if str(retrieved.get("id",""))!=weapon or int(retrieved.get("variant",-1))!=variant:
		printerr("Corpse did not retain exact weapon and model variant")
		quit(11);return
	if spawner.nearest_corpse(body.global_position)!=body:
		printerr("Nearby corpse cannot be searched")
		quit(12);return
	if not spawner.claim_corpse_weapon(body):
		printerr("Corpse weapon could not be taken")
		quit(13);return
	if not spawner.corpse_weapon(body).is_empty() or spawner.claim_corpse_weapon(body):
		printerr("Corpse duplicated loot")
		quit(14);return
	if spawner.nearest_corpse(body.global_position)!=null:
		printerr("Looted corpse is still searchable")
		quit(15);return
	print("CORPSE_WEAPON_LOOT_V237_OK unique_weapons=",seen.size()," loot=",weapon," variant=",variant)
	quit(0)

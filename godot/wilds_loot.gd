extends RefCounted
## Only what the party carried into the Eclipsed Wilds comes home as items. Anything else in the
## bag on return, however it was found, turns into Essence at its price in gold. Finds can still
## be used while out there.
const BANK:=preload("res://hub_essence_bank.gd")
const INVENTORY:=preload("res://inventory_data.gd")
const KEY:="wilds_taken"
## A magic weapon or shield is worth this much more for each +1 (2014 uncommon item).
const MAGIC_CP:=50000

## Notes what is being taken in. Loading into the Wilds again before reaching town keeps the
## first note, so earlier finds still count as finds.
static func depart()->void:
	var state:Dictionary=BANK.read()
	if state.has(KEY):return
	state[KEY]=counts(INVENTORY.new())
	BANK._store(state)

## {"id+plus": how many}
static func counts(bag)->Dictionary:
	var out:={}
	for stack in bag.items:
		var key:="%s+%d" % [stack.id,int(stack.get("enhancement",0))]
		out[key]=int(out.get(key,0))+int(stack.count)
	return out

## Price of one, in copper pieces. -1 when it has no price yet.
static func value_cp(id:String,enhancement:int=0)->int:
	var base:int=BANK._unit_value(id)
	return base+MAGIC_CP*enhancement if base>=0 else -1

## Back in town: turns every find still held into Essence. Returns the copper pieces credited.
static func settle()->int:
	var state:Dictionary=BANK.read()
	if not state.has(KEY):return 0
	var taken:Dictionary=state[KEY]
	var bag=INVENTORY.new()
	var held:=counts(bag)
	var copper:=0
	for key:String in held:
		var extra:int=int(held[key])-int(taken.get(key,0))
		if extra<=0:continue
		var id:=key.get_slice("+",0)
		var enhancement:=int(key.get_slice("+",1))
		var each:=value_cp(id,enhancement)
		_remove(bag,id,enhancement,extra)
		# Something with no price is set aside by the bank until it has one.
		if each<0:(state["unpriced_portal"] as Array).append({"item":id,"count":extra})
		else:copper+=each*extra
	_unequip_missing(bag)
	bag._save()
	state.erase(KEY)
	state["essence_cp"]=int(state["essence_cp"])+copper
	(state["transactions"] as Array).append({"kind":"wilds_return","cp":copper})
	BANK._store(state)
	return copper

static func _remove(bag,id:String,enhancement:int,count:int)->void:
	for index in range(bag.items.size()-1,-1,-1):
		var stack:Dictionary=bag.items[index]
		if str(stack.id)!=id or int(stack.get("enhancement",0))!=enhancement:continue
		var some:=mini(count,int(stack.count))
		stack.count=int(stack.count)-some
		count-=some
		if int(stack.count)<=0:bag.items.remove_at(index)
		if count<=0:break

## Takes off anything a hero was wearing that is no longer in the bag.
static func _unequip_missing(bag)->void:
	bag.party_equipped[bag.active_character]=bag.equipped.duplicate(true)
	bag.party_enhancements[bag.active_character]=bag.equipped_enhancements.duplicate(true)
	var left:=counts(bag)
	for hero in bag.party_equipped:
		var worn:Dictionary=bag.party_equipped[hero]
		var plus:Dictionary=bag.party_enhancements.get(hero,{})
		for slot in worn.keys():
			var key:="%s+%d" % [worn[slot],int(plus.get(slot,0))]
			if int(left.get(key,0))>0:
				left[key]=int(left[key])-1
				continue
			worn.erase(slot)
			plus.erase(slot)
	bag.equipped=(bag.party_equipped.get(bag.active_character,{}) as Dictionary).duplicate(true)
	bag.equipped_enhancements=(bag.party_enhancements.get(bag.active_character,{}) as Dictionary).duplicate(true)

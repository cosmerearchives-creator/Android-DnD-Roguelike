extends RefCounted
## Which spells a character actually has, by the 2014 rules: cantrips known,
## the Wizard's spellbook, spells prepared each day, and spells known by
## Eldritch Knights and Arcane Tricksters. Racial, domain, oath and specialist
## spells are always available and never use up a choice.
##
## Picks are kept as ordered lists and cut to fit the current level, because
## every mission starts again at level 1 and levels up to 3.
const SPELLS=preload("res://level_one_spells.gd")
const CORE=preload("res://character_rules.gd")
const SAVE:="user://progression.cfg"
const SECTION:="spell_picks"
## Suggested order, used to fill a slot nobody has chosen yet.
const SUGGESTED:={
	"Wizard":["Fire Bolt","Light","Ray of Frost","Mage Armor","Magic Missile","Shield","Sleep","Burning Hands","Detect Magic","Thunderwave","Grease","Scorching Ray","Misty Step","Web"],
	"Cleric":["Sacred Flame","Guidance","Resistance","Light","Healing Word","Bless","Guiding Bolt","Cure Wounds","Shield of Faith","Command","Spiritual Weapon","Hold Person","Aid"],
	"Artificer":["Fire Bolt","Shocking Grasp","Cure Wounds","Faerie Fire","Grease","Sanctuary","False Life"],
	"Paladin":["Bless","Cure Wounds","Shield of Faith","Divine Favor","Searing Smite"],
	"Fighter":["Fire Bolt","Shocking Grasp","Shield","Magic Missile","Mage Armor"],
	"Rogue":["Minor Illusion","Fire Bolt","Sleep","Tasha's Hideous Laughter","Shield"]}

static func level(record:Dictionary)->int:
	return maxi(1,int(record.get("level",1)))

static func third_caster(class_id:String,record:Dictionary)->bool:
	if level(record)<3:return false
	var way:String=str(record.get("subclass",""))
	return (class_id=="Fighter" and way.begins_with("Eldritch Knight")) or (class_id=="Rogue" and way.begins_with("Arcane Trickster"))

## How many the character may have: cantrips, book (Wizard), prepared, known (third casters).
static func limits(class_id:String,record:Dictionary)->Dictionary:
	var out:={"cantrips":0,"book":0,"prepared":0,"known":0}
	var lvl:=level(record)
	var modifier:int=CORE.modifier(int(record.get("scores",{}).get(SPELLS.ability(class_id),10)))
	match class_id:
		"Wizard":
			out.cantrips=3
			out.book=4+2*lvl
			out.prepared=maxi(1,modifier+lvl)
			# School of Illusion teaches Minor Illusion, or another cantrip when it is already known.
			if lvl>=2 and str(record.get("subclass",""))=="School of Illusion" and "Minor Illusion" in racial(record):out.cantrips=4
		"Cleric":
			out.cantrips=3
			out.prepared=maxi(1,modifier+lvl)
		"Artificer":
			out.cantrips=2
			out.prepared=maxi(1,modifier+int(lvl/2))
		"Paladin":
			if lvl>=2:out.prepared=maxi(1,modifier+int(lvl/2))
		_:
			if third_caster(class_id,record):
				out.cantrips=2
				out.known=3
	return out

static func racial(record:Dictionary)->Array:
	var out:Array=[]
	if str(record.get("race",""))=="Aasimar":out.append("Light")
	if str(record.get("race",""))=="Tiefling":out.append("Thaumaturgy")
	if str(record.get("subrace",""))=="Forest Gnome" or str(record.get("origin_id",""))=="unknown_gnome":out.append("Minor Illusion")
	return out

## Always available, without using a choice.
static func granted(class_id:String,record:Dictionary)->Array:
	var out:=racial(record)
	var lvl:=level(record)
	var way:String=str(record.get("subclass",""))
	var extra:Array=[]
	match class_id:
		"Wizard":
			if lvl>=2 and way=="School of Illusion":extra=["Minor Illusion"]
		"Cleric":
			if way=="Light Domain":
				extra=["Light","Burning Hands","Faerie Fire"]
				if lvl>=3:extra+=["Flaming Sphere","Scorching Ray"]
			else:
				extra=["Divine Favor","Shield of Faith"]
				if lvl>=3:extra+=["Magic Weapon","Spiritual Weapon"]
		"Paladin":
			if lvl>=3:
				if way.begins_with("Oath of Devotion"):extra=["Protection from Evil and Good","Sanctuary"]
				elif way.begins_with("Oath of the Ancients"):extra=["Ensnaring Strike"]
				elif way.begins_with("Oath of Vengeance"):extra=["Bane","Hunter's Mark"]
				elif way.begins_with("Oathbreaker"):extra=["Hellish Rebuke","Inflict Wounds"]
		"Artificer":
			if lvl>=3:
				if way.begins_with("Artillerist"):extra=["Shield","Thunderwave"]
				elif way.begins_with("Alchemist"):extra=["Healing Word","Ray of Sickness"]
				elif way.begins_with("Battle Smith"):extra=["Heroism","Shield"]
				elif way.begins_with("Armorer"):extra=["Magic Missile","Thunderwave"]
		"Monk":
			if lvl>=3 and way=="Way of Shadow":extra=["Minor Illusion"]
	for spell in extra:
		if spell not in out:out.append(spell)
	return out

## Everything the character could choose from at this level.
static func cantrip_pool(class_id:String,record:Dictionary)->Array:
	var out:Array=SPELLS.cantrips("Wizard" if class_id in ["Fighter","Rogue"] else class_id)
	return out.filter(func(spell):return spell not in granted(class_id,record))

static func spell_pool(class_id:String,record:Dictionary)->Array:
	var list:String="Wizard" if class_id in ["Fighter","Rogue"] else class_id
	var out:Array=SPELLS.first_level(list)
	if level(record)>=3 and class_id in ["Wizard","Cleric"]:out+=SPELLS.second_level(list)
	return out.filter(func(spell):return spell not in granted(class_id,record))

static func _fit(wanted:Array,pool:Array,count:int)->Array:
	var out:Array=[]
	for spell in wanted:
		if out.size()>=count:break
		if spell in pool and spell not in out:out.append(spell)
	return out

static func _fill(chosen:Array,class_id:String,pool:Array,count:int)->Array:
	var out:=chosen.duplicate()
	for spell in (SUGGESTED.get(class_id,[]) as Array)+pool:
		if out.size()>=count:break
		if spell in pool and spell not in out:out.append(spell)
	return out

## Eldritch Knights may take one spell from outside abjuration and evocation, Arcane
## Tricksters one from outside enchantment and illusion (2014 PHB, level 3).
static func favoured(class_id:String,spell:String)->bool:
	var school:String=SPELLS.school(spell)
	return school in (["Enchantment","Illusion"] if class_id=="Rogue" else ["Abjuration","Evocation"])

static func fit_known(class_id:String,wanted:Array,pool:Array)->Array:
	var out:Array=[]
	var others:=0
	for spell in wanted:
		if out.size()>=3:break
		if spell not in pool or spell in out:continue
		if not favoured(class_id,str(spell)):
			if others>=1:continue
			others+=1
		out.append(spell)
	return out

## The player's own picks at this level, without suggestions.
static func chosen(class_id:String,record:Dictionary)->Dictionary:
	var picks:Dictionary=record.get("spell_picks",{})
	if picks.is_empty() and str(record.get("spell_rules",""))=="2014":
		picks={"cantrips":record.get("cantrips",[]),"book":record.get("spellbook",[]),"prepared":record.get("prepared_spells",[])}
	var limit:=limits(class_id,record)
	var pool:=spell_pool(class_id,record)
	var out:={"cantrips":_fit(picks.get("cantrips",[]),cantrip_pool(class_id,record),int(limit.cantrips))}
	out["book"]=_fit(picks.get("book",[]),pool,int(limit.book))
	out["known"]=fit_known(class_id,picks.get("known",[]),pool) if int(limit.known)>0 else []
	out["prepared"]=_fit(picks.get("prepared",[]),out.book if class_id=="Wizard" else pool,int(limit.prepared))
	return out

## What is in play: the player's picks, with any empty place filled by a suggestion.
static func resolve(class_id:String,record:Dictionary)->Dictionary:
	var out:=chosen(class_id,record)
	var limit:=limits(class_id,record)
	var pool:=spell_pool(class_id,record)
	out.cantrips=_fill(out.cantrips,class_id,cantrip_pool(class_id,record),int(limit.cantrips))
	out.book=_fill(out.book,class_id,pool,int(limit.book))
	if int(limit.known)>0:out.known=fit_known(class_id,out.known+(SUGGESTED.get(class_id,[]) as Array)+pool,pool)
	out.prepared=_fill(out.prepared,class_id,out.book if class_id=="Wizard" else pool,int(limit.prepared))
	return out

static func available(class_id:String,record:Dictionary)->Array:
	var out:=granted(class_id,record)
	var list:Array=[]
	if bool(record.get("all_spells",false)):
		# Test rooms and rules tests see every spell of the class.
		if int(limits(class_id,record).cantrips)>0:list+=cantrip_pool(class_id,record)
		if int(limits(class_id,record).prepared)+int(limits(class_id,record).known)>0:list+=spell_pool(class_id,record)
	else:
		var have:=resolve(class_id,record)
		list=have.cantrips+have.known+have.prepared
	for spell in list:
		if spell not in out:out.append(spell)
	return out

static func has(class_id:String,record:Dictionary,spell:String)->bool:
	return spell in available(class_id,record)

## Wizards cast rituals straight from the spellbook; others must have them prepared.
static func rituals(class_id:String,record:Dictionary)->Array:
	var from:=available(class_id,record)
	if class_id=="Wizard" and not bool(record.get("all_spells",false)):
		for spell in resolve(class_id,record).book:
			if spell not in from:from.append(spell)
	return from.filter(func(spell):return bool(SPELLS.detail(str(spell)).get("ritual",false)))

# ---- Saving ----
static func apply(game:Node)->void:
	var cfg:=ConfigFile.new()
	cfg.load(SAVE)
	var picks:Variant=cfg.get_value(SECTION,game._combat_owner_key(),{})
	if picks is Dictionary and not picks.is_empty():game.player_character["spell_picks"]=(picks as Dictionary).duplicate(true)

## New picks go first and earlier ones stay behind them, so what was prepared at
## level 3 is still remembered after a mission has been played at level 1.
static func store(game:Node,picks:Dictionary)->void:
	var record:Dictionary=game.player_character
	var before:Dictionary=record.get("spell_picks",{})
	if before.is_empty() and str(record.get("spell_rules",""))=="2014":
		before={"cantrips":record.get("cantrips",[]),"book":record.get("spellbook",[]),"prepared":record.get("prepared_spells",[])}
	var saved:={}
	for key in ["cantrips","book","known","prepared"]:
		var list:Array=(picks.get(key,[]) as Array).duplicate()
		for spell in before.get(key,[]):
			if spell not in list:list.append(spell)
		saved[key]=list
	record["spell_picks"]=saved
	var cfg:=ConfigFile.new()
	cfg.load(SAVE)
	cfg.set_value(SECTION,game._combat_owner_key(),saved)
	if cfg.save(SAVE)!=OK:push_error("Could not save the spell choices")

## Permanent picks still open (cantrips, spellbook, known), or nothing prepared yet.
static func needs_choice(game:Node)->bool:
	var record:Dictionary=game.player_character
	if game.combat_arena_mode or game.testing_branch_room or bool(record.get("all_spells",false)):return false
	var limit:=limits(game._hero_class,record)
	var mine:=chosen(game._hero_class,record)
	for key in limit:
		var options:int=cantrip_pool(game._hero_class,record).size() if key=="cantrips" else spell_pool(game._hero_class,record).size()
		if (mine[key] as Array).size()<mini(int(limit[key]),options):return true
	return false

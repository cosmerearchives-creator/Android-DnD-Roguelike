extends SceneTree
## 2014 spell selection: how many, which lists, what racial and subclass spells add.
const L=preload("res://spell_loadout.gd")
const CAST=preload("res://class_spellcasting.gd")
const SPELLS=preload("res://level_one_spells.gd")
const ROWS=preload("res://spell_rows.gd")
const CATALOG=preload("res://combat_action_catalog.gd")
var failures:Array[String]=[]
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("LOADOUT_FAIL ",why)
func rec(level:int,more:Dictionary={})->Dictionary:
	var out:={"level":level,"scores":{"STR":14,"DEX":14,"CON":14,"INT":16,"WIS":16,"CHA":16}}
	out.merge(more,true)
	return out
func _initialize()->void:
	var w:=L.limits("Wizard",rec(1))
	check(w.cantrips==3 and w.book==6 and w.prepared==4,"wizard 1: 3 cantrips, 6 in the book, INT+1 prepared")
	w=L.limits("Wizard",rec(3))
	check(w.cantrips==3 and w.book==10 and w.prepared==6,"wizard 3: two more in the book each level")
	check(L.limits("Cleric",rec(2)).cantrips==3 and L.limits("Cleric",rec(2)).prepared==5,"cleric 2")
	check(L.limits("Artificer",rec(1)).cantrips==2 and L.limits("Artificer",rec(1)).prepared==3 and L.limits("Artificer",rec(3)).prepared==4,"artificer prepares INT + half level")
	check(L.limits("Paladin",rec(1)).prepared==0 and L.limits("Paladin",rec(2)).prepared==4,"paladins start at level 2")
	check(L.limits("Fighter",rec(3,{"subclass":"Champion"})).known==0 and L.limits("Fighter",rec(3,{"subclass":"Eldritch Knight"})).known==3,"eldritch knights know three")
	check(L.limits("Monk",rec(3)).cantrips==0 and L.available("Monk",rec(1)).is_empty(),"monks have none")
	# The pools only hold spells that do something.
	for class_id in ["Wizard","Cleric","Artificer","Paladin"]:
		for spell in SPELLS.cantrips(class_id)+SPELLS.first_level(class_id)+(SPELLS.second_level(class_id) if class_id in ["Wizard","Cleric"] else []):
			check(CAST.is_live(spell),"%s offers %s, which has no effect" % [class_id,spell])
			check(not CATALOG.spell_row(spell).is_empty() and str(CATALOG.spell_row(spell).description)!="","no card for "+str(spell))
			check(str(SPELLS.school(spell))!="","no school for "+str(spell))
	# Choices are honoured, and empty places are filled.
	var hero:=rec(1,{"spell_rules":"2014","cantrips":["Light","Chill Touch","Blade Ward"],"spellbook":["Jump","Sleep","Shield","Fog Cloud","Grease","Longstrider"],"prepared_spells":["Jump","Sleep","Shield","Grease"]})
	var have:=L.available("Wizard",hero)
	check(have.size()==7 and "Jump" in have and "Chill Touch" in have and not "Fog Cloud" in have and not "Fire Bolt" in have,"the picks and nothing else: "+str(have))
	check("Detect Magic" not in L.rituals("Wizard",hero),"a ritual must be in the book")
	hero.spellbook[3]="Detect Magic"
	check("Detect Magic" in L.rituals("Wizard",hero) and not "Detect Magic" in L.available("Wizard",hero),"wizards cast rituals from the book unprepared")
	var filled:=L.resolve("Wizard",rec(1))
	check(filled.cantrips.size()==3 and filled.book.size()==6 and filled.prepared.size()==4,"suggestions fill an empty sheet")
	var up:=hero.duplicate(true)
	up.level=3
	var more:=L.resolve("Wizard",up)
	check(more.book.size()==10 and more.book.slice(0,6)==hero.spellbook,"levelling keeps the book and adds to it")
	# Granted spells never use a choice.
	var tiefling:=rec(3,{"race":"Tiefling","subclass":"Light Domain"})
	have=L.available("Cleric",tiefling)
	check("Thaumaturgy" in have and "Light" in have and "Faerie Fire" in have and "Scorching Ray" in have,"racial and domain spells are always ready")
	check(have.size()==6+3+6,"6 granted + 3 cantrips + 6 prepared, got %d" % have.size())
	check("Burning Hands" not in L.spell_pool("Cleric",tiefling),"a domain spell is not offered as a choice")
	check("Minor Illusion" in L.available("Wizard",rec(1,{"subrace":"Forest Gnome"})) and L.limits("Wizard",rec(2,{"subrace":"Forest Gnome","subclass":"School of Illusion"})).cantrips==4,"illusionist gnomes learn another cantrip")
	check("Light" in L.available("Paladin",rec(1,{"race":"Aasimar"})) and L.available("Paladin",rec(1,{"race":"Aasimar"})).size()==1,"aasimar know Light")
	check("Minor Illusion" in L.available("Monk",rec(3,{"subclass":"Way of Shadow"})),"Way of Shadow learns Minor Illusion")
	# Third casters: at most one spell outside the two schools.
	var picks:=L.fit_known("Fighter",["Sleep","Grease","Shield","Magic Missile"],L.spell_pool("Fighter",rec(3,{"subclass":"Eldritch Knight"})))
	check(picks==["Sleep","Shield","Magic Missile"],"one free school only: "+str(picks))
	for spell in L.resolve("Rogue",rec(3,{"subclass":"Arcane Trickster"})).known:check(spell!="","trickster has spells")
	check(L.resolve("Rogue",rec(3,{"subclass":"Arcane Trickster"})).known.size()==3,"trickster knows three")
	check(L.available("Wizard",rec(3,{"all_spells":true})).size()>40,"test records see everything")
	print("LOADOUT_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)

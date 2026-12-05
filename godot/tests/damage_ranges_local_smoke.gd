extends SceneTree
const WEAPON=preload("res://weapon_stats.gd")
const CATALOG=preload("res://combat_action_catalog.gd")
func _initialize()->void:
	call_deferred("_run")
func _fail(msg:String)->void:
	printerr("DAMAGE_RANGES_FAIL "+msg)
	quit(1)
func _run()->void:
	if not WEAPON.damage_text("longsword").begins_with("1-8 Slashing"):
		_fail("Longsword did not show 1-8 Slashing");return
	if not WEAPON.details_text("longsword").contains("versatile 1-10"):
		_fail("Versatile weapon must show 1-10");return
	if not WEAPON.damage_text("greatsword").begins_with("2-12 Slashing"):
		_fail("Two dice incorrectly formatted");return
	var available:Array[Dictionary]=CATALOG.build("Cleric",{"race":"Human","level":1,"cantrips":["Sacred Flame"],"prepared_spells":[],"spellbook":[]},"longsword")
	var found:bool=false
	for a in available:
		if str(a.get("id",""))=="Weapon Attack":
			found=true
			if str(a.get("Damage",""))!="1-8 Slashing":
				_fail("Actions weapon damage should use range");return
	if not found:
		_fail("Weapon Attack missing");return
	print("DAMAGE_RANGES_OK 1-8_slashing 1-10_versatile 2-12_greatsword action_panel")
	quit(0)

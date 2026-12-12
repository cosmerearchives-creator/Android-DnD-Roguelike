extends SceneTree
## Every damage type has its own cast and hit sound; outcomes choose the right cue.
const SOUND=preload("res://combat_sound.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("SOUND_FAIL ",why)
func run()->void:
	var seen:Dictionary={}
	for element in SOUND.TYPES:
		var cast:AudioStreamWAV=SOUND.stream("cast",element)
		check(cast.data.size()>1000,"cast sound for "+element)
		seen["cast"+element]=hash(cast.data)
		if element!="arcane" or true:
			var hit:AudioStreamWAV=SOUND.stream("hit",element)
			check(hit.data.size()>1000,"hit sound for "+element)
			seen["hit"+element]=hash(hit.data)
	var hashes:Dictionary={}
	for key in seen:hashes[seen[key]]=true
	check(hashes.size()==seen.size(),"all %d element sounds are distinct (%d unique)" % [seen.size(),hashes.size()])
	check(SOUND.stream("cast","fire")==SOUND.stream("cast","fire"),"sounds are cached and shared")
	for cue in ["miss","fizzle","resist","crit","defeat"]:
		check(SOUND.stream("cue",cue).data.size()>500,"cue "+cue)
	check(SOUND.stream("cast","shoot").data.size()>500 and SOUND.stream("cast","heal").data.size()>500,"shoot and heal casts")
	check(SOUND.element_for_spell("Fire Bolt","fire")=="fire" and SOUND.element_for_spell("Scorching Ray")=="fire" and SOUND.element_for_spell("Shatter")=="thunder","spells map to elements")
	check(SOUND.element_for_spell("Chromatic Orb","cold")=="cold" and SOUND.element_for_spell("Unknown Spell")=="arcane","orb colour and fallback")
	var peak:=0
	for i in range(0,(SOUND.stream("hit","fire") as AudioStreamWAV).data.size()-1,2):
		peak=maxi(peak,absi((SOUND.stream("hit","fire") as AudioStreamWAV).data.decode_s16(i)))
	check(peak>10000 and peak<32768,"hit is audible and does not clip (peak %d)" % peak)
	# Playback: the bus is created and a voice plays the chosen stream.
	SOUND.outcome(root,{"valid":true,"hit":true,"damage":5},{"attack_type":"fire","spell":"Fire Bolt"})
	var bus:=root.get_node_or_null(SOUND.BUS_NAME)
	check(bus!=null,"sound bus created")
	if bus!=null:
		var playing:=0
		for voice in bus.get_children():
			if (voice as AudioStreamPlayer).playing:playing+=1
		check(playing==1,"a fire hit plays one voice (%d)" % playing)
		await create_timer(0.1).timeout
		SOUND.outcome(root,{"valid":true,"hit":false,"damage":0},{"attack_type":"slashing","weapon":"longsword"})
		check((bus.get_meta("last") as Dictionary).has("cue:miss"),"a weapon miss plays the miss cue")
		SOUND.outcome(root,{"valid":true,"hit":false,"damage":0},{"attack_type":"fire","spell":"Fire Bolt"})
		check((bus.get_meta("last") as Dictionary).has("cue:fizzle"),"a spell miss fizzles")
		SOUND.outcome(root,{"valid":true,"hit":true,"saved":true,"damage":0},{"attack_type":"fire","saving_throw":"DEX","spell":"Sacred Flame"})
		check((bus.get_meta("last") as Dictionary).has("cue:resist"),"a resisted spell has its own cue")
		SOUND.outcome(root,{"valid":true,"hit":true,"damage":9,"critical":true,"defeated":true},{"attack_type":"piercing","weapon":"dagger"})
		check((bus.get_meta("last") as Dictionary).has("cue:crit") and (bus.get_meta("last") as Dictionary).has("cue:defeat") and (bus.get_meta("last") as Dictionary).has("hit:piercing"),"crit and defeat add their cues to the hit")
		var before:=(bus.get_meta("last") as Dictionary).size()
		SOUND.outcome(root,{"valid":false},{})
		check((bus.get_meta("last") as Dictionary).size()==before,"no sound for an invalid target")
	print("SOUND_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)

extends RefCounted
## Procedural combat audio. Every damage type has one cast sound and one hit sound, shared by
## every spell and attack of that type; misses, resisted effects and critical hits have their own
## cues. No audio files: sounds are synthesised once and cached.
const RATE:=22050
const TYPES:=["fire","lightning","cold","acid","poison","necrotic","radiant","psychic","force","thunder","slashing","piercing","bludgeoning","arcane"]
const SPELL_ELEMENT:={"Scorching Ray":"fire","Flaming Sphere":"fire","Burning Hands":"fire","Fire Bolt":"fire","Produce Flame":"fire",
	"Shatter":"thunder","Thunderwave":"thunder","Spiritual Weapon":"force","Magic Missile":"force","Guiding Bolt":"radiant","Sacred Flame":"radiant",
	"Hold Person":"psychic","Web":"arcane","Misty Step":"arcane","Invisibility":"arcane","Hellish Rebuke":"fire","Inflict Wounds":"necrotic",
	"Chill Touch":"necrotic","Ray of Frost":"cold","Shocking Grasp":"lightning","Witch Bolt":"lightning","Acid Splash":"acid","Poison Spray":"poison",
	"Ray of Sickness":"poison","Acid Arrow":"acid","Vicious Mockery":"psychic","Eldritch Blast":"force",
	"Tasha's Hideous Laughter":"psychic","Charm Person":"psychic","Crown of Madness":"psychic","Phantasmal Force":"psychic","Suggestion":"psychic",
	"Calm Emotions":"psychic","Blindness/Deafness":"necrotic","Ray of Enfeeblement":"necrotic","Darkness":"necrotic","Cloud of Daggers":"slashing",
	"Gust of Wind":"thunder","Thunderous Smite":"thunder","Searing Smite":"fire","Continual Flame":"fire","Wrathful Smite":"psychic","Melf's Acid Arrow":"acid",
	"Tasha's Caustic Brew":"acid","Thorn Whip":"piercing","Catapult":"bludgeoning","Necrotic Shroud":"necrotic","Detect Evil and Good":"radiant"}
const HEALS:=["Cure Wounds","Healing Word","Aid","Lesser Restoration","Prayer of Healing","Heroism"]
const CAST_SPECS:={
	"fire":{"dur":0.36,"f0":120,"f1":230,"tone":0.12,"noise":0.9,"lp":0.3,"atk":0.12,"dec":1.6,"crackle":45},
	"lightning":{"dur":0.30,"f0":300,"f1":1500,"tone":0.5,"harm":0.7,"fm":0.5,"fm_rate":90,"noise":0.2,"hp":0.5,"atk":0.03,"dec":1.4,"trem":60,"trem_depth":0.5},
	"cold":{"dur":0.42,"f0":1900,"f1":2700,"tone":0.5,"harm":0.5,"noise":0.12,"hp":0.7,"atk":0.06,"dec":1.8,"trem":14,"trem_depth":0.5},
	"acid":{"dur":0.36,"f0":200,"f1":360,"tone":0.2,"fm":1.0,"fm_rate":30,"noise":0.7,"lp":0.5,"atk":0.05,"dec":1.5,"crackle":28},
	"poison":{"dur":0.42,"f0":150,"f1":105,"tone":0.5,"noise":0.3,"lp":0.15,"atk":0.08,"dec":1.5,"trem":7,"trem_depth":0.6},
	"necrotic":{"dur":0.5,"f0":115,"f1":58,"tone":0.6,"harm":0.7,"fm":0.8,"fm_rate":5,"noise":0.15,"lp":0.1,"atk":0.1,"dec":1.4},
	"radiant":{"dur":0.48,"f0":620,"f1":1250,"tone":0.6,"harm":0.35,"noise":0.04,"hp":0.7,"atk":0.01,"dec":2.2},
	"psychic":{"dur":0.42,"f0":400,"f1":720,"tone":0.6,"fm":1.5,"fm_rate":17,"atk":0.05,"dec":1.5,"trem":10,"trem_depth":0.4},
	"force":{"dur":0.30,"f0":90,"f1":210,"tone":0.7,"harm":0.3,"noise":0.2,"lp":0.2,"atk":0.05,"dec":2.0},
	"thunder":{"dur":0.52,"f0":55,"f1":40,"tone":0.4,"noise":0.9,"lp":0.1,"atk":0.09,"dec":1.5},
	"arcane":{"dur":0.30,"f0":500,"f1":900,"tone":0.6,"harm":0.4,"atk":0.04,"dec":1.8,"trem":25,"trem_depth":0.3},
	"slashing":{"dur":0.22,"noise":0.8,"lp":0.55,"atk":0.08,"dec":2.5,"f0":1,"f1":1,"tone":0.0},
	"piercing":{"dur":0.15,"noise":0.7,"lp":0.8,"atk":0.04,"dec":2.5,"f0":900,"f1":500,"tone":0.1},
	"bludgeoning":{"dur":0.28,"noise":0.8,"lp":0.12,"atk":0.12,"dec":2.2,"f0":70,"f1":50,"tone":0.3},
	"shoot":{"dur":0.22,"f0":230,"f1":175,"tone":0.8,"harm":0.5,"noise":0.15,"hp":0.6,"atk":0.003,"dec":5.0},
	"heal":{"dur":0.5,"f0":520,"f1":1040,"tone":0.6,"harm":0.3,"atk":0.02,"dec":2.0,"trem":6,"trem_depth":0.25}}
const HIT_SPECS:={
	"fire":{"dur":0.36,"f0":75,"f1":40,"tone":0.6,"noise":0.7,"lp":0.3,"atk":0.002,"dec":3.0,"crackle":60},
	"lightning":{"dur":0.26,"f0":2400,"f1":300,"tone":0.5,"harm":0.5,"noise":0.7,"hp":0.5,"atk":0.001,"dec":6.0,"crackle":120},
	"cold":{"dur":0.32,"f0":3000,"f1":2000,"tone":0.4,"harm":0.6,"noise":0.7,"hp":0.7,"atk":0.001,"dec":4.0,"crackle":80},
	"acid":{"dur":0.42,"noise":0.9,"hp":0.4,"atk":0.005,"dec":2.0,"crackle":150,"trem":40,"trem_depth":0.5,"f0":1,"f1":1,"tone":0.0},
	"poison":{"dur":0.36,"f0":210,"f1":90,"tone":0.6,"noise":0.3,"lp":0.12,"atk":0.01,"dec":2.5,"trem":18,"trem_depth":0.5},
	"necrotic":{"dur":0.46,"f0":85,"f1":35,"tone":0.8,"harm":0.5,"fm":1.0,"fm_rate":8,"noise":0.2,"lp":0.08,"atk":0.005,"dec":2.2},
	"radiant":{"dur":0.42,"f0":1200,"f1":1800,"tone":0.7,"harm":0.5,"noise":0.12,"hp":0.7,"atk":0.001,"dec":3.0},
	"psychic":{"dur":0.30,"f0":900,"f1":300,"tone":0.8,"fm":2.0,"fm_rate":40,"atk":0.001,"dec":3.5},
	"force":{"dur":0.26,"f0":125,"f1":45,"tone":0.9,"noise":0.3,"lp":0.3,"atk":0.001,"dec":5.0},
	"thunder":{"dur":0.46,"f0":60,"f1":35,"tone":0.7,"noise":0.8,"lp":0.4,"atk":0.001,"dec":4.0},
	"arcane":{"dur":0.26,"f0":800,"f1":350,"tone":0.7,"harm":0.4,"noise":0.2,"hp":0.5,"atk":0.001,"dec":4.0},
	"slashing":{"dur":0.2,"f0":2400,"f1":1500,"tone":0.25,"harm":0.6,"noise":0.9,"hp":0.8,"atk":0.001,"dec":7.0},
	"piercing":{"dur":0.14,"f0":190,"f1":90,"tone":0.8,"noise":0.5,"lp":0.5,"atk":0.001,"dec":10.0},
	"bludgeoning":{"dur":0.24,"f0":95,"f1":45,"tone":0.9,"noise":0.5,"lp":0.2,"atk":0.001,"dec":8.0}}
const CUE_SPECS:={
	"miss":{"dur":0.14,"f0":1100,"f1":800,"tone":0.5,"harm":0.8,"noise":0.2,"hp":0.6,"atk":0.001,"dec":12.0},
	"fizzle":{"dur":0.26,"f0":700,"f1":150,"tone":0.3,"noise":0.7,"hp":0.5,"atk":0.01,"dec":3.0,"trem":30,"trem_depth":0.6},
	"resist":{"dur":0.16,"f0":150,"f1":120,"tone":0.7,"noise":0.3,"lp":0.1,"atk":0.003,"dec":8.0},
	"crit":{"dur":0.3,"f0":1500,"f1":2300,"tone":0.8,"harm":0.5,"atk":0.001,"dec":4.0},
	"defeat":{"dur":0.4,"f0":140,"f1":50,"tone":0.8,"noise":0.4,"lp":0.2,"atk":0.002,"dec":3.0}}
## Footsteps by ground, and by feet for creatures that do not sound like boots.
const STEP_SPECS:={
	"grass":{"dur":0.13,"f0":95,"f1":60,"tone":0.12,"noise":0.8,"lp":0.35,"atk":0.018,"dec":3.0,"crackle":40},
	"stone":{"dur":0.10,"f0":170,"f1":80,"tone":0.5,"noise":0.55,"lp":0.5,"atk":0.001,"dec":7.0},
	"water":{"dur":0.26,"f0":320,"f1":620,"tone":0.22,"noise":0.9,"lp":0.45,"atk":0.02,"dec":2.6,"crackle":60},
	"heavy":{"dur":0.30,"f0":72,"f1":34,"tone":0.9,"noise":0.45,"lp":0.12,"atk":0.003,"dec":4.5},
	"bone":{"dur":0.07,"f0":1250,"f1":700,"tone":0.5,"harm":0.5,"noise":0.4,"lp":0.7,"atk":0.001,"dec":8.0},
	"skitter":{"dur":0.035,"f0":2600,"f1":1900,"tone":0.2,"noise":0.7,"hp":0.5,"atk":0.001,"dec":7.0},
	"twig":{"dur":0.08,"f0":520,"f1":300,"tone":0.35,"noise":0.6,"lp":0.6,"atk":0.002,"dec":6.0,"crackle":90}}
const VOICES_BY_KIND:=preload("res://creature_voices.gd")
const LOUDNESS_DB:={"cast":-9.0,"hit":-5.0,"cue":-8.0,"hurt":-8.0,"step":-21.0,"notice":-7.0}
## A pack noticing you together calls out as one, not as a wall of noise.
const QUIET_MS:={"notice":220}
static var _cache:Dictionary={}
const BUS_NAME:="CombatSoundBus"
const VOICES:=10

static func _render(spec:Dictionary,seed_value:int)->AudioStreamWAV:
	var count:=int(float(spec.dur)*RATE)
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value
	var data:=PackedFloat32Array()
	data.resize(count)
	var phase:=0.0
	var mod_phase:=0.0
	var low:=0.0
	var slow:=0.0
	var crackle:=1.0
	var f0:float=maxf(1.0,float(spec.get("f0",1)))
	var f1:float=maxf(1.0,float(spec.get("f1",f0)))
	var peak:=0.0001
	for i in count:
		var t:=float(i)/RATE
		var progress:=float(i)/maxf(1.0,float(count))
		var frequency:=f0*pow(f1/f0,progress)
		mod_phase+=TAU*float(spec.get("fm_rate",0))/RATE
		phase+=TAU*frequency/RATE+float(spec.get("fm",0.0))*sin(mod_phase)*TAU*frequency/RATE*0.15
		var tone:=sin(phase)+float(spec.get("harm",0.0))*(sin(phase*2.0)*0.6+sin(phase*3.0)*0.35)
		var raw:=rng.randf_range(-1.0,1.0)
		var noise:=raw
		if spec.has("lp"):
			low+=float(spec.lp)*(raw-low)
			noise=low*3.0
		if spec.has("hp"):
			slow+=(1.0-float(spec.hp))*0.5*(raw-slow)
			noise=raw-slow
		if spec.has("crackle") and rng.randf()<float(spec.crackle)/RATE*8.0:crackle=1.6
		if spec.has("crackle"):crackle=lerpf(crackle,0.35,0.025)
		var envelope:float=minf(1.0,t/maxf(0.0005,float(spec.get("atk",0.005))))*pow(maxf(0.0,1.0-t/float(spec.dur)),float(spec.get("dec",2.0)))
		var tremolo:=1.0
		if spec.has("trem"):tremolo=1.0-float(spec.get("trem_depth",0.4))*0.5*(1.0+sin(TAU*float(spec.trem)*t))
		var sample:float=(tone*float(spec.get("tone",0.5))*0.5+noise*float(spec.get("noise",0.0))*crackle)*envelope*tremolo
		data[i]=sample
		peak=maxf(peak,absf(sample))
	var bytes:=PackedByteArray()
	bytes.resize(count*2)
	var scale:=0.85/peak
	for i in count:
		bytes.encode_s16(i*2,clampi(roundi(data[i]*scale*32767.0),-32768,32767))
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=RATE
	wav.stereo=false
	wav.data=bytes
	return wav

static func stream(kind:String,name:String)->AudioStreamWAV:
	var key:=kind+":"+name
	if _cache.has(key):return _cache[key]
	if kind=="notice":return VOICES_BY_KIND.stream(name)
	var table:Dictionary=CAST_SPECS if kind=="cast" else HIT_SPECS if kind in ["hit","hurt"] else STEP_SPECS if kind=="step" else CUE_SPECS
	var spec:Dictionary=table.get(name,table.get("arcane",CUE_SPECS.miss))
	_cache[key]=_render(spec,hash(key))
	return _cache[key]

static func normalise(damage_type:String)->String:
	var kind:=damage_type.to_lower().strip_edges()
	return kind if kind in TYPES else "arcane"

static func element_for_spell(spell:String,damage_type:String="")->String:
	if damage_type!="":return normalise(damage_type)
	return str(SPELL_ELEMENT.get(spell,"arcane"))

static func _bus(context:Node)->Node:
	var root:=context.get_tree().root
	var bus:=root.get_node_or_null(BUS_NAME)
	if bus!=null:return bus
	bus=Node.new()
	bus.name=BUS_NAME
	bus.set_meta("last",{})
	root.add_child(bus)
	for i in VOICES:
		var voice:=AudioStreamPlayer.new()
		voice.name="Voice%d"%i
		bus.add_child(voice)
	return bus

static func play(context:Node,kind:String,name:String,extra_db:float=0.0)->void:
	if context==null or not context.is_inside_tree():return
	var bus:=_bus(context)
	var last:Dictionary=bus.get_meta("last")
	var key:=kind+":"+name
	var now:=Time.get_ticks_msec()
	if now-int(last.get(key,-1000))<int(QUIET_MS.get(kind,45)):return
	last[key]=now
	var chosen:AudioStreamPlayer=null
	for voice in bus.get_children():
		if not (voice as AudioStreamPlayer).playing:
			chosen=voice
			break
	# Footsteps never cut off a fight sound.
	if chosen==null and kind=="step":return
	if chosen==null:chosen=bus.get_child(0) as AudioStreamPlayer
	chosen.stream=stream(kind,name)
	chosen.volume_db=float(LOUDNESS_DB.get("hit" if kind=="hurt" else kind,-8.0))+extra_db
	chosen.pitch_scale=randf_range(0.86,1.14) if kind=="step" else randf_range(0.96,1.05)
	chosen.play()

## A spell or ability was cast. Healing spells share one sound; everything else follows its element.
static func cast_spell(context:Node,spell:String,damage_type:String="")->void:
	if spell in HEALS:play(context,"cast","heal")
	else:play(context,"cast",element_for_spell(spell,damage_type))

## A weapon swing or shot.
static func swing(context:Node,damage_type:String,ranged:bool=false)->void:
	play(context,"cast","shoot" if ranged else normalise(damage_type) if damage_type in ["slashing","piercing","bludgeoning"] else "bludgeoning")

## The outcome of one attack or effect against a creature (from damage_target).
static func outcome(context:Node,result:Dictionary,attack:Dictionary)->void:
	if not bool(result.get("valid",false)):return
	var is_spell:bool=str(attack.get("spell",""))!="" or bool(attack.get("automatic_hit",false))
	var element:String=normalise(str(attack.get("attack_type","bludgeoning" if not is_spell else "arcane")))
	if bool(attack.get("fire_snake",false)):element="fire"
	if not bool(result.get("hit",false)):
		play(context,"cue","fizzle" if is_spell else "miss")
		return
	if bool(result.get("saved",false)) and int(result.get("damage",0))<=0:
		play(context,"cue","resist")
		return
	play(context,"hit",element,-4.0 if bool(result.get("saved",false)) else 0.0)
	if bool(result.get("critical",false)):play(context,"cue","crit")
	if bool(result.get("defeated",false)):play(context,"cue","defeat")

## An enemy attack against the player.
static func hurt(context:Node,hit:bool,attack_name:String)->void:
	if not hit:
		play(context,"cue","miss")
		return
	var lower:=attack_name.to_lower()
	var kind:="bludgeoning"
	for word in ["bite","sting","arrow","spear","dagger","stab","horn","fang","peck"]:
		if lower.contains(word):kind="piercing"
	for word in ["claw","slash","scimitar","sword","axe","blade","cut"]:
		if lower.contains(word):kind="slashing"
	for word in ["fire","flame","burn"]:
		if lower.contains(word):kind="fire"
	play(context,"hurt",kind,-3.0)

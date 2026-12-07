extends RefCounted
const FITS=preload("res://weapon_fit_profiles.gd")
const FIT_KEY="minotaur_blacksmith_maul"
const ID="minotaur_blacksmith"
const MODEL="res://assets/hub_v1/minotaur.glb"
const MAUL_PATH="res://assets/hub_v1/two_handed_maul.glb"
const MESH_NAME="TwoHandedMaul"

static func attach(model:Node3D,_equipped:bool=true)->bool:
	var rig:=model.find_child("Skeleton3D",true,false) as Skeleton3D
	if rig==null or rig.get_bone_count()!=28 or rig.find_bone("mixamorig_RightHand")<0:
		push_error("MINOTAUR_ASSET_GATE: original rig/hand missing")
		return false
	var grip:=BoneAttachment3D.new()
	grip.name="OriginalRightHandGrip"
	grip.bone_name="mixamorig_RightHand"
	rig.add_child(grip)
	var maul:Node3D=(load(MAUL_PATH) as PackedScene).instantiate() as Node3D
	maul.name=MESH_NAME
	grip.add_child(maul)
	maul.scale=Vector3.ONE*0.83
	maul.rotation_degrees=Vector3(0,0,-90)
	maul.position=Vector3(0.30,-0.06,0.03)
	maul.set_meta("original_fit",maul.transform)
	var animator:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if animator:animator.animation_started.connect(func(clip:StringName):apply_fit(model,str(clip)))
	return true

static func apply_fit(model:Node3D,clip:String,override:Dictionary={})->void:
	var maul:=model.find_child(MESH_NAME,true,false) as Node3D
	if maul==null:return
	# Hub's recovery clip uses the fit authored for the original full swing.
	if clip=="HubIdle/HammerAtAnvil":clip="Heavy_Hammer_Swing"
	var fit:Dictionary=FITS.effective(FIT_KEY,0,"Main Hand",clip) if override.is_empty() else override
	(maul.get_parent() as BoneAttachment3D).bone_name="mixamorig_"+str(fit.get("attachment_hand","Right"))+"Hand"
	var base:Transform3D=maul.get_meta("original_fit")
	maul.transform=base*Transform3D(Basis.from_euler(fit.rotation*PI/180.0).scaled(Vector3.ONE*float(fit.scale)),fit.position)

extends Node3D
## What every Wilds event shares: the prompt when you stand by it, the skill it needs, and
## simple shapes to build it from. An event overrides _build(), prompt() and _use().
const TALK:=preload("res://talk_box.gd")
const DATA:=preload("res://procedural_expedition_data.gd")
const STORY:=preload("res://story_progress.gd")
const MAP:=preload("res://wilds_map.gd")
const REACH_M:=2.8
## Far-off ground is drawn coarsely, so an event only appears as you come near.
const SEEN_M:=90.0
var game:Node3D
var state:="closed" # "done" once there is nothing left to do
var hint:Button
var rng:=RandomNumberGenerator.new()

func setup(owner_game:Node3D)->void:
	game=owner_game
	rng.randomize()
	_build()
	var layer:=CanvasLayer.new()
	add_child(layer)
	hint=Button.new()
	hint.name="EncounterHint"
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position=Vector2(-160,-190)
	hint.size=Vector2(320,48)
	hint.add_theme_font_size_override("font_size",19)
	hint.pressed.connect(interact)
	hint.hide()
	layer.add_child(hint)

func _build()->void:pass
func prompt()->String:return ""
func _use()->void:pass

func event_id()->String:
	return str(get_meta("event"))

func skill()->String:
	return preload("res://wilds_encounters.gd").skill(event_id())

func trained()->bool:
	return skill() in game.CHAR_PROFILE.skills_for(game.player_character)

## The answer that solves it. Someone without the skill is only told which one it takes if
## that has been learned before (by solving one, or through Insight).
func skill_choice(words:String,action:Callable)->Array:
	if trained():return ["%s  (%s)" % [words,skill()],action,true]
	if MAP.requirement_known(event_id()):return ["%s  (needs the %s skill)" % [words,skill()],action,false]
	return ["%s  (you don't know how)" % words,action,false]

func solved()->void:
	MAP.solve(game,event_id())

func can_use()->bool:
	if state=="done" or not is_instance_valid(game) or not is_instance_valid(game.player) or game.player_hp<=0:return false
	var away:Vector3=game.player.global_position-global_position
	return Vector2(away.x,away.z).length()<=REACH_M

func interact()->bool:
	if not can_use() or TALK.is_open(game):return false
	game.stick=Vector2.ZERO
	_use()
	return true

func _process(_delta:float)->void:
	if not is_instance_valid(hint):return
	if is_instance_valid(game.player):visible=game.player.global_position.distance_to(global_position)<SEEN_M
	hint.visible=can_use() and not game.get_tree().paused
	if hint.visible:hint.text=("E - " if game.pc_mode else "")+prompt()

## Height of the ground at a point beside the event, measured from its middle.
func _ground(at:Vector3)->float:
	return DATA.height_at(position.x+at.x,position.z+at.z)-position.y

func _material(colour:Color,glow:float=0.0)->StandardMaterial3D:
	var made:=StandardMaterial3D.new()
	made.albedo_color=colour
	made.roughness=0.9
	if glow>0.0:
		made.emission_enabled=true
		made.emission=colour
		made.emission_energy_multiplier=glow
	return made

func _mesh(mesh:Mesh,material:Material,parent:Node)->MeshInstance3D:
	var made:=MeshInstance3D.new()
	made.mesh=mesh
	made.material_override=material
	parent.add_child(made)
	return made

func _box(size:Vector3,material:Material,parent:Node,at:Vector3)->MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	var made:=_mesh(mesh,material,parent)
	made.position=at
	return made

func _cylinder(top:float,bottom:float,height:float,sides:int,material:Material,parent:Node,at:Vector3)->MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.top_radius=top
	mesh.bottom_radius=bottom
	mesh.height=height
	mesh.radial_segments=sides
	var made:=_mesh(mesh,material,parent)
	made.position=at
	return made

## A faint column of light so an event can be picked out above the grass.
func _column(colour:Color,parent:Node)->MeshInstance3D:
	var haze:=_material(Color(colour,0.16),1.5)
	haze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.cull_mode=BaseMaterial3D.CULL_DISABLED
	var made:=_cylinder(0.05,0.22,2.6,12,haze,parent,Vector3.UP*1.6)
	var mesh:=made.mesh as CylinderMesh
	mesh.cap_top=false
	mesh.cap_bottom=false
	return made

func _light(colour:Color,parent:Node,height:float)->OmniLight3D:
	var made:=OmniLight3D.new()
	made.light_color=colour
	made.light_energy=0.7
	made.omni_range=2.6
	made.position.y=height
	parent.add_child(made)
	return made

## Two toothed iron jaws closed around a leg that runs along the trap's Z axis.
func _trap()->Node3D:
	var made:=Node3D.new()
	made.name="Trap"
	add_child(made)
	var iron:=_material(Color(0.30,0.27,0.25))
	iron.metallic=0.6
	iron.roughness=0.55
	var rust:=_material(Color(0.42,0.22,0.12))
	var radius:=0.12
	for jaw in 2:
		var side:=1.0 if jaw==0 else -1.0
		var depth:=0.022*side
		for i in 8:
			var angle:float=-PI/2.0+PI*(i+0.5)/8.0
			var way:=Vector3(cos(angle)*side,sin(angle),0.0)
			var bar:=_box(Vector3(0.028,radius*PI/8.0+0.008,0.028),iron,made,way*radius+Vector3(0,0,depth))
			bar.rotation.z=atan2(way.y,way.x)
			# A tooth biting inwards.
			var tooth:=_cylinder(0.0,0.014,0.05,5,rust,made,way*(radius-0.03)+Vector3(0,0,-depth*0.6))
			tooth.quaternion=Quaternion(Vector3.UP,-way)
	for side in [-1.0,1.0]:
		_box(Vector3(0.07,0.05,0.085),rust,made,Vector3(0,side*radius,0))
	return made

## A short chain from a trap to a peg driven into the ground beside it.
func _peg_chain(from:Vector3,aside:Vector3)->Node3D:
	var chain:=Node3D.new()
	add_child(chain)
	var iron:=_material(Color(0.22,0.20,0.19))
	if aside.length()<0.5:aside=Vector3.RIGHT
	var peg:=from+aside*0.55
	peg.y=_ground(peg)+0.02
	for i in 9:
		var link:=TorusMesh.new()
		link.inner_radius=0.018
		link.outer_radius=0.032
		var along:float=(i+1)/10.0
		var at:=from.lerp(peg,along)
		at.y=maxf(_ground(at)+0.02,at.y-0.08*sin(along*PI))
		var piece:=_mesh(link,iron,chain)
		piece.position=at
		piece.rotation=Vector3(0.0,atan2(peg.x-from.x,peg.z-from.z),PI/2.0 if i%2==0 else 0.0)
	_cylinder(0.025,0.035,0.18,6,iron,chain,peg+Vector3.UP*0.06)
	return chain

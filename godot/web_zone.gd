extends Node3D
## The Web spell: creatures that enter the area must make a Dexterity save or be restrained.
var game:Node
var dc:int=10
var radius:float=3.0
var since:=0.0

static func conjure(owner_game:Node,at:Vector3,save_dc:int)->void:
	var old:=owner_game.get_node_or_null("WebZone")
	if old!=null:
		owner_game.remove_child(old)
		old.queue_free()
	var zone:=Node3D.new()
	zone.set_script(preload("res://web_zone.gd"))
	zone.name="WebZone"
	zone.game=owner_game
	zone.dc=save_dc
	owner_game.add_child(zone)
	zone.global_position=at

func _ready()->void:
	var mesh_node:=MeshInstance3D.new()
	var mesh:=SphereMesh.new()
	mesh.radius=radius
	mesh.height=radius*1.2
	mesh_node.mesh=mesh
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(0.9,0.9,0.95,0.28)
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_node.material_override=material
	add_child(mesh_node)

func _release_all()->void:
	for mob in game.enemies.mobs:
		mob["conditions"]=game.CONDITIONS.remove_condition(mob.get("conditions",[]),"restrained","Web")

func _process(delta:float)->void:
	if not is_instance_valid(game) or str(game.player_concentration.get("spell",""))!="Web":
		if is_instance_valid(game):_release_all()
		queue_free()
		return
	since+=delta
	if since<0.5:return
	since=0.0
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.body
		if not game.enemies.target_is_alive(body) or game.enemies.flat_distance(global_position,body.global_position)>radius:continue
		if game.CONDITIONS.has_condition(mob.get("conditions",[]),"restrained"):continue
		if game.enemies._mob_saves_against_spell(mob,"DEX",dc):continue
		mob["conditions"]=game.CONDITIONS.add_condition(mob.get("conditions",[]),"restrained","Web",3600.0,"STR",dc,true)
		game._show_combat_notice("%s is caught in the web" % str(mob.kind))

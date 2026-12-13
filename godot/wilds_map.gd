extends CanvasLayer
## Minimap and full map of the Eclipsed Wilds. North is up. Events and large creatures get a
## marker once they are spotted; an event shows "?" until that kind has been solved once.
## Tap the minimap, or press M, for the whole world.
const DATA:=preload("res://procedural_expedition_data.gd")
const STORY:=preload("res://story_progress.gd")
const WILDS:=preload("res://wilds_encounters.gd")
const VIEW:=preload("res://wilds_map_view.gd")
## How close you must come to spot something, and how far a successful Investigation reaches.
const SPOT_M:=35.0
const INVESTIGATE_M:=110.0
const INVESTIGATION_DC:=12
## Someone with Insight, spotting an unsolved event, may work out what it takes.
const INSIGHT_CHANCE:=0.05
const MINI_PX:=190.0
const MINI_RADIUS_M:=130.0
const IMAGE_PX:=512
const ROWS_PER_FRAME:=6
var game:Node3D
var markers:Array[Dictionary]=[] # {at:Vector2, kind:"event"/"creature", id, range, found}
var solved:Dictionary={}
var known:Dictionary={}
var dice:=RandomNumberGenerator.new()
var terrain:ImageTexture
var mini:Control
var full:Control
var _image:Image
var _row:=0
var _wait:=0.0

static func saved_key(event_id:String)->String:
	return "solved_"+event_id

static func known_key(event_id:String)->String:
	return "known_"+event_id

## What an event takes is known once one is solved, or once Insight has worked it out.
static func requirement_known(event_id:String)->bool:
	return STORY.flag(saved_key(event_id)) or STORY.flag(known_key(event_id))

static func solve(owner_game:Node,event_id:String)->void:
	STORY.mark(saved_key(event_id))
	var map:=owner_game.get_node_or_null("WildsMap")
	if map!=null:map.refresh()

func setup(owner_game:Node3D,events:Array[Node3D],rng:RandomNumberGenerator)->void:
	game=owner_game
	layer=19
	dice.randomize()
	process_mode=Node.PROCESS_MODE_ALWAYS
	for event in events:_add(Vector2(event.position.x,event.position.z),"event",str(event.get_meta("event")),rng)
	for row in preload("res://sewer_enemies.gd").WILDS_OGRES:
		_add(Vector2(float(row[1]),float(row[2])),"creature",str(row[0]),rng)
	_image=Image.create(IMAGE_PX,IMAGE_PX,false,Image.FORMAT_RGB8)
	_image.fill(Color(0.08,0.11,0.09))
	terrain=ImageTexture.create_from_image(_image)
	mini=VIEW.new()
	mini.name="Minimap"
	mini.map=self
	mini.radius_m=MINI_RADIUS_M
	mini.position=Vector2(16,16)
	mini.size=Vector2(MINI_PX,MINI_PX)
	mini.gui_input.connect(_tapped.bind(true))
	add_child(mini)
	refresh()

## A character trained in Investigation may, on a good check, spot this one from much further.
func _add(at:Vector2,kind:String,id:String,rng:RandomNumberGenerator)->void:
	var reach:=SPOT_M
	if "Investigation" in game.CHAR_PROFILE.skills_for(game.player_character):
		if rng.randi_range(1,20)+game._player_skill_bonus("Investigation")>=INVESTIGATION_DC:reach=INVESTIGATE_M
	markers.append({"at":at,"kind":kind,"id":id,"range":reach,"found":false})

func refresh()->void:
	for marker in markers:
		if marker.kind=="event":
			solved[marker.id]=STORY.flag(saved_key(marker.id))
			known[marker.id]=STORY.flag(known_key(marker.id))
	_spot()
	if is_instance_valid(mini):mini.queue_redraw()
	if is_instance_valid(full):full.queue_redraw()

## "?" until this kind of event has been solved by anyone, then its own symbol.
func symbol(marker:Dictionary)->String:
	if marker.kind=="creature":return "creature"
	return WILDS.icon(marker.id) if bool(solved.get(marker.id,false)) else "?"

func player_at()->Vector2:
	var at:Vector3=game.player.global_position
	return Vector2(at.x,at.z)

## Which way the camera looks, in map directions.
func heading()->Vector2:
	return Vector2(-sin(game.camera_yaw),-cos(game.camera_yaw))

func _spot()->void:
	if not is_instance_valid(game.player):return
	var me:=player_at()
	for marker in markers:
		if not marker.found and me.distance_to(marker.at)<=float(marker.range):
			marker.found=true
			if marker.kind=="event" and "Insight" in game.CHAR_PROFILE.skills_for(game.player_character):_insight(marker.id)

func _insight(id:String)->void:
	if requirement_known(id) or dice.randf()>=INSIGHT_CHANCE:return
	STORY.mark(known_key(id))
	known[id]=true
	game._show_combat_notice("Insight: you can tell this one takes "+WILDS.skill(id))

## The skill to write under a "?" on the map, if it has been worked out.
func hint_for(marker:Dictionary)->String:
	return WILDS.skill(marker.id) if symbol(marker)=="?" and bool(known.get(marker.id,false)) else ""

## The ground picture is painted a few rows a frame, so arriving does not stall.
func _paint()->void:
	if _row>=IMAGE_PX:return
	var step:=DATA.HALF*2.0/IMAGE_PX
	for y in range(_row,mini_end()):
		var z:=-DATA.HALF+(y+0.5)*step
		var west:=DATA.height_at(-DATA.HALF,z)
		for x in IMAGE_PX:
			var wx:=-DATA.HALF+(x+0.5)*step
			var h:=DATA.height_at(wx,z)
			var colour:=Color(0.13,0.24,0.16).lerp(Color(0.42,0.38,0.28),clampf(h/40.0,0.0,1.0))
			if h>40.0:colour=colour.lerp(Color(0.75,0.77,0.8),clampf((h-40.0)/55.0,0.0,1.0))
			colour=colour.lightened(clampf((h-west)*0.07,0.0,0.3)).darkened(clampf((west-h)*0.07,0.0,0.4))
			if DATA.is_water(wx,z):colour=Color(0.16,0.36,0.52)
			_image.set_pixel(x,y,colour)
			west=h
	_row=mini_end()
	terrain.update(_image)
	mini.queue_redraw()
	if is_instance_valid(full):full.queue_redraw()

func mini_end()->int:
	return mini(IMAGE_PX,_row+ROWS_PER_FRAME)

func open_full()->void:
	if is_instance_valid(full) or game.get_tree().paused:return
	var side:=minf(mini.get_viewport_rect().size.x,mini.get_viewport_rect().size.y)-60.0
	full=VIEW.new()
	full.name="FullMap"
	full.map=self
	full.whole=true
	full.radius_m=DATA.HALF
	full.size=Vector2(side,side)
	full.position=(mini.get_viewport_rect().size-full.size)/2.0
	full.add_to_group("modal_ui")
	full.gui_input.connect(_tapped.bind(false))
	add_child(full)
	game.stick=Vector2.ZERO
	game.get_tree().paused=true
	game._sync_pc_mouse_mode()

func close_full()->void:
	if not is_instance_valid(full):return
	full.remove_from_group("modal_ui")
	full.queue_free()
	full=null
	game.get_tree().paused=false
	game._sync_pc_mouse_mode()

func _tapped(event:InputEvent,opens:bool)->void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT):return
	if opens:open_full()
	else:close_full()

func _input(event:InputEvent)->void:
	if not (event is InputEventKey and event.pressed and not event.echo):return
	if is_instance_valid(full) and event.keycode in [KEY_M,KEY_ESCAPE]:close_full()
	elif event.keycode==KEY_M and not game.get_tree().paused:open_full()
	else:return
	get_viewport().set_input_as_handled()

func _process(delta:float)->void:
	if not is_instance_valid(game) or not is_instance_valid(game.player) or not is_instance_valid(mini):return
	# The bag and other full screens cover the game; the minimap steps aside for them.
	mini.visible=not game.get_tree().paused and not is_instance_valid(game.inventory_panel)
	_paint()
	_wait-=delta
	if _wait>0.0:return
	_wait=0.15
	_spot()
	if mini.visible:mini.queue_redraw()

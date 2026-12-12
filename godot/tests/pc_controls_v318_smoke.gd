extends Node3D
## Shift Dash, Alt+click secondary action, and the action/bonus cooldown plates.
var failures:Array[String]=[]
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("run")
func check(value:bool,reason:String)->void:
	if not value:failures.append(reason)
func key_event(code:int,pressed:bool,shift:bool=false,alt:bool=false)->InputEventKey:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	event.shift_pressed=shift
	event.alt_pressed=alt
	return event
func run()->void:
	var world=get_node("Room")
	for i in 120:
		await get_tree().process_frame
		if world.enemies!=null and world.enemies.mobs.size()==1:break
	world.set_physics_process(false)
	world.enemies.set_physics_process(false)
	world.pc_mode=true
	world.player_actions=world.ACTIONS.initial()
	# Shift spends the Dash action and starts a six-second dash.
	world.player_controls._unhandled_key(key_event(KEY_SHIFT,true,true))
	await get_tree().create_timer(0.3).timeout
	check(float(world.player_actions.get("dash",0.0))>5.0 and float(world.player_actions.get("action",0.0))>5.0,"Shift starts Dash and spends the action")
	# Shift+C is the crouch chord and must not spend an action.
	world.player_actions=world.ACTIONS.initial()
	world.player_controls._unhandled_key(key_event(KEY_SHIFT,true,true))
	world.player_controls._unhandled_key(key_event(KEY_C,true,true))
	await get_tree().create_timer(0.3).timeout
	check(float(world.player_actions.get("dash",0.0))==0.0,"Shift+C does not Dash")
	world.player_controls._unhandled_key(key_event(KEY_C,true,true))
	# Alt+number sets the secondary action; Alt+click runs it.
	var ids:Array[String]=[]
	for item in world.player_controls._action_definitions():ids.append(str(item.get("id","")))
	check(not ids.is_empty(),"actions available")
	var pick:String="Dodge" if ids.has("Dodge") else ids[0]
	world.action_preferences.assign(5,pick)
	world.player_actions=world.ACTIONS.initial()
	world.player_controls._unhandled_key(key_event(KEY_5,true,false,true))
	check(world.player_controls.secondary_combat_action==pick and world.action_preferences.secondary==pick,"Alt+number sets the secondary action")
	check(world.player_controls.active_combat_action!=pick or ids.size()==1,"Alt+number leaves the primary action alone")
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.alt_pressed=true
	world.player_controls.handle_unhandled_input(click)
	check(float(world.player_actions.get("dodge",0.0))>0.0 or pick!="Dodge","Alt+click runs the secondary action")
	# Cooldown plates grey out and count down.
	world.player_actions=world.ACTIONS.spend(world.ACTIONS.initial(),"action")
	world.player_actions["action"]=4.5
	world._update_combat_hud()
	check(world.hud.action_count==0 and absf(world.hud.action_left-4.5)<0.06,"HUD plate carries the action countdown")
	world.player_actions["action"]=0.0
	world._update_combat_hud()
	check(world.hud.action_count==1 and world.hud.action_left==0.0,"HUD plate clears when ready")
	for failure in failures:print("FAIL: ",failure)
	print("PC_CONTROLS_V318_OK failures=",failures.size())
	get_tree().quit(1 if not failures.is_empty() else 0)

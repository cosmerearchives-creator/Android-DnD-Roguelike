extends Node
## Runs a spell's repeating effect. Ends with the concentration that started it, when its time
## is up, or when `on_step` returns false; `cleanup` always runs once at the end.
var game:Node
var focus:Dictionary={}
var focus_spell:=""
var concentrated:=false
var left:=60.0
var step:=6.0
var since:=0.0
var on_step:Callable
var cleanup:Callable
var ended:=false

func _holding()->bool:
	return is_same(game.player_concentration,focus) and str(focus.get("spell",""))==focus_spell

func _process(delta:float)->void:
	if ended:return
	if not is_instance_valid(game):
		queue_free()
		return
	if concentrated and not _holding():
		finish()
		return
	if game._simulation_blocked():return
	var seconds:float=delta*float(game.enemies.gameplay_speed if is_instance_valid(game.enemies) else 1)
	left-=seconds
	since+=seconds
	if since>=step:
		since=0.0
		if on_step.is_valid() and not on_step.call():left=0.0
	if left<=0.0:finish()

func finish()->void:
	if ended:return
	ended=true
	if concentrated and _holding():game.end_concentration()
	if cleanup.is_valid():cleanup.call()
	queue_free()

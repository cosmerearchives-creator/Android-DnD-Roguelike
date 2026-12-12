extends CanvasLayer
## A chat box with a speaker, some text and one or more answers. The game is paused while it
## is open. Answers: [text, what to do (Callable), can be picked (default yes)].
const FANTASY:=preload("res://creator_ui/creator_fantasy_theme.gd")
const GROUP:="modal_ui"
var speaker_label:Label
var words:Label
var answers:VBoxContainer
var host:Node
var closed:Callable

static func is_open(game:Node)->bool:
	return game.get_node_or_null("TalkBox")!=null

static func open(game:Node,speaker:String,text:String,choices:Array,on_close:Callable=Callable())->Node:
	if is_open(game):return null
	var box:CanvasLayer=load("res://talk_box.gd").new()
	box.name="TalkBox"
	box.host=game
	box.closed=on_close
	game.add_child(box)
	box.say(speaker,text,choices)
	game.get_tree().paused=true
	if game.has_method("_sync_pc_mouse_mode"):game._sync_pc_mouse_mode()
	return box

func _init()->void:
	layer=90
	process_mode=Node.PROCESS_MODE_ALWAYS

func _ready()->void:
	add_to_group(GROUP)
	var blocker:=Control.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(blocker)
	var panel:=PanelContainer.new()
	panel.name="Panel"
	panel.anchor_left=0.16
	panel.anchor_right=0.84
	panel.anchor_top=0.97
	panel.anchor_bottom=0.97
	panel.grow_vertical=Control.GROW_DIRECTION_BEGIN
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(0.03,0.04,0.05,0.96)
	style.border_color=FANTASY.SOFT_GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left=22
	style.content_margin_right=22
	style.content_margin_top=14
	style.content_margin_bottom=14
	panel.add_theme_stylebox_override("panel",style)
	blocker.add_child(panel)
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",10)
	panel.add_child(column)
	speaker_label=Label.new()
	speaker_label.name="Speaker"
	FANTASY.label(speaker_label,23,"heading")
	column.add_child(speaker_label)
	words=Label.new()
	words.name="Words"
	words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	FANTASY.label(words,20)
	words.clip_text=false
	column.add_child(words)
	answers=VBoxContainer.new()
	answers.name="Answers"
	answers.add_theme_constant_override("separation",6)
	column.add_child(answers)

## Changes what is being said, keeping the box open.
func say(speaker:String,text:String,choices:Array)->void:
	speaker_label.text=speaker
	words.text=text
	for old in answers.get_children():
		answers.remove_child(old)
		old.queue_free()
	for choice in choices:
		var button:=Button.new()
		button.text=str(choice[0])
		button.custom_minimum_size.y=42
		FANTASY.button(button,19,true)
		button.disabled=choice.size()>2 and not bool(choice[2])
		button.pressed.connect(_pick.bind(choice[1] if choice.size()>1 else Callable()))
		answers.add_child(button)
	for button in answers.get_children():
		if not button.disabled:
			(button as Button).grab_focus()
			break

## Answer by its place in the list (used by tests too).
func pick(index:int)->void:
	(answers.get_child(index) as Button).pressed.emit()

## An answer closes the box unless what it does says something else.
func _pick(action:Callable)->void:
	var before:=words.text
	if action.is_valid():action.call()
	if words.text==before:close()

func close()->void:
	if is_queued_for_deletion():return
	remove_from_group(GROUP)
	name="TalkBoxClosing"
	queue_free()
	if is_instance_valid(host) and host.is_inside_tree():
		host.get_tree().paused=false
		if host.has_method("_sync_pc_mouse_mode"):host._sync_pc_mouse_mode()
	if closed.is_valid():closed.call()

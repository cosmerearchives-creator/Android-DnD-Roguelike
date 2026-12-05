extends Control
## Shared Actions / Bonus Actions page. No new ability is granted by this UI.
signal selected_action(id:String)
signal shortcut_assigned(id:String,digit:int)
signal casting_mode_changed(id:String,mode:String)

const FONT=preload("res://hud_serif.ttf")
const PREFS=preload("res://combat_action_preferences.gd")
const SPELLS=preload("res://level_one_spells.gd")
const ITEMS=preload("res://inventory_item_visual.gd")
const FRAME=preload("res://minimal_inventory_frame.gd")
const GOLD=Color("#c8a57f")
const TEXT=Color("#f5e7d4")
var owner_key:String=""
var preferences:RefCounted
var abilities:Array[Dictionary]=[]
var category:String="action"
var chosen:String=""
var tiles:Dictionary={}
var tab_buttons:Dictionary={}
var detail_title:Label
var detail_body:Label
var detail_icon:Control
var detail_fields:Dictionary={}
var casting_box:OptionButton
var _hovered:String=""
var _grid:Control

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_PASS
	if preferences==null:preferences=PREFS.new()
	_build()
	_refresh()

func configure(available:Array,owner_key:String,selected:String="")->void:
	self.owner_key=owner_key
	preferences=PREFS.new(owner_key)
	abilities.clear()
	for raw in available:
		if raw is Dictionary and str(raw.get("id",""))!="":
			abilities.append(raw.duplicate(true))
	chosen=selected if selected!="" else str(preferences.active)
	if is_inside_tree():_refresh()

func _frame(parent:Node,rect:Rect2,name:String,active:bool=false)->Control:
	var panel:Control=FRAME.new()
	panel.name=name
	panel.position=rect.position
	panel.size=rect.size
	panel.active=active
	panel.cut=10.0
	panel.mouse_filter=Control.MOUSE_FILTER_PASS
	parent.add_child(panel)
	return panel

func _caption(parent:Node,value:String,rect:Rect2,size_px:int=22,center:bool=false)->Label:
	var label:=Label.new()
	label.text=value
	label.position=rect.position
	label.size=rect.size
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",size_px)
	label.add_theme_color_override("font_color",TEXT)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _button(parent:Node,value:String,rect:Rect2,callback:Callable,active:bool=false)->Button:
	var b:=Button.new()
	b.text=value
	b.position=rect.position
	b.size=rect.size
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",27)
	b.add_theme_color_override("font_color",TEXT)
	var normal:=StyleBoxFlat.new()
	normal.bg_color=Color("#765139") if active else Color("#090808")
	normal.border_color=GOLD
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(4)
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",normal)
	b.add_theme_stylebox_override("pressed",normal)
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	parent.add_child(b)
	b.pressed.connect(callback)
	return b

func _build()->void:
	_frame(self,Rect2(0,0,1006,588),"ActionsOuter")
	tab_buttons["action"]=_button(self,"Actions",Rect2(30,20,451,58),_set_category.bind("action"),true)
	tab_buttons["bonus"]=_button(self,"Bonus Actions",Rect2(499,20,472,58),_set_category.bind("bonus"))
	_grid=_frame(self,Rect2(19,95,968,238),"AbilityGrid")
	var description:Control=_frame(self,Rect2(19,346,968,225),"AbilityDetails")
	detail_icon=_frame(description,Rect2(21,13,120,113),"SelectedAbilityIcon")
	detail_title=_caption(description,"Select an ability",Rect2(155,8,786,32),28)
	detail_body=_caption(description,"Choose an ability above to inspect or assign a shortcut (hover and press 0-9).",Rect2(155,43,788,92),20)
	var labels:=["Mana Cost","Casting Type","Range/Area","Cost","School","Counter","Damage"]
	var x_positions:=[18.0,144.0,278.0,410.0,535.0,656.0,780.0]
	var widths:=[120.0,130.0,126.0,118.0,116.0,118.0,171.0]
	for i in labels.size():
		var f:=_frame(description,Rect2(x_positions[i],143,widths[i],67),"Info"+str(i))
		_caption(f,labels[i],Rect2(2,2,widths[i]-4,23),17,true)
		if i==1:
			casting_box=OptionButton.new()
			casting_box.name="CastingType"
			casting_box.position=Vector2(4,28)
			casting_box.size=Vector2(widths[i]-8,34)
			casting_box.add_theme_font_override("font",FONT)
			casting_box.add_theme_font_size_override("font_size",19)
			for kind in PREFS.TYPES:casting_box.add_item(kind)
			casting_box.item_selected.connect(_on_casting_type)
			f.add_child(casting_box)
		else:
			detail_fields[labels[i]]=_caption(f,"—",Rect2(4,27,widths[i]-8,39),17,true)

func _set_category(value:String)->void:
	if value not in ["action","bonus"]:return
	category=value
	_refresh()

func _available()->Array[Dictionary]:
	var filtered:Array[Dictionary]=[]
	for ability in abilities:
		if str(ability.get("category","action"))==category:filtered.append(ability)
	return filtered

func _refresh()->void:
	if not is_instance_valid(_grid):return
	for group in tab_buttons:
		var active:bool=group==category
		var button:Button=tab_buttons[group]
		var st:=button.get_theme_stylebox("normal") as StyleBoxFlat
		if st!=null:
			st.bg_color=Color("#765139") if active else Color("#090808")
			button.add_theme_stylebox_override("normal",st)
			button.add_theme_stylebox_override("hover",st)
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	tiles.clear()
	var group:Array[Dictionary]=_available()
	for index in 14:
		var row:int=index/7
		var col:int=index%7
		var tile:Control=_frame(_grid,Rect2(22+col*135,16+row*113,119,101),"AbilityTile%d"%index,false)
		if index>=group.size():continue
		var ability:Dictionary=group[index]
		var id:String=str(ability.get("id",""))
		var highlight:bool=id==chosen
		var btn:=Button.new()
		btn.name="Action"+id.replace(" ","")
		btn.position=Vector2(4,4)
		btn.size=Vector2(111,93)
		btn.tooltip_text=id+"\nClick to select; hover and press 0-9 to bind"
		btn.flat=true
		btn.focus_mode=Control.FOCUS_NONE
		tile.add_child(btn)
		btn.pressed.connect(_choose.bind(id))
		btn.mouse_entered.connect(func():_hovered=id)
		btn.mouse_exited.connect(_leave_hover.bind(id))
		var item_id:String=str(ability.get("weapon_id",""))
		if item_id!="":
			ITEMS.add_item_visual(btn,item_id,Vector2(10,4),Vector2(91,78))
		else:
			var glyph:=_caption(btn,_symbol(id),Rect2(6,3,99,69),40,true)
			glyph.add_theme_color_override("font_color",_symbol_color(id))
		var number:String=preferences.key_for(id)
		if number!="":_caption(btn,number,Rect2(80,64,27,24),21,true)
		if highlight:
			var frame:Control=tile
			frame.active=true
			frame.queue_redraw()
		tiles[id]=btn
	_update_details()

func _symbol(id:String)->String:
	if id=="Weapon Attack" or id=="Unarmed Strike":return "⚔"
	if id in ["Dodge","Disengage"]:return "◈"
	if id in ["Dash","Retreat Dash"]:return "➤"
	if id in ["War Priest","Second Wind","Healing Word","Cure Wounds"]:return "✦"
	if id in ["Sacred Flame","Guiding Bolt","Light"]:return "☀"
	if id in ["Thunderwave","Witch Bolt","Shocking Grasp"]:return "ϟ"
	if id in ["Fog Cloud","Grease","Sleep"]:return "◉"
	if id in ["Burning Hands","Fire Bolt"]:return "✹"
	return "✧"

func _symbol_color(id:String)->Color:
	if id in ["Sacred Flame","Guiding Bolt","Light","Cure Wounds","Healing Word"]:return Color("#ffe39b")
	if id in ["Thunderwave","Witch Bolt","Shocking Grasp"]:return Color("#83c4ff")
	if id in ["Burning Hands","Fire Bolt"]:return Color("#ff924d")
	return TEXT

func _leave_hover(id:String)->void:
	if _hovered==id:_hovered=""

func _choose(id:String)->void:
	if id.is_empty():return
	chosen=id
	preferences.select(id)
	selected_action.emit(id)
	_refresh()

func _on_casting_type(index:int)->void:
	if chosen.is_empty() or index<0 or index>=PREFS.TYPES.size():return
	var mode:String=PREFS.TYPES[index]
	preferences.set_mode(chosen,mode)
	casting_mode_changed.emit(chosen,mode)

func _update_details()->void:
	if not is_instance_valid(detail_title):return
	var found:Dictionary={}
	for entry in abilities:
		if str(entry.get("id",""))==chosen:found=entry;break
	if found.is_empty():
		detail_title.text="Select an ability"
		detail_body.text="Click an ability above to select it. Hover and press a number key from 0 to 9 to assign a shortcut."
		for f in detail_fields.values():f.text="—"
		casting_box.disabled=true
		return
	detail_title.text=chosen
	detail_body.text=str(found.get("description",""))
	for field in detail_fields:
		var key:String=str(field)
		var value:String=str(found.get(key,"—"))
		(detail_fields[field] as Label).text=value
	casting_box.disabled=false
	var mode:String=preferences.mode_for(chosen)
	casting_box.select(maxi(0,PREFS.TYPES.find(mode)))

func _unhandled_input(event:InputEvent)->void:
	if not visible or not (event is InputEventKey):return
	if not event.pressed or event.echo or _hovered.is_empty():return
	var key:int=event.keycode
	var digit:int=-1
	if key>=KEY_0 and key<=KEY_9:digit=key-KEY_0
	if key>=KEY_KP_0 and key<=KEY_KP_9:digit=key-KEY_KP_0
	if digit<0:return
	preferences.assign(digit,_hovered)
	shortcut_assigned.emit(_hovered,digit)
	_refresh()
	get_viewport().set_input_as_handled()

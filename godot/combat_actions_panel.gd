extends Control
const SPELL_ART=preload("res://spell_icon_registry.gd")
const ACTION_ART=preload("res://action_icon_registry.gd")
const DAMAGE_ART=preload("res://damage_type_icon_registry.gd")
## Shared Actions / Bonus Actions page. No new ability is granted by this UI.
signal selected_action(id:String)
signal shortcut_assigned(id:String,digit:int)
signal casting_mode_changed(id:String,mode:String)

const FONT=preload("res://hud_serif.ttf")
const PREFS=preload("res://combat_action_preferences.gd")
const SPELLS=preload("res://level_one_spells.gd")
const ITEMS=preload("res://inventory_item_visual.gd")
const FRAME=preload("res://minimal_inventory_frame.gd")
const CASTING=preload("res://class_spellcasting.gd")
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
var damage_type_icon:TextureRect
var detail_fields:Dictionary={}
var casting_box:OptionButton
var damage_box:OptionButton
var _hovered:String=""
var _grid:Control
# Phones look exactly like desktop; only the touch handling differs.
var touch_friendly:bool=false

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
	b.add_theme_font_size_override("font_size",20)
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
	var viewport:=ScrollContainer.new()
	viewport.name="ScrollableAbilityGrid"
	viewport.position=Vector2(19,95)
	viewport.size=Vector2(968,238)
	viewport.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	viewport.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	viewport.tooltip_text="Scroll to view every available class spell and action"
	if touch_friendly:
		viewport.tooltip_text=""
		# A finger that moves this far is scrolling; less than that is a tap.
		viewport.scroll_deadzone=18
	add_child(viewport)
	_grid=_frame(viewport,Rect2(0,0,950,238),"AbilityGrid")
	_grid.custom_minimum_size=Vector2(950,238)
	var description:Control=_frame(self,Rect2(19,346,968,225),"AbilityDetails")
	detail_icon=_frame(description,Rect2(23,16,73,73),"SelectedAbilityIcon")
	detail_title=_caption(description,"Select an ability",Rect2(112,8,830,32),23)
	detail_body=_caption(description,"Choose an ability above to inspect or assign a shortcut (hover and press 0-9).",Rect2(112,41,830,92),17)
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
			var text_width:float=widths[i]-44 if i==6 else widths[i]-8
			detail_fields[labels[i]]=_caption(f,"—",Rect2(4,27,text_width,39),17,true)
			if i==6:
				damage_type_icon=TextureRect.new()
				damage_type_icon.name="InlineDamageTypeIcon"
				damage_type_icon.position=Vector2(widths[i]-38,31)
				damage_type_icon.size=Vector2(26,26)
				damage_type_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
				damage_type_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				damage_type_icon.mouse_filter=Control.MOUSE_FILTER_PASS
				damage_type_icon.visible=false
				f.add_child(damage_type_icon)
				damage_box=OptionButton.new()
				damage_box.name="DamageTypeChoice"
				damage_box.position=Vector2(55,28)
				damage_box.size=Vector2(widths[i]-59,34)
				damage_box.add_theme_font_override("font",FONT)
				damage_box.add_theme_font_size_override("font_size",17)
				damage_box.tooltip_text="Damage type"
				damage_box.visible=false
				for kind in CASTING.ORB_DAMAGE_TYPES:damage_box.add_item(str(kind).capitalize())
				damage_box.item_selected.connect(_on_damage_type)
				f.add_child(damage_box)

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
	# Ten compact abilities per row, with further rows available by scrolling.
	_grid.custom_minimum_size.y=float(maxi(3,ceili(float(group.size())/10.0))*68+16)
	for index in group.size():
		var row:int=index/10
		var col:int=index%10
		var tile:Control=_frame(_grid,Rect2(15+col*91,12+row*68,76,59),"AbilityTile%d"%index,false)
		if index>=group.size():continue
		var ability:Dictionary=group[index]
		var id:String=str(ability.get("id",""))
		var highlight:bool=id==chosen
		var btn:=Button.new()
		btn.name="Action"+id.replace(" ","")
		btn.position=Vector2(2,2)
		btn.size=Vector2(72,55)
		btn.tooltip_text=id+"\nClick to select; hover and press 0-9 to bind"
		btn.flat=true
		btn.focus_mode=Control.FOCUS_NONE
		btn.disabled=not bool(ability.get("implemented",true))
		if btn.disabled:btn.tooltip_text=id+" — effect pending implementation"
		tile.add_child(btn)
		btn.pressed.connect(_choose.bind(id))
		btn.mouse_entered.connect(func():_hovered=id)
		btn.mouse_exited.connect(_leave_hover.bind(id))
		var inset:=Vector2.ZERO
		if touch_friendly:
			# The tap area fills the whole grid cell, so a finger landing
			# between icons still picks one. PASS lets a swipe scroll the grid,
			# and no tooltip pops up to cover the neighbouring icons.
			inset=Vector2(8,5)
			btn.position-=inset
			btn.size=Vector2(91,68)
			btn.mouse_filter=Control.MOUSE_FILTER_PASS
			btn.tooltip_text=""
		_add_ability_art(btn,id,str(ability.get("kind","general")),Rect2(Vector2(15,4)+inset,Vector2(42,42)),str(ability.get("weapon_id","")))
		var number:String=preferences.key_for(id)
		if number!="":_caption(btn,number,Rect2(Vector2(52,35)+inset,Vector2(17,17)),13,true)
		if highlight:
			var frame:Control=tile
			frame.active=true
			frame.queue_redraw()
		tiles[id]=btn
	_update_details()

func _add_ability_art(parent:Control,id:String,kind:String,rect:Rect2,weapon_id:String="")->void:
	var icon_id:="Mindcrystal Staff" if id=="Weapon Attack" and weapon_id=="mindcrystal_staff" else id
	var art:Texture2D=SPELL_ART.texture_for(id) if kind=="spell" else ACTION_ART.texture_for(icon_id)
	if art!=null:
		var icon:=TextureRect.new()
		icon.name="AbilityArtwork"
		icon.position=rect.position
		icon.size=rect.size
		icon.texture=art
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		parent.add_child(icon)
		return
	var fallback:=_caption(parent,_symbol(id),rect,48,true)
	# Only universally accessible abilities use the monochrome gold style.
	fallback.add_theme_color_override("font_color",Color("#d9bc98") if ACTION_ART.is_universal(id) else _symbol_color(id))

func _symbol(id:String)->String:
	if id=="Weapon Attack" or id=="Unarmed Strike":return "⚔"
	if id in ["Dodge","Disengage","Cunning Disengage"]:return "◈"
	if id in ["Dash","Retreat Dash","Cunning Dash"]:return "➤"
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

func _on_damage_type(index:int)->void:
	if chosen!="Chromatic Orb" or index<0 or index>=CASTING.ORB_DAMAGE_TYPES.size():return
	preferences.set_damage(chosen,str(CASTING.ORB_DAMAGE_TYPES[index]))

## Chromatic Orb shows its dice beside a damage type picker.
func _show_damage_choice(on:bool)->void:
	var dice:Label=detail_fields.get("Damage")
	if dice==null or not is_instance_valid(damage_box):return
	damage_box.visible=on
	dice.size.x=50.0 if on else 127.0
	if not on:return
	damage_type_icon.visible=false
	dice.text=dice.text.get_slice(" ",0)
	damage_box.select(maxi(0,CASTING.ORB_DAMAGE_TYPES.find(preferences.damage_for(chosen))))

func _update_details()->void:
	if not is_instance_valid(detail_title):return
	var found:Dictionary={}
	for entry in abilities:
		if str(entry.get("id",""))==chosen:found=entry;break
	for old in detail_icon.get_children():
		detail_icon.remove_child(old)
		old.queue_free()
	if found.is_empty():
		if is_instance_valid(damage_type_icon):damage_type_icon.visible=false
		detail_title.text="Select an ability"
		detail_body.text="Click an ability above to select it. Hover and press a number key from 0 to 9 to assign a shortcut."
		for f in detail_fields.values():f.text="—"
		_show_damage_choice(false)
		casting_box.disabled=true
		return
	detail_title.text=chosen
	_add_ability_art(detail_icon,chosen,str(found.get("kind","general")),Rect2(10,8,53,53),str(found.get("weapon_id","")))
	detail_body.text=str(found.get("description",""))
	if not bool(found.get("implemented",true)):
		detail_body.text+="  (Effect not yet implemented in combat.)"
	for field in detail_fields:
		var key:String=str(field)
		var value:String=str(found.get(key,"—"))
		if key=="Damage":
			var damage_kind:String=str(found.get("DamageType","")).to_lower()
			if damage_kind.is_empty():
				for candidate in DAMAGE_ART.DAMAGE_TYPES:
					if value.to_lower().ends_with(" "+str(candidate)):
						damage_kind=str(candidate)
						break
			var art:Texture2D=DAMAGE_ART.texture_for(damage_kind)
			damage_type_icon.texture=art
			damage_type_icon.visible=art!=null
			damage_type_icon.tooltip_text=damage_kind.capitalize()
			if art!=null and value.to_lower().ends_with(" "+damage_kind):
				value=value.substr(0,value.length()-damage_kind.length()-1)
		(detail_fields[field] as Label).text=value
	_show_damage_choice(chosen=="Chromatic Orb")
	casting_box.disabled=false
	var mode:String=preferences.mode_for(chosen)
	casting_box.select(maxi(0,PREFS.TYPES.find(mode)))

func _unhandled_input(event:InputEvent)->void:
	if not visible or not (event is InputEventKey):return
	if not event.pressed or event.echo or _hovered.is_empty():return
	var digit:int=PREFS.digit_for(event)
	if digit<0:return
	preferences.assign(digit,_hovered)
	shortcut_assigned.emit(_hovered,digit)
	_refresh()
	get_viewport().set_input_as_handled()

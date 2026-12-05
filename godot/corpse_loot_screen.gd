extends Control
## Desktop-only corpse inventory presentation. No fake drops or imported art.
## Uses the real corpse data and existing item atlas; transfers happen in world.gd.
signal closed
signal take_all

const DATA = preload("res://inventory_data.gd")
const WEAPONS = preload("res://weapon_stats.gd")
const FRAME = preload("res://minimal_inventory_frame.gd")
const FONT = preload("res://hud_serif.ttf")
const INK = Color("#f3e6d1")
const GOLD = Color("#e7bc70")
const DIM = Color("#a48762")
const PANEL = Color("#050403")
const WIDTH:=1600.0
const HEIGHT:=900.0
var corpse_name:String="Corpse"
var items:Array[Dictionary]=[]
var selected:int=0
var _data:RefCounted
var _canvas:Control
var _grid:Control
var _detail:Control
var _slots:Array[Control]=[]
var _warning:Label
var _buttons:Array[Button]=[]

func configure(title:String,drop_list:Array[Dictionary])->void:
	corpse_name=title
	items=drop_list.duplicate(true)
	selected=0

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_data=DATA.new()
	_build()
	get_viewport().size_changed.connect(_fit)
	_fit()

func _input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		closed.emit()

func _fit()->void:
	if not is_instance_valid(_canvas):return
	var viewport_size:Vector2=get_viewport_rect().size
	var factor:float=minf(viewport_size.x/WIDTH,viewport_size.y/HEIGHT)
	_canvas.scale=Vector2.ONE*factor
	_canvas.position=(viewport_size-Vector2(WIDTH,HEIGHT)*factor)*0.5

func _frame(parent:Node,name:String,rect:Rect2,border:Color=GOLD,active:bool=false)->Control:
	var f:Control=FRAME.new()
	f.name=name
	f.position=rect.position
	f.size=rect.size
	f.cut=10.0
	f.line_width=2.0
	f.edge=border
	f.fill=PANEL
	f.active=active
	f.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(f)
	return f

func _label(parent:Node,value:String,pos:Vector2,extent:Vector2,font_size:int=25,color:Color=INK,center:bool=false)->Label:
	var t:=Label.new()
	t.text=value
	t.position=pos
	t.size=extent
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	t.add_theme_font_override("font",FONT)
	t.add_theme_font_size_override("font_size",font_size)
	t.add_theme_color_override("font_color",color)
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

func _line(parent:Control,rect:Rect2,color:Color=GOLD)->void:
	var block:=ColorRect.new()
	block.position=rect.position
	block.size=rect.size
	block.color=color
	block.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(block)

func _click(parent:Control,name:String,rect:Rect2,caption:String,callback:Callable,primary:bool=false)->Button:
	var border:=_frame(parent,name+"Frame",rect,GOLD if primary else DIM,primary)
	border.cut=12
	var button:=Button.new()
	button.name=name
	button.position=rect.position
	button.size=rect.size
	button.text=caption
	button.add_theme_font_override("font",FONT)
	button.add_theme_font_size_override("font_size",28)
	button.add_theme_color_override("font_color",INK)
	button.add_theme_color_override("font_hover_color",Color("#ffedba"))
	button.add_theme_color_override("font_pressed_color",Color.WHITE)
	button.focus_mode=Control.FOCUS_NONE
	for state in ["normal","hover","pressed","focus"]:
		var style:=StyleBoxEmpty.new()
		button.add_theme_stylebox_override(state,style)
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	button.mouse_entered.connect(func():
		border.edge=Color("#fff0aa")
		border.queue_redraw())
	button.mouse_exited.connect(func():
		border.edge=GOLD if primary else DIM
		border.queue_redraw())
	parent.add_child(button)
	_buttons.append(button)
	return button

func _build()->void:
	var veil:=ColorRect.new()
	veil.name="BlackGameplayVeil"
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color=Color(0,0,0,1.0)
	veil.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(veil)
	_canvas=Control.new()
	_canvas.name="ReferenceSizedLootUI"
	_canvas.size=Vector2(WIDTH,HEIGHT)
	_canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	# Outer chamfered double-gold rim and solid dark inner plate.
	_frame(_canvas,"OuterGildedFrame",Rect2(255,152,1090,548),Color("#f3c983"))
	_frame(_canvas,"InnerShadow",Rect2(262,159,1076,534),Color("#5c412b"))
	# Skull silhouette is a native glyph, not another source asset.
	# Center the skull and variable-length corpse title as one group.
	var text_width:float=FONT.get_string_size(corpse_name,HORIZONTAL_ALIGNMENT_LEFT,-1,40).x
	var title_start:float=(WIDTH-(text_width+84.0))*0.5
	_label(_canvas,"☠",Vector2(title_start,171),Vector2(62,53),51,Color("#f6e7bc"),true)
	_label(_canvas,corpse_name,Vector2(title_start+84,166),Vector2(text_width+12,64),40,INK)
	_line(_canvas,Rect2(288,240,1019,2),Color("#bf8a4b"))
	_line(_canvas,Rect2(799,237,10,8),Color("#f5d492"))
	_line(_canvas,Rect2(929,272,2,302),DIM)
	_grid=Control.new()
	_grid.name="LootItemGrid"
	_grid.position=Vector2(293,268)
	_grid.size=Vector2(622,300)
	_grid.mouse_filter=Control.MOUSE_FILTER_PASS
	_canvas.add_child(_grid)
	_detail=Control.new()
	_detail.name="LootItemDescription"
	_detail.position=Vector2(947,264)
	_detail.size=Vector2(370,314)
	_detail.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_detail)
	_warning=_label(_canvas,"",Vector2(295,568),Vector2(636,25),19,Color("#f0a070"),true)
	_click(_canvas,"TakeAll",Rect2(376,610,402,64),"Take All",func():take_all.emit(),true)
	_click(_canvas,"Close",Rect2(857,610,401,64),"Close",func():closed.emit())
	_refresh()

func _refresh()->void:
	if not is_instance_valid(_grid) or not is_instance_valid(_detail):return
	for child in _grid.get_children():child.queue_free()
	for child in _detail.get_children():child.queue_free()
	_slots.clear()
	for i in 18:
		var col:int=i%6
		var row:int=i/6
		var cell:Rect2=Rect2(3+col*103,3+row*99,95,94)
		var selected_cell:bool=i==selected and i<items.size()
		var base:Control=_frame(_grid,"Slot_%d"%i,cell,Color("#ffd18b") if selected_cell else DIM,selected_cell)
		if selected_cell:
			# Two fine strokes give the highlighted gold selection in reference.
			_frame(_grid,"SelectedInner_%d"%i,Rect2(cell.position+Vector2(4,4),cell.size-Vector2(8,8)),Color("#ffaa4e"))
		_slots.append(base)
		if i>=items.size():continue
		var entry:Dictionary=items[i]
		var id:String=str(entry.get("id",""))
		var picture:Texture2D=_data.icon(id)
		if picture!=null:
			var sprite:=TextureRect.new()
			sprite.name="LootIcon_%d"%i
			sprite.texture=picture
			sprite.position=cell.position+Vector2(5,5)
			sprite.size=cell.size-Vector2(10,10)
			sprite.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			sprite.stretch_mode=TextureRect.STRETCH_SCALE
			sprite.clip_contents=true
			sprite.mouse_filter=Control.MOUSE_FILTER_IGNORE
			_grid.add_child(sprite)
			# TextureRect initializes at the atlas's native 128 pixels, even
			# with EXPAND_IGNORE_SIZE. Shrink after entering the scene tree.
			sprite.size=cell.size-Vector2(10,10)
		else:
			var sign:String="◆" if id=="spell_diamond" else "✚" if id=="holy_water" else "✦"
			_label(_grid,sign,cell.position+Vector2(7,10),cell.size-Vector2(14,20),48,GOLD,true)
		if int(entry.get("count",1))>1:
			_label(_grid,str(int(entry.count)),cell.position+Vector2(59,60),Vector2(33,30),22,INK,true)
		var touch:=Button.new()
		touch.name="SelectLoot_%d"%i
		touch.position=cell.position
		touch.size=cell.size
		touch.flat=true
		touch.focus_mode=Control.FOCUS_NONE
		touch.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		touch.pressed.connect(_select.bind(i))
		_grid.add_child(touch)
	if items.is_empty():
		_label(_detail,"Nothing to loot",Vector2(15,95),Vector2(350,60),28,INK,true)
		return
	selected=clampi(selected,0,items.size()-1)
	var entry:Dictionary=items[selected]
	var id:String=str(entry.get("id",""))
	var detail:Dictionary=_data.detail(id)
	var weapon:Dictionary=WEAPONS.data(id)
	var n:String=str(detail.get("name",id.capitalize()))
	var enhance:int=int(entry.get("enhancement",0))
	if enhance>0:n+=" +%d" % enhance
	_frame(_detail,"DescriptionBorder",Rect2(0,0,366,310),DIM)
	_frame(_detail,"ItemPortrait",Rect2(16,16,98,98),GOLD)
	var icon:Texture2D=_data.icon(id)
	if icon!=null:
		var art:=TextureRect.new()
		art.texture=icon
		art.position=Vector2(23,23)
		art.size=Vector2(84,84)
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_SCALE
		art.clip_contents=true
		_detail.add_child(art)
		art.size=Vector2(84,84)
	else:
		_label(_detail,"◆" if id=="spell_diamond" else "✚",Vector2(22,20),Vector2(87,90),46,GOLD,true)
	_label(_detail,n,Vector2(125,19),Vector2(224,46),30,Color("#f9e59c"))
	var kind:String=str(detail.get("type","Item"))
	if not weapon.is_empty():
		kind=("%s Melee Weapon" % str(weapon.category).capitalize())
		if int(weapon.get("range_normal",0))>0 and (weapon.properties as Array).has("ammunition"):
			kind=("%s Ranged Weapon" % str(weapon.category).capitalize())
	_label(_detail,kind,Vector2(125,64),Vector2(234,39),19,INK)
	_line(_detail,Rect2(16,132,335,2),GOLD)
	_line(_detail,Rect2(206,129,9,7),Color("#fff0b1"))
	var yy:int=148
	if not weapon.is_empty():
		var count:int=int(weapon.damage_dice)
		var sides:int=int(weapon.damage_sides)
		var die:String="%d-%d" % [count,count*sides] if count>0 else "—"
		_label(_detail,"⚔  Damage: %s  %s" % [die,str(weapon.damage_type).capitalize()],Vector2(24,yy),Vector2(329,36),20)
		yy+=39
		var terms:Array[String]=[]
		for prop in weapon.properties:terms.append(str(prop).capitalize().replace("-"," "))
		var props:String=", ".join(terms) if not terms.is_empty() else "None"
		_label(_detail,"✧  Properties: "+props,Vector2(24,yy),Vector2(329,34),18)
		yy+=37
	_label(_detail,"◈  Weight: %.1f lb" % float(detail.get("weight",0.0)),Vector2(24,yy),Vector2(329,35),20)
	yy+=38
	var price:float=float(weapon.get("cost_gp",detail.get("cost",detail.get("value",0))))
	var coins:String="%d" % roundi(price) if is_equal_approx(price,float(roundi(price))) else "%.1f"%price
	_label(_detail,"◆  Value: "+coins+" gp",Vector2(24,yy),Vector2(329,32),20)

func _select(index:int)->void:
	if index<0 or index>=items.size():return
	selected=index
	_refresh()

func set_error(message:String)->void:
	if is_instance_valid(_warning):_warning.text=message

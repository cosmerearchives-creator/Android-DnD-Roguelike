extends Control
## Forests of Hell minimal PC inventory, authored against the 2026-12-04 reference.
## Uses the existing saved item catalogue and user-supplied character meshes.
signal closed
signal use_requested(item_id:String)
const POTIONS:=preload("res://healing_potions.gd")
var drink_button:Button
signal equipment_changed(slot: String, item_id: String)
signal action_selected(id:String)
signal shortcut_assigned(id:String,digit:int)
signal casting_mode_changed(id:String,mode:String)

const DATA = preload("res://inventory_data.gd")
const WEARABLE = preload("res://player_equipment_visual.gd")
const GNOME_STAFF = preload("res://gnome_staff_equipment.gd")
const APPEARANCE = preload("res://character_appearance.gd")
const CHAR_PROFILE = preload("res://character_profile.gd")
const CORE = preload("res://character_rules.gd")
const MODEL_ITEMS = preload("res://inventory_item_visual.gd")
const FONT = preload("res://hud_serif.ttf")
const FRAME = preload("res://minimal_inventory_frame.gd")
const GLYPH = preload("res://minimal_equipment_glyph.gd")
const HUD = preload("res://hud.gd")
const ACTIONS_PANEL=preload("res://combat_actions_panel.gd")
const GOLD = Color("#c6a17d")
const TEXT = Color("#f1e4d7")
const LEFT_SLOTS = ["Head","Body","Main Hand","Left Ring","Waist","Hands"]
const RIGHT_SLOTS = ["Eyes","Cloak","Off Hand","Right Ring","Accessory","Feet"]
const TABS = ["Equipment","Items","Materials","Quest"]

var testing_branch_room: bool = false
var data: RefCounted
var active_tab: String = "Equipment"
var main_view:String="Inventory"
var action_data:Array=[]
var action_owner:String=""
var selected_action:String=""
var actions_panel:Control
var inventory_right:Control
var inventory_header:Button
var actions_header:Button
var current_slot: String = ""
var selection: String = ""
var hero_model: String = "human_adventurer"
var character_summary: Dictionary = {}
var quest_kills: int = 0
var slot_cells: Dictionary = {}
var slot_glyphs: Dictionary = {}
var tab_controls: Dictionary = {}
var stat_labels: Dictionary = {}
var inventory_backdrop: ColorRect
var canvas: Control
var item_grid: GridContainer
var item_scroll: ScrollContainer
var gear_details: Label
var left_view: SubViewportContainer
var preview_body: Node3D
var preview_camera: Camera3D
var portrait_turn: float = 0.0
# Camera orbit/pan/zoom are independent of the character mesh and saved appearance.
var preview_yaw: float = 0.0
var preview_pitch: float = 0.0
var preview_zoom: float = 2.28
var preview_focus: Vector3 = Vector3(0.0,1.02,0.0)
var hud_preview: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	data = DATA.new()
	selection = data.selected_id
	var profile := ConfigFile.new()
	if not testing_branch_room:
		profile.load("user://hero.cfg")
		# The hub can switch heroes without a scene reload. Use the active
		# inventory owner, not a cached model index from an older hero.
		var origin:String=str(DATA.active_character)
		hero_model=origin if GNOME_STAFF.asset_for_origin(origin)!="" else WEARABLE.MODELS[clampi(int(profile.get_value("hero","model",0)),0,WEARABLE.MODELS.size()-1)]
	else:
		# The testing cleric is a disposable preset, not the saved character.
		hero_model = WEARABLE.MODELS[0]
		selection = "mace"
	_home_view()
	_build()
	_refresh()

## The starting portrait framing. Her staff stands taller than she does and to
## one side, so her view is pulled back and shifted to hold all of it.
func _home_view()->void:
	var staff:bool=hero_model==GNOME_STAFF.GNOME_ID
	preview_focus=Vector3(-0.12,1.32,0.0) if staff else Vector3(0.0,1.02,0.0)
	preview_zoom=2.9 if staff else 2.28
	preview_yaw=0.0
	preview_pitch=0.0

func _exit_tree() -> void:
	MODEL_ITEMS.clear_previews()

func _fit_canvas() -> void:
	if not is_instance_valid(canvas): return
	var area:Vector2 = size if size.x>100.0 and size.y>100.0 else get_viewport_rect().size
	var scale_factor: float = minf(area.x/1600.0,area.y/900.0)
	if not OS.has_feature("mobile"):scale_factor*=0.86
	canvas.scale = Vector2.ONE*scale_factor
	canvas.position = (area-canvas.size*scale_factor)*0.5

func _make_frame(parent:Node, name:String, rect:Rect2, active:bool=false, cut:float=10.0, fill:Color=Color("#040303")) -> Control:
	var panel:Control=FRAME.new()
	panel.name=name
	panel.position=rect.position
	panel.size=rect.size
	panel.cut=cut
	panel.active=active
	panel.fill=fill
	panel.mouse_filter=Control.MOUSE_FILTER_PASS
	parent.add_child(panel)
	return panel

func _label(parent:Node, value:String, pos:Vector2, extent:Vector2, pixels:int=22, centered:bool=false) -> Label:
	var label:=Label.new()
	label.text=value
	label.position=pos
	label.size=extent
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",TEXT)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _button_style(active:bool=false,hover:bool=false)->StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#735239") if active else Color("#29201b") if hover else Color("#060505")
	style.border_color=Color("#edc79d") if active else GOLD
	style.set_border_width_all(2 if active else 1)
	style.set_corner_radius_all(3)
	style.content_margin_left=2
	style.content_margin_right=2
	return style

func _button(parent:Node,name:String,text:String,pos:Vector2,extent:Vector2,callback:Callable,size_px:int=22,active:bool=false)->Button:
	var button:=Button.new()
	button.name=name
	button.text=text
	button.position=pos
	button.size=extent
	button.add_theme_font_override("font",FONT)
	button.add_theme_font_size_override("font_size",size_px)
	button.add_theme_color_override("font_color",TEXT)
	button.add_theme_color_override("font_hover_color",Color("#fff0d3"))
	button.add_theme_color_override("font_disabled_color",TEXT)
	button.add_theme_stylebox_override("normal",_button_style(active))
	button.add_theme_stylebox_override("hover",_button_style(active,true))
	button.add_theme_stylebox_override("pressed",_button_style(true))
	button.add_theme_stylebox_override("disabled",_button_style(active))
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	parent.add_child(button)
	if callback.is_valid():button.pressed.connect(callback)
	return button

func _make_rule(x:float,y:float,w:float)->void:
	var line:=ColorRect.new()
	line.color=GOLD
	line.position=Vector2(x,y)
	line.size=Vector2(w,2)
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.add_child(line)

func _build()->void:
	inventory_backdrop=ColorRect.new()
	inventory_backdrop.name="InventoryBackdrop"
	inventory_backdrop.color=Color(0.0,0.0,0.0,0.97)
	inventory_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inventory_backdrop.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(inventory_backdrop)
	canvas=Control.new()
	canvas.name="InventoryCanvas"
	canvas.size=Vector2(1600,900)
	add_child(canvas)
	_fit_canvas()
	resized.connect(_fit_canvas)
	_make_rule(67,56,615)
	_make_rule(920,56,617)

	var left:Control=_make_frame(canvas,"CharacterEquipmentPanel",Rect2(12,98,554,692),false,17)
	var right:Control=_make_frame(canvas,"InventoryPanel",Rect2(580,155,1006,588),false,19)
	inventory_right=right

	for index in 6:
		var ability:String=CORE.ABILITIES[index]
		var stat:Control=_make_frame(left,"Ability"+ability,Rect2(22+index*86,15,79,62),false,10)
		stat_labels[ability]=_label(stat,ability+"\n10 (+0)",Vector2(0,0),stat.size,18,true)
	var stat_rule:=ColorRect.new()
	stat_rule.color=GOLD
	stat_rule.position=Vector2(22,89)
	stat_rule.size=Vector2(506,2)
	stat_rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
	left.add_child(stat_rule)

	_make_portrait(left)
	for row in 6:
		_make_equipment_slot(left,LEFT_SLOTS[row],Vector2(28,109+row*94))
		_make_equipment_slot(left,RIGHT_SLOTS[row],Vector2(398,109+row*94))

	inventory_header=_button(canvas,"InventoryHeader","Inventory",Vector2(692,80),Vector2(374,57),_set_main_view.bind("Inventory"),30,true)
	actions_header=_button(canvas,"ActionsHeader","Actions",Vector2(1084,80),Vector2(370,57),_set_main_view.bind("Actions"),30)
	var captions:=["Equipment","Items","Materials","Quests"]
	var tab_positions:=[Vector2(617,174),Vector2(869,174),Vector2(1107,174),Vector2(1343,174)]
	var widths:=[237.0,219.0,221.0,218.0]
	for i in 4:
		var tab:String=TABS[i]
		tab_controls[tab]=_button(canvas,"Tab"+tab,captions[i],tab_positions[i],Vector2(widths[i],55.0),
			_select_tab.bind(tab),26,tab=="Equipment")

	var inventory_frame:Control=_make_frame(right,"ItemGridFrame",Rect2(17,83,970,412),false,16)
	item_scroll=ScrollContainer.new()
	item_scroll.name="ItemScroll"
	item_scroll.position=Vector2(13,12)
	item_scroll.size=Vector2(944,388)
	item_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	inventory_frame.add_child(item_scroll)
	item_grid=GridContainer.new()
	item_grid.name="ItemGrid"
	item_grid.columns=10
	item_grid.add_theme_constant_override("h_separation",7)
	item_grid.add_theme_constant_override("v_separation",7)
	item_grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	item_scroll.add_child(item_grid)
	gear_details=_label(right,"",Vector2(32,502),Vector2(944,70),17)
	gear_details.name="EquipmentStats"
	gear_details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	drink_button=_button(right,"DrinkPotion","Drink",Vector2(786,504),Vector2(190,66),func():use_requested.emit(selection),26,true)
	drink_button.hide()
	actions_panel=ACTIONS_PANEL.new()
	actions_panel.name="CombatActionsPanel"
	actions_panel.touch_friendly=not preload("res://platform_layout.gd").is_pc()
	actions_panel.position=Vector2(580,155)
	actions_panel.size=Vector2(1006,588)
	actions_panel.visible=false
	actions_panel.selected_action.connect(func(id:String):
		action_selected.emit(id)
		_show_chosen_action(id))
	actions_panel.shortcut_assigned.connect(func(id:String,digit:int):shortcut_assigned.emit(id,digit))
	actions_panel.casting_mode_changed.connect(func(id:String,mode:String):casting_mode_changed.emit(id,mode))
	canvas.add_child(actions_panel)

	# Same clock, action counters, HP and mana as gameplay, above inventory.
	# Keep the active HUD hit-testing disabled; it is a visual snapshot only.
	hud_preview=HUD.new()
	hud_preview.name="InventoryHUD"
	hud_preview.pc_mode=true
	hud_preview.testing_branch_room=testing_branch_room
	hud_preview.size=Vector2(1600,900)
	canvas.add_child(hud_preview)
	hud_preview.set_process_input(false)
	hud_preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	# HUD can render on top, but must never cover inventory buttons.
	for child in hud_preview.get_children():
		if child is Control:(child as Control).mouse_filter=Control.MOUSE_FILTER_IGNORE
	# Touch has no Esc or I key, so the screen needs its own way back. Added
	# last so nothing else on the canvas can cover it.
	_button(canvas,"CloseInventory","×",Vector2(1478,76),Vector2(108,66),func():closed.emit(),44)

## The action icon on this screen's HUD follows the pick straight away.
func _show_chosen_action(id:String)->void:
	if not is_instance_valid(hud_preview):return
	var weapon_id:String=data.equipped_id("Main Hand") if id=="Weapon Attack" else ""
	hud_preview.set_primary_action(id,weapon_id)

func set_action_data(available:Array,owner_key:String,active:String="")->void:
	action_data=available.duplicate(true)
	action_owner=owner_key
	selected_action=active
	if is_instance_valid(actions_panel):
		actions_panel.configure(action_data,action_owner,selected_action)

func _set_main_view(value:String)->void:
	if value not in ["Inventory","Actions"]:return
	main_view=value
	inventory_right.visible=value=="Inventory"
	actions_panel.visible=value=="Actions"
	for tab in tab_controls.values():tab.visible=value=="Inventory"
	inventory_header.add_theme_stylebox_override("normal",_button_style(value=="Inventory"))
	actions_header.add_theme_stylebox_override("normal",_button_style(value=="Actions"))

func _make_equipment_slot(left:Control,slot:String,at:Vector2)->void:
	var b:=_button(left,"EquipmentSlot"+slot.replace(" ",""),"",at,Vector2(137,86),
		_select_slot.bind(slot),19)
	b.tooltip_text=slot+" — click to select; double-click to unequip"
	slot_cells[slot]=b
	b.gui_input.connect(_slot_input.bind(slot))
	var glyph:Control=GLYPH.new()
	glyph.slot=slot
	glyph.name="EquipmentGlyph"
	glyph.position=Vector2(36,9)
	glyph.size=Vector2(66,68)
	glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.add_child(glyph)
	slot_glyphs[slot]=glyph

func _make_portrait(parent:Control)->void:
	left_view=SubViewportContainer.new()
	left_view.name="CharacterPortrait"
	left_view.stretch=true
	# Keep the 3D portrait behind the equipment slot columns. SubViewport
	# output must never paint over the clickable left/right slot areas.
	left_view.position=Vector2(172,98)
	left_view.size=Vector2(226,548)
	left_view.clip_contents=true
	left_view.mouse_filter=Control.MOUSE_FILTER_PASS
	parent.add_child(left_view)
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(340,670)
	viewport.transparent_bg=true
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	left_view.add_child(viewport)
	var scene:=Node3D.new()
	viewport.add_child(scene)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-40,25,0)
	sun.light_energy=1.8
	scene.add_child(sun)
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_COLOR
	environment.environment.background_color=Color(0,0,0,0)
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color("#e4ddd3")
	environment.environment.ambient_light_energy=0.82
	scene.add_child(environment)
	preview_body=Node3D.new()
	scene.add_child(preview_body)
	preview_camera=Camera3D.new()
	preview_camera.current=true
	preview_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	preview_camera.size=preview_zoom
	scene.add_child(preview_camera)
	_update_preview_camera()
	left_view.gui_input.connect(_camera_input)
	left_view.tooltip_text="Drag: orbit   |   Right-drag or Shift+drag: pan   |   Mouse wheel: zoom   |   Middle-click: reset"
	_load_model()

func _update_preview_camera()->void:
	if not is_instance_valid(preview_camera):return
	preview_camera.size=preview_zoom
	# True orbit around a movable point, without rotating or rescaling the model.
	var offset:=Vector3(
		sin(preview_yaw)*cos(preview_pitch),
		sin(preview_pitch),
		cos(preview_yaw)*cos(preview_pitch)
	)*4.0
	preview_camera.position=preview_focus+offset
	preview_camera.look_at(preview_focus,Vector3.UP)

func _camera_input(event:InputEvent)->void:
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				preview_zoom=clampf(preview_zoom*0.87,0.45,5.5)
				_update_preview_camera()
				left_view.accept_event()
			MOUSE_BUTTON_WHEEL_DOWN:
				preview_zoom=clampf(preview_zoom/0.87,0.45,5.5)
				_update_preview_camera()
				left_view.accept_event()
			MOUSE_BUTTON_MIDDLE:
				_home_view()
				_update_preview_camera()
				left_view.accept_event()
	if event is InputEventMouseMotion:
		var pan:bool=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and event.shift_pressed)
		if pan:
			# Screen-space camera pan works at every orbit angle and zoom level.
			var units_per_pixel:float=preview_zoom/maxf(1.0,left_view.size.y)
			preview_focus-=preview_camera.global_transform.basis.x*event.relative.x*units_per_pixel
			preview_focus+=preview_camera.global_transform.basis.y*event.relative.y*units_per_pixel
			preview_focus.y=clampf(preview_focus.y,-1.5,3.5)
			_update_preview_camera()
			left_view.accept_event()
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			preview_yaw-=event.relative.x*0.012
			preview_pitch=clampf(preview_pitch+event.relative.y*0.009,-1.40,1.40)
			_update_preview_camera()
			left_view.accept_event()

func _bounds(node:Node3D,transform:Transform3D)->Vector2:
	var composed:Transform3D=transform*node.transform
	var bottom:float=INF
	var top:float=-INF
	if node is MeshInstance3D and node.mesh!=null:
		var bounds:AABB=node.get_aabb()
		for i in 8:
			var y:float=(composed*bounds.get_endpoint(i)).y
			bottom=minf(bottom,y)
			top=maxf(top,y)
	for child in node.get_children():
		if child is Node3D:
			var part:Vector2=_bounds(child,composed)
			bottom=minf(bottom,part.x)
			top=maxf(top,part.y)
	return Vector2(bottom,top)

func _load_model()->void:
	if not is_instance_valid(preview_body):return
	for old in preview_body.get_children():
		preview_body.remove_child(old)
		old.queue_free()
	var source_asset:String=GNOME_STAFF.asset_for_origin(hero_model)
	var path:String=source_asset if source_asset!="" else WEARABLE.asset(hero_model)
	if not ResourceLoader.exists(path):
		push_warning("No supplied character model for inventory "+hero_model)
		return
	var model:Node3D=(load(path) as PackedScene).instantiate()
	model.name="PortraitModel"
	preview_body.add_child(model)
	if source_asset=="":
		if not testing_branch_room:APPEARANCE.apply(model)
		else:
			var appearance:=APPEARANCE.settings()
			appearance["race"]="Human"
			appearance["subrace"]=""
			appearance["head"]=0
			appearance["hair"]=0
			appearance["beard"]=0
			APPEARANCE.apply(model,appearance)
		WEARABLE.apply_item(model,data.equipped_id("Body"))
	var bounds:Vector2=_bounds(model,Transform3D.IDENTITY)
	if bounds.y>bounds.x and is_finite(bounds.x):
		var scaling:float=1.88/(bounds.y-bounds.x)
		model.scale=Vector3.ONE*scaling if source_asset!="" or testing_branch_room else APPEARANCE.body_scale(APPEARANCE.settings())*scaling
		model.position.y=-bounds.x*model.scale.y
	model.rotation.y=portrait_turn
	if hero_model==GNOME_STAFF.GNOME_ID:
		if not GNOME_STAFF.attach(model,data.equipped_id("Main Hand")==GNOME_STAFF.ID):
			push_error("Inventory Gnome staff bone map incompatible")
	else:
		var equipped:Dictionary={}
		for slot in ["Main Hand","Off Hand"]:equipped[slot]=data.equipped_id(slot)
		if not preload("res://origin_signature_equipment.gd").sync(model,hero_model,equipped):
			push_error("Inventory signature item rig incompatible")

func set_model(model:String)->void:
	if not WEARABLE.MODELS.has(model) and GNOME_STAFF.asset_for_origin(model)=="":return
	var changed:bool=hero_model!=model
	hero_model=model
	if is_inside_tree():
		if changed:
			_home_view()
			_update_preview_camera()
		_load_model()

func set_character_summary(summary:Dictionary)->void:
	character_summary=summary.duplicate(true)
	if is_inside_tree():_refresh_stats()

func set_goblin_kills(count:int)->void:
	quest_kills=maxi(0,count)
	if active_tab=="Quest":_refresh_items()

func set_hud_state(source:Control)->void:
	if not is_instance_valid(hud_preview) or not is_instance_valid(source):return
	for key in ["clock_text","hp_current","hp_max","mana_current","mana_max","action_count","bonus_count","action_left","bonus_left"]:
		hud_preview.set(key,source.get(key))
	hud_preview.set_primary_action(source.primary_action,source.primary_weapon)
	hud_preview.queue_redraw()

func _refresh_stats()->void:
	var scores:Dictionary=character_summary.get("Abilities",{})
	if testing_branch_room:
		scores={"STR":10,"DEX":12,"CON":14,"INT":10,"WIS":16,"CHA":10}
	for ability in CORE.ABILITIES:
		var value:int=int(scores.get(ability,10))
		var label:Label=stat_labels.get(ability)
		if is_instance_valid(label):label.text="%s\n%d (%+d)" % [ability,value,CORE.modifier(value)]

func _select_tab(tab:String)->void:
	if tab not in TABS:return
	active_tab=tab
	_refresh()

func _select_slot(slot:String)->void:
	if slot not in DATA.SLOT_NAMES:return
	current_slot=slot
	var id:String=data.equipped_id(slot)
	selection=id
	data.select(id,data.equipped_variant(slot),data.equipped_enhancement(slot))
	_refresh()

func _slot_input(event:InputEvent,slot:String)->void:
	if event is InputEventMouseButton and event.pressed and event.double_click and event.button_index==MOUSE_BUTTON_LEFT:
		_unequip(slot)
		get_viewport().set_input_as_handled()

func _unequip(slot:String)->void:
	if testing_branch_room or data.equipped_id(slot).is_empty():return
	if data.set_slot(slot,""):
		_notify_equipment(slot,"")

func _item_clicked(id:String,variant:int,enhancement:int)->void:
	selection=id
	data.select(id,variant,enhancement)
	if not current_slot.is_empty() and not testing_branch_room and data.compatible(id,current_slot):
		_equip(current_slot,id,variant,enhancement)
	else:
		_refresh_items()

func _item_input(event:InputEvent,id:String,variant:int,enhancement:int)->void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		if testing_branch_room:return
		var dest:String=current_slot if not current_slot.is_empty() and data.compatible(id,current_slot) else ""
		if dest.is_empty():
			match str(data.detail(id).get("type","")):
				"Weapon":dest="Main Hand"
				"Armor":dest="Body"
				"Shield":dest="Off Hand"
		if dest!="":_equip(dest,id,variant,enhancement)
		get_viewport().set_input_as_handled()

func _equip(slot:String,id:String,variant:int,enhancement:int)->void:
	if testing_branch_room or not data.compatible(id,slot):return
	if data.set_slot(slot,id,variant,enhancement):
		current_slot=slot
		_notify_equipment(slot,id)

func _notify_equipment(slot:String,id:String)->void:
	_load_model()
	equipment_changed.emit(slot,id)
	_refresh()

func _refresh()->void:
	_refresh_stats()
	for tab in TABS:
		var button:Button=tab_controls.get(tab)
		if is_instance_valid(button):
			button.add_theme_stylebox_override("normal",_button_style(tab==active_tab))
			button.add_theme_stylebox_override("hover",_button_style(tab==active_tab,true))
	for slot in DATA.SLOT_NAMES:
		var button:Button=slot_cells.get(slot)
		if not is_instance_valid(button):continue
		button.add_theme_stylebox_override("normal",_button_style(slot==current_slot))
		var id:String=data.equipped_id(slot)
		var glyph:Control=slot_glyphs.get(slot)
		if is_instance_valid(glyph):glyph.visible=id.is_empty()
		for child in button.get_children():
			if child.name=="InventoryItemVisual":
				button.remove_child(child)
				child.queue_free()
		if not id.is_empty():MODEL_ITEMS.add_item_visual(button,id,Vector2(30,7),Vector2(79,71))
	_refresh_items()
	if is_instance_valid(actions_panel):actions_panel._refresh()

func _refresh_items()->void:
	if not is_instance_valid(item_grid):return
	for child in item_grid.get_children():
		item_grid.remove_child(child)
		child.queue_free()
	if is_instance_valid(gear_details):
		gear_details.visible=active_tab=="Equipment"
		var stats:=str(data.equipment_stats(selection,data.selected_enhancement))
		gear_details.text="Select a piece of equipment to see its stats." if stats.is_empty() else str(data.detail(selection).get("name",selection))+"  •  "+stats.replace("\n","  •  ")
	# A selected potion can be drunk from the bag.
	var potion:bool=active_tab=="Items" and POTIONS.is_potion(selection) and data.count_of(selection)>0
	if is_instance_valid(drink_button):
		drink_button.visible=potion
		if potion:drink_button.text=POTIONS.verb(selection).strip_edges()
	if potion and is_instance_valid(gear_details):
		gear_details.visible=true
		gear_details.text="%s  •  %s" % [str(data.detail(selection).name),str(data.detail(selection).description)]
		gear_details.size.x=740.0
	var entries:Array[Dictionary]=[]
	if not testing_branch_room:
		for stack in data.items:
			var id:String=str(stack.get("id",""))
			var category:String=data.category(id)
			if (active_tab=="Equipment" and category=="Equipment") or (active_tab=="Items" and category=="Items") or (active_tab=="Materials" and category=="Materials") or (active_tab=="Quest" and category=="Quest"):
				entries.append(stack)
	var capacity:int=maxi(50,entries.size())
	for i in capacity:
		if i<entries.size():
			var item:Dictionary=entries[i]
			var id:String=str(item.get("id",""))
			var variant:int=int(item.get("variant",0))
			var enhancement:int=int(item.get("enhancement",0))
			var name:String=str(data.detail(id).get("name",id))
			var cell:Button=_button(item_grid,"InventoryItem%d"%i,"",Vector2.ZERO,Vector2(86,85),_item_clicked.bind(id,variant,enhancement),15)
			cell.custom_minimum_size=Vector2(86,85)
			cell.tooltip_text="%s (x%d) — click to select; right-click to equip" % [name,int(item.get("count",1))]
			if POTIONS.is_potion(id):cell.tooltip_text="%s (x%d) — click to select, then %s" % [name,int(item.get("count",1)),POTIONS.verb(id).strip_edges()]
			var stats:=str(data.equipment_stats(id,enhancement))
			if not stats.is_empty():cell.tooltip_text=name+"\n"+stats
			if active_tab=="Equipment":
				var wearers:Array[String]=data.wearers(id,variant,enhancement)
				if not wearers.is_empty():
					var owner_labels:PackedStringArray=[]
					for owner in wearers:
						owner_labels.append(str(preload("res://hub_party_roster.gd").entry(owner).get("name",owner)))
					cell.tooltip_text+="\nWorn by: "+", ".join(owner_labels)
					var owner_tag:=_label(cell,"Worn",Vector2(2,68),Vector2(82,16),12,true)
					owner_tag.name="EquipmentWearerLabel"
				if not data.eligible(id):
					cell.modulate=Color(0.42,0.42,0.42,0.8)
					cell.tooltip_text+="\nCannot equip: character is not proficient"
			cell.gui_input.connect(_item_input.bind(id,variant,enhancement))
			MODEL_ITEMS.add_item_visual(cell,id,Vector2(9,7),Vector2(68,65))
			if int(item.get("count",1))>1:
				_label(cell,str(int(item["count"])),Vector2(53,61),Vector2(29,20),14,true)
		else:
			var empty:Control=_make_frame(item_grid,"EmptyItem%d"%i,Rect2(Vector2.ZERO,Vector2(86,85)),false,4)
			empty.custom_minimum_size=Vector2(86,85)
	if item_scroll!=null:item_scroll.scroll_vertical=0

func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE,KEY_I]:
			closed.emit()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_Q:
			_select_tab("Quest")
			get_viewport().set_input_as_handled()

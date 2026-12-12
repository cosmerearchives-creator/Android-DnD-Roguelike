extends Control
## Origin roster with save-safe handoff to the existing gameplay character creator.
const FONT: Font = preload("res://hud_serif.ttf")
const IDLE_RETARGET=preload("res://origin_idle_retarget.gd")
const IDLE_SOURCE=preload("res://assets/origin_preview_local/unknown_shifter_source.glb")
const RACIAL_RULES=preload("res://racial_rules.gd")
const CHARACTER_PROFILE=preload("res://character_profile.gd")
const SHIFTER=preload("res://predefined_shifter.gd")
const LEVEL_ONE_SPELLS=preload("res://level_one_spells.gd")
const SPELL_ICONS=preload("res://spell_icon_registry.gd")
const SHARED_GRASS=preload("res://shared_hub_grass_material.gd")
const CLASS_CASTING=preload("res://class_spellcasting.gd")
const ACTION_ART=preload("res://action_icon_registry.gd")
const COMBAT_CATALOG=preload("res://combat_action_catalog.gd")
const LOADOUT=preload("res://spell_loadout.gd")
const ORIGIN_WEAPONS=preload("res://origin_weapons.gd")
const REQUEST=preload("res://creation_request.gd")
const CATALOG_STYLES={
    "Unarmed Fighting":"Your unarmed strikes deal 1d6 + Strength, or 1d8 with both hands empty. A creature you are grappling takes 1d4 each round.",
    "Defense":"+1 Armor Class while you wear armor."}
const GNOME_CLASS_SKILLS=["Arcana","Investigation"]
const ABILITIES=["STR","DEX","CON","INT","WIS","CHA"]
const ABILITY_DEFAULT=[8,15,14,15,10,8]
const SHIFTER_ABILITY_DEFAULT=[12,15,13,8,14,10]
const POINT_COSTS={8:0,9:1,10:2,11:3,12:4,13:5,14:7,15:9}
const BENCH_SOURCE=preload("res://assets/origin_preview_local/ancient_stone_bench_source.glb")
const GRASS_SOURCE=preload("res://assets/terrain/grass_0.jpg")
const GRASS_ORM=preload("res://assets/terrain/grass_1.png")
const GRASS_NORMAL=preload("res://assets/terrain/grass_2.png")
const GRASS_SHADER=preload("res://assets/origin_preview_local/origin_grass_atlas.gdshader")
const GNOME_SITTING_SOURCE=preload("res://assets/origin_preview_local/unknown_gnome_sitting_source.glb")
const GNOME_SITTING_CLIPS=["Sit_and_Doze_Off","Stand_to_Sit_Transition_M","Sit_to_standTransition_Female_2"]
const ROSTER := [
    {"id":"unknown_tiefling","name":"Unknown Tiefling","race":"Tiefling","subrace":"Asmodeus Tiefling","class":"Cleric","subclass":"Light Domain","type":"Light Domain Cleric","model":"res://assets/tiefling_cleric/tiefling_cleric_playable.scn"},
    {"id":"unknown_aasimar","name":"Unknown Aasimar","race":"Aasimar","subrace":"Fallen Aasimar","class":"Paladin","subclass":"Oathbreaker (Level 3)","type":"Fallen Aasimar Paladin","model":"res://assets/aasimar_paladin/aasimar_paladin_playable.scn"},
    {"id":"unknown_sea_elf_archer","name":"Unknown Sea Elf (Male)","race":"Sea Elf","subrace":"Sea Elf","class":"Rogue","subclass":"Assassin (Level 3)","type":"Sea Elf Rogue","model":"res://assets/sea_elf_rogue/sea_elf_rogue_playable.scn"},
    {"id":"unknown_gnome","name":"Unknown Gnome","race":"Gnome","type":"Origin character","model":"res://assets/gnome_staff/gnome_playable.scn"},
    {"id":"unknown_shifter","name":"Unknown Shifter","race":"Shifter","type":"Origin character","model":"res://assets/shifter_v2/shifter_v2_playable.scn"},
    {"id":"unknown_sea_elf","name":"Unknown Sea Elf","race":"Sea Elf","subrace":"Sea Elf","class":"Artificer","subclass":"Artillerist (Level 3)","type":"Sea Elf Artificer","model":"res://assets/sea_elf_artificer/sea_elf_artificer_playable.scn"}
]
const GOLD := Color("#d7b68d")
const WHITE := Color("#f8f0e4")
const DIM := Color("#aa9d90")
var selection := 0
## Set before the scene opens to work on one character only (see creation_request.gd).
## Mode "levelup" also needs `game`, because it runs over the paused game.
var request:Dictionary={}
var mode:String="roster"
var only_index:int=-1
var game:Node
var level_view:PanelContainer
var level_box:VBoxContainer
var level_record:Dictionary={}
var level_way:String=""
var level_discipline:String=""
var locked_picks:Dictionary={}
var chosen_known:Array[String]=[]
var current_step: String = "Origin"
var race_view: Control
var race_navigation_nodes: Dictionary = {}
var race_field_values: Dictionary = {}
var origin_panel: PanelContainer
var character_details_panel: PanelContainer
var race_center_name: Label
var race_feature_list: GridContainer
var race_feature_cards: Dictionary={}
var race_step_log: String = ""
var wizard_class_view: PanelContainer
var wizard_class_label: Label
var class_description: RichTextLabel
var class_skill_note: Label
var wizard_class_features: RichTextLabel
var wizard_skill_summary: Label
var cantrip_view:PanelContainer
var cantrip_grid:GridContainer
var cantrip_card_buttons:Dictionary={}
var chosen_wizard_cantrips:Array[String]=[]
var chosen_wizard_spells:Array[String]=[]
var chosen_prepared:Array[String]=[]
## A Wizard fills the spellbook first ("book"), then prepares from it ("prepared").
var spell_phase:String="prepared"
var class_choice:String=""
var fighting_style:String="Unarmed Fighting"
var class_row:HBoxContainer
var style_row:HBoxContainer
var style_note:Label
var spell_view:PanelContainer
var spell_grid:GridContainer
var spell_card_buttons:Dictionary={}
var spell_selection_count:Label
var back_button:Button
var summary_chosen:RichTextLabel
var background_view:PanelContainer
var abilities_view:PanelContainer
var ability_buttons:Dictionary={}
var ability_points_label:Label
var ability_scores:Array[int]=[8,15,14,15,10,8]
var ability_allocated:bool=false
var bench_instances:Array[Node3D]=[]
var sitting_started:bool=false
var focus_tween:Tween
var stage_figures:Array[Node3D]=[]
var stage_seats:Array[Dictionary]=[]
var selected_origin:bool=false
var background_rect:TextureRect
var initial_camera_view:bool=true
var character_standing:Dictionary={}
var character_ground_positions:Dictionary={}
var character_ground_generation:Dictionary={}
var camera_animation:Tween
var selection_seat_index:int=-1
var bench_click_buttons:Array[Button]=[]
var cantrip_selection_count:Label
var gnome_sitting_reference:Node3D
var gnome_sitting_import_report:Dictionary={}
var render_area: SubViewportContainer
var viewport: SubViewport
var stage: Node3D
var model: Node3D
var camera: Camera3D
var info_title: Label
var info_origin: Label
var info_detail: RichTextLabel
var chosen_label: Label
var action_button: Button
var status: Label
var drag := false
var display_angle := 0.0
var portrait_grid: GridContainer
var portrait_buttons: Array[Button] = []
var portrait_scenes: Array[SubViewport] = []
var nav_labels: Array[Label] = []
var orbit_yaw:=0.0
var orbit_pitch:=0.10
var orbit_target:=Vector3(0,1,0)
var orbit_distance:=3.8
var mouse_left:=false
var mouse_right:=false
var preview_platform:Node3D
var idle_source: String = ""
var chosen_idle_clip: String = ""
var retarget_report:Dictionary={}
var idle_source_figure:Node3D
var rng:=RandomNumberGenerator.new()
func _ready() -> void:
    rng.randomize()
    if request.is_empty():request=REQUEST.take()
    mode=str(request.get("mode","roster"))
    for i in ROSTER.size():
        if str(ROSTER[i]["id"])==str(request.get("id","")):only_index=i
    if only_index>=0:selection=only_index
    else:mode="roster"
    idle_source_figure=IDLE_SOURCE.instantiate()
    idle_source_figure.name="RetargetReferenceRig"
    gnome_sitting_reference=GNOME_SITTING_SOURCE.instantiate()
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _layout()
    _create_all_stage_characters()
    if only_index<0:_show_roster_overview()
    else:
        _select(only_index)
        if mode=="levelup":_begin_level_up()
    resized.connect(_reflow)
    call_deferred("_reflow")
    call_deferred("_finish_origin_scene_loading")

func _finish_origin_scene_loading()->void:
    # Loading remains visible while the six original source rigs and benches
    # are built, then closes only once the first render frames are available.
    if ForestLoading.loading_scene_target=="res://origin_character_select.tscn":
        ForestLoading.finish_scene_when_ready("res://origin_character_select.tscn")
func _label(text:String, font_size:int, color:Color=WHITE) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_override("font",FONT)
    l.add_theme_font_size_override("font_size",font_size)
    l.add_theme_color_override("font_color",color)
    return l
func _frame() -> StyleBoxFlat:
    var style:=StyleBoxFlat.new()
    style.bg_color=Color(0,0,0,0.96)
    style.border_color=GOLD
    style.set_border_width_all(2)
    style.set_corner_radius_all(15)
    style.content_margin_left=18
    style.content_margin_right=18
    style.content_margin_top=14
    style.content_margin_bottom=14
    return style
func _button(text:String) -> Button:
    var b:=Button.new()
    b.text=text
    b.add_theme_font_override("font",FONT)
    b.add_theme_font_size_override("font_size",21)
    b.add_theme_color_override("font_color",WHITE)
    var normal:=_frame()
    normal.bg_color=Color("#10191c")
    var hover:=normal.duplicate() as StyleBoxFlat
    hover.bg_color=Color("#17343a")
    b.add_theme_stylebox_override("normal",normal)
    b.add_theme_stylebox_override("hover",hover)
    b.add_theme_stylebox_override("pressed",hover)
    return b
func _layout() -> void:
    var black:=ColorRect.new()
    black.color=Color.BLACK
    black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    black.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(black)
    _build_navigation()
    var left:=PanelContainer.new()
    origin_panel=left
    left.name="OriginPanel"
    left.add_theme_stylebox_override("panel",_frame())
    left.anchor_left=0.14
    left.anchor_right=0.43
    left.anchor_top=0.08
    left.anchor_bottom=0.82
    add_child(left)
    var lcol:=VBoxContainer.new()
    lcol.add_theme_constant_override("separation",14)
    left.add_child(lcol)
    var title:=_label("Origin",35)
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    lcol.add_child(title)
    chosen_label=_label("Unknown Tiefling",23)
    chosen_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    lcol.add_child(chosen_label)
    var line:=HSeparator.new()
    lcol.add_child(line)
    var origin_label:=_label("Origin Characters",23,GOLD)
    origin_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    lcol.add_child(origin_label)
    var scroll:=ScrollContainer.new()
    scroll.name="OriginsScroll"
    scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
    scroll.custom_minimum_size.y=350
    lcol.add_child(scroll)
    portrait_grid=GridContainer.new()
    portrait_grid.name="OriginPortraitGrid"
    portrait_grid.columns=3
    portrait_grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    portrait_grid.add_theme_constant_override("h_separation",8)
    portrait_grid.add_theme_constant_override("v_separation",14)
    portrait_grid.custom_minimum_size.x=412
    scroll.add_child(portrait_grid)
    for i in ROSTER.size():
        if only_index<0 or i==only_index:_create_portrait_tile(i)
    lcol.add_spacer(false)
    var note:=_label("Six source models • additional origins to come" if only_index<0 else "You are only changing this character.",16,DIM)
    note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    lcol.add_child(note)
    render_area=SubViewportContainer.new()
    render_area.name="CharacterPreview"
    render_area.anchor_left=0.0
    render_area.anchor_right=1.0
    render_area.anchor_top=0.0
    render_area.anchor_bottom=1.0
    render_area.stretch=false
    render_area.mouse_filter=Control.MOUSE_FILTER_PASS
    add_child(render_area)
    move_child(render_area,1)
    viewport=SubViewport.new()
    viewport.transparent_bg=false
    viewport.own_world_3d=true
    viewport.size=Vector2i(1600,900)
    viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    render_area.add_child(viewport)
    stage=Node3D.new()
    viewport.add_child(stage)
    _create_platform()
    var env:=WorldEnvironment.new()
    env.environment=Environment.new()
    env.environment.background_mode=Environment.BG_COLOR
    env.environment.background_color=Color("#8199a5")
    env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color=Color("#c9c9b8")
    env.environment.ambient_light_energy=0.78
    stage.add_child(env)
    var sun:=DirectionalLight3D.new()
    sun.rotation_degrees=Vector3(-48,-35,0)
    sun.light_energy=1.35
    stage.add_child(sun)
    camera=Camera3D.new()
    camera.current=true
    camera.projection=Camera3D.PROJECTION_ORTHOGONAL
    camera.size=2.8
    camera.position=Vector3(0,1,4)
    stage.add_child(camera)
    camera.look_at(Vector3(0,1,0))
    render_area.gui_input.connect(_preview_input)
    var right:=PanelContainer.new()
    character_details_panel=right
    right.name="CharacterDetails"
    right.add_theme_stylebox_override("panel",_frame())
    right.anchor_left=0.775
    right.anchor_right=0.98
    right.anchor_top=0.08
    right.anchor_bottom=0.82
    add_child(right)
    var rcol:=VBoxContainer.new()
    rcol.add_theme_constant_override("separation",16)
    right.add_child(rcol)
    info_title=_label("",29)
    info_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    rcol.add_child(info_title)
    info_origin=_label("",21,GOLD)
    info_origin.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    rcol.add_child(info_origin)
    rcol.add_child(HSeparator.new())
    info_detail=RichTextLabel.new()
    info_detail.bbcode_enabled=true
    info_detail.scroll_active=false
    info_detail.size_flags_vertical=Control.SIZE_EXPAND_FILL
    info_detail.add_theme_font_override("normal_font",FONT)
    info_detail.add_theme_font_size_override("normal_font_size",20)
    info_detail.add_theme_color_override("default_color",WHITE)
    rcol.add_child(info_detail)
    status=_label("",16,DIM)
    status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    rcol.add_child(status)
    action_button=_button("Proceed")
    action_button.name="Proceed"
    action_button.add_theme_font_size_override("font_size",17)
    action_button.anchor_left=0.39
    action_button.anchor_right=0.56
    action_button.anchor_top=0.89
    action_button.anchor_bottom=0.938
    action_button.pressed.connect(_proceed)
    add_child(action_button)
    _create_race_view()
    _create_wizard_class_view()
    _create_cantrip_selection_view()
    _create_spell_selection_view()
    _create_background_view()
    _create_abilities_view()
    _create_level_view()
    back_button=_button("Back")
    back_button.name="Back"
    back_button.add_theme_font_size_override("font_size",17)
    back_button.anchor_left=0.29
    back_button.anchor_right=0.38
    back_button.anchor_top=0.89
    back_button.anchor_bottom=0.938
    back_button.pressed.connect(_go_back)
    back_button.visible=false
    add_child(back_button)
    var back:=_button("×")
    back.name="Close"
    back.anchor_left=0.952
    back.anchor_right=0.987
    back.anchor_top=0.01
    back.anchor_bottom=0.065
    back.visible=mode!="levelup"
    back.pressed.connect(func():
        # One character at a time was opened from the hub, so that is where it returns.
        if only_index>=0:ForestLoading.transition_to_scene("res://world_hub.tscn","Loading the hub")
        else:get_tree().change_scene_to_file("res://front_menu.tscn"))
    add_child(back)
func _reflow() -> void:
    if viewport and is_instance_valid(render_area) and render_area.size.x > 0 and render_area.size.y > 0:
        viewport.size=Vector2i(maxi(1,int(render_area.size.x)),maxi(1,int(render_area.size.y)))
func _select(index:int) -> void:
    if index<0 or index>=stage_figures.size() or stage_figures[index]==null:
        return
    if current_step!="Origin" and mode!="levelup":
        _show_step("Origin")
    if selected_origin and selection!=index:
        _reseat_origin(selection)
    var changed:=not selected_origin or selection!=index
    selection=index
    if changed:
        chosen_wizard_cantrips.clear()
        chosen_wizard_spells.clear()
        chosen_prepared.clear()
        chosen_known.clear()
        class_choice=str(ORIGIN_WEAPONS.CLASSES[str(ROSTER[index]["id"])][0])
        fighting_style="Unarmed Fighting"
        ability_scores.assign(_starting_scores())
    selected_origin=true
    initial_camera_view=false
    model=stage_figures[index]
    sitting_started=false
    gnome_sitting_import_report=stage_seats[index].get("gnome_sitting_report",{})
    idle_source=str(stage_seats[index].get("idle_source",""))
    chosen_idle_clip=str(stage_seats[index].get("idle_name",""))
    retarget_report=stage_seats[index].get("idle_retarget_report",{})
    _highlight_portrait(index)
    var entry:Dictionary=ROSTER[index]
    chosen_label.text=str(entry["name"])
    info_title.text=str(entry["name"])
    info_origin.text=str(entry["race"])+" • "+str(entry["type"])
    var description:=""
    match str(entry["id"]):
        "unknown_tiefling": description="Asmodeus Tiefling • Light Domain Cleric\n\nAcolyte • Shield and scale mail\n\nLevel 1: Spellcasting, Infernal Legacy and Warding Flare."
        "unknown_aasimar": description="Fallen Aasimar • Paladin\n\nFuture subclass: Oathbreaker at level 3.\n\nLevel 1: Divine Sense and Lay on Hands."
        "unknown_sea_elf_archer": description="Sea Elf • Rogue\n\nFuture subclass: Assassin at level 3.\n\nLeather armor and thieves' tools."
        "unknown_gnome": description="A mysterious Forest Gnome Wizard whose life of quiet study led to a significant discovery.\n\nHermit • Elvish • 5 GP."
        "unknown_shifter": description="Longtooth Shifter  •  Monk or Fighter  •  Hermit\n\nTamed The Beast Within  •  5 GP"
        "unknown_sea_elf": description="Sea Elf • Artificer\n\nFuture subclass: Artillerist at level 3.\n\nGuild Artisan • Scale mail and artisan tools."
    info_detail.text=description
    status.text="Review this character's level-one profile and adjust their ability scores here."
    action_button.text="Proceed"
    action_button.disabled=false
    _stand_origin(index)
    _focus_origin(index,true)
    print("ORIGIN_SELECTED ",entry["id"]," bones=",(model.find_child("Skeleton3D",true,false) as Skeleton3D).get_bone_count())
func _preview_input(event:InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.button_index==MOUSE_BUTTON_LEFT and event.pressed and current_step=="Origin":
            _handle_stage_click(event.position)
        if event.button_index==MOUSE_BUTTON_LEFT:mouse_left=event.pressed
        if event.button_index==MOUSE_BUTTON_RIGHT or event.button_index==MOUSE_BUTTON_MIDDLE:mouse_right=event.pressed
        if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:
            camera.size=clampf(camera.size*0.9,0.65,9.0)
            _update_camera()
        if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
            camera.size=clampf(camera.size/0.9,0.65,9.0)
            _update_camera()
    if event is InputEventMouseMotion:
        if mouse_left:
            orbit_yaw-=event.relative.x*0.009
            orbit_pitch=clampf(orbit_pitch-event.relative.y*0.007,-1.35,1.35)
            _update_camera()
        elif mouse_right:
            orbit_target.x-=event.relative.x*camera.size/480.0
            orbit_target.y+=event.relative.y*camera.size/480.0
            _update_camera()
func _preview_aasimar_slash()->bool:
    if current_step!="Origin" or str(ROSTER[selection]["id"])!="unknown_aasimar":return false
    if not character_ground_positions.has(selection):
        status.text="The Aasimar must finish standing before previewing her attack."
        return false
    var actor:Node3D=stage_figures[selection]
    var rig:=actor.find_child("Skeleton3D",true,false) as Skeleton3D
    var animator:=actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if rig==null or rig.get_bone_count() not in [28,52] or animator==null or not animator.has_animation("Right_Hand_Sword_Slash"):
        push_error("AASIMAR_ASSET_GATE: Original 28-bone rig or supplied Right_Hand_Sword_Slash missing")
        return false
    if not animator.has_animation("origin_preview/SwordSlashOnce"):
        var source:Animation=animator.get_animation("Right_Hand_Sword_Slash")
        var preview:Animation=source.duplicate(true) as Animation
        preview.loop_mode=Animation.LOOP_NONE
        var library:=AnimationLibrary.new()
        library.add_animation("SwordSlashOnce",preview)
        if animator.add_animation_library("origin_preview",library)!=OK:
            return false
    animator.play("origin_preview/SwordSlashOnce")
    animator.animation_finished.connect(func(name:StringName):
        if name=="origin_preview/SwordSlashOnce" and is_instance_valid(animator) and animator.has_animation("origin_retarget/Idle_4"):
            animator.play("origin_retarget/Idle_4")
    ,CONNECT_ONE_SHOT)
    status.text="Previewing original one-handed sword slash. Other details are not assigned."
    return true

## The steps this character goes through. Spells come last because the number of
## prepared spells depends on the ability scores.
func _steps()->Array[String]:
    if mode=="levelup":return _level_steps()
    var result:Array[String]=["Origin","Race","Subrace","Class","Features"]
    if str(ROSTER[selection]["id"]) in ["unknown_gnome","unknown_shifter"]:result.append("Background")
    result.append("Abilities")
    var limit:=LOADOUT.limits(_class_id(),_spell_record())
    if int(limit.cantrips)>0:result.append("Cantrips")
    if int(limit.prepared)>0:result.append("Spells")
    return result

## The spell lists to go through on the Spells page, in order.
func _phases()->Array:
    var limit:=LOADOUT.limits(_class_id(),_spell_record())
    var out:Array=[]
    for key in ["book","known","prepared"]:
        if int(limit[key])<=0:continue
        # A level-up skips the lists it adds nothing to; what is prepared can always change.
        if mode=="levelup" and key!="prepared" and (locked_picks.get(key,[]) as Array).size()>=int(limit[key]):continue
        out.append(key)
    return out

func _level_steps()->Array[String]:
    var result:Array[String]=["Level"]
    var limit:=LOADOUT.limits(_class_id(),_spell_record())
    var options:int=LOADOUT.cantrip_pool(_class_id(),_spell_record()).size()
    if (locked_picks.get("cantrips",[]) as Array).size()<mini(int(limit.cantrips),options):result.append("Cantrips")
    if not _phases().is_empty():result.append("Spells")
    return result

func _class_id()->String:
    if mode=="levelup":return str(game._hero_class)
    var id:=str(ROSTER[selection]["id"])
    return class_choice if ORIGIN_WEAPONS.class_open(id,class_choice) else str(ORIGIN_WEAPONS.CLASSES[id][0])

func _is_last_step(step:String)->bool:
    return _steps().back()==step and not (step=="Spells" and spell_phase!=str(_phases().back()))

func _next_text(step:String)->String:
    if _is_last_step(step):return "Finish" if mode=="levelup" else "Save & Play"
    if step=="Spells":return "Prepare Spells"
    var steps:=_steps()
    return "Proceed to "+str({"Features":"Features","Background":"Background","Abilities":"Ability Scores","Cantrips":"Cantrips","Spells":"Spellbook" if "book" in _phases() else "Spells"}.get(steps[steps.find(step)+1],steps[steps.find(step)+1]))

func _proceed() -> void:
    if current_step=="Abilities" and str(ROSTER[selection]["id"])=="unknown_gnome" and _points_remaining()!=0:return
    if current_step in ["Cantrips","Spells"] and not _picks_complete():return
    if current_step=="Level" and not _level_ready():return
    if _is_last_step(current_step):
        _finish()
        return
    if current_step=="Spells":
        var order:=_phases()
        spell_phase=str(order[order.find(spell_phase)+1])
        _show_step("Spells")
        return
    var steps:=_steps()
    var next:String=steps[steps.find(current_step)+1]
    if next=="Spells":spell_phase=str(_phases()[0])
    _show_step(next)

func _finish()->void:
    if mode=="levelup":
        preload("res://level_up.gd").finish(game,level_way,level_discipline,_picks_record() if _steps().size()>1 else {})
        return
    if str(ROSTER[selection]["id"])=="unknown_shifter":
        _save_predefined_shifter()
    elif ROSTER[selection].has("class"):
        _save_roster_origin()
    else:
        _save_predefined_gnome()

# ---- Spell choices (2014 limits from spell_loadout.gd) ----
func _spell_record()->Dictionary:
    if mode=="levelup":
        var now:=level_record.duplicate()
        now["spell_picks"]=_picks_record()
        return now
    var profile:=_selected_origin_profile()
    var scores:Dictionary={}
    for i in ABILITIES.size():scores[ABILITIES[i]]=_final_ability(i)
    profile["scores"]=scores
    profile["spell_picks"]=_picks_record()
    return profile

func _picks_record()->Dictionary:
    return {"cantrips":chosen_wizard_cantrips.duplicate(),"book":chosen_wizard_spells.duplicate(),"known":chosen_known.duplicate(),"prepared":chosen_prepared.duplicate()}

func _pick_key()->String:
    return "cantrips" if current_step=="Cantrips" else spell_phase

func _pick_list()->Array[String]:
    match _pick_key():
        "cantrips":return chosen_wizard_cantrips
        "book":return chosen_wizard_spells
        "known":return chosen_known
    return chosen_prepared

func _pick_pool()->Array:
    if _pick_key()=="cantrips":return LOADOUT.cantrip_pool(_class_id(),_spell_record())
    if _class_id()=="Wizard" and spell_phase=="prepared":return chosen_wizard_spells.duplicate()
    return LOADOUT.spell_pool(_class_id(),_spell_record())

func _pick_limit()->int:
    return mini(int(LOADOUT.limits(_class_id(),_spell_record())[_pick_key()]),_pick_pool().size())

## Spells the race or subclass gives for free; shown lit, never counted.
func _free_spells()->Array:
    return LOADOUT.granted(_class_id(),_spell_record()).filter(func(name):return _is_origin_cantrip(str(name))==(current_step=="Cantrips")) if _pick_key()!="book" else []

func _picks_complete()->bool:
    return _pick_list().size()==_pick_limit()

func _trim_picks()->void:
    var pool:=_pick_pool()
    var kept:Array=_pick_list().filter(func(name):return name in pool).slice(0,_pick_limit())
    _pick_list().assign(kept)

func _toggle_pick(name:String)->void:
    _show_spell_information(name)
    var picks:=_pick_list()
    # What was learned at an earlier level stays learned.
    if name in locked_picks.get(_pick_key(),[]):return
    if name in picks:
        picks.erase(name)
        if _pick_key()=="book":chosen_prepared.erase(name)
    elif name in _pick_pool() and picks.size()<_pick_limit():
        picks.append(name)
        # Only one spell may come from outside the archetype's two schools.
        if _pick_key()=="known" and LOADOUT.fit_known(_class_id(),picks,_pick_pool()).size()<picks.size():picks.erase(name)
    _refresh_picks()

func _fill_picks()->void:
    var filled:Dictionary=LOADOUT.resolve(_class_id(),_spell_record())
    _pick_list().assign(filled[_pick_key()])
    _refresh_picks()

func _refresh_picks()->void:
    var cards:=cantrip_card_buttons if current_step=="Cantrips" else spell_card_buttons
    var free:=_free_spells()
    for name in cards:
        var button:Button=cards[name]
        var lit:bool=name in _pick_list() or name in free
        var style:=_cantrip_tile_style(lit)
        style.set_border_width_all(3 if lit else 1)
        style.border_color=Color("#7fc3a2") if name in free else Color("#F2D391") if lit else Color("#6d5946")
        button.add_theme_stylebox_override("normal",style)
        button.tooltip_text=str(name)+(" • already learned" if name in locked_picks.get(_pick_key(),[]) else " • always known" if name in free else " • chosen" if lit else " • click to choose")
    var label:=cantrip_selection_count if current_step=="Cantrips" else spell_selection_count
    var what:String={"cantrips":"cantrips","book":"spells for your spellbook","known":"spells to learn (one from any school)","prepared":"spells to prepare"}[_pick_key()]
    label.text="Choose %s: %d / %d%s" % [what,_pick_list().size(),_pick_limit(),"" if free.is_empty() else "   (green: always ready)"]
    action_button.text=_next_text(current_step) if _picks_complete() else "Choose %d more" % (_pick_limit()-_pick_list().size())
    action_button.disabled=not _picks_complete()
    (race_navigation_nodes["Cantrips"]["detail"] as Label).text="%d chosen" % chosen_wizard_cantrips.size()
    (race_navigation_nodes["Spells"]["detail"] as Label).text="%d prepared" % chosen_prepared.size()

func _add_fill_button(column:VBoxContainer)->void:
    var fill:=_button("Fill the rest for me")
    fill.name="FillPicks"
    fill.custom_minimum_size.y=30
    fill.add_theme_font_size_override("font_size",14)
    fill.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
    fill.pressed.connect(_fill_picks)
    column.add_child(fill)

func _write_spell_picks(save:ConfigFile)->void:
    save.set_value("hero","spell_rules","2014")
    save.set_value("hero","cantrips",chosen_wizard_cantrips.duplicate())
    save.set_value("hero","spellbook",chosen_wizard_spells.duplicate())
    save.set_value("hero","prepared_spells",chosen_prepared.duplicate())

# Bridge the new origin selection to the existing, verified save-capable creator.
# The origin scene itself must not create an incomplete hero.cfg.
func _save_predefined_shifter()->void:
    var record=SHIFTER.profile(ability_scores,_class_id())
    if record.is_empty():
        status.text="Invalid Shifter ability values."
        return
    var save:=ConfigFile.new()
    if not SHIFTER.write(save,ability_scores,_class_id(),fighting_style):
        status.text="Could not prepare Unknown Shifter."
        return
    save.set_value("hero","spell_rules","2014")
    save.set_value("hero","generation","shifter-%d-%d" % [Time.get_unix_time_from_system(),rng.randi()])
    _save_origin_and_enter_hub(save,SHIFTER.ID)

func _save_predefined_gnome()->void:
    # Keep the chosen Wizard spells and full 27-point buy; this completed
    # selector must lead directly into the same hub as Unknown Shifter.
    if str(ROSTER[selection]["id"])!="unknown_gnome" or _points_remaining()!=0:
        status.text="Complete the Gnome's ability scores before saving."
        return
    var cfg:=ConfigFile.new()
    cfg.set_value("hero","generation","gnome-%d-%d" % [Time.get_unix_time_from_system(),rng.randi()])
    cfg.set_value("hero","origin_id","unknown_gnome")
    cfg.set_value("hero","name","Unknown Gnome")
    cfg.set_value("hero","race","Gnome")
    cfg.set_value("hero","subrace","Forest Gnome")
    cfg.set_value("hero","class","Wizard")
    cfg.set_value("hero","background","Hermit")
    cfg.set_value("hero","level",1)
    cfg.set_value("hero","class_skills",GNOME_CLASS_SKILLS.duplicate())
    cfg.set_value("hero","racial_skills",[])
    cfg.set_value("hero","background_skill_replacements",[])
    cfg.set_value("hero","background_languages",["Elvish"])
    cfg.set_value("hero","background_tools",["Herbalism Kit"])
    cfg.set_value("hero","gold_only",true)
    cfg.set_value("hero","starting_gold",5)
    cfg.set_value("hero","equipment_choices",[])
    # The supplied Mindcrystal Staff is the Gnome\'s nonmagical quarterstaff.
    cfg.set_value("hero","starting_equipment",{"mindcrystal_staff":1})
    cfg.set_value("hero","ability_generation_method","origin_point_buy")
    cfg.set_value("hero","rolled_scores",ability_scores.duplicate())
    cfg.set_value("hero","assigned_scores",ability_scores.duplicate())
    cfg.set_value("hero","racial_choices",{"skills":[],"tools":[],"weapons":[],"abilities":[],"languages":[]})
    _write_spell_picks(cfg)
    var readback:Dictionary=CHARACTER_PROFILE.read(cfg)
    if not bool(readback.get("complete",false)) or not CHARACTER_PROFILE.class_choice_valid(readback):
        status.text="Unable to validate Gnome Wizard choices."
        return
    _save_origin_and_enter_hub(cfg,"unknown_gnome")

func _save_origin_and_enter_hub(save:ConfigFile,expected_origin:String)->void:
    # The original single active slot stays recoverable in separate backups.
    var path:="user://hero.cfg"
    if mode=="respec":
        # The same person starting over: keeping their identity keeps their experience.
        var now:=ConfigFile.new()
        if now.load(path)==OK and str(now.get_value("hero","origin_id",""))==expected_origin:
            var identity:=str(now.get_value("hero","generation",""))
            save.set_value("hero","generation",identity)
            preload("res://level_up.gd").forget_choices("generation:"+identity)
            for spent in ["user://rest_status.cfg","user://combat_status.cfg"]:
                if FileAccess.file_exists(spent):DirAccess.remove_absolute(ProjectSettings.globalize_path(spent))
    if FileAccess.file_exists(path):
        var previous:=FileAccess.get_file_as_bytes(path)
        var directory:="user://previous_character_backups"
        var dir_error:=DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
        if dir_error!=OK:
            status.text="Could not create backup folder. Existing character unchanged."
            return
        var previous_config:=ConfigFile.new()
        var previous_origin:="unknown"
        if previous_config.load(path)==OK:
            previous_origin=str(previous_config.get_value("hero","origin_id","prior"))
        var backup_name:="hero_before_%s_%s_%d_%d.cfg" % [expected_origin,previous_origin,Time.get_unix_time_from_system(),rng.randi()]
        var archive:FileAccess=FileAccess.open(directory.path_join(backup_name),FileAccess.WRITE)
        if archive==null:
            status.text="Could not back up previous character. No changes saved."
            return
        archive.store_buffer(previous)
        archive.close()
        if FileAccess.get_file_as_bytes(directory.path_join(backup_name))!=previous:
            status.text="Previous character backup verification failed."
            return
    var error:=save.save(path)
    if error!=OK:
        status.text="Character save failed ("+str(error)+")"
        return
    var saved:=ConfigFile.new()
    if saved.load(path)!=OK or str(saved.get_value("hero","origin_id",""))!=expected_origin:
        status.text="Character save verification failed."
        return
    ForestLoading.transition_to_scene("res://world_hub.tscn","Loading the hub")

func _roster_defaults()->ConfigFile:
    if selection<0 or selection>=ROSTER.size():
        return ConfigFile.new()
    var entry:Dictionary=ROSTER[selection]
    var transfer:=ConfigFile.new()
    transfer.set_value("origin","id",str(entry["id"]))
    transfer.set_value("origin","name",str(entry["name"]))
    var catalog_race:String="Elf" if str(entry["id"]) in ["unknown_sea_elf","unknown_sea_elf_archer"] else str(entry["race"])
    transfer.set_value("origin","race",catalog_race)
    if entry.has("subrace"):
        transfer.set_value("origin","subrace",str(entry["subrace"]))
    if entry.has("class"):
        transfer.set_value("origin","class",str(entry["class"]))
    if entry.has("subclass"):
        transfer.set_value("origin","subclass",str(entry["subclass"]))
    match str(entry["id"]):
        "unknown_tiefling":
            transfer.set_value("origin","equipment_choices",[0,0])
            transfer.set_value("origin","background","Acolyte")
            transfer.set_value("origin","class_skills",["Medicine","Religion"])
            transfer.set_value("origin","background_skill_replacements",["Persuasion"])
            transfer.set_value("origin","background_languages",["Celestial","Abyssal"])
            transfer.set_value("origin","abilities",[10,14,13,8,15,12])
        "unknown_aasimar":
            transfer.set_value("origin","equipment_choices",[0,0])
            transfer.set_value("origin","background","Unselected")
            transfer.set_value("origin","class_skills",["Athletics","Intimidation"])
            transfer.set_value("origin","abilities",[15,10,13,8,12,14])
        "unknown_sea_elf_archer":
            transfer.set_value("origin","equipment_choices",[0,0,0])
            transfer.set_value("origin","background","Unselected")
            transfer.set_value("origin","class_skills",["Stealth","Acrobatics","Investigation","Insight"])
            transfer.set_value("origin","expertise",["Stealth","Thieves' Tools"])
            transfer.set_value("origin","abilities",[8,15,13,12,14,10])
        "unknown_sea_elf":
            transfer.set_value("origin","equipment_choices",[0,0,0])
            transfer.set_value("origin","background","Guild Artisan")
            transfer.set_value("origin","class_skills",["Arcana","Investigation"])
            transfer.set_value("origin","background_languages",["Dwarvish"])
            transfer.set_value("origin","abilities",[8,14,13,15,12,10])
    return transfer

func _save_roster_origin()->void:
    var defaults:=_roster_defaults()
    var save:=ConfigFile.new()
    var id:=str(defaults.get_value("origin","id",""))
    var class_id:=str(defaults.get_value("origin","class",""))
    for key in defaults.get_section_keys("origin"):
        save.set_value("hero",key,defaults.get_value("origin",key))
    save.set_value("hero","origin_id",id)
    save.set_value("hero","generation","%s-%d-%d" % [id,Time.get_unix_time_from_system(),rng.randi()])
    save.set_value("hero","level",1)
    save.set_value("hero","model",0)
    save.set_value("hero","thieves_cant",class_id=="Rogue")
    save.set_value("hero","rolled_scores",ability_scores.duplicate())
    save.set_value("hero","assigned_scores",ability_scores.duplicate())
    save.set_value("hero","racial_choices",{"skills":[],"tools":[],"weapons":[],"abilities":[],"languages":[]})
    save.set_value("hero","starting_equipment",_roster_equipment(defaults))
    _write_spell_picks(save)
    var record:=CHARACTER_PROFILE.read(save)
    if not record.complete or not CHARACTER_PROFILE.class_choice_valid(record) or not CHARACTER_PROFILE.expertise_valid(record):
        status.text="Unable to validate this origin."
        return
    _save_origin_and_enter_hub(save,id)

func _roster_equipment(defaults:ConfigFile)->Dictionary:
    var gear:=CHARACTER_PROFILE.equipment_from_choices(str(defaults.get_value("origin","class","")),
        defaults.get_value("origin","equipment_choices",[]),str(defaults.get_value("origin","background","Unselected")))
    for id in gear.keys():
        if id=="common_clothes" or not preload("res://weapon_stats.gd").data(id).is_empty() or id in ["arrow","crossbow_bolt","sling_bullet"]:
            gear.erase(id)
    return gear

func _build_navigation() -> void:
    # The gold step labels previously blended with grass/character silhouettes.
    # Keep the exact original navigation layout, adding one transparent panel
    # BEHIND it without intercepting pointer/keyboard events.
    var background:=Panel.new()
    background.name="ProgressStepsTransparentBacking"
    background.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    background.position=Vector2(6,71)
    background.size=Vector2(168,486)
    background.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var gold_frame:=StyleBoxFlat.new()
    gold_frame.bg_color=Color(0.008,0.010,0.014,0.70)
    gold_frame.border_color=Color(GOLD.r,GOLD.g,GOLD.b,0.55)
    gold_frame.set_border_width_all(1)
    gold_frame.set_corner_radius_all(9)
    background.add_theme_stylebox_override("panel",gold_frame)
    add_child(background)
    var left_rail:=VBoxContainer.new()
    left_rail.name="OriginSteps"
    left_rail.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    left_rail.position=Vector2(12,82)
    left_rail.custom_minimum_size=Vector2(152,464)
    left_rail.add_theme_constant_override("separation",7)
    add_child(left_rail)
    left_rail.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    left_rail.position=Vector2(12,82)
    left_rail.size=Vector2(152,464)
    var steps:=["Level","Cantrips","Spells"] if mode=="levelup" else ["Origin","Race","Subrace","Class","Features","Background","Abilities","Cantrips","Spells"]
    for step in steps:
        var line:=HBoxContainer.new()
        line.add_theme_constant_override("separation",5)
        left_rail.add_child(line)
        var circle:=_label("◯",16,GOLD)
        circle.custom_minimum_size.x=17
        circle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        line.add_child(circle)
        var content:=VBoxContainer.new()
        content.custom_minimum_size.x=125
        content.add_theme_constant_override("separation",0)
        line.add_child(content)
        var heading:=_label(step,15,WHITE)
        heading.custom_minimum_size.x=125
        heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        content.add_child(heading)
        var detail:=_label("Select origin" if step=="Origin" else "Not configured",11,DIM)
        detail.custom_minimum_size.x=125
        detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        content.add_child(detail)
        race_navigation_nodes[step]={"line":line,"circle":circle,"detail":detail}
        if step==steps[0]:
            circle.text="✓"
            nav_labels.append(detail)
func _create_portrait_tile(index:int) -> void:
    var entry:Dictionary=ROSTER[index]
    var tile:=VBoxContainer.new()
    tile.name="PortraitTile"+str(entry["name"])
    tile.custom_minimum_size=Vector2(122,164)
    tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    tile.add_theme_constant_override("separation",4)
    portrait_grid.add_child(tile)
    var frame:=PanelContainer.new()
    frame.name="PortraitBorder"
    frame.custom_minimum_size=Vector2(112,118)
    frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    var border:=_frame()
    border.bg_color=Color("#0b0b12")
    border.set_corner_radius_all(9)
    border.content_margin_left=2
    border.content_margin_right=2
    border.content_margin_top=2
    border.content_margin_bottom=2
    frame.add_theme_stylebox_override("panel",border)
    tile.add_child(frame)
    var portrait:=SubViewportContainer.new()
    portrait.name="SourcePortrait"
    portrait.custom_minimum_size=Vector2(105,122)
    portrait.stretch=true
    portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
    frame.add_child(portrait)
    var vp:=SubViewport.new()
    vp.size=Vector2i(120,142)
    vp.transparent_bg=true
    vp.own_world_3d=true
    vp.render_target_update_mode=SubViewport.UPDATE_ONCE
    portrait.add_child(vp)
    portrait_scenes.append(vp)
    var environment:=WorldEnvironment.new()
    environment.environment=Environment.new()
    environment.environment.background_mode=Environment.BG_COLOR
    environment.environment.background_color=Color("#0b0b12")
    environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    environment.environment.ambient_light_color=Color.WHITE
    environment.environment.ambient_light_energy=1.0
    vp.add_child(environment)
    var light:=DirectionalLight3D.new()
    light.rotation_degrees=Vector3(-25,20,0)
    light.light_energy=1.7
    vp.add_child(light)
    var packed:=load(str(entry["model"])) as PackedScene
    if packed:
        var figure:=packed.instantiate() as Node3D
        vp.add_child(figure)
        _apply_stationary_pose(figure)
        var bounds:=_character_bounds(figure)
        var cam:=Camera3D.new()
        cam.current=true
        cam.projection=Camera3D.PROJECTION_ORTHOGONAL
        # An upper-body portrait rather than a tiny full-length figure.
        cam.size=maxf(0.75,bounds.size.y*0.60)
        var focus_y:=bounds.position.y+bounds.size.y*0.76
        cam.position=Vector3(0,focus_y,3.0)
        vp.add_child(cam)
        cam.look_at(Vector3(0,focus_y,0))
    var click:=Button.new()
    click.name="Choose"+str(entry["name"])
    click.text=str(entry["name"])
    click.custom_minimum_size.y=32
    click.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    click.add_theme_font_override("font",FONT)
    click.add_theme_font_size_override("font_size",18)
    click.add_theme_color_override("font_color",WHITE)
    click.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
    click.add_theme_stylebox_override("hover",StyleBoxEmpty.new())
    click.pressed.connect(_select.bind(index))
    tile.add_child(click)
    var cover:=Button.new()
    cover.name="PortraitClick"+str(entry["name"])
    cover.flat=true
    cover.mouse_filter=Control.MOUSE_FILTER_STOP
    frame.add_child(cover)
    cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cover.pressed.connect(_select.bind(index))
    portrait_buttons.append(cover)
func _character_bounds(figure:Node3D) -> AABB:
    var out:=AABB()
    var has_bounds:=false
    for child in figure.find_children("*","MeshInstance3D",true,false):
        var mesh:=child as MeshInstance3D
        var bounds:=mesh.get_aabb()
        var trans:=figure.global_transform.affine_inverse()*mesh.global_transform
        for i in 8:
            var pt:=trans*bounds.get_endpoint(i)
            if not has_bounds:
                out=AABB(pt,Vector3.ZERO)
                has_bounds=true
            else:
                out=out.expand(pt)
    return out if has_bounds else AABB(Vector3.ZERO,Vector3(0,1.9,0))
func _highlight_portrait(index:int) -> void:
    for i in portrait_grid.get_child_count():
        var tile:=portrait_grid.get_child(i) as VBoxContainer
        var frame:=tile.get_node("PortraitBorder") as PanelContainer
        var style:=_frame()
        style.set_corner_radius_all(9)
        style.content_margin_left=2
        style.content_margin_right=2
        style.content_margin_top=2
        style.content_margin_bottom=2
        style.border_color=Color("#f5d69a") if i==index or only_index>=0 else Color("#70604d")
        style.set_border_width_all(3 if i==index else 1)
        style.bg_color=Color("#10111a")
        frame.add_theme_stylebox_override("panel",style)
    if not nav_labels.is_empty():
        nav_labels[0].text=str(ROSTER[index]["name"])
    var scroll:=portrait_grid.get_parent() as ScrollContainer
    if scroll:
        var row:int=index/3
        scroll.set_deferred("scroll_vertical",row*190)

func _create_platform() -> void:
    # Preview-only stage. Do not attach it to, or edit, the original skinned model.
    preview_platform=Node3D.new()
    preview_platform.name="CharacterDisplayPlatform"
    stage.add_child(preview_platform)
    _create_bench_clearing()
    var base:=MeshInstance3D.new()
    base.name="DisplayPlatformBase"
    var cylinder:=CylinderMesh.new()
    cylinder.top_radius=0.67
    cylinder.bottom_radius=0.70
    cylinder.height=0.15
    base.mesh=cylinder
    base.position.y=-0.09
    var metal:=StandardMaterial3D.new()
    metal.albedo_color=Color("#2d2623")
    metal.metallic=0.56
    metal.roughness=0.45
    base.material_override=metal
    preview_platform.add_child(base)
    var rim:=MeshInstance3D.new()
    rim.name="GoldPlatformRim"
    var rim_mesh:=CylinderMesh.new()
    rim_mesh.top_radius=0.69
    rim_mesh.bottom_radius=0.69
    rim_mesh.height=0.036
    rim.mesh=rim_mesh
    rim.position.y=0.0
    var gold:=StandardMaterial3D.new()
    gold.albedo_color=Color("#b99663")
    gold.metallic=0.65
    gold.roughness=0.38
    rim.material_override=gold
    preview_platform.add_child(rim)
    preview_platform.visible=false
func _update_camera() -> void:
    if not is_instance_valid(camera):
        return
    var horizontal:=cos(orbit_pitch)
    camera.position=orbit_target+Vector3(sin(orbit_yaw)*horizontal,sin(orbit_pitch),cos(orbit_yaw)*horizontal)*orbit_distance
    camera.look_at(orbit_target,Vector3.UP)
func _apply_stationary_pose(figure:Node3D, track_selection:bool=false) -> String:
    var player:=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if track_selection:
        chosen_idle_clip=""
    if player==null:
        return "missing animation player; rest pose only"
    player.stop()
    retarget_report=IDLE_RETARGET.install(figure,idle_source_figure)
    if not bool(retarget_report.get("ok",false)):
        push_error("ORIGIN_RETARGET_FAILED "+str(retarget_report))
        return "retarget blocked; source idle unavailable"
    var available_idles:Array=IDLE_RETARGET.IDLE_NAMES.duplicate()
    var chosen:String=available_idles[rng.randi_range(0,available_idles.size()-1)] if track_selection else available_idles[0]
    player.play("origin_retarget/"+chosen)
    if track_selection:
        chosen_idle_clip=chosen
    return "retargeted looping source idle: "+chosen

func _base_race_profile(race:String)->Dictionary:
    # Read-only base race data. The gameplay profile() intentionally requires a subrace.
    var base:Dictionary=RACIAL_RULES.BASE.get(race,{})
    if base.is_empty():
        return {}
    var out:Dictionary=base.duplicate(true)
    if not out.has("size"):
        out["size"]="Medium"
    if not out.has("speed_ft"):
        out["speed_ft"]=30
    return out
func _race_description(race:String)->String:
    match race:
        "Gnome": return "Curious, inventive, and resilient, gnomes are clever folk known for their boundless curiosity, quick minds, and ingenious creativity."
        "Human": return "Adaptable and resourceful, humans live among many cultures and pursue a wide variety of callings."
        "Shifter": return "Humanoids whose bestial heritage grants heightened senses and the ability to shift."
        "Elf","Sea Elf": return "Long-lived folk with keen senses and a connection to magic."
        "Aasimar":return "Celestial heritage grants darkvision, resistance to radiant and necrotic damage, and healing magic."
        "Tiefling":return "Infernal heritage grants darkvision, fire resistance, and innate magic."
        _: return "The origin's racial description and traits are pending catalog verification."
func _titleize_trait(id:String)->String:
    return id.replace("_"," ").capitalize()
func _trait_description(id:String)->String:
    match id:
        "darkvision": return "Darkvision: see in darkness within 60 feet as though dim light (shades of gray)."
        "gnome_cunning": return "Gnome Cunning: advantage on Intelligence, Wisdom, and Charisma saving throws against magic."
        _: return "Racial trait: "+_titleize_trait(id)+". Gameplay integration should be verified independently."
func _create_race_view() -> void:
    race_view=Control.new()
    race_view.name="RaceScreen"
    race_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    race_view.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(race_view)
    race_view.visible=false
    var panel:=PanelContainer.new()
    panel.name="RaceDescriptionPanel"
    panel.add_theme_stylebox_override("panel",_frame())
    panel.anchor_left=0.14
    panel.anchor_right=0.50
    panel.anchor_top=0.09
    panel.anchor_bottom=0.09
    panel.offset_bottom=0.0
    panel.grow_vertical=Control.GROW_DIRECTION_END
    race_view.add_child(panel)
    race_view.move_child(panel,0)
    var col:=VBoxContainer.new()
    col.add_theme_constant_override("separation",5)
    panel.add_child(col)
    var heading:=_label("Race",24)
    heading.name="RaceStageHeading"
    heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    race_field_values["stage_heading"]=heading
    col.add_child(heading)
    race_center_name=_label("",17,GOLD)
    race_center_name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(race_center_name)
    var desc:=RichTextLabel.new()
    desc.name="RaceDescription"
    desc.scroll_active=false
    desc.fit_content=true
    desc.add_theme_font_override("normal_font",FONT)
    desc.add_theme_font_size_override("normal_font_size",15)
    desc.add_theme_color_override("default_color",WHITE)
    col.add_child(desc)
    race_field_values["description"]=desc
    var features:=_label("Race Features",14,GOLD)
    features.name="FeaturesStageHeading"
    race_field_values["feature_heading"]=features
    features.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(features)
    col.add_child(HSeparator.new())
    var scroll:=ScrollContainer.new()
    scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
    col.add_child(scroll)
    race_feature_list=GridContainer.new()
    race_feature_list.name="RaceFeatureIcons"
    race_feature_list.columns=10
    race_feature_list.add_theme_constant_override("h_separation",5)
    race_feature_list.add_theme_constant_override("v_separation",9)
    scroll.add_child(race_feature_list)
    _attach_reference_caption(col,scroll,race_feature_list)
    var right:=PanelContainer.new()
    right.name="RaceStatisticsPanel"
    right.add_theme_stylebox_override("panel",_frame())
    right.anchor_left=0.775
    right.anchor_right=0.98
    right.anchor_top=0.08
    right.anchor_bottom=0.82
    race_view.add_child(right)
    var right_scroll:=ScrollContainer.new()
    right_scroll.name="SummaryScroll"
    right_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    right_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
    right.add_child(right_scroll)
    var rc:=VBoxContainer.new()
    rc.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    rc.add_theme_constant_override("separation",4)
    right_scroll.add_child(rc)
    var race_title:=_label("",32)
    race_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    rc.add_child(race_title)
    race_field_values["title"]=race_title
    rc.add_child(HSeparator.new())
    _create_character_summary(rc)
func _show_step(next:String)->void:
    current_step=next
    var viewing_race:=next in ["Race","Subrace","Class","Cantrips","Spells","Features","Background","Abilities","Level"]
    origin_panel.visible=not viewing_race
    character_details_panel.visible=not viewing_race
    race_view.visible=viewing_race
    (race_field_values["stage_heading"] as Label).get_parent().get_parent().visible=next in ["Race","Subrace"]
    var shifter:=str(ROSTER[selection]["id"])=="unknown_shifter"
    wizard_class_view.visible=next=="Class"
    cantrip_view.visible=next=="Cantrips"
    spell_view.visible=next in ["Spells","Features"]
    background_view.visible=next=="Background" and str(ROSTER[selection]["id"]) in ["unknown_gnome","unknown_shifter"]
    abilities_view.visible=next=="Abilities"
    back_button.visible=next!=_steps()[0]
    level_view.visible=next=="Level"
    # No selected-spell summary: the separate informational panels remain.
    var show_magic:bool=false
    (race_field_values["selected_heading"] as Label).visible=show_magic
    (race_field_values["selected_rule"] as HSeparator).visible=show_magic
    summary_chosen.visible=show_magic
    if viewing_race:
        _refresh_race_data()
        if next=="Subrace":
            _show_subrace_preview()
            action_button.text="Proceed"
            action_button.disabled=false
        elif next=="Class":
            _show_wizard_class()
            action_button.text=_next_text("Class")
            action_button.disabled=false
        elif next=="Level":
            _show_level()
        elif next=="Cantrips":
            _refresh_cantrip_selection()
        elif next in ["Spells","Features"]:
            _refresh_spell_selection()
        elif next=="Background" and str(ROSTER[selection]["id"]) in ["unknown_gnome","unknown_shifter"]:
            _show_background()
        elif next=="Abilities":
            _show_abilities()
        elif next in ["Cantrips","Spells","Features","Background","Abilities"]:
            _show_pending_spell_step(next)
            action_button.text="Selection Pending"
            action_button.disabled=true
        else:
            action_button.text="Proceed"
            action_button.disabled=false
    else:
        action_button.disabled=false
        action_button.text="Proceed"
    if str(ROSTER[selection]["id"]) in ["unknown_gnome","unknown_shifter"]:
        _refresh_ability_summary()
        if not shifter:_refresh_chosen_summary()
    var plan:=_steps()
    for step in race_navigation_nodes.keys():
        var state:Dictionary=race_navigation_nodes[step]
        var circle:Label=state["circle"]
        var detail:Label=state["detail"]
        circle.text="●" if step==next else "–" if step not in plan and step!="Background" else "✓" if plan.find(step)<plan.find(next) else "◯"
        (state["line"] as Control).modulate.a=1.0 if step in plan or step=="Background" else 0.45
        if step=="Level":
            detail.text="Level %d" % int(level_record.get("level",1))
        elif step=="Origin":
            detail.text=str(ROSTER[selection]["name"])
        elif step=="Race":
            detail.text=str(ROSTER[selection]["race"])
        elif step=="Subrace":
            detail.text="Longtooth" if shifter else str(ROSTER[selection].get("subrace","Forest Gnome"))
        elif step=="Class":
            detail.text=_class_id()
        elif step=="Cantrips":
            detail.text=("Nothing new" if mode=="levelup" else "None at level 1") if step not in plan else "%d chosen" % chosen_wizard_cantrips.size()
        elif step=="Spells":
            detail.text=("Nothing new" if mode=="levelup" else "None at level 1") if step not in plan else "%d prepared" % chosen_prepared.size()
        elif step=="Features":
            detail.text="Class and race"
        elif step=="Background":
            detail.text="Hermit • 5 GP" if str(ROSTER[selection]["id"]) in ["unknown_gnome","unknown_shifter"] else str(_roster_defaults().get_value("origin","background","")).replace("Unselected","None")
        elif step=="Abilities":
            detail.text="Adjustable default scores" if shifter else "27-point buy" if str(ROSTER[selection]["id"])=="unknown_gnome" else "Adjustable scores"
        else:
            detail.text="Not configured"
func _refresh_race_data()->void:
    var entry:Dictionary=ROSTER[selection]
    var race:String=str(entry["race"])
    var data:Dictionary=_base_race_profile("Elf" if race=="Sea Elf" else race)
    race_center_name.text=race
    (race_field_values["stage_heading"] as Label).text="Race"
    (race_field_values["feature_heading"] as Label).text="Race Features"
    (race_field_values["title"] as Label).text=race
    (race_field_values["summary_subtitle"] as Label).text="Race"
    (race_field_values["description"] as RichTextLabel).text=_race_description(race)
    if current_step=="Race":
        var feature_names:Array=["Movement Speed"]
        for id in data.get("traits",[]):
            feature_names.append(_titleize_trait(str(id)))
        _fill_reference_grid(race_feature_list,race_feature_cards,feature_names,true,panel_for_race())
    # Summary has no cantrip-selection counter (see information tabs).
    if race=="Gnome":
        _refresh_gnome_proficiencies()
    else:
        (race_field_values["proficiencies"] as RichTextLabel).text="Not configured"
    if str(entry["id"])=="unknown_shifter":
        _refresh_shifter_proficiencies()
    _refresh_ability_summary()
    if mode=="levelup":
        (race_field_values["title"] as Label).text=str(ROSTER[selection]["name"])
        (race_field_values["health"] as Label).text=str(game.player_max_hp)

func _create_character_summary(rc:VBoxContainer)->void:
    var subtitle:=_label("Race",19,GOLD)
    subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    subtitle.name="CharacterSummarySubtitle"
    race_field_values["summary_subtitle"]=subtitle
    rc.add_child(subtitle)
    rc.add_child(HSeparator.new())
    var abilities:=GridContainer.new()
    abilities.name="AbilityScoreGrid"
    abilities.columns=6
    abilities.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    abilities.add_theme_constant_override("h_separation",2)
    rc.add_child(abilities)
    for stat_name in RACIAL_RULES.ABILITIES:
        var cell:=VBoxContainer.new()
        cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        cell.custom_minimum_size.x=36
        var key:=_label(str(stat_name),15,WHITE)
        key.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        cell.add_child(key)
        var value:=_label("??",22,WHITE)
        value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        value.name="Ability_"+str(stat_name)
        cell.add_child(value)
        abilities.add_child(cell)
        race_field_values["ability_"+str(stat_name)]=value
    var badge_row:=HBoxContainer.new()
    badge_row.alignment=BoxContainer.ALIGNMENT_CENTER
    badge_row.add_theme_constant_override("separation",27)
    rc.add_child(badge_row)
    for badge_type in ["attack","health"]:
        var badge:=PanelContainer.new()
        var style:=_frame()
        style.bg_color=Color("#090a0b")
        style.set_corner_radius_all(10)
        style.border_color=GOLD
        badge.add_theme_stylebox_override("panel",style)
        badge.custom_minimum_size=Vector2(46,40)
        badge_row.add_child(badge)
        var content:=VBoxContainer.new()
        badge.add_child(content)
        var symbol:=_label("⚔" if badge_type=="attack" else "♥",15,GOLD)
        symbol.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        content.add_child(symbol)
        var val:=_label("??",15,WHITE)
        val.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        content.add_child(val)
        race_field_values[badge_type]=val
    var identity:=_label("Forest Gnome  •  Wizard  •  Hermit",16,GOLD)
    identity.name="EstablishedCharacterIdentity"
    identity.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    identity.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    rc.add_child(identity)
    race_field_values["identity"]=identity
    var cantrip_heading:=_label("Cantrips",20,WHITE)
    cantrip_heading.visible=false
    rc.add_child(cantrip_heading)
    var cantrip_rule:=HSeparator.new()
    cantrip_rule.visible=false
    rc.add_child(cantrip_rule)
    var cantrip_label:=_label("",17,GOLD)
    cantrip_label.name="CantripsValue"
    cantrip_label.visible=false
    rc.add_child(cantrip_label)
    race_field_values["cantrips"]=cantrip_label
    var selected_heading:=_label("Selected Magic",20,WHITE)
    selected_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    selected_heading.name="SelectedMagicHeading"
    race_field_values["selected_heading"]=selected_heading
    rc.add_child(selected_heading)
    var selected_rule:=HSeparator.new()
    selected_rule.name="SelectedMagicSeparator"
    race_field_values["selected_rule"]=selected_rule
    rc.add_child(selected_rule)
    summary_chosen=RichTextLabel.new()
    summary_chosen.name="SelectedMagicSummary"
    summary_chosen.bbcode_enabled=true
    summary_chosen.scroll_active=true
    summary_chosen.custom_minimum_size.y=95
    summary_chosen.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
    summary_chosen.add_theme_font_override("normal_font",FONT)
    summary_chosen.add_theme_font_size_override("normal_font_size",16)
    summary_chosen.add_theme_color_override("default_color",WHITE)
    rc.add_child(summary_chosen)
    var proficiency_heading:=_label("Proficiencies",20,WHITE)
    proficiency_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    rc.add_child(proficiency_heading)
    rc.add_child(HSeparator.new())
    var professions:=RichTextLabel.new()
    professions.name="ProficiencyGroups"
    professions.bbcode_enabled=true
    professions.scroll_active=false
    professions.custom_minimum_size.y=82
    professions.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
    professions.add_theme_font_override("normal_font",FONT)
    professions.add_theme_font_size_override("normal_font_size",16)
    professions.add_theme_color_override("default_color",WHITE)
    rc.add_child(professions)
    race_field_values["proficiencies"]=professions
    var inventory_heading:=_label("Starting Equipment",20,WHITE)
    inventory_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    rc.add_child(inventory_heading)
    rc.add_child(HSeparator.new())
    var equipment:=_label("5 GP" if str(ROSTER[selection]["id"])=="unknown_gnome" else "??",18,GOLD)
    equipment.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    equipment.name="StartingEquipmentGold"
    equipment.add_theme_font_size_override("font_size",14)
    equipment.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    race_field_values["starting_equipment"]=equipment
    rc.add_child(equipment)
    # Base racial information stays available to inspect without fabricating character stats.


func _install_gnome_sitting_library(figure:Node3D)->Dictionary:
    var target:Skeleton3D=figure.find_child("Skeleton3D",true,false) as Skeleton3D
    var source:Skeleton3D=gnome_sitting_reference.find_child("Skeleton3D",true,false) as Skeleton3D
    var player:AnimationPlayer=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
    var source_player:AnimationPlayer=gnome_sitting_reference.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if not target or not source or not player or not source_player:
        return {"ok":false,"reason":"source or target rig/animation player absent"}
    if target.get_bone_count()!=source.get_bone_count():
        return {"ok":false,"reason":"bone count mismatch"}
    for bone_id in target.get_bone_count():
        if target.get_bone_name(bone_id)!=source.get_bone_name(bone_id):
            return {"ok":false,"reason":"missing bone "+str(bone_id)}
        if target.get_bone_parent(bone_id)!=source.get_bone_parent(bone_id):
            return {"ok":false,"reason":"changed bone parent "+str(bone_id)}
        if not target.get_bone_rest(bone_id).is_equal_approx(source.get_bone_rest(bone_id)):
            return {"ok":false,"reason":"changed bone rest "+str(bone_id)}
    var library:=AnimationLibrary.new()
    var mapped:Dictionary={}
    for clip in GNOME_SITTING_CLIPS:
        if not source_player.has_animation(clip):
            return {"ok":false,"reason":"missing source clip "+clip}
        var original:Animation=source_player.get_animation(clip)
        for track in original.get_track_count():
            var bone_name:String=String(original.track_get_path(track).get_subname(0))
            if bone_name!="" and target.find_bone(bone_name)<0:
                return {"ok":false,"reason":"unmapped track "+bone_name}
            mapped[bone_name]=true
        # Identical supplied rest pose and bone hierarchy: source tracks can be duplicated intact.
        var duplicate:Animation=original.duplicate(true) as Animation
        if clip=="Sit_and_Doze_Off":
            duplicate.loop_mode=Animation.LOOP_LINEAR
        library.add_animation(clip,duplicate)
    if player.has_animation_library("gnome_sitting"):
        player.remove_animation_library("gnome_sitting")
    var err:Error=player.add_animation_library("gnome_sitting",library)
    print("GNOME_SITTING_LIBRARY_IMPORTED err=",err," names=",library.get_animation_list()," mapped=",mapped.size())
    return {"ok":err==OK,"mapped":mapped.size(),"clips":GNOME_SITTING_CLIPS.duplicate()}

func _show_subrace_preview()->void:
    var entry:Dictionary=ROSTER[selection]
    var is_gnome:bool=str(entry["id"])=="unknown_gnome"
    var is_shifter:bool=str(entry["id"])=="unknown_shifter"
    var subrace:String="Forest Gnome" if is_gnome else "Longtooth" if is_shifter else str(entry["subrace"])
    race_center_name.text=subrace
    (race_field_values["stage_heading"] as Label).text="Subrace"
    (race_field_values["feature_heading"] as Label).text="Subrace Features"
    (race_field_values["title"] as Label).text=subrace
    (race_field_values["summary_subtitle"] as Label).text="Subrace"
    var descriptions:Dictionary={
        "Forest Gnome":"Forest gnomes use natural magic to conceal themselves and communicate with small animals.",
        "Longtooth":"Longtooth Shifters rely on primal instincts and can bite while shifted.",
        "Fallen Aasimar":"Fallen Aasimar carry celestial gifts touched by darkness.",
        "Asmodeus Tiefling":"Asmodeus Tieflings inherit infernal magic and resist fire.",
        "Sea Elf":"Sea Elves are adapted to the ocean and can communicate with swimming beasts."
    }
    (race_field_values["description"] as RichTextLabel).text=str(descriptions.get(subrace,""))
    var subrace_features:Dictionary={
        "Forest Gnome":["Dexterity +1","Natural Illusionist","Speak with Small Beasts"],
        "Longtooth":["Strength +2","Intimidation","Longtooth Bite"],
        "Fallen Aasimar":["Strength +1","Celestial Resistance","Necrotic Shroud"],
        "Asmodeus Tiefling":["Infernal Legacy","Hellish Resistance"],
        "Sea Elf":["Constitution +1","Child of the Sea","Friend of the Sea"]
    }
    var features:Array=subrace_features.get(subrace,[])
    _fill_reference_grid(race_feature_list,race_feature_cards,features,true,panel_for_race())
    var nav:Dictionary=race_navigation_nodes.get("Subrace",{})
    if nav.has("detail"):
        (nav["detail"] as Label).text=subrace
    # Origin-specific ability scores remain unknown. A racial +1 DEX is not a full score.
    var cantrip:Label=race_field_values["cantrips"] as Label
    cantrip.text=str({"Forest Gnome":"Minor Illusion","Fallen Aasimar":"Light","Asmodeus Tiefling":"Thaumaturgy"}.get(subrace,"None"))

func _create_wizard_class_view()->void:
    wizard_class_view=PanelContainer.new()
    wizard_class_view.name="WizardClassPanel"
    var class_panel_style:=_frame()
    class_panel_style.bg_color=Color.BLACK
    wizard_class_view.add_theme_stylebox_override("panel",class_panel_style)
    wizard_class_view.anchor_left=0.14
    wizard_class_view.anchor_right=0.43
    wizard_class_view.anchor_top=0.08
    wizard_class_view.anchor_bottom=0.82
    race_view.add_child(wizard_class_view)
    wizard_class_view.visible=false
    var columns:=VBoxContainer.new()
    columns.add_theme_constant_override("separation",6)
    wizard_class_view.add_child(columns)
    var heading:=_label("Class",36,WHITE)
    heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    columns.add_child(heading)
    wizard_class_label=_label("Wizard",30,GOLD)
    wizard_class_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    columns.add_child(wizard_class_label)
    class_row=HBoxContainer.new()
    class_row.name="ClassChoices"
    class_row.alignment=BoxContainer.ALIGNMENT_CENTER
    class_row.add_theme_constant_override("separation",8)
    columns.add_child(class_row)
    class_description=RichTextLabel.new()
    var description:=class_description
    description.name="WizardDescription"
    description.scroll_active=false
    description.fit_content=true
    description.add_theme_font_override("normal_font",FONT)
    description.add_theme_font_size_override("normal_font_size",15)
    description.add_theme_color_override("default_color",WHITE)
    columns.add_child(description)
    var feature_heading:=_label("Class Features",23,GOLD)
    feature_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    columns.add_child(feature_heading)
    columns.add_child(HSeparator.new())
    wizard_class_features=RichTextLabel.new()
    wizard_class_features.name="WizardClassFeatures"
    wizard_class_features.fit_content=true
    wizard_class_features.scroll_active=false
    wizard_class_features.add_theme_font_override("normal_font",FONT)
    wizard_class_features.add_theme_font_size_override("normal_font_size",15)
    wizard_class_features.add_theme_color_override("default_color",WHITE)
    columns.add_child(wizard_class_features)
    style_row=HBoxContainer.new()
    style_row.name="FightingStyles"
    style_row.alignment=BoxContainer.ALIGNMENT_CENTER
    style_row.add_theme_constant_override("separation",8)
    columns.add_child(style_row)
    style_note=_label("",13,DIM)
    style_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    style_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    columns.add_child(style_note)
    var skill_title:=_label("Class Skills",23,GOLD)
    skill_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    columns.add_child(skill_title)
    columns.add_child(HSeparator.new())
    wizard_skill_summary=_label("",15,WHITE)
    wizard_skill_summary.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    wizard_skill_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    columns.add_child(wizard_skill_summary)
    class_skill_note=_label("",13,DIM)
    class_skill_note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    class_skill_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    columns.add_child(class_skill_note)
func _choice_button(text:String,picked:bool,open:bool)->Button:
    var button:=_button(text)
    button.custom_minimum_size=Vector2(120,34)
    button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size",15)
    button.add_theme_stylebox_override("normal",_cantrip_tile_style(picked))
    button.disabled=not open
    return button

func _fill_choice_rows()->void:
    for row in [class_row,style_row]:
        for child in row.get_children():
            row.remove_child(child)
            child.queue_free()
    var id:=str(ROSTER[selection]["id"])
    for class_id in ORIGIN_WEAPONS.CLASSES[id]:
        var button:=_choice_button(str(class_id) if class_id!="" else "Coming soon",class_id==_class_id(),class_id!="")
        button.name="Class_"+(str(class_id) if class_id!="" else "Later")
        if class_id!="":button.pressed.connect(_choose_class.bind(str(class_id)))
        class_row.add_child(button)
    var fighter:=_class_id()=="Fighter"
    style_row.visible=fighter
    style_note.visible=fighter
    if not fighter:return
    for style in CATALOG_STYLES:
        var button:=_choice_button(str(style),style==fighting_style,true)
        button.name="Style_"+str(style).replace(" ","_")
        button.pressed.connect(func():
            fighting_style=str(style)
            _fill_choice_rows())
        style_row.add_child(button)
    style_note.text=str(CATALOG_STYLES[fighting_style])

func _choose_class(class_id:String)->void:
    if class_id==class_choice or not ORIGIN_WEAPONS.class_open(str(ROSTER[selection]["id"]),class_id):return
    class_choice=class_id
    chosen_wizard_cantrips.clear()
    chosen_wizard_spells.clear()
    chosen_prepared.clear()
    _show_step("Class")

func _show_wizard_class()->void:
    var origin:Dictionary=ROSTER[selection]
    _fill_choice_rows()
    var is_gnome:bool=str(origin["id"])=="unknown_gnome"
    class_skill_note.text="Skills and weapon type belong to %s\nWeapon type: %s" % [str(origin["name"]),ORIGIN_WEAPONS.weapon_type(str(origin["id"]))]
    if str(ROSTER[selection]["id"])=="unknown_shifter":
        wizard_class_view.visible=true
        wizard_class_label.text=_class_id()
        if _class_id()=="Fighter":
            class_description.text="Fighters master combat itself: tougher than a Monk, trained in every armor, and ready to push past their limits."
            wizard_class_features.text="Hit Die: d10\nSaves: Strength, Constitution\nSecond Wind: heal 1d10 + level as a bonus action\nTamed The Beast Within\nFighting Style: choose one"
            wizard_skill_summary.text="Insight  •  Religion"
            (race_field_values["title"] as Label).text="Fighter"
            (race_field_values["summary_subtitle"] as Label).text="Class"
            _refresh_shifter_proficiencies()
            _refresh_ability_summary()
            return
        class_description.text="Monks hone body and mind through disciplined training, fighting with unarmed strikes or monk weapons."
        wizard_class_features.text="Hit Die: d8\nSaves: Strength, Dexterity\nUnarmored Defense: 10 + DEX + WIS\nMartial Arts: 1d4 bludgeoning, bonus strike\nTamed The Beast Within"
        wizard_skill_summary.text="Insight  •  Religion"
        (race_field_values["title"] as Label).text="Monk"
        (race_field_values["summary_subtitle"] as Label).text="Class"
        _refresh_shifter_proficiencies()
        return
    if not is_gnome:
        var class_id:=str(origin.get("class",""))
        var descriptions:Dictionary={
            "Rogue":["Rogues rely on skill, stealth and precision to exploit openings.","Hit Die: d8\nSaves: Dexterity, Intelligence\nExpertise, Sneak Attack, Thieves' Cant","Stealth, Acrobatics, Investigation, Insight"],
            "Paladin":["Paladins combine martial training with a sacred calling.","Hit Die: d10\nSaves: Wisdom, Charisma\nDivine Sense, Lay on Hands","Athletics, Intimidation"],
            "Cleric":["Light Domain clerics wield divine magic that protects allies and drives back darkness.","Hit Die: d8\nSaves: Wisdom, Charisma\nSpellcasting, Light, Warding Flare","Medicine, Religion"],
            "Artificer":["Artificers channel invention and arcane knowledge through their tools.","Hit Die: d8\nSaves: Constitution, Intelligence\nMagical Tinkering, Intelligence Spellcasting","Arcana, Investigation"],
        }
        var details:Array=descriptions[class_id]
        wizard_class_view.visible=true
        wizard_class_label.text=class_id
        class_description.text=str(details[0])
        wizard_class_features.text=str(details[1])
        wizard_skill_summary.text=str(details[2])
        (race_field_values["title"] as Label).text=class_id
        (race_field_values["summary_subtitle"] as Label).text="Class"
        return
    var allowed:Array=CHARACTER_PROFILE.CLASS_SKILLS.get("Wizard",[])
    var valid:bool=GNOME_CLASS_SKILLS.size()==2 and GNOME_CLASS_SKILLS[0]!=GNOME_CLASS_SKILLS[1]
    for skill in GNOME_CLASS_SKILLS:
        valid=valid and skill in allowed
    if not valid:
        push_error("Wizard class skills do not match source catalog")
        action_button.disabled=true
        return
    wizard_class_view.visible=true
    wizard_class_label.text="Wizard"
    class_description.text="Wizards study arcane magic through research and practice, filling a spellbook and preparing a few spells from it."
    wizard_class_features.text="Hit Die: d6\nSaves: Intelligence, Wisdom\nSpellcasting: Intelligence\nArcane Recovery: restores magic after a short rest"
    wizard_skill_summary.text="Arcana  •  Investigation"
    (race_field_values["title"] as Label).text="Wizard"
    (race_field_values["summary_subtitle"] as Label).text="Class"
    _refresh_gnome_proficiencies()
    _refresh_chosen_summary()
func _show_pending_spell_step(step:String)->void:
    wizard_class_view.visible=false
    (race_field_values["stage_heading"] as Label).text=step
    (race_field_values["feature_heading"] as Label).text="Next step pending"
    (race_field_values["description"] as RichTextLabel).text="Background selection has not been built yet. Your Wizard cantrip and spell choices are kept in this local preview."
    race_center_name.text=step
    (race_field_values["title"] as Label).text="Wizard"
    (race_field_values["summary_subtitle"] as Label).text=step
    _refresh_gnome_proficiencies()
    _refresh_chosen_summary()

func _create_cantrip_selection_view()->void:
    cantrip_view=PanelContainer.new()
    cantrip_view.name="CantripSelectionPanel"
    var style:=_frame()
    style.bg_color=Color(0.025,0.032,0.039,0.94)
    cantrip_view.add_theme_stylebox_override("panel",style)
    cantrip_view.anchor_left=0.14
    cantrip_view.anchor_right=0.50
    cantrip_view.clip_contents=true
    cantrip_view.anchor_top=0.09
    cantrip_view.anchor_bottom=0.09
    cantrip_view.offset_bottom=0.0
    cantrip_view.grow_vertical=Control.GROW_DIRECTION_END
    race_view.add_child(cantrip_view)
    cantrip_view.visible=false
    var column:=VBoxContainer.new()
    column.add_theme_constant_override("separation",5)
    cantrip_view.add_child(column)
    var heading:=_label("Cantrips",24,WHITE)
    heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(heading)
    cantrip_selection_count=_label("",14,GOLD)
    cantrip_selection_count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(cantrip_selection_count)
    column.add_child(HSeparator.new())
    var scroll:=ScrollContainer.new()
    scroll.name="CantripScroll"
    scroll.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
    scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    column.add_child(scroll)
    cantrip_grid=GridContainer.new()
    cantrip_grid.name="CantripGrid"
    cantrip_grid.columns=10
    cantrip_grid.add_theme_constant_override("h_separation",5)
    cantrip_grid.add_theme_constant_override("v_separation",9)
    scroll.add_child(cantrip_grid)
    _attach_reference_caption(column,scroll,cantrip_grid)
    _add_fill_button(column)
func _cantrip_tile_style(selected:bool)->StyleBoxFlat:
    var panel:=_frame()
    panel.bg_color=Color("#273B43") if selected else Color("#101519")
    panel.border_color=Color("#F2D391") if selected else GOLD
    panel.set_border_width_all(3 if selected else 2)
    panel.set_corner_radius_all(9)
    panel.content_margin_left=3
    panel.content_margin_right=3
    panel.content_margin_top=3
    panel.content_margin_bottom=3
    return panel
func _show_spell_information(name:String)->void:
    var info:Dictionary=COMBAT_CATALOG.spell_row(name)
    if info.is_empty():return
    var fields:Dictionary={}
    for key in ["Mana Cost","Range/Area","Cost","School","Counter","Damage"]:
        var value:=str(info.get(key,"—"))
        if value!="—":fields[key]=value
    var description:=str(info.get("description",""))
    if not bool(info.get("implemented",false)):description+="\nGameplay effect pending."
    _show_inline_reference(cantrip_view if current_step=="Cantrips" else spell_view,
        name,description,SPELL_ICONS.texture_for(name),fields)

func _show_inline_reference(page:PanelContainer,title:String,description:String,art:Texture2D,fields:Dictionary={}) -> void:
    var details:=page.find_child("ReferenceDetails",true,false) as PanelContainer
    if details==null:return
    for child in details.get_children():
        details.remove_child(child)
        child.queue_free()
    var content:=VBoxContainer.new()
    content.add_theme_constant_override("separation",6)
    details.add_child(content)
    var header:=HBoxContainer.new()
    header.add_theme_constant_override("separation",8)
    content.add_child(header)
    if art!=null:
        var icon:=TextureRect.new()
        icon.custom_minimum_size=Vector2(38,38)
        icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icon.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
        icon.texture=art
        header.add_child(icon)
    var text_column:=VBoxContainer.new()
    text_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    header.add_child(text_column)
    text_column.add_child(_label(title,18,WHITE))
    var body:=_label(description,14,DIM)
    body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    text_column.add_child(body)
    if not fields.is_empty():
        var stats:=HFlowContainer.new()
        stats.add_theme_constant_override("h_separation",4)
        stats.add_theme_constant_override("v_separation",4)
        content.add_child(stats)
        for field in fields:
            var cell:=PanelContainer.new()
            var style:=_cantrip_tile_style(false)
            style.set_border_width_all(1)
            style.border_color=Color("#6d5946")
            style.content_margin_left=6
            style.content_margin_right=6
            style.content_margin_top=3
            style.content_margin_bottom=3
            cell.add_theme_stylebox_override("panel",style)
            cell.custom_minimum_size.x=62
            stats.add_child(cell)
            var pair:=VBoxContainer.new()
            pair.add_theme_constant_override("separation",1)
            cell.add_child(pair)
            for label in [_label(str(field),11,DIM),_label(str(fields[field]),13,WHITE)]:
                label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
                pair.add_child(label)
    details.show()
    _fit_reference_panel.call_deferred(page)

func _toggle_wizard_cantrip(name:String)->void:
    if current_step=="Cantrips":_toggle_pick(name)

func _selected_origin_profile()->Dictionary:
    if mode=="levelup":return level_record.duplicate()
    var entry:Dictionary=ROSTER[selection]
    if entry.has("class"):
        var configuration:=_roster_defaults()
        return {"class":entry["class"],"race":configuration.get_value("origin","race",""),
            "subrace":entry["subrace"],"subclass":entry["subclass"],"origin_id":entry["id"],"level":1}
    var gnome:=str(entry["id"])=="unknown_gnome"
    return {"class":_class_id(),"race":entry["race"],
        "subrace":"Forest Gnome" if gnome else "Longtooth","origin_id":entry["id"],"level":1}

func _is_origin_cantrip(name:String)->bool:
    return bool(LEVEL_ONE_SPELLS.detail(name).get("cantrip",false)) or name in ["Minor Illusion"]

const REFERENCE_TILE:=Vector2(36,36)

func _attach_reference_caption(column:VBoxContainer,scroll:ScrollContainer,grid:GridContainer)->void:
    var caption:=_label("Hover or focus an icon for its name.",13,DIM)
    caption.name="ReferenceCaption"
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    caption.custom_minimum_size.y=20
    column.add_child(caption)
    var details:=PanelContainer.new()
    details.name="ReferenceDetails"
    var style:=_frame()
    style.bg_color=Color(0.012,0.016,0.022,0.88)
    style.border_color=Color("#76624e")
    style.set_border_width_all(1)
    style.content_margin_left=8
    style.content_margin_right=8
    style.content_margin_top=7
    style.content_margin_bottom=7
    details.add_theme_stylebox_override("panel",style)
    column.add_child(details)
    var page:=column.get_parent() as PanelContainer
    column.minimum_size_changed.connect(_fit_reference_panel.bind(page),CONNECT_DEFERRED)
    details.hide()
    scroll.resized.connect(func():
        var columns:=clampi(floori((scroll.size.x-12.0)/41.0),1,10)
        if columns==grid.columns:return
        grid.columns=columns
        if grid.get_child_count()>0:
            scroll.custom_minimum_size.y=45.0*mini(3,ceili(float(grid.get_child_count())/float(columns))))

func _fit_reference_panel(page:PanelContainer)->void:
    if is_instance_valid(page):
        page.size.y=page.get_combined_minimum_size().y

func panel_for_race()->PanelContainer:
    return (race_feature_list.get_parent().get_parent() as VBoxContainer).get_parent() as PanelContainer

func _fill_reference_grid(grid:GridContainer,cards:Dictionary,names:Array,features:bool=false,feature_page:PanelContainer=null)->void:
    for child in grid.get_children():
        grid.remove_child(child)
        child.queue_free()
    cards.clear()
    var column:=grid.get_parent().get_parent() as VBoxContainer
    var caption:=column.get_node("ReferenceCaption") as Label
    var details:=column.get_node("ReferenceDetails") as PanelContainer
    var viewport:=grid.get_parent() as ScrollContainer
    viewport.custom_minimum_size.y=0.0 if names.is_empty() else 45.0*mini(3,ceili(float(names.size())/float(grid.columns)))
    viewport.visible=not names.is_empty()
    details.hide()
    var page:=column.get_parent() as PanelContainer
    caption.text="Hover or focus an icon for its name." if not names.is_empty() else ""
    for value in names:
        var name:=str(value)
        var button:=Button.new()
        button.name=("Feature_" if features else "Spell_")+name.replace(" ","_")
        button.custom_minimum_size=REFERENCE_TILE
        button.tooltip_text=name+" • click for details"
        var normal:=_cantrip_tile_style(false)
        normal.set_border_width_all(1)
        normal.border_color=Color("#6d5946")
        var hover:=_cantrip_tile_style(true)
        hover.set_border_width_all(1)
        button.add_theme_stylebox_override("normal",normal)
        button.add_theme_stylebox_override("hover",hover)
        grid.add_child(button)
        var icon:=TextureRect.new()
        icon.name="SpellIcon"
        icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        icon.offset_left=3
        icon.offset_top=3
        icon.offset_right=-3
        icon.offset_bottom=-3
        icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
        icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icon.texture=_feature_icon(name) if features else SPELL_ICONS.texture_for(name)
        if icon.texture==null and features:
            icon.texture=load("res://assets/action_icons/divine.svg")
        button.add_child(icon)
        button.mouse_entered.connect(func():caption.text=name)
        button.focus_entered.connect(func():caption.text=name)
        if features:button.pressed.connect(_show_origin_feature.bind(name,feature_page))
        else:button.pressed.connect(_toggle_pick.bind(name))
        cards[name]=button
    _fit_reference_panel.call_deferred(page)

const ORIGIN_FEATURES={
    "Wizard":["Spellcasting","Arcane Recovery","Mindcrystal Staff"],
    "Monk":["Martial Arts","Unarmored Defense","Shifting","Longtooth Bite"],
    "Fighter":["Fighting Style","Second Wind","Shifting","Longtooth Bite"],
    "Cleric":["Spellcasting","Warding Flare","Infernal Legacy"],
    "Paladin":["Divine Sense","Lay on Hands","Healing Hands","Light Bearer"],
    "Rogue":["Expertise","Sneak Attack","Thieves' Cant"],
    "Artificer":["Spellcasting","Magical Tinkering"]
}
const FEATURE_INFO={
    "Arcane Recovery":"Recover magical power after an eligible short rest.",
    "Martial Arts":"Use Dexterity for eligible monk weapons and unarmed strikes, and follow up with a bonus strike.",
    "Unarmored Defense":"Add Dexterity and Wisdom to Armor Class while unarmored and without a shield.",
    "Fighting Style":"A style of fighting you chose for this character.",
    "Second Wind":"Once per rest, heal 1d10 + your level as a bonus action.",
    "Shifting":"Take on a bestial form and gain temporary hit points.",
    "Longtooth Bite":"Use a bonus action to bite while shifted.",
    "Warding Flare":"Use your reaction to impose disadvantage before an eligible attack.",
    "Divine Sense":"Sense nearby celestial, fiendish and undead creatures through the end of the next combat cycle.",
    "Lay on Hands":"Spend points from a healing pool to restore hit points or neutralize poison.",
    "Healing Hands":"Restore hit points equal to your level once per long rest.",
    "Light Bearer":"You know the Light cantrip.",
    "Expertise":"Apply double proficiency to the eligible checks covered by your expertise.",
    "Sneak Attack":"Deal extra damage on an eligible finesse or ranged weapon hit.",
    "Thieves' Cant":"Recognize a secret vocabulary and signs used by rogues.",
    "Magical Tinkering":"Give an equipped item a persistent light with bright and dim ranges.",
    "Mindcrystal Staff":"The Forest Gnome's original quarterstaff.",
    "Spellcasting":"You choose which cantrips and spells you know. Your race and subclass add some for free.",
    "Fey Ancestry":"Advantage on saving throws against being charmed. Magic cannot put you to sleep.",
    "Trance":"You rest by entering a deep meditation.",
    "Keen Senses":"You have proficiency in Perception.",
    "Child of the Sea":"You can breathe air and water and have a swimming speed of 30 feet.",
    "Friend of the Sea":"You can communicate simple ideas to beasts that have a swimming speed.",
    "Natural Illusionist":"You know the Minor Illusion cantrip.",
    "Speak with Small Beasts":"You can communicate simple ideas to Small or smaller beasts.",
    "Strength +1":"Your Strength score increases by 1.",
    "Strength +2":"Your Strength score increases by 2.",
    "Dexterity +1":"Your Dexterity score increases by 1.",
    "Constitution +1":"Your Constitution score increases by 1.",
    "Celestial Resistance":"You have resistance to necrotic and radiant damage.",
    "Necrotic Shroud":"From level 3, once per long rest: creatures within 10 feet may flee in fear, and for a minute one hit each round deals extra necrotic damage equal to your level.",
    "Hellish Resistance":"You have resistance to fire damage.",
    "Infernal Legacy":"You know the Thaumaturgy cantrip. From level 3 you can cast Hellish Rebuke once per long rest.",
    "Intimidation":"You have proficiency in Intimidation."
}

func _feature_icon(name:String)->Texture2D:
    match name:
        "Natural Illusionist":return SPELL_ICONS.texture_for("Minor Illusion")
        "Infernal Legacy":return SPELL_ICONS.texture_for("Thaumaturgy")
        "Child of the Sea":return SPELL_ICONS.texture_for("Create or Destroy Water")
        "Speak with Small Beasts":return load("res://assets/origin_preview_local/racial_icons/small_beasts.svg")
        "Friend of the Sea":return load("res://assets/origin_preview_local/racial_icons/friend_of_the_sea.svg")
        "Necrotic Shroud":return load("res://assets/action_icons/necrotic.svg")
        "Intimidation":return load("res://assets/action_icons/psychic.svg")
        "Strength +1","Strength +2","Dexterity +1","Constitution +1":return load("res://assets/action_icons/martial.svg")
    var colored:=ACTION_ART.texture_for(name)
    if colored!=null:return colored
    var path:="res://assets/origin_preview_local/racial_icons/"+name.to_lower().replace(" ","_")+".svg"
    return load(path) as Texture2D if ResourceLoader.exists(path) else null

func _show_origin_feature(name:String,page:PanelContainer=null)->void:
    var description:=str(FEATURE_INFO.get(name,_trait_description(name.to_lower().replace(" ","_"))))
    if name=="Fighting Style":description=fighting_style+": "+str(CATALOG_STYLES[fighting_style])
    if name=="Movement Speed":
        var origin:=_selected_origin_profile()
        var racial:=RACIAL_RULES.profile(origin["race"],origin["subrace"])
        description="Base walking speed: %d feet." % int(racial.get("speed_ft",30))
    _show_inline_reference(page if page!=null else spell_view,name,description,_feature_icon(name))

func _refresh_cantrip_selection()->void:
    var profile:=_selected_origin_profile()
    _trim_picks()
    _fill_reference_grid(cantrip_grid,cantrip_card_buttons,_free_spells()+_pick_pool())
    (race_field_values["title"] as Label).text=str(profile["class"])
    (race_field_values["summary_subtitle"] as Label).text="Cantrips"
    _refresh_picks()

func _create_spell_selection_view()->void:
    spell_view=PanelContainer.new()
    spell_view.name="WizardSpellsSelectionPanel"
    var frame:=_frame()
    frame.bg_color=Color(0.025,0.032,0.039,0.94)
    spell_view.add_theme_stylebox_override("panel",frame)
    spell_view.anchor_left=0.14
    spell_view.anchor_right=0.50
    spell_view.anchor_top=0.09
    spell_view.anchor_bottom=0.09
    spell_view.offset_bottom=0.0
    spell_view.grow_vertical=Control.GROW_DIRECTION_END
    spell_view.clip_contents=true
    race_view.add_child(spell_view)
    spell_view.visible=false
    var column:=VBoxContainer.new()
    column.add_theme_constant_override("separation",5)
    spell_view.add_child(column)
    var heading:=_label("Spells",24,WHITE)
    heading.name="ReferencePageTitle"
    heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(heading)
    spell_selection_count=_label("",14,GOLD)
    spell_selection_count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(spell_selection_count)
    var note:=_label("Click a spell to read about it.",15,DIM)
    note.name="ReferencePageNote"
    note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    note.hide()
    column.add_child(note)
    column.add_child(HSeparator.new())
    var scroll:=ScrollContainer.new()
    scroll.name="SpellScroll"
    scroll.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
    scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    column.add_child(scroll)
    spell_grid=GridContainer.new()
    spell_grid.name="SpellGrid"
    spell_grid.columns=10
    spell_grid.add_theme_constant_override("h_separation",5)
    spell_grid.add_theme_constant_override("v_separation",9)
    scroll.add_child(spell_grid)
    _attach_reference_caption(column,scroll,spell_grid)
    _add_fill_button(column)
func _toggle_wizard_spell(name:String)->void:
    if current_step=="Spells":_toggle_pick(name)

func _refresh_spell_selection()->void:
    var profile:=_selected_origin_profile()
    var features:=current_step=="Features"
    var names:Array=[]
    if features:
        names=ORIGIN_FEATURES.get(profile["class"],[]).duplicate()
        var racial:=RACIAL_RULES.profile(profile["race"],profile["subrace"])
        for trait_id in racial.get("traits",[]):
            var label:=_titleize_trait(str(trait_id))
            if label not in names:names.append(label)
    else:
        _trim_picks()
        names=_free_spells()+_pick_pool()
    _fill_reference_grid(spell_grid,spell_card_buttons,names,features)
    (spell_view.find_child("ReferencePageTitle",true,false) as Label).text=current_step if features else str({"book":"Spellbook","known":"Spells Known"}.get(spell_phase,"Prepared Spells"))
    (spell_view.find_child("FillPicks",true,false) as Button).visible=not features
    (spell_view.find_child("ReferencePageNote",true,false) as Label).text="Click a feature to read about it." if features else "Click a spell to read about it."
    spell_selection_count.text="Class and racial abilities"
    (race_field_values["title"] as Label).text=str(profile["class"])
    (race_field_values["summary_subtitle"] as Label).text=current_step
    action_button.text=_next_text("Features")
    action_button.disabled=false
    if not features:_refresh_picks()

func _refresh_chosen_summary()->void:
    if is_instance_valid(summary_chosen):summary_chosen.text=""

func _go_back()->void:
    if current_step=="Spells" and _phases().find(spell_phase)>0:
        spell_phase=str(_phases()[_phases().find(spell_phase)-1])
        _show_step("Spells")
        return
    var steps:=_steps()
    var at:=steps.find(current_step)
    if at>0:_show_step(steps[at-1])

func _refresh_shifter_proficiencies()->void:
    (race_field_values["proficiencies"] as RichTextLabel).text=("Weapons - Simple and martial weapons\nArmour - All armour, shields" if _class_id()=="Fighter" else "Weapons - Simple weapons, shortswords\nArmour - None")+"\nSkills - Insight, Religion, Intimidation, Medicine, Survival\nTools - Woodcarver's Tools, Herbalism Kit\nLanguages - Common, Sylvan"
    (race_field_values["starting_equipment"] as Label).text="No equipment  •  5 GP"

func _refresh_gnome_proficiencies()->void:
    (race_field_values["proficiencies"] as RichTextLabel).text="Weapons - Daggers, darts, slings, quarterstaffs, light crossbows\nArmour - None\nSkills - Arcana, Investigation, Medicine, Religion\nTools - Herbalism Kit\nLanguages - Common, Gnomish, Elvish"
    if race_field_values.has("starting_equipment"):
        (race_field_values["starting_equipment"] as Label).text="5 GP"

func _points_spent()->int:
    var result:=0
    for score in ability_scores:
        result+=int(POINT_COSTS.get(score,99))
    return result
func _points_remaining()->int:
    return 27-_points_spent()
func _racial_bonus(stat:int)->int:
    if ROSTER[selection].has("class"):
        var profile:=_roster_defaults()
        var rules:=RACIAL_RULES.profile(str(profile.get_value("origin","race","")),str(profile.get_value("origin","subrace","")))
        return int(rules.get("bonus",{}).get(ABILITIES[stat],0))
    if str(ROSTER[selection]["id"])=="unknown_shifter":return 1 if stat==0 else 2 if stat==1 else 0
    return 2 if stat==3 else (1 if stat==1 else 0)
func _final_ability(stat:int)->int:
    return ability_scores[stat]+_racial_bonus(stat)
func _ability_modifier(score:int)->int:
    return floori((score-10)/2.0)
func _refresh_ability_summary()->void:
    if ROSTER[selection].has("class"):
        var defaults:=_roster_defaults()
        var class_id:=str(ROSTER[selection]["class"])
        var background:=str(defaults.get_value("origin","background",""))
        (race_field_values["identity"] as Label).text=" • ".join([str(ROSTER[selection]["subrace"]),class_id]+([background] if background not in ["","Unselected"] else []))
        for i in ABILITIES.size():
            (race_field_values["ability_"+ABILITIES[i]] as Label).text=str(_final_ability(i))
        (race_field_values["attack"] as Label).text="%+d" % (2+_ability_modifier(_final_ability(0)))
        (race_field_values["health"] as Label).text=str(preload("res://rest_rules.gd").hit_die(class_id)+_ability_modifier(_final_ability(2)))
        if mode=="levelup":(race_field_values["health"] as Label).text=str(game.player_max_hp)
        var skills:Array=defaults.get_value("origin","class_skills",[])
        (race_field_values["proficiencies"] as RichTextLabel).text=", ".join(skills)
        (race_field_values["starting_equipment"] as Label).text=", ".join(_roster_equipment(defaults).keys().map(func(id):return str(id).replace("_"," ").capitalize()))
        return
    var shifter:=str(ROSTER[selection]["id"])=="unknown_shifter"
    for i in ABILITIES.size():
        (race_field_values["ability_"+ABILITIES[i]] as Label).text=str(_final_ability(i))
    (race_field_values["attack"] as Label).text="+%d" % (2+(_ability_modifier(_final_ability(0)) if _class_id()=="Fighter" else maxi(_ability_modifier(_final_ability(0)),_ability_modifier(_final_ability(1))))) if shifter else "+%d" % (2+_ability_modifier(_final_ability(3)))
    (race_field_values["health"] as Label).text=str((10 if _class_id()=="Fighter" else 8 if shifter else 6)+_ability_modifier(_final_ability(2)))
    if mode=="levelup":(race_field_values["health"] as Label).text=str(game.player_max_hp)
    if not shifter:(race_field_values["identity"] as Label).text="Forest Gnome • Wizard • Hermit"
    if shifter:
        (race_field_values["identity"] as Label).text="Longtooth Shifter • %s • Hermit" % _class_id()
        (race_field_values["cantrips"] as Label).text="None"
func _create_background_view()->void:
    background_view=PanelContainer.new()
    background_view.name="HermitBackgroundPanel"
    background_view.add_theme_stylebox_override("panel",_frame())
    background_view.anchor_left=0.14
    background_view.anchor_right=0.43
    background_view.anchor_top=0.08
    background_view.anchor_bottom=0.82
    race_view.add_child(background_view)
    background_view.visible=false
    var col:=VBoxContainer.new()
    col.add_theme_constant_override("separation",16)
    background_view.add_child(col)
    var heading:=_label("Background",35)
    heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(heading)
    var name:=_label("Hermit",30,GOLD)
    name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(name)
    var desc:=_label("A life of quiet isolation and study has revealed a secret or discovery of lasting importance.",20)
    desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    col.add_child(desc)
    col.add_child(HSeparator.new())
    for line in (["Starting Gold   5 GP","Skills   Insight, Religion, Intimidation, Medicine, Survival","Tools   Woodcarver's Tools, Herbalism Kit","Language   Common, Sylvan","Feature   Discovery / Tamed The Beast Within"] if str(ROSTER[selection]["id"])=="unknown_shifter" else ["Starting Gold   5 GP","Skills   Medicine, Religion","Tool   Herbalism Kit","Language   Elvish","Feature   Discovery"]):
        var l:=_label(line,20,GOLD if line.begins_with("Starting") else WHITE)
        l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        col.add_child(l)
    var note:=_label("No physical starting items. Custom utility items may be added later.",15,DIM)
    note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    col.add_child(note)
func _show_background()->void:
    if str(ROSTER[selection]["id"])=="unknown_shifter":_refresh_shifter_proficiencies()
    else:_refresh_gnome_proficiencies()
    (race_field_values["title"] as Label).text="Hermit"
    (race_field_values["summary_subtitle"] as Label).text="Background"
    if str(ROSTER[selection]["id"])=="unknown_gnome":_refresh_chosen_summary()
    action_button.text=_next_text("Background")
    action_button.disabled=false
func _create_abilities_view()->void:
    abilities_view=PanelContainer.new()
    abilities_view.name="WizardAbilityPointBuyPanel"
    abilities_view.add_theme_stylebox_override("panel",_frame())
    abilities_view.anchor_left=0.14
    abilities_view.anchor_right=0.43
    abilities_view.anchor_top=0.08
    abilities_view.anchor_bottom=0.82
    race_view.add_child(abilities_view)
    abilities_view.visible=false
    var col:=VBoxContainer.new()
    col.add_theme_constant_override("separation",4)
    abilities_view.add_child(col)
    var heading:=_label("Ability Scores",29)
    heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(heading)
    ability_points_label=_label("",19,GOLD)
    ability_points_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(ability_points_label)
    col.add_child(HSeparator.new())
    for i in ABILITIES.size():
        var row:=HBoxContainer.new()
        row.add_theme_constant_override("separation",7)
        col.add_child(row)
        var key:=_label(ABILITIES[i],16)
        key.custom_minimum_size.x=65
        row.add_child(key)
        var less:=_button("−")
        less.custom_minimum_size=Vector2(38,34)
        less.pressed.connect(_adjust_ability.bind(i,-1))
        row.add_child(less)
        var value:=_label("",22,GOLD)
        value.custom_minimum_size.x=92
        value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        row.add_child(value)
        var more:=_button("+")
        more.custom_minimum_size=Vector2(38,34)
        more.pressed.connect(_adjust_ability.bind(i,1))
        row.add_child(more)
        ability_buttons[i]={"less":less,"more":more,"value":value}
    var desc:=_label("27-point buy • +2 INT, +1 DEX racial bonuses",15,DIM)
    desc.name="AbilitiesMethodNote"
    desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    col.add_child(desc)
    var reset:=_button("Reset Recommended")
    reset.add_theme_font_size_override("font_size",16)
    reset.custom_minimum_size.y=35
    reset.pressed.connect(_reset_ability_scores)
    col.add_child(reset)
func _adjust_ability(stat:int,delta:int)->void:
    if current_step!="Abilities":
        return
    if str(ROSTER[selection]["id"])=="unknown_shifter" or ROSTER[selection].has("class"):
        ability_scores[stat]=clampi(ability_scores[stat]+delta,3,18)
        _refresh_abilities()
        return
    var old:int=ability_scores[stat]
    var fresh:int=old+delta
    if fresh<8 or fresh>15:
        return
    var cost:int=int(POINT_COSTS[fresh])-int(POINT_COSTS[old])
    if cost>_points_remaining():
        return
    ability_scores[stat]=fresh
    _refresh_abilities()
func _starting_scores()->Array:
    if ROSTER[selection].has("class"):return _roster_defaults().get_value("origin","abilities",[])
    return SHIFTER_ABILITY_DEFAULT if str(ROSTER[selection]["id"])=="unknown_shifter" else ABILITY_DEFAULT

func _reset_ability_scores()->void:
    ability_scores.assign(_starting_scores())
    _refresh_abilities()
func _refresh_abilities()->void:
    var shifter:=str(ROSTER[selection]["id"])=="unknown_shifter"
    var adjustable:bool=shifter or ROSTER[selection].has("class")
    var method_note=abilities_view.find_child("AbilitiesMethodNote",true,false) as Label
    if method_note!=null:method_note.text="Adjustable defaults • +1 STR, +2 DEX origin bonuses" if shifter else "Adjustable starting scores" if adjustable else "27-point buy • +2 INT, +1 DEX racial bonuses"
    ability_points_label.text="Adjustable starting scores" if adjustable else "Points remaining   %d / 27" % _points_remaining()
    for i in ABILITIES.size():
        var row:Dictionary=ability_buttons[i]
        (row["value"] as Label).text="%d  →  %d" % [ability_scores[i],_final_ability(i)]
        (row["less"] as Button).disabled=ability_scores[i]<=(3 if adjustable else 8)
        (row["more"] as Button).disabled=ability_scores[i]>=(18 if adjustable else 15) or not adjustable and _points_remaining()<(int(POINT_COSTS.get(ability_scores[i]+1,99))-int(POINT_COSTS[ability_scores[i]]))
    _refresh_ability_summary()
    action_button.disabled=not adjustable and _points_remaining()!=0
    action_button.text=_next_text("Abilities") if not action_button.disabled else "Allocate Remaining Points"
func _show_abilities()->void:
    if str(ROSTER[selection]["id"])=="unknown_shifter":_refresh_shifter_proficiencies()
    elif not ROSTER[selection].has("class"):_refresh_gnome_proficiencies()
    (race_field_values["title"] as Label).text=_class_id()
    (race_field_values["summary_subtitle"] as Label).text="Ability Scores"
    _refresh_abilities()

# ---- Leveling up ----
func _create_level_view()->void:
    level_view=PanelContainer.new()
    level_view.name="LevelPanel"
    level_view.add_theme_stylebox_override("panel",_frame())
    level_view.anchor_left=0.14
    level_view.anchor_right=0.50
    level_view.anchor_top=0.08
    level_view.anchor_bottom=0.82
    race_view.add_child(level_view)
    level_view.visible=false
    var scroll:=ScrollContainer.new()
    scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    level_view.add_child(scroll)
    level_box=VBoxContainer.new()
    level_box.name="LevelBox"
    level_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    level_box.add_theme_constant_override("separation",8)
    scroll.add_child(level_box)

func _begin_level_up()->void:
    level_record=game.player_character.duplicate(true)
    level_record["class"]=game._hero_class
    var hero:=ConfigFile.new()
    if hero.load("user://hero.cfg")==OK and (hero.get_value("hero","assigned_scores",[]) as Array).size()==6:
        ability_scores.assign(hero.get_value("hero","assigned_scores",[]))
    var mine:=LOADOUT.chosen(_class_id(),level_record)
    chosen_wizard_cantrips.assign(mine.cantrips)
    chosen_wizard_spells.assign(mine.book)
    chosen_known.assign(mine.known)
    chosen_prepared.assign(mine.prepared)
    locked_picks={"cantrips":mine.cantrips.duplicate(),"book":mine.book.duplicate(),"known":mine.known.duplicate()}
    _show_step("Level")

func _level_rule()->Dictionary:
    var rules:=preload("res://subclass_choice.gd")
    var rule:Dictionary=rules.OPTIONS.get(_class_id(),{})
    if rule.is_empty() or int(level_record.get("level",1))<int(rule.level) or str(level_record.get("origin_id","")) in rule.get("skip_origins",[]):return {}
    return rule

## Nothing can be confirmed until the subclass (and a Four Elements discipline) is picked.
func _level_ready()->bool:
    if _level_rule().is_empty():return true
    if str(level_record.get("subclass",""))=="":return false
    return str(level_record.subclass)!="Way of the Four Elements" or str(level_record.get("discipline",""))!=""

func _level_text(text:String,size:int,color:Color)->void:
    var line:=_label(text,size,color)
    line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    level_box.add_child(line)

func _level_choice(title:String,options:Array,picked:String,pick:Callable)->void:
    level_box.add_child(HSeparator.new())
    _level_text(title,20,GOLD)
    for row in options:
        var button:=_choice_button(str(row[0]),str(row[0])==picked,true)
        button.name="Pick_"+str(row[0]).validate_node_name().replace(" ","_")
        button.pressed.connect(pick.bind(str(row[0])))
        level_box.add_child(button)
        _level_text(str(row[1]),14,DIM)

func _show_level()->void:
    for old in level_box.get_children():
        level_box.remove_child(old)
        old.queue_free()
    var rules:=preload("res://subclass_choice.gd")
    var lessons:=preload("res://level_up.gd")
    var level:int=int(level_record.get("level",1))
    var heading:=_label("%s  •  Level %d" % [_class_id(),level],28,WHITE)
    heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    level_box.add_child(heading)
    _level_text("Hit points: %d" % int(game.player_max_hp),18,WHITE)
    for step in range(mini(lessons.seen(game._combat_owner_key())+1,level),level+1):
        for gain in (lessons.GAINS.get(_class_id(),{}) as Dictionary).get(step,[]):_level_text("•  "+str(gain),17,WHITE)
    var rule:=_level_rule()
    # A subclass already sworn stays; only an open choice is shown.
    if not rule.is_empty() and str(game.player_character.get("subclass",""))=="":
        _level_choice(str(rule.title),rule.choices,level_way,func(name:String):
            level_way=name
            level_discipline=""
            level_record["subclass"]=name
            level_record.erase("discipline")
            _show_step("Level"))
    if not rule.is_empty() and str(level_record.get("subclass",""))=="Way of the Four Elements" and str(game.player_character.get("discipline",""))=="":
        _level_choice("Choose your elemental discipline",rules.DISCIPLINES,level_discipline,func(name:String):
            level_discipline=name
            level_record["discipline"]=name
            _show_step("Level"))
    (race_field_values["summary_subtitle"] as Label).text="Level %d" % level
    (race_field_values["health"] as Label).text=str(game.player_max_hp)
    action_button.disabled=not _level_ready()
    action_button.text=_next_text("Level") if _level_ready() else "Make your choice"

func _create_bench_clearing()->void:
    var clearing:=Node3D.new()
    clearing.name="OriginGrassClearing"
    stage.add_child(clearing)
    var ground:=MeshInstance3D.new()
    ground.name="OriginalGrassTextureGround"
    var plane:=PlaneMesh.new()
    # Extended grass clearing prevents camera-closeup horizon gaps at shallow angles.
    plane.size=Vector2(200,200)
    ground.mesh=plane
    ground.position.y=-0.1
    # Shared with the native hub: same grass texture and meter-based tiling,
    # so the selector no longer shows a different atlas/ground color.
    ground.material_override=SHARED_GRASS.make(plane.size)
    clearing.add_child(ground)
    var positions:=[Vector3(-1.5,0,1.3),Vector3(1.5,0,1.3),Vector3(-1.5,0,-1.3),Vector3(1.5,0,-1.3),Vector3(0.0,0,-3.1)]
    for i in positions.size():
        var fixture:=BENCH_SOURCE.instantiate() as Node3D
        fixture.name="AncientStoneBench%d" % (i+1)
        fixture.position=positions[i]
        # Fourth bench seats two: widen only X; preserve its original seat height/depth.
        fixture.scale=Vector3(1.17,0.62,0.62) if i==3 else Vector3.ONE*0.62
        # Source bench faces the clearing center. Preserve original mesh and maps.
        fixture.rotation.y=atan2(-positions[i].x,-positions[i].z)
        fixture.position.y=0.37
        clearing.add_child(fixture)
        bench_instances.append(fixture)
func _create_all_stage_characters()->void:
    if not stage_figures.is_empty():
        return
    # This scene owns six user-supplied rigs simultaneously, preserving original source rigs.
    # Add a dedicated fifth bench for the Sea Elf; preserve all earlier seat positions.
    for i in ROSTER.size():
        if only_index>=0 and i!=only_index:
            # Only the character being worked on is here.
            stage_figures.append(null)
            stage_seats.append({})
            continue
        var entry:Dictionary=ROSTER[i]
        var packed:=load(str(entry["model"])) as PackedScene
        if packed==null:
            push_error("ORIGIN_ROSTER_MISSING_MODEL "+str(entry["model"]))
            return
        var figure:=packed.instantiate() as Node3D
        figure.name="SeatedOrigin"+str(i)
        stage.add_child(figure)
        stage_figures.append(figure)
        var baseline:Dictionary=_install_stage_seating(figure,i)
        var bench_id:int=4 if i==5 else mini(i,3)
        var bench:Node3D=bench_instances[bench_id]
        figure.position=bench.position
        figure.rotation.y=bench.rotation.y
        # Center the actual animated pelvis over the seat; model pivots differ by rig.
        # Both occupants of the wider fourth bench get their own seated position.
        var bench_slot:float=0.0
        if i==3:
            bench_slot=-0.44
        elif i==4:
            bench_slot=0.44
        elif i==5:
            bench_slot=0.0
        var seat_result:Dictionary=_align_seated_origin(figure,bench,bench_slot)
        if i==3 and bool(seat_result.get("ok",false)):
            # A small lift plus a forward shift puts her thighs at the stone edge.
            # This adjusts the existing model instance, never its original rig.
            var seat_lift:float=0.12
            var seat_forward:Vector3=Vector3(sin(bench.rotation.y),0.0,cos(bench.rotation.y))
            var seat_edge_shift:Vector3=seat_forward*0.23
            figure.position+=Vector3.UP*seat_lift+seat_edge_shift
            seat_result["pelvis_gap"]=float(seat_result["pelvis_gap"])+seat_lift
            seat_result["actual_hips"]=(seat_result["actual_hips"] as Vector3)+Vector3.UP*seat_lift+seat_edge_shift
            seat_result["target_hips"]=(seat_result["target_hips"] as Vector3)+Vector3.UP*seat_lift+seat_edge_shift
            seat_result["edge_shift"]=seat_edge_shift
        if not seat_result.get("ok",false):
            push_error("ORIGIN_SEAT_ALIGNMENT_FAILED "+str(i)+" "+str(seat_result))
        baseline["seat_position"]=figure.position
        baseline["seat_rotation"]=figure.rotation.y
        baseline["seat_alignment"]=seat_result
        stage_seats.append(baseline)
    print("ORIGIN_ROSTER_STAGED count=",stage_figures.size())
func _align_seated_origin(figure:Node3D,bench:Node3D,seat_offset_x:float)->Dictionary:
    var rig:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
    var player:=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if not rig or not player or not player.current_animation.begins_with("origin_seating/"):
        return {"ok":false,"reason":"seated skeleton or animation unavailable"}
    var hip_index:int=rig.find_bone("mixamorig_Hips")
    if hip_index<0:
        return {"ok":false,"reason":"supplied hip bone absent"}
    var surface_top:float=-INF
    for node in bench.find_children("*","MeshInstance3D",true,false):
        var m:=node as MeshInstance3D
        for point_index in 8:
            var corner:Vector3=m.global_transform*m.get_aabb().get_endpoint(point_index)
            surface_top=maxf(surface_top,corner.y)
    if not is_finite(surface_top):
        return {"ok":false,"reason":"bench seat geometry unavailable"}
    # A seated pelvis belongs just above the top of the stone slab.
    var seat_center:Vector3=bench.to_global(Vector3(seat_offset_x,0.0,0.0))
    var desired_hips:=Vector3(seat_center.x,surface_top+0.065,seat_center.z)
    var actual_hips:Vector3=rig.global_transform*rig.get_bone_global_pose(hip_index).origin
    var correction:Vector3=desired_hips-actual_hips
    figure.global_position+=correction
    var final_hips:Vector3=rig.global_transform*rig.get_bone_global_pose(hip_index).origin
    return {"ok":final_hips.distance_to(desired_hips)<0.001,
        "hip_correction":correction,"target_hips":desired_hips,
        "actual_hips":final_hips,"surface_y":surface_top,
        "pelvis_gap":final_hips.y-surface_top}
func _install_stage_seating(figure:Node3D,index:int)->Dictionary:
    var player:=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
    var target:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
    var source:=gnome_sitting_reference.find_child("Skeleton3D",true,false) as Skeleton3D
    var source_player:=gnome_sitting_reference.find_child("AnimationPlayer",true,false) as AnimationPlayer
    var retarget_source:=idle_source_figure.find_child("Skeleton3D",true,false) as Skeleton3D
    var info:Dictionary={"ok":false,"idle_name":"","idle_source":"","gnome_sitting_report":{},"idle_retarget_report":{}}
    # A model that arrives with its own bench animations needs nothing transferred.
    if player!=null and target!=null and player.has_animation_library("origin_seating") and player.get_animation_library("origin_seating").has_meta("authored"):
        var own_idle:String=IDLE_RETARGET.IDLE_NAMES[0]
        _show_built_in_staff(figure,false)
        player.play("origin_seating/Sit_and_Doze_Off")
        player.advance(0.05)
        print("ORIGIN_STAGE_SEAT_READY ",index," authored target_bones=",target.get_bone_count())
        return {"ok":true,"idle_name":own_idle,"idle_source":"authored idle: "+own_idle,"gnome_sitting_report":{"ok":true,"clips":GNOME_SITTING_CLIPS.duplicate()},"idle_retarget_report":{"ok":true},"exact":false,"original_bones":target.get_bone_count()}
    if player==null or target==null or source==null or source_player==null:
        push_error("ORIGIN_STAGE_SITTING_RIG_MISSING "+str(index))
        return info
    var source_names:=source_player.get_animation_list()
    for required in GNOME_SITTING_CLIPS:
        if not source_names.has(required):
            push_error("ORIGIN_STAGE_SITTING_CLIP_MISSING "+required)
            return info
    var exact:=target.get_bone_count()==source.get_bone_count()
    if exact:
        for bone_id in target.get_bone_count():
            if target.get_bone_name(bone_id)!=source.get_bone_name(bone_id) or target.get_bone_parent(bone_id)!=source.get_bone_parent(bone_id) or not target.get_bone_rest(bone_id).is_equal_approx(source.get_bone_rest(bone_id)):
                exact=false
                break
    var library:=AnimationLibrary.new()
    for clip in GNOME_SITTING_CLIPS:
        var original:Animation=source_player.get_animation(clip)
        var audit:Dictionary=IDLE_RETARGET.audit(source,target,original)
        if not audit.get("unmapped_track_bones",[]).is_empty() or int(audit.get("mapped_bones",0))<24:
            push_error("ORIGIN_STAGE_SITTING_MAP_INVALID "+str(index)+" "+str(audit))
            return info
        var mapped_animation:Animation=original.duplicate(true) as Animation if exact else IDLE_RETARGET.build(source,target,original)
        if clip=="Sit_and_Doze_Off":
            mapped_animation.loop_mode=Animation.LOOP_LINEAR
        else:
            mapped_animation.loop_mode=Animation.LOOP_NONE
        if library.add_animation(clip,mapped_animation)!=OK:
            push_error("ORIGIN_STAGE_SITTING_REGISTRATION_FAILED "+str(index)+" "+clip)
            return info
    if player.has_animation_library("origin_seating"):
        player.remove_animation_library("origin_seating")
    var error:=player.add_animation_library("origin_seating",library)
    if error!=OK:
        return info
    # Keep original idle animations for transition-to-standing.
    var idle_report:Dictionary=IDLE_RETARGET.install(figure,idle_source_figure)
    if not bool(idle_report.get("ok",false)):
        push_error("ORIGIN_STAGE_IDLE_MAP_INVALID "+str(index)+" "+str(idle_report))
        return info
    var idle_name:String=IDLE_RETARGET.IDLE_NAMES[rng.randi_range(0,IDLE_RETARGET.IDLE_NAMES.size()-1)]
    player.play("origin_seating/Sit_and_Doze_Off")
    player.advance(0.05)
    info={"ok":true,"idle_name":idle_name,"idle_source":"retargeted looping source idle: "+idle_name,"gnome_sitting_report":{"ok":true,"mapped":25,"clips":GNOME_SITTING_CLIPS.duplicate()},"idle_retarget_report":idle_report,"exact":exact,"original_bones":target.get_bone_count()}
    print("ORIGIN_STAGE_SEAT_READY ",index," exact=",exact," target_bones=",target.get_bone_count())
    return info
## A staff that is part of the model is put away while its owner sits.
func _show_built_in_staff(figure:Node3D,on:bool)->void:
    var rig:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
    if rig!=null and rig.find_bone("gnome_staff")>=0:
        preload("res://gnome_staff_equipment.gd").attach(figure,on)
func _show_roster_overview()->void:
    selected_origin=false
    initial_camera_view=true
    model=null
    selection=-1
    info_title.text="Choose an Origin"
    info_origin.text="%d characters" % ROSTER.size()
    info_detail.text="Choose a character from the portraits or the clearing."
    chosen_label.text="Choose a Character"
    status.text="Select a seated character to begin."
    action_button.text="Select a Character"
    action_button.disabled=true
    orbit_yaw=0.0
    orbit_pitch=0.48
    orbit_target=Vector3(-2.0,0.85,0)
    orbit_distance=13.2
    camera.size=9.4
    _update_camera()
func _stand_origin(index:int)->void:
    if character_standing.get(index,false):
        return
    var figure:Node3D=stage_figures[index]
    var player:=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if player==null or not player.has_animation("origin_seating/Sit_to_standTransition_Female_2"):
        return
    var animation_name:String="origin_seating/Sit_to_standTransition_Female_2"
    var clip:Animation=player.get_animation(animation_name)
    player.play(animation_name)
    player.advance(0.0)
    character_standing[index]=true
    var generation:int=int(character_ground_generation.get(index,0))+1
    character_ground_generation[index]=generation
    var selected_ref:Node3D=figure
    var duration:float=clip.length
    # Preserve the seated location for the first 75% of the supplied animation.
    # Snap to ground only once the character is nearly upright, without changing the rig.
    get_tree().create_timer(duration*0.75).timeout.connect(func():
        if is_instance_valid(selected_ref) and character_standing.get(index,false) and int(character_ground_generation.get(index,-1))==generation:
            var active_player:=selected_ref.find_child("AnimationPlayer",true,false) as AnimationPlayer
            if active_player and active_player.assigned_animation==animation_name:
                _snap_selected_origin_to_ground(selected_ref,index)
                if selected_origin and selection==index:
                    _focus_origin(index,true)
    )
    get_tree().create_timer(duration).timeout.connect(func():
        if is_instance_valid(selected_ref):
            var ap:=selected_ref.find_child("AnimationPlayer",true,false) as AnimationPlayer
            if ap and ap.assigned_animation==animation_name and character_standing.get(index,false) and int(character_ground_generation.get(index,-1))==generation:
                ap.play("origin_retarget/"+str(stage_seats[index]["idle_name"]))
                ap.advance(0.0)
                _show_built_in_staff(selected_ref,true)
                # Align the feet once, then retain this local bench-relative landing location.
                _place_selected_feet_on_ground(selected_ref)
                character_ground_positions[index]=selected_ref.position
                if selected_origin and selection==index:
                    _focus_origin(index,true)
    )
func _snap_selected_origin_to_ground(figure:Node3D,index:int)->void:
    # Hop down immediately in front of this character's OWN bench, not center stage.
    # The bench faces the center, so its local forward axis points away from the seat.
    var seat:Vector3=stage_seats[index]["seat_position"]
    var seat_yaw:float=float(stage_seats[index]["seat_rotation"])
    var toward_center:=Vector3(sin(seat_yaw),0.0,cos(seat_yaw))
    var hop_distance:float=0.60 if index==3 else 1.05
    # The Gnome shares a widened seat; step slightly toward the free side
    # rather than clipping through the neighboring occupant's stone bench.
    var seat_right:Vector3=Vector3(cos(seat_yaw),0.0,-sin(seat_yaw))
    var side_clearance:Vector3=seat_right*-0.22 if index==3 else Vector3.ZERO
    figure.global_position=Vector3(seat.x,0.0,seat.z)+toward_center*hop_distance+side_clearance
    # Keep the character's original bench-facing direction on landing.
    figure.rotation.y=seat_yaw
    _place_selected_feet_on_ground(figure)
    character_ground_positions[index]=figure.position
func _place_selected_feet_on_ground(figure:Node3D)->void:
    var rig:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
    if rig==null:
        push_error("ORIGIN_GROUND_ALIGNMENT_NO_SOURCE_RIG "+figure.name)
        return
    var lowest_foot:=INF
    for bone_index in rig.get_bone_count():
        var lower_name:=str(rig.get_bone_name(bone_index)).to_lower()
        if lower_name.ends_with("leftfoot") or lower_name.ends_with("rightfoot"):
            var world_foot:Vector3=rig.global_transform*rig.get_bone_global_pose(bone_index).origin
            lowest_foot=minf(lowest_foot,world_foot.y)
    if not is_finite(lowest_foot):
        push_error("ORIGIN_GROUND_ALIGNMENT_NO_SUPPLIED_FEET "+figure.name)
        return
    # Ground plane is at -0.1; feet bones sit slightly above the boot sole.
    figure.global_position.y+=-0.025-lowest_foot
func _reseat_origin(index:int)->void:
    if index<0 or index>=stage_figures.size():
        return
    if not character_standing.get(index,false):
        return
    character_standing[index]=false
    character_ground_generation[index]=int(character_ground_generation.get(index,0))+1
    character_ground_positions.erase(index)
    var figure:Node3D=stage_figures[index]
    var animation:=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
    _show_built_in_staff(figure,false)
    # Snap directly back onto the elevated bench, with the original seat facing.
    figure.position=stage_seats[index]["seat_position"]
    figure.rotation.y=float(stage_seats[index]["seat_rotation"])
    if animation and animation.has_animation("origin_seating/Stand_to_Sit_Transition_M"):
        animation.play("origin_seating/Stand_to_Sit_Transition_M")
        var duration:float=animation.get_animation("origin_seating/Stand_to_Sit_Transition_M").length
        var expected:Node3D=figure
        get_tree().create_timer(duration).timeout.connect(func():
            if is_instance_valid(expected) and not character_standing.get(index,false):
                var ap:=expected.find_child("AnimationPlayer",true,false) as AnimationPlayer
                if ap and ap.assigned_animation=="origin_seating/Stand_to_Sit_Transition_M":
                    ap.play("origin_seating/Sit_and_Doze_Off")
        )
    elif animation:
        animation.play("origin_seating/Sit_and_Doze_Off")
func _focus_origin(index:int,animated:bool=true)->void:
    var figure:Node3D=stage_figures[index]
    var bounds:=_character_bounds(figure)
    var destination:=figure.position+Vector3(0,maxf(0.7,bounds.size.y*0.50),0)
    # Shift view LEFT relative to camera-right so selected figure remains in the visible
    # center column between the left and right creation panels (x=0.43..0.775).
    var yaw:float=figure.rotation.y
    # Camera-only offset to keep the selected Aasimar visible beside her own
    # bench instead of overlapping Vaelith. No actor or bench is relocated.
    var view_yaw:float=yaw+deg_to_rad(55.0) if index==1 else yaw
    destination-=Vector3(cos(view_yaw),0,-sin(view_yaw))*0.84
    var new_size:=clampf(bounds.size.y*1.35,2.45,4.2)
    var focused_distance:float=2.4 if index==1 else maxf(3.8,new_size*1.6)
    if is_instance_valid(camera_animation) and camera_animation.is_running():
        camera_animation.kill()
    if animated:
        camera_animation=create_tween()
        camera_animation.set_parallel(true)
        camera_animation.set_trans(Tween.TRANS_SINE)
        camera_animation.set_ease(Tween.EASE_IN_OUT)
        camera_animation.tween_property(self,"orbit_target",destination,0.75)
        camera_animation.tween_property(self,"orbit_distance",focused_distance,0.75)
        camera_animation.tween_property(camera,"size",new_size,0.75)
        camera_animation.tween_property(self,"orbit_pitch",0.16,0.75)
        camera_animation.tween_property(self,"orbit_yaw",view_yaw,0.75)
    else:
        orbit_target=destination
        orbit_distance=focused_distance
        orbit_pitch=0.16
        orbit_yaw=view_yaw
        camera.size=new_size
        _update_camera()
func _process(_delta:float)->void:
    # Preserve the ground transform across all onboarding pages. Only the camera moves.
    if selected_origin and selection>=0 and selection<stage_figures.size() and character_ground_positions.has(selection):
        var selected_figure:Node3D=stage_figures[selection]
        var saved_ground_position:Vector3=character_ground_positions[selection]
        if selected_figure.position.distance_squared_to(saved_ground_position)>0.000001:
            selected_figure.position=saved_ground_position
    if selected_origin and not stage_figures.is_empty():
        _update_camera()
func _handle_stage_click(location:Vector2)->void:
    if current_step!="Origin":
        return
    var ray_origin:=camera.project_ray_origin(location)
    var ray_end:=ray_origin+camera.project_ray_normal(location)*100.0
    var closest_index:=-1
    var closest_distance:=INF
    for i in stage_figures.size():
        var figure:Node3D=stage_figures[i]
        if figure==null:continue
        for node in figure.find_children("*","MeshInstance3D",true,false):
            var part:=node as MeshInstance3D
            var inverse:=part.global_transform.affine_inverse()
            if part.get_aabb().intersects_segment(inverse*ray_origin,inverse*ray_end):
                var distance:float=ray_origin.distance_squared_to(part.global_position)
                if distance<closest_distance:
                    closest_distance=distance
                    closest_index=i
    if closest_index>=0:
        _select(closest_index)

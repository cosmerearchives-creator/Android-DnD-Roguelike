extends SceneTree
const CAST=preload("res://class_spellcasting.gd")
const CATALOG=preload("res://combat_action_catalog.gd")
const SPELLS=preload("res://level_one_spells.gd")
const ICONS=preload("res://action_icon_registry.gd")
const DAMAGE=preload("res://damage_type_icon_registry.gd")
const MAGIC=preload("res://spell_icon_registry.gd")
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
    printerr("COMBINED_APPROVAL_FAIL ",reason)
    quit(1)
func _run()->void:
    var wizard:Dictionary={"origin_id":"unknown_gnome","subrace":"Forest Gnome","level":1,"spellbook":[],"prepared_spells":[],"cantrips":[]}
    var available:Array=CAST.available_spells("Wizard",wizard)
    for spell in SPELLS.cantrips("Wizard")+SPELLS.first_level("Wizard")+["Minor Illusion"]:
        if not available.has(spell):_fail("Auto-unlock omitted "+str(spell));return
    var cleric:Array=CAST.available_spells("Cleric",{"level":1,"cantrips":[],"prepared_spells":[]})
    for spell in SPELLS.cantrips("Cleric")+SPELLS.first_level("Cleric"):
        if not cleric.has(spell):_fail("Cleric auto-unlock omitted "+str(spell));return
    if not CAST.available_spells("Monk",{}).is_empty():_fail("Monk gained spell catalog");return
    if CAST.component_blocker("Chromatic Orb",true,{"free_hand":true,"held_focus":false,"diamond":false})!="":
        _fail("Material or spell focus still required");return
    var attacks:Array[Dictionary]=CATALOG.build("Wizard",wizard,"mindcrystal_staff")
    for spell in available:
        if not attacks.any(func(item:Dictionary)->bool:return str(item.get("id",""))==str(spell)):
            _fail("Actions catalog omitted "+str(spell));return
    var poison:Dictionary=CATALOG.spell_row("Ray of Sickness")
    if poison.get("School")!="Necromancy" or poison.get("DamageType")!="poison" or str(poison.get("description","")).contains("Cast Ray of Sickness"):
        _fail("Actions no shared spell info");return
    for name in ["Weapon Attack","Dodge","Dash","Disengage","Shove","Knock Prone","Hide","Search"]:
        if ICONS.texture_for(name)==null or not ICONS.is_universal(name):_fail("Universal icon missing "+name);return
    for spell in SPELLS.cantrips("Wizard")+SPELLS.first_level("Wizard"):
        if MAGIC.texture_for(str(spell))==null:_fail("Original colored spell icon missing "+str(spell));return
    if DAMAGE.texture_for("bludgeoning")==null:_fail("Inline bludgeoning icon absent");return
    print("COMBINED_MAGIC_AND_ICONS_PASS wizard_spells=",available.size()," cleric_spells=",cleric.size()," action_rows=",attacks.size())
    var selector:Control=(load("res://origin_character_select.tscn") as PackedScene).instantiate()
    root.add_child(selector)
    for k in 3:await process_frame
    var rail=selector.get_node_or_null("ProgressStepsTransparentBacking") as Panel
    if rail==null or not is_equal_approx((rail.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a,0.80):
        _fail("Left progress backing missing");return
    selector._select(3)
    for step in ["Race","Subrace","Class","Cantrips"]:
        selector._proceed()
        if selector.current_step!=step:_fail("Gnome steps invalid "+step);return
    if selector.action_button.disabled or selector.cantrip_selection_count.text.contains("Choose"):
        _fail("Mandatory cantrip selection still shown");return
    selector._proceed()
    if selector.current_step!="Spells" or selector.action_button.disabled or selector.spell_selection_count.text.contains("Choose"):
        _fail("Mandatory spell selection still shown");return
    if selector.race_field_values["cantrips"].visible or selector.summary_chosen.visible:
        _fail("Selected magic remains in summary");return
    if selector.stage.get_node_or_null("OriginGrassClearing/OriginalGrassTextureGround")==null:
        _fail("Selector grass missing");return
    var ground=selector.stage.get_node("OriginGrassClearing/OriginalGrassTextureGround") as MeshInstance3D
    var shader=ground.material_override
    if shader is ShaderMaterial or (shader as StandardMaterial3D).albedo_texture!=preload("res://generated_ground/grass.png"):
        _fail("Character selector still uses separate grass atlas");return
    selector.queue_free()
    for k in 3:await process_frame
    var hub:Node3D=(load("res://hub_v1.tscn") as PackedScene).instantiate()
    hub.scenery_only=true
    root.add_child(hub)
    var smith=hub.get_node("IronhideMinotaurBlacksmith") as Node3D
    var player=smith.find_child("AnimationPlayer",true,false) as AnimationPlayer
    var copy=player.get_animation("HubIdle/HammerAtAnvil")
    var original=player.get_animation("Heavy_Hammer_Swing")
    if absf(hub.workshop.scale.x-1.50)>0.001 or copy.loop_mode!=Animation.LOOP_LINEAR or copy.length<original.length+0.24:
        _fail("Workshop size or full authored smith swing not installed");return
    if smith.position.distance_to(Vector3(27.996,0,-8.646))>0.005:_fail("Smith placement not moved");return
    print("COMBINED_CREATOR_HUB_PASS steps informational all_magic_unlocked grass_shared backing_80_percent smith_full_anim")
    quit(0)

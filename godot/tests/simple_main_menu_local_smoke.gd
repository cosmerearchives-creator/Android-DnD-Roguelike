extends Control
const SCENE=preload("res://front_menu.tscn")

func _ready()->void:
    call_deferred("_run")

func _fail(msg:String)->void:
    printerr("SIMPLE_MENU_FAIL: "+msg)
    get_tree().quit(1)

func _labels(screen:Node)->Array[String]:
    var names:Array[String]=[]
    for child in screen.content.get_children():
        if child is Button:
            names.append(child.text)
    return names

func _run()->void:
    var screen=SCENE.instantiate()
    add_child(screen)
    await get_tree().process_frame
    var main:=_labels(screen)
    if main!=["New Character","Enter Hub","Mobile Combat Arena","Settings"]:
        _fail("main buttons="+str(main))
        return
    screen.settings()
    var settings_names:=_labels(screen)
    var expected_volume:="Volume: MUTED" if ForestLoading.is_muted() else "Volume: ON"
    if settings_names!=["Dev Menu","Performance",expected_volume,"Check for Updates","Back"]:
        _fail("settings="+str(settings_names))
        return
    var version_found:=false
    for child in screen.content.get_children():
        if child is Label and child.text.begins_with("Version "):
            version_found=true
    if not version_found:
        _fail("version label missing")
        return
    screen.performance_settings()
    var selector:=screen.content.get_node_or_null("PhoneQualityPreset") as OptionButton
    if selector==null or selector.item_count!=5:
        _fail("performance presets missing")
        return
    screen.settings()
    screen.dev_menu()
    var dev:=_labels(screen)
    for required in ["Fitting Room","Armor Fitting Room","Classic Character Creator","Testing Branch Room","Bestiary","Animation Lab","Quadruped Animation Lab","Alignment Profiles","Astral Character Preview","World Diagnostics","Back to Settings"]:
        if required not in dev:
            _fail("dev tool absent: "+required)
            return
    screen.dev_diagnostics()
    if screen.content.get_node_or_null("WorldDiagnosticMode")==null:
        _fail("diagnostics not available")
        return
    screen.settings()
    screen.update_settings()
    if "Back to Settings" not in _labels(screen):
        _fail("updater navigation missing")
        return
    screen.main_menu()
    if _labels(screen)!=main:
        _fail("back navigation changed main menu")
        return
    print("SIMPLE_MENU_LOCAL_SMOKE_OK main=",main," dev=",dev.size()," version=",screen._version_label())
    get_tree().quit(0)

extends Control
## Permanent reusable developer armor fitting tool. This isolated scene never equips
## gameplay items or alters user-provided source rigs, animations, or texture maps.
const FEMALE_TRIAL := preload("res://assets/armor_preview_local/valkyrie_female_rig_fit_trial.glb")
const OUTPUT_PATH := "G:/ChatGPT Projects/Forests of Hell/Leather Armor Extraction Review/Female Original UV Armor Fitting Review/armor_fit_adjustments.json"
const EXPECTED_BONES := 28
const PIECES := [
    {"name":"Body / Upper Legs","node":"Valkyrie_Original_Island_00","pair":-1},
    {"name":"Left Boot","node":"Valkyrie_Original_Island_01","pair":2},
    {"name":"Right Boot","node":"Valkyrie_Original_Island_02","pair":1},
    {"name":"Helmet","node":"Valkyrie_Original_Island_03","pair":-1},
    {"name":"Left Bracer","node":"Valkyrie_Original_Island_04","pair":5},
    {"name":"Right Bracer","node":"Valkyrie_Original_Island_05","pair":4},
    {"name":"Left Attachment","node":"Valkyrie_Original_Island_06","pair":7},
    {"name":"Right Attachment","node":"Valkyrie_Original_Island_07","pair":6}
]
const AXES := ["PX","PY","PZ","RX","RY","RZ","SX","SY","SZ"]
const BACK := Color("#15130f")
const PANEL := Color("#221c18")
const GOLD := Color("#d7b788")
const LIGHT := Color("#eee5d8")
const DIM := Color("#9d917e")
var _avatar:Node3D
var _pieces:Dictionary={}
var _originals:Dictionary={}
var _rig:Skeleton3D
var _animator:AnimationPlayer
var _viewport:SubViewport
var _camera:Camera3D
var _holder:SubViewportContainer
var _selector:OptionButton
var _sliders:Dictionary={}
var _numbers:Dictionary={}
var _status:Label
var _mode_label:Label
var _timeline:HSlider
var _animation:String="Rest"
var _selected:int=0
var _show_base:bool=true
var _only_selected:bool=false
var _pair_mode:bool=true
var _updating:bool=false
var _dragging:bool=false
var _panning:bool=false
var _pan_mode:CheckBox
var _paused:bool=false
var _save_override:String=""
var _valid:bool=false
var _capture_request:bool=false

func _style(fill:Color=PANEL)->StyleBoxFlat:
    var result:=StyleBoxFlat.new()
    result.bg_color=fill
    result.border_color=Color("#6d583d")
    result.set_border_width_all(1)
    result.set_corner_radius_all(3)
    result.set_content_margin_all(7)
    return result

func _label(message:String,point:int=16,tint:Color=LIGHT)->Label:
    var l:=Label.new()
    l.text=message
    l.add_theme_font_size_override("font_size",point)
    l.add_theme_color_override("font_color",tint)
    return l

func _button(message:String,cb:Callable)->Button:
    var b:=Button.new()
    b.text=message
    b.custom_minimum_size.y=34
    b.add_theme_stylebox_override("normal",_style())
    b.add_theme_stylebox_override("hover",_style(Color("#3a2c22")))
    b.add_theme_color_override("font_color",LIGHT)
    b.pressed.connect(cb)
    return b

func _ready()->void:
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    var bg:=ColorRect.new()
    bg.color=BACK
    bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    add_child(bg)
    var column:=VBoxContainer.new()
    column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    column.add_theme_constant_override("separation",6)
    add_child(column)
    var header:=HBoxContainer.new()
    column.add_child(header)
    header.add_child(_label("ARMOR FITTING ROOM",25,GOLD))
    var explanation:=_label("  •  Fitted Valkyrie  •  developer preview only",13,DIM)
    explanation.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    header.add_child(explanation)
    header.add_child(_button("Exit",func():get_tree().quit()))
    var area:=HBoxContainer.new()
    area.size_flags_vertical=Control.SIZE_EXPAND_FILL
    area.add_theme_constant_override("separation",8)
    column.add_child(area)
    var stage_frame:=PanelContainer.new()
    stage_frame.add_theme_stylebox_override("panel",_style())
    stage_frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    stage_frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
    area.add_child(stage_frame)
    _holder=SubViewportContainer.new()
    _holder.stretch=true
    _holder.mouse_filter=Control.MOUSE_FILTER_STOP
    stage_frame.add_child(_holder)
    _viewport=SubViewport.new()
    _viewport.size=Vector2i(800,820)
    _viewport.own_world_3d=true
    _viewport.transparent_bg=false
    _viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    _holder.add_child(_viewport)
    _setup_model()
    _holder.gui_input.connect(_camera_input)
    var controls_scroll:=ScrollContainer.new()
    controls_scroll.custom_minimum_size.x=420
    controls_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
    controls_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    area.add_child(controls_scroll)
    var right:=VBoxContainer.new()
    right.custom_minimum_size.x=395
    right.add_theme_constant_override("separation",8)
    controls_scroll.add_child(right)
    _build_controls(right)
    _refresh_controls()
    _apply_visibility()
    _play("Rest")
    _set_status("Choose a piece and adjust it; Save Fitting writes a JSON file.")
    if OS.has_environment("FOH_ARMOR_CAPTURE"):
        call_deferred("_capture")

func _setup_model()->void:
    var ambient:=WorldEnvironment.new()
    var world:=Environment.new()
    world.background_mode=Environment.BG_COLOR
    world.background_color=Color("#292b31")
    world.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    world.ambient_light_color=Color("#d7d6d1")
    world.ambient_light_energy=0.9
    ambient.environment=world
    _viewport.add_child(ambient)
    var key:=DirectionalLight3D.new()
    key.rotation_degrees=Vector3(-38,28,0)
    key.light_energy=1.5
    _viewport.add_child(key)
    var fill:=DirectionalLight3D.new()
    fill.rotation_degrees=Vector3(-20,-130,0)
    fill.light_energy=0.35
    _viewport.add_child(fill)
    _avatar=FEMALE_TRIAL.instantiate()
    _viewport.add_child(_avatar)
    _animator=_avatar.find_child("AnimationPlayer",true,false) as AnimationPlayer
    var rigs:=_avatar.find_children("*","Skeleton3D",true,false)
    _rig=rigs[0] as Skeleton3D if not rigs.is_empty() else null
    for part in _avatar.find_children("*","MeshInstance3D",true,false):
        if part is MeshInstance3D:
            for index in PIECES.size():
                if part.name==PIECES[index]["node"]:
                    _pieces[part.name]=part
                    _originals[part.name]=part.transform
    _valid=_rig!=null and _rig.get_bone_count()==EXPECTED_BONES and _pieces.size()==PIECES.size()
    _camera=Camera3D.new()
    _camera.current=true
    _camera.projection=Camera3D.PROJECTION_ORTHOGONAL
    _camera.size=2.4
    _camera.position=Vector3(0,1.0,3.25)
    _viewport.add_child(_camera)
    _camera.look_at(Vector3(0,0.85,0),Vector3.UP)
    if not _valid:
        push_error("ARMOR_FITTING_RIG_GATE_FAILED: source 28-bone rig or eight pieces missing.")

func _build_controls(parent:VBoxContainer)->void:
    parent.add_child(_label("Armor piece",20,GOLD))
    _selector=OptionButton.new()
    _selector.custom_minimum_size.y=34
    _selector.add_theme_stylebox_override("normal",_style())
    parent.add_child(_selector)
    for item in PIECES:
        _selector.add_item(str(item["name"]))
    _selector.item_selected.connect(_choose_piece)
    var view_buttons:=HBoxContainer.new()
    parent.add_child(view_buttons)
    view_buttons.add_child(_button("Front",func():_avatar.rotation.y=0.0))
    view_buttons.add_child(_button("Side",func():_avatar.rotation.y=PI/2.0))
    view_buttons.add_child(_button("Rear",func():_avatar.rotation.y=PI))
    var views:=HBoxContainer.new()
    parent.add_child(views)
    var body:=CheckBox.new()
    body.text="Show body"
    body.button_pressed=true
    views.add_child(body)
    body.toggled.connect(func(on:bool):_show_base=on;_apply_visibility())
    var solo:=CheckBox.new()
    solo.text="Only selected"
    views.add_child(solo)
    solo.toggled.connect(func(on:bool):_only_selected=on;_apply_visibility())
    var mirror:=CheckBox.new()
    mirror.text="Mirror paired pieces"
    mirror.button_pressed=true
    parent.add_child(mirror)
    mirror.toggled.connect(func(on:bool):_pair_mode=on)
    _pan_mode=CheckBox.new()
    _pan_mode.text="Left-drag pans instead of rotates"
    parent.add_child(_pan_mode)
    parent.add_child(_label("Animation test",20,GOLD))
    var anims:=HBoxContainer.new()
    parent.add_child(anims)
    for name in ["Rest","Walking","Running","Pause"]:
        anims.add_child(_button(name,_play.bind(name)))
    _mode_label=_label("",13,DIM)
    parent.add_child(_mode_label)
    _timeline=HSlider.new()
    _timeline.min_value=0.0
    _timeline.max_value=1.0
    _timeline.step=0.01
    _timeline.custom_minimum_size.y=24
    parent.add_child(_timeline)
    _timeline.value_changed.connect(_seek_animation)
    parent.add_child(_label("Position (meters)",18,GOLD))
    for axis in ["PX","PY","PZ"]:
        _axis_control(parent,axis,-0.40,0.40,0.005,0.0)
    parent.add_child(_label("Rotation (degrees)",18,GOLD))
    for axis in ["RX","RY","RZ"]:
        _axis_control(parent,axis,-180.0,180.0,1.0,0.0)
    parent.add_child(_label("Scale per axis",18,GOLD))
    for axis in ["SX","SY","SZ"]:
        _axis_control(parent,axis,0.50,1.60,0.01,1.0)
    var operations:=HBoxContainer.new()
    parent.add_child(operations)
    operations.add_child(_button("Reset Piece",_reset_piece))
    operations.add_child(_button("Reset All",_reset_all))
    var saved:=HBoxContainer.new()
    parent.add_child(saved)
    saved.add_child(_button("Save Fitting",_save))
    saved.add_child(_button("Load Saved",_load))
    var file_label:=_label("Saved to local armor_fit_adjustments.json. No gameplay changes.",12,DIM)
    file_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(file_label)
    _status=_label("",14,LIGHT)
    _status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(_status)

func _axis_control(parent:VBoxContainer,axis:String,min_:float,max_:float,step_:float,initial:float)->void:
    var row:=HBoxContainer.new()
    parent.add_child(row)
    var axis_label:=_label(axis.substr(1,1),16,LIGHT)
    axis_label.custom_minimum_size.x=24
    row.add_child(axis_label)
    var slider:=HSlider.new()
    slider.min_value=min_
    slider.max_value=max_
    slider.step=step_
    slider.value=initial
    slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    slider.custom_minimum_size.x=220
    row.add_child(slider)
    var number:=SpinBox.new()
    number.min_value=min_
    number.max_value=max_
    number.step=step_
    number.value=initial
    number.custom_minimum_size.x=100
    number.allow_greater=false
    number.allow_lesser=false
    row.add_child(number)
    _sliders[axis]=slider
    _numbers[axis]=number
    slider.value_changed.connect(_slider_changed.bind(axis))
    number.value_changed.connect(_number_changed.bind(axis))

func _default_adjustments()->Dictionary:
    return {"PX":0.0,"PY":0.0,"PZ":0.0,"RX":0.0,"RY":0.0,"RZ":0.0,"SX":1.0,"SY":1.0,"SZ":1.0}

var _adjustments:Dictionary={}

func _init_adjustments()->void:
    for item in PIECES:
        var name:String=str(item["node"])
        if not _adjustments.has(name):
            _adjustments[name]=_default_adjustments()

func _choose_piece(index:int)->void:
    _selected=index
    _refresh_controls()
    _apply_visibility()

func _refresh_controls()->void:
    _init_adjustments()
    var name:String=str(PIECES[_selected]["node"])
    var values:Dictionary=_adjustments[name]
    _updating=true
    for axis in AXES:
        var value:float=float(values.get(axis,1.0 if axis.begins_with("S") else 0.0))
        if _sliders.has(axis):(_sliders[axis] as HSlider).set_value_no_signal(value)
        if _numbers.has(axis):(_numbers[axis] as SpinBox).set_value_no_signal(value)
    _updating=false
    if _status!=null:
        _set_status("Editing "+str(PIECES[_selected]["name"]))

func _slider_changed(value:float,axis:String)->void:
    if _updating:return
    _set_axis(axis,value)

func _number_changed(value:float,axis:String)->void:
    if _updating:return
    _set_axis(axis,value)

func _set_axis(axis:String,value:float)->void:
    if _updating or not _valid:return
    var name:String=str(PIECES[_selected]["node"])
    (_adjustments[name] as Dictionary)[axis]=value
    _updating=true
    (_sliders[axis] as HSlider).set_value_no_signal(value)
    (_numbers[axis] as SpinBox).set_value_no_signal(value)
    _updating=false
    _apply_piece(name)
    var other:int=int(PIECES[_selected]["pair"])
    if _pair_mode and other>=0:
        var partner:String=str(PIECES[other]["node"])
        var reflected:float=value
        if axis=="PX" or axis=="RY" or axis=="RZ":
            reflected=-value
        (_adjustments[partner] as Dictionary)[axis]=reflected
        _apply_piece(partner)
    _set_status("Unsaved changes: "+str(PIECES[_selected]["name"]))

func _apply_piece(name:String)->void:
    if not _pieces.has(name):return
    var piece:MeshInstance3D=_pieces[name] as MeshInstance3D
    var defaults:Transform3D=_originals[name] as Transform3D
    var v:Dictionary=_adjustments[name]
    var pos:=Vector3(float(v["PX"]),float(v["PY"]),float(v["PZ"]))
    var angle:=Vector3(deg_to_rad(float(v["RX"])),deg_to_rad(float(v["RY"])),deg_to_rad(float(v["RZ"])))
    var size:=Vector3(float(v["SX"]),float(v["SY"]),float(v["SZ"]))
    var basis:=Basis.from_euler(angle).scaled(size)
    # Compensate for shared model origin so scaling stays near the actual armor piece.
    # The mesh and its source skin/bone maps remain unmodified.
    var center:Vector3=piece.mesh.get_aabb().get_center() if piece.mesh!=null else Vector3.ZERO
    var offset:Vector3=center-basis*center
    piece.transform=defaults*Transform3D(basis,pos+offset)

func _apply_all()->void:
    for item in PIECES:
        _apply_piece(str(item["node"]))

func _apply_visibility()->void:
    if _avatar==null:return
    var selected:String=str(PIECES[_selected]["node"])
    var paired:int=int(PIECES[_selected]["pair"])
    var paired_name:String=str(PIECES[paired]["node"]) if paired>=0 else ""
    for mesh in _avatar.find_children("*","MeshInstance3D",true,false):
        if mesh is MeshInstance3D:
            if mesh.name=="Mesh0":
                mesh.visible=_show_base
            elif _pieces.has(mesh.name):
                mesh.visible=not _only_selected or mesh.name==selected or (_pair_mode and mesh.name==paired_name)

func _play(which:String)->void:
    if _animator==null:
        _set_status("No animation player in the supplied source.")
        return
    if which=="Pause":
        if _animation=="Rest":return
        _paused=not _paused
        if _paused:_animator.pause()
        else:_animator.play()
        _update_mode_label()
        return
    _animation=which
    _paused=false
    _animator.stop()
    if which!="Rest":
        var found:String=""
        for clip in _animator.get_animation_list():
            if clip.to_lower().contains(which.to_lower()):
                found=clip
                break
        if found.is_empty():
            _set_status("Missing source animation: "+which)
        else:
            _animator.play(found)
            _animator.speed_scale=1.0
    _update_mode_label()

func _update_mode_label()->void:
    if _mode_label!=null:
        _mode_label.text="Animation: "+_animation+(" (paused)" if _paused else "")

func _seek_animation(value:float)->void:
    if _updating or _animator==null or _animation=="Rest":return
    if _animator.current_animation.is_empty():return
    var length_:float=_animator.current_animation_length
    if length_>0.0:
        _animator.seek(value*length_,true)
        _animator.pause()
        _paused=true
        _update_mode_label()

func _process(_delta:float)->void:
    if _animator==null or _timeline==null:return
    if _animation=="Rest" or _animator.current_animation_length<=0.0:return
    if _paused:return
    _updating=true
    _timeline.set_value_no_signal(_animator.current_animation_position/_animator.current_animation_length)
    _updating=false

func _camera_input(event:InputEvent)->void:
    if event is InputEventMouseButton:
        if event.button_index==MOUSE_BUTTON_LEFT:
            _dragging=event.pressed
        elif event.button_index==MOUSE_BUTTON_MIDDLE:
            _panning=event.pressed
        elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:
            _camera.size=maxf(0.65,_camera.size-0.15)
        elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
            _camera.size=minf(5.0,_camera.size+0.15)
    elif event is InputEventMouseMotion:
        var motion:=event as InputEventMouseMotion
        if _panning or (_dragging and _pan_mode!=null and _pan_mode.button_pressed):
            var factor:float=0.002*_camera.size
            _camera.position.x-=motion.relative.x*factor
            _camera.position.y+=motion.relative.y*factor
        elif _dragging:
            _avatar.rotation.y-=motion.relative.x*0.007

func _unhandled_key_input(event:InputEvent)->void:
    if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
        get_viewport().set_input_as_handled()
        get_tree().quit()

func _reset_piece()->void:
    var name:String=str(PIECES[_selected]["node"])
    _adjustments[name]=_default_adjustments()
    _apply_piece(name)
    if _pair_mode:
        var other:int=int(PIECES[_selected]["pair"])
        if other>=0:
            var sibling:String=str(PIECES[other]["node"])
            _adjustments[sibling]=_default_adjustments()
            _apply_piece(sibling)
    _refresh_controls()
    _set_status("Reset selected piece (not saved yet).")

func _reset_all()->void:
    for item in PIECES:
        _adjustments[str(item["node"])]=_default_adjustments()
    _apply_all()
    _refresh_controls()
    _set_status("Reset all pieces (not saved yet).")

func _save_path()->String:
    return _save_override if not _save_override.is_empty() else OUTPUT_PATH

func _snapshot()->Dictionary:
    _init_adjustments()
    var pieces:Dictionary={}
    for item in PIECES:
        var node_name:String=str(item["node"])
        pieces[node_name]=(_adjustments[node_name] as Dictionary).duplicate(true)
    var bone_names:Array[String]=[]
    if _rig!=null:
        for i in _rig.get_bone_count():
            bone_names.append(_rig.get_bone_name(i))
    return {
        "schema_version":1,
        "asset_id":"female_valkyrie_original_uv_eight_islands",
        "source_fitted_glb":"valkyrie_female_rig_fit_trial.glb",
        "skeleton_bones":bone_names,
        "approval_state":"review_only",
        "pieces":pieces
    }

func _save()->void:
    if not _valid:
        _set_status("BLOCKED: original skeleton/armor piece validation failed.")
        return
    var path:String=_save_path()
    var output:=FileAccess.open(path,FileAccess.WRITE)
    if output==null:
        _set_status("SAVE FAILED: "+str(FileAccess.get_open_error()))
        return
    output.store_string(JSON.stringify(_snapshot(),"  ")+"\n")
    output.flush()
    output.close()
    _set_status("Saved all eight pieces: "+path)
    print("ARMOR_FIT_SAVED ",path)

func _load()->void:
    if not _valid:
        _set_status("BLOCKED: source rig or pieces missing.")
        return
    var path:String=_save_path()
    if not FileAccess.file_exists(path):
        _set_status("No saved fitting exists yet.")
        return
    var file:=FileAccess.open(path,FileAccess.READ)
    if file==null:
        _set_status("READ FAILED: "+str(FileAccess.get_open_error()))
        return
    var json:=JSON.new()
    var error:Error=json.parse(file.get_as_text())
    if error!=OK or not json.data is Dictionary:
        _set_status("Saved fitting is not valid JSON.")
        return
    var data:Dictionary=json.data
    if int(data.get("schema_version",0))!=1 or str(data.get("asset_id",""))!="female_valkyrie_original_uv_eight_islands":
        _set_status("Saved fitting belongs to a different model.")
        return
    var original_bones:Array=_snapshot()["skeleton_bones"]
    if data.get("skeleton_bones",[])!=original_bones:
        _set_status("BLOCKED: complete source bone map does not match.")
        return
    var parts_data:Variant=data.get("pieces",{})
    if not parts_data is Dictionary:
        _set_status("Bad saved fitting piece data.")
        return
    var loaded:Dictionary={}
    for item in PIECES:
        var name:String=str(item["node"])
        var source:Variant=(parts_data as Dictionary).get(name,{})
        if not source is Dictionary:
            _set_status("Incomplete saved fitting: "+name)
            return
        var fit:Dictionary=_default_adjustments()
        for key in AXES:
            var value:Variant=(source as Dictionary).get(key,null)
            if not (value is float or value is int):
                _set_status("Missing adjustment "+name+"."+key)
                return
            var numeric:float=float(value)
            var minimum:float=(_sliders[key] as HSlider).min_value
            var maximum:float=(_sliders[key] as HSlider).max_value
            if not is_finite(numeric) or numeric<minimum or numeric>maximum:
                _set_status("Out-of-range adjustment "+name+"."+key)
                return
            fit[key]=numeric
        loaded[name]=fit
    _adjustments=loaded
    _apply_all()
    _refresh_controls()
    _set_status("Loaded all saved adjustments from "+path)
    print("ARMOR_FIT_LOADED ",path)

func _set_status(message:String)->void:
    if _status!=null:_status.text=message
    print("ARMOR_FITTING_ROOM ",message)

func _capture()->void:
    for i in 24:
        await get_tree().process_frame
    var path:String="G:/ChatGPT Projects/Forests of Hell/Leather Armor Extraction Review/Female Original UV Armor Fitting Review/armor_fitting_room_gpu.png"
    var error:Error=get_viewport().get_texture().get_image().save_png(path)
    if error!=OK:
        printerr("ARMOR_FITTING_ROOM_GPU_FAIL ",error)
        get_tree().quit(1)
        return
    print("ARMOR_FITTING_ROOM_GPU_OK ",path)
    get_tree().quit(0)

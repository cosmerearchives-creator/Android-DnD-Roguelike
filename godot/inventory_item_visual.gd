extends Control
## Source-derived original-item thumbnails. A viewport is created only for a
## real weapon mesh, and a missing-image marker is the only non-model fallback.
const MODEL=preload("res://inventory_item_preview.gd")
static var _viewports:Dictionary={}
static var _missing:Dictionary={}
static var _failed:Dictionary={}
static var _max_previews:int=10

static func clear_previews()->void:
    for viewport in _viewports.values():
        if is_instance_valid(viewport):
            viewport.queue_free()
    _viewports.clear()
    _failed.clear()

static func add_item_visual(parent:Control,id:String,location:Vector2,dimensions:Vector2)->Control:
    var holder:=Control.new()
    holder.name="InventoryItemVisual"
    holder.mouse_filter=Control.MOUSE_FILTER_IGNORE
    holder.position=location
    holder.size=dimensions
    parent.add_child(holder)
    var equipment_icon:=preload("res://inventory_data.gd").equipment_icon(id)
    if equipment_icon:
        var icon:=TextureRect.new()
        # Allow shrinking before sizing, or the icon draws at full image size.
        icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
        icon.texture=equipment_icon
        icon.size=dimensions
        icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
        holder.add_child(icon)
        return holder
    var path:String=MODEL.model_path(id)
    if path.is_empty() or DisplayServer.get_name()=="headless" or (_viewports.size()>=_max_previews and not _viewports.has(id)):
        holder.add_child(MODEL.make_image_marker(dimensions))
        return holder
    var material:Texture2D=(_viewports[id] as SubViewport).get_texture() if _viewports.has(id) else null
    if material==null and not _failed.has(id):
        # Persistent, small shared SubViewport thumbnails render just one copy
        # of each distinct owned item. They are only used in non-headless mode.
        var source:=load(path) as PackedScene
        var item:=source.instantiate() as Node3D if source!=null else null
        if item!=null:
            var info:Dictionary={"found":false}
            MODEL._collect_bounds(item,Transform3D.IDENTITY,info)
            if bool(info.get("found",false)):
                var bounds:AABB=info["bounds"]
                var radius:float=maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
                if radius>0.0001:
                    var viewport:=SubViewport.new()
                    viewport.size=Vector2i(192,192)
                    viewport.transparent_bg=true
                    viewport.own_world_3d=true
                    viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
                    viewport.process_mode=Node.PROCESS_MODE_ALWAYS
                    var root:=Node3D.new()
                    viewport.add_child(root)
                    item.rotation_degrees=Vector3(-55,30,-24)
                    item.scale=Vector3.ONE*(2.05/radius)
                    item.position=-bounds.get_center()*(2.05/radius)
                    root.add_child(item)
                    var env:=WorldEnvironment.new()
                    env.environment=Environment.new()
                    env.environment.background_mode=Environment.BG_COLOR
                    env.environment.background_color=Color(0,0,0,0)
                    env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
                    env.environment.ambient_light_color=Color(1,0.95,0.85)
                    env.environment.ambient_light_energy=0.72
                    root.add_child(env)
                    var light:=DirectionalLight3D.new()
                    light.rotation_degrees=Vector3(-35,35,0)
                    light.light_energy=1.8
                    root.add_child(light)
                    var camera:=Camera3D.new()
                    camera.projection=Camera3D.PROJECTION_ORTHOGONAL
                    camera.size=2.2
                    camera.position=Vector3(1.25,0.95,4)
                    root.add_child(camera)
                    camera.look_at_from_position(Vector3(1.25,0.95,4),Vector3.ZERO)
                    camera.current=true
                    _viewports[id]=viewport
                    # Put live viewports under the root instead of the tile.
                    # Tiles are recreated during sort/tab navigation, but the
                    # camera and model are loaded exactly once for this session.
                    parent.get_tree().root.add_child(viewport)
                    material=viewport.get_texture()
            if material==null:item.free()
        if material==null:_failed[id]=true
    if material==null:
        holder.add_child(MODEL.make_image_marker(dimensions))
        return holder
    var picture:=TextureRect.new()
    picture.name="ActualModelPreview"
    picture.texture=material
    picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    picture.size=dimensions
    picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
    holder.add_child(picture)
    return holder

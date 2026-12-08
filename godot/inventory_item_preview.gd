extends RefCounted
## Thumbnails are derived solely from the supplied 3D item assets.
## No legacy sprite-atlas icon is used for owned items without a valid model.
const WEAPONS=preload("res://weapon_catalog.gd")
static var _cache:Dictionary={}
static var _failed:Dictionary={}
static var _rendering:Dictionary={}
static var _generated:int=0
const MAX_THUMBNAILS:=40

static func model_path(id:String)->String:
    # The Gnome staff is a user-supplied, full-quality hub asset, not in the
    # legacy weapon catalogue. Use its original model for item thumbnails.
    if id=="mindcrystal_staff":
        var supplied:="res://assets/hub_v1/staff.glb"
        return supplied if ResourceLoader.exists(supplied) else ""
    if id=="sunforged_aegis":return "res://assets/final_character_weapons/sunforged_aegis.glb"
    var entries:Array=WEAPONS.variants(id)
    if entries.is_empty():return ""
    var path:String=str((entries[0] as Dictionary).get("path",""))
    if not (path.begins_with("res://assets/weapons/") or path.begins_with("res://assets/final_character_weapons/")) or not path.ends_with(".glb"):return ""
    return path if ResourceLoader.exists(path) else ""

static func make_image_marker(size:Vector2=Vector2(64,64))->Control:
    var root:=Control.new()
    root.name="MissingItemImage"
    root.custom_minimum_size=size
    root.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var icon:=Label.new()
    icon.name="MissingImageSymbol"
    icon.text="▧"
    icon.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    icon.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    icon.size=size
    icon.add_theme_font_size_override("font_size",int(minf(size.x,size.y)*0.66))
    icon.add_theme_color_override("font_color",Color("#947d65"))
    root.add_child(icon)
    var slash:=Line2D.new()
    slash.name="UnavailableSlash"
    slash.width=2.5
    slash.default_color=Color("#b97e65")
    slash.add_point(size*Vector2(0.16,0.82))
    slash.add_point(size*Vector2(0.83,0.17))
    root.add_child(slash)
    return root

static func _collect_bounds(node:Node3D,parent:Transform3D,accumulator:Dictionary)->void:
    var transform:=parent*node.transform
    if node is MeshInstance3D and (node as MeshInstance3D).mesh!=null:
        var bbox:AABB=(node as MeshInstance3D).get_aabb()
        for i in 8:
            var point:Vector3=transform*bbox.get_endpoint(i)
            if not bool(accumulator.get("found",false)):
                accumulator["bounds"]=AABB(point,Vector3.ZERO)
                accumulator["found"]=true
            else:
                accumulator["bounds"]=(accumulator["bounds"] as AABB).expand(point)
    for child in node.get_children():
        if child is Node3D:
            _collect_bounds(child,transform,accumulator)

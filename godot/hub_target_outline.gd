extends MeshInstance3D
## Lightweight yellow outline made from twelve world-space bounding-box edges.
## No body material changes, shader variants, or source mesh modification.
const YELLOW=Color(1.0,0.85,0.08,1.0)
func _ready()->void:
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var lines:=ImmediateMesh.new()
    mesh=lines
    var material:=StandardMaterial3D.new()
    material.albedo_color=YELLOW
    material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    material.no_depth_test=false
    material.vertex_color_use_as_albedo=false
    material.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
    material.render_priority=1
    material_override=material
    rebuild()
func rebuild()->void:
    var lines:=mesh as ImmediateMesh
    if lines==null:return
    lines.clear_surfaces()
    var source:Node3D=get_parent() as Node3D
    if source==null:return
    var bbox:=AABB(Vector3(-0.37,0.0,-0.37),Vector3(0.74,1.85,0.74))
    var skins:=[source]
    var high:float=1.85
    var low:float=0.0
    var half:float=0.37
    var skeleton:=source.find_child("Skeleton3D",true,false) as Skeleton3D
    if skeleton!=null:
        high=2.2
    var corners:PackedVector3Array=PackedVector3Array([
        Vector3(-half,low,-half),Vector3(half,low,-half),
        Vector3(half,low,half),Vector3(-half,low,half),
        Vector3(-half,high,-half),Vector3(half,high,-half),
        Vector3(half,high,half),Vector3(-half,high,half)])
    lines.surface_begin(Mesh.PRIMITIVE_LINES)
    for pair in [[0,1],[1,2],[2,3],[3,0],[4,5],[5,6],[6,7],[7,4],[0,4],[1,5],[2,6],[3,7]]:
        lines.surface_add_vertex(corners[pair[0]])
        lines.surface_add_vertex(corners[pair[1]])
    lines.surface_end()

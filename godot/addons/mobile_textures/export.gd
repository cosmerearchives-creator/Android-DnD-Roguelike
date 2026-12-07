@tool
extends EditorExportPlugin
const MANIFEST="res://mobile_texture_manifest.json"
var baseline:Dictionary={}

func _get_name()->String:
    return "MobileTextureBaseline"

func _begin_customize_resources(_platform:EditorExportPlatform,features:PackedStringArray)->bool:
    return "android" in features

func _get_customization_configuration_hash()->int:
    return FileAccess.get_file_as_string(MANIFEST).hash()

func _customize_resource(resource:Resource,path:String)->Resource:
    if not resource is Texture2D:return null
    if baseline.is_empty():
        var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
        baseline=data.get("textures",{})
    var source:String=path if not path.is_empty() else resource.resource_path
    if not baseline.has(source):return null
    return load(str(baseline[source]["mobile"]))

func _export_file(path:String,_type:String,features:PackedStringArray)->void:
    if "android" not in features and path.begins_with("res://mobile_textures/"):
        skip()

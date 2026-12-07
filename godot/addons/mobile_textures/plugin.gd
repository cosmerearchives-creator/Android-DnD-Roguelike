@tool
extends EditorPlugin
var mobile_export:EditorExportPlugin
func _enter_tree()->void:
    mobile_export=preload("res://addons/mobile_textures/export.gd").new()
    add_export_plugin(mobile_export)
func _exit_tree()->void:
    remove_export_plugin(mobile_export)

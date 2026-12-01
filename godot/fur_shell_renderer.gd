extends RefCounted
## Skinned shell layers share the existing original authored Mesh and skeleton.
## No new rig, bone mapping, geometry conversion or texture downscaling.
const SOURCE_SHADER=preload("res://fur_shell_layer.gdshader")
const UNDERCOAT="res://assets/appearance/Bugbear_Fur_Undercoat_Mask.png"
const GUARD="res://assets/appearance/Bugbear_Fur_Shell_Mask.png"
const COLOR="res://assets/appearance/bugbear_fur_tile.png"
const ROOT_NAME="FurShellLayers"
const MAX_UNDER=5
const MAX_GUARD=3

static func _get_root(body:MeshInstance3D)->Node3D:
	var old:=body.get_node_or_null(ROOT_NAME) as Node3D
	if old!=null:return old
	var root:=Node3D.new()
	root.name=ROOT_NAME
	body.add_child(root)
	return root

static func clear(body:MeshInstance3D)->void:
	var root:=body.get_node_or_null(ROOT_NAME)
	if root!=null:
		body.remove_child(root)
		root.queue_free()

static func configure(body:MeshInstance3D,source_material:BaseMaterial3D,appearance:Dictionary)->void:
	if body==null or body.mesh==null:return
	var active:=bool(appearance.get("fur_enabled",false))
	if not active:
		clear(body)
		return
	var under_texture:=load(UNDERCOAT) as Texture2D
	var guard_texture:=load(GUARD) as Texture2D
	var color_texture:=load(COLOR) as Texture2D
	if under_texture==null or guard_texture==null or color_texture==null:
		push_error("Missing original user-supplied shell fur masks")
		clear(body)
		return
	var root:=_get_root(body)
	# The shell geometry is a zero-copy reference to the original skinned mesh.
	# As children of the original MeshInstance3D, each shell inherits the
	# model's original Skeleton3D and current visual transform; no new bones.
	for spec in [{"name":"Undercoat","mask":under_texture,"layers":MAX_UNDER,
					"length":clampf(float(appearance.get("fur_under_length",0.005)),0.0,0.015),
					"compact":1.0,"fade":1.0,
					"density":clampf(float(appearance.get("fur_under_density",0.65)),0.0,1.0)},
				 {"name":"GuardHair","mask":guard_texture,"layers":MAX_GUARD,
					"length":clampf(float(appearance.get("fur_guard_length",0.035)),0.0,0.14),
					"compact":0.0,"fade":0.25,
					"density":clampf(float(appearance.get("fur_guard_density",0.5)),0.0,1.0)}]:
		for layer in range(int(spec.layers)):
			var node_name:String="%s_%02d" % [spec.name,layer]
			var instance:=root.get_node_or_null(node_name) as MeshInstance3D
			if instance==null:
				instance=MeshInstance3D.new()
				instance.name=node_name
				root.add_child(instance)
			instance.mesh=body.mesh
			# Skinned body shells keep the original rig/weights. Rigid ear shells
			# instead follow their already-attached head-bone parent transform.
			if body.skin!=null and not body.skeleton.is_empty():
				instance.skin=body.skin
				instance.skeleton=instance.get_path_to(body.get_node(body.skeleton))
			else:
				instance.skin=null
				instance.skeleton=NodePath("")
			var shader:=instance.material_override as ShaderMaterial
			if shader==null:
				shader=ShaderMaterial.new()
				shader.shader=SOURCE_SHADER
				instance.material_override=shader
			shader.set_shader_parameter("coat_mask",spec.mask)
			shader.set_shader_parameter("fur_color_texture",color_texture)
			shader.set_shader_parameter("skin_texture",source_material.albedo_texture)
			shader.set_shader_parameter("fur_color",appearance.get("fur_color",Color("#9d8066")))
			shader.set_shader_parameter("ear_surface",bool(appearance.get("_is_ear",false)))
			shader.set_shader_parameter("head_surface",bool(appearance.get("_is_head",false)))
			shader.set_shader_parameter("gith_vertical_axis",float(appearance.get("_gith_vertical_axis",0.0)))
			shader.set_shader_parameter("inner_ear_fur_multiplier",0.2)
			shader.set_shader_parameter("fur_tiling",float(appearance.get("fur_tiling",18.0)))
			shader.set_shader_parameter("fur_length",spec.length)
			shader.set_shader_parameter("fur_density",spec.density)
			shader.set_shader_parameter("shell_fraction",float(layer+1)/float(spec.layers))
			shader.set_shader_parameter("shell_count",float(spec.layers))
			shader.set_shader_parameter("shell_compaction",float(spec.compact))
			shader.set_shader_parameter("shell_tip_fade",float(spec.fade))
			instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

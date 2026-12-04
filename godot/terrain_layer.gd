extends Node3D
## Lightweight six-biome 5-foot tile map. No legacy imported terrain or ground-cover models.
## All six lossless source tiles and 47-way blob atlases are under res://generated_ground/.
const CELL := 1.524
const KINDS := ["grass", "dirt", "leaves", "moss", "mud", "rocky"]
const MIN_X := -73
const MAX_X := 72
const MIN_Z := -73
const MAX_Z := 72
const STORAGE := "user://terrain_blending.cfg"
var terrain_counts:Dictionary = {}
var blend_inches:float = 6.0
var material:ShaderMaterial = ShaderMaterial.new()

func _ready() -> void:
    name = "TerrainLayer"
    var config := ConfigFile.new()
    if config.load(STORAGE) == OK:
        blend_inches = clampf(float(config.get_value("terrain", "edge_blend_inches", 6.0)), 0.0, 30.0)
    var image := Image.create(MAX_X-MIN_X+1, MAX_Z-MIN_Z+1, false, Image.FORMAT_R8)
    for x in range(MIN_X,MAX_X+1):
        for z in range(MIN_Z,MAX_Z+1):
            var kind:String = _type_at(x,z)
            image.set_pixel(x-MIN_X,z-MIN_Z,Color(float(KINDS.find(kind)+1)/255.0,0.0,0.0))
            terrain_counts[kind]=int(terrain_counts.get(kind,0))+1
    material.shader = preload("res://terrain_ground.gdshader")
    material.set_shader_parameter("ground_atlas",preload("res://generated_ground/six_terrain_atlas.png"))
    material.set_shader_parameter("biome_map",ImageTexture.create_from_image(image))
    material.set_shader_parameter("map_origin",Vector2(MIN_X,MIN_Z))
    material.set_shader_parameter("cell_size",CELL)
    material.set_shader_parameter("blend_inches",blend_inches)

func set_blend_inches(value:float) -> void:
    blend_inches = clampf(value,0.0,30.0)
    material.set_shader_parameter("blend_inches",blend_inches)
    var config := ConfigFile.new()
    config.set_value("terrain","edge_blend_inches",blend_inches)
    config.save(STORAGE)

func _cell_enabled(x:int,z:int) -> bool:
    return x>=MIN_X and x<=MAX_X and z>=MIN_Z and z<=MAX_Z

func _type_at(x:int,z:int) -> String:
    # Larger coherent patches and a traversable dirt path avoid noisy checkerboards.
    if x>=0 and x<=10 and absi(z)<=1:return "dirt"
    var field:float=sin(float(x)*0.118+0.7)*0.67+cos(float(z)*0.153-0.8)*0.56
    field+=sin(float(x+z)*0.073+0.9)*0.41+cos(float(x-z)*0.046)*0.26
    if field< -1.02:return "mud"
    if field< -0.57:return "rocky"
    if field< -0.12:return "dirt"
    if field< 0.31:return "leaves"
    if field< 0.78:return "moss"
    return "grass"

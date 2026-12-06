extends RefCounted
## One appearance and tile density for both the real hub and creation clearing.
## The original source is loaded losslessly and no image is resampled.
const GRASS=preload("res://generated_ground/grass.png")
const TILE_METERS:float=1.524
static func make(size:Vector2)->StandardMaterial3D:
    var result:=StandardMaterial3D.new()
    result.albedo_texture=GRASS
    result.albedo_color=Color("#c2cbbc")
    result.roughness=1.0
    result.uv1_scale=Vector3(size.x/TILE_METERS,size.y/TILE_METERS,1)
    result.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    return result

shader_type spatial;
// Six new generic albedo tiles use world-space UVs, no imported PBR textures.
// Four nearest biome samples continuously cover all side/corner combinations.
uniform sampler2D ground_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D biome_map : filter_nearest, repeat_disable;
uniform vec2 map_origin = vec2(-73.0,-73.0);
uniform float cell_size = 1.524;
uniform float blend_inches = 6.0;
varying vec2 world_ground;
void vertex() {
    world_ground=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
int biome(ivec2 cell) {
    ivec2 at=clamp(cell-ivec2(map_origin),ivec2(0),textureSize(biome_map,0)-ivec2(1));
    return clamp(int(round(texelFetch(biome_map,at,0).r*255.0)),1,6);
}
vec3 surface(int kind,vec2 point) {
    int index=clamp(kind-1,0,5);
    vec2 grid=vec2(float(index%3),float(index/3));
    // Four-pixel wrap gutters prevent neighbor sampling from atlas bleeding.
    vec2 p=fract(point*.57);
    vec2 uv=(grid*520.0+vec2(4.5)+p*511.0)/vec2(1560.0,1040.0);
    return texture(ground_atlas,uv).rgb;
}
void fragment() {
    // Smooth globally coherent warped boundaries, no seams at the 5-foot joins.
    vec2 warp=vec2(
        sin(world_ground.y*1.77+sin(world_ground.x*0.83)*1.7),
        cos(world_ground.x*1.46+cos(world_ground.y*0.91)*1.6)
    )*.085;
    vec2 grid=(world_ground+warp)/cell_size-vec2(.5);
    ivec2 base=ivec2(floor(grid));
    vec2 f=fract(grid);
    float width=clamp(blend_inches*.0254/cell_size,.018,.48);
    vec2 blend=smoothstep(vec2(.5-width),vec2(.5+width),f);
    vec3 a=surface(biome(base),world_ground);
    vec3 b=surface(biome(base+ivec2(1,0)),world_ground);
    vec3 c=surface(biome(base+ivec2(0,1)),world_ground);
    vec3 d=surface(biome(base+ivec2(1,1)),world_ground);
    ALBEDO=mix(mix(a,b,blend.x),mix(c,d,blend.x),blend.y);
    ROUGHNESS=.96;
    METALLIC=0.0;
}

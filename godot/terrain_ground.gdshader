shader_type spatial;
render_mode cull_disabled;
// Six new generic albedo tiles use world-space UVs, no imported PBR textures.
// Four nearest biome samples continuously cover all side/corner combinations.
uniform sampler2D ground_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D biome_map : filter_nearest, repeat_disable;
uniform vec2 map_origin = vec2(-73.0,-73.0);
uniform float cell_size = 1.524;
uniform float blend_inches = 6.0;
uniform bool hub_ground=false;
uniform sampler2D single_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform float ground_limit=110.0;
uniform bool character_priority=false;
uniform vec2 character_bottom;
uniform vec2 character_top;
uniform float character_radius=0.02;
uniform float screen_aspect=1.7778;
uniform float character_view_depth=0.0;
varying vec2 world_ground;
varying float is_blade;
varying float blade_height;
void vertex() {
    world_ground=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
    is_blade=COLOR.r;
    blade_height=COLOR.g;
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
bool hub_clear(vec2 p) {
    if (abs(p.y+2.0)<2.1 && p.x>-29.0 && p.x<33.0) return true;
    if (abs(p.x-29.0)<4.0 && p.y>-14.0 && p.y<15.0) return true;
    if (abs(p.x+8.0)<2.0 && p.y>0.0 && p.y<23.0) return true;
    if (distance(p,vec2(8.5,1.5))<3.3 || distance(p,vec2(4.2,1.5))<2.0 || distance(p,vec2(1.1,3.45))<2.0) return true;
    if (distance(p,vec2(37.0,-4.0))<3.0 || distance(p,vec2(40.0,3.0))<2.0 || distance(p,vec2(39.0,10.0))<2.0) return true;
    return false;
}
void fragment() {
    if (abs(world_ground.x)>ground_limit || abs(world_ground.y)>ground_limit) discard;
    if (is_blade>0.5) {
        if (hub_ground && hub_clear(world_ground)) discard;
        // Exclude blades from the character's projected body envelope only.
        // Ordinary depth testing still makes walls and objects occlude the hero.
        if (character_priority && -VERTEX.z<character_view_depth+0.5) {
            vec2 aspect=vec2(screen_aspect,1.0);
            vec2 a=character_bottom*aspect;
            vec2 b=character_top*aspect;
            vec2 p=SCREEN_UV*aspect;
            vec2 axis=b-a;
            float t=clamp(dot(p-a,axis)/max(dot(axis,axis),0.000001),0.0,1.0);
            if (distance(p,a+axis*t)<character_radius) discard;
        }
        if (!hub_ground) {
            int kind=biome(ivec2(floor(world_ground/cell_size)));
            if (kind!=1 && kind!=4) discard;
        }
    }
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
    if (hub_ground) ALBEDO=texture(single_grass,world_ground/1.524).rgb*vec3(0.76,0.80,0.74);
    if (is_blade>0.5) ALBEDO=mix(vec3(0.12,0.23,0.04),vec3(0.42,0.56,0.16),blade_height);
    ROUGHNESS=.96;
    METALLIC=0.0;
}

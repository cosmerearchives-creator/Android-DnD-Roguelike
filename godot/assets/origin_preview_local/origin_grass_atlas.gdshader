shader_type spatial;
render_mode cull_back, depth_draw_opaque;

// Original 2048px source atlases retained unchanged; only their grass quadrant is sampled.
uniform sampler2D grass_albedo_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grass_orm_atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D grass_normal_atlas : hint_normal, filter_linear_mipmap, repeat_disable;
uniform vec2 atlas_min = vec2(0.018, 0.405);
uniform vec2 atlas_size = vec2(0.55, 0.54);
uniform float mirrored_tiles = 24.0;
uniform float normal_intensity = 0.65;

void fragment() {
    vec2 phase = fract(UV * mirrored_tiles);
    vec2 mirrored = 1.0 - abs(phase * 2.0 - 1.0);
    vec2 sampled_uv = atlas_min + atlas_size * mirrored;
    vec3 pbr = texture(grass_orm_atlas, sampled_uv).rgb;
    ALBEDO = texture(grass_albedo_atlas, sampled_uv).rgb;
    AO = pbr.r;
    ROUGHNESS = pbr.g;
    METALLIC = pbr.b;
    NORMAL_MAP = texture(grass_normal_atlas, sampled_uv).rgb;
    NORMAL_MAP_DEPTH = normal_intensity;
}

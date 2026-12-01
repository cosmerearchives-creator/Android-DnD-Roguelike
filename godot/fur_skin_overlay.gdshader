shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D fur_texture : repeat_enable, filter_linear_mipmap;
uniform sampler2D fur_normal_texture : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float fur_depth : hint_range(0.0, 2.0) = 0.45;
uniform sampler2D skin_texture : repeat_disable, filter_linear_mipmap;
uniform vec4 fur_color : source_color = vec4(0.52, 0.36, 0.25, 1.0);
uniform float fur_tiling : hint_range(2.0, 40.0) = 18.0;
uniform float fur_opacity : hint_range(0.0, 1.0) = 0.88;
uniform bool ear_surface = false;
uniform float inner_ear_fur_multiplier : hint_range(0.0, 1.0) = 0.2;
// Rigid race heads can be textureless. Match the original facial-pigment
// coordinates to prevent fur on the eyes or lips without editing source GLBs.
uniform bool head_surface = false;
uniform float gith_vertical_axis = 0.0;
varying vec3 original_local_position;
varying vec3 original_local_normal;
void vertex() {
    original_local_position = VERTEX;
    original_local_normal = normalize(NORMAL);
}
float exposed_head_skin(vec3 pos) {
    // Same local-space basis as head_facial_colors.gdshader; UVs of the source
    // race heads are not reliable face-region masks.
    float elevation = mix(-pos.z, pos.y, gith_vertical_axis);
    float forward = mix(pos.y, pos.z, gith_vertical_axis);
    float face = smoothstep(0.10, 0.35, forward);
    float eye_radius = length((vec2(abs(pos.x),elevation)-vec2(0.230,0.290))/vec2(0.160,0.070));
    float lip_radius = length((vec2(pos.x,elevation)-vec2(0.0,-0.142))/vec2(0.245,0.075));
    float protected_face = max(1.0-smoothstep(0.86,1.14,eye_radius),
                               1.0-smoothstep(0.86,1.14,lip_radius))*face;
    return 1.0-clamp(protected_face,0.0,1.0);
}
void fragment() {
    float skin_mask = 1.0;
    if (head_surface) {
        skin_mask = exposed_head_skin(original_local_position);
    } else {
        vec3 skin_sample = texture(skin_texture, UV).rgb;
        // Body textures still exclude their existing eye/background UV islands.
        skin_mask = smoothstep(0.32,0.41,skin_sample.r-skin_sample.b);
        skin_mask *= smoothstep(0.58,0.78,skin_sample.r);
    }
    if (ear_surface) {
        // Original ear mesh faces forward (+Z) on the interior. Smooth normal
        // falloff gives ~80% less coat on the inner surface without editing
        // user-provided ear topology, UVs, PBR textures or skeleton.
        float inside = smoothstep(0.10, 0.65, original_local_normal.z);
        skin_mask = mix(1.0, inner_ear_fur_multiplier, inside);
    }
    // The user's source PNG is a baked fur atlas with large black UV gaps,
    // NOT a seamless texture. Repeat one original-resolution clean fur island
    // using mirrored UVs: no black areas, no scaling or image recompression.
    vec2 mirrored = 1.0 - abs(fract(UV * fur_tiling) * 2.0 - 1.0);
    vec2 clean_uv = vec2(0.36, 0.74) + mirrored * vec2(0.17, 0.22);
    vec3 fur_sample = texture(fur_texture, clean_uv).rgb;
    float lightness = dot(fur_sample, vec3(0.2126,0.7152,0.0722));
    // Preserve the source fur micro-contrast while allowing independent tint.
    float relief = clamp(lightness / 0.23, 0.28, 1.8);
    ALBEDO = clamp(fur_color.rgb * relief, vec3(0.0), vec3(1.0));
    // Godot expects normal-map RGB in its encoded 0..1 tangent-space form.
    NORMAL_MAP=texture(fur_normal_texture,fract(UV * fur_tiling)).rgb;
    NORMAL_MAP_DEPTH=fur_depth;
    ROUGHNESS = 0.95;
    ALPHA = fur_opacity * skin_mask;
}

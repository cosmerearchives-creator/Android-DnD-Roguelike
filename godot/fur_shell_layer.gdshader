shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D coat_mask : repeat_enable, filter_linear_mipmap;
uniform sampler2D skin_texture : repeat_disable, filter_linear_mipmap;
uniform sampler2D fur_color_texture : repeat_enable, filter_linear_mipmap;
uniform vec4 fur_color : source_color = vec4(0.62, 0.47, 0.36, 1.0);
uniform float fur_tiling : hint_range(2.0,40.0) = 18.0;
uniform float fur_length : hint_range(0.0,0.14) = 0.025;
uniform float fur_density : hint_range(0.0,1.0) = 0.65;
uniform float shell_fraction : hint_range(0.0,1.0) = 0.5;
uniform float shell_count : hint_range(1.0,12.0) = 5.0;
uniform float shell_compaction : hint_range(0.0,1.0) = 0.0;
uniform float shell_tip_fade : hint_range(0.0,1.0) = 0.0;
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
    // Compact undercoat shells closer to skin instead of sparse outer bands.
    float displacement_fraction = mix(shell_fraction, pow(shell_fraction, 1.85), shell_compaction);
    VERTEX += NORMAL * fur_length * displacement_fraction;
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
        vec3 skin = texture(skin_texture,UV).rgb;
        skin_mask = smoothstep(0.32,0.41,skin.r-skin.b) * smoothstep(0.58,0.78,skin.r);
    }
    if (ear_surface) {
        float inside = smoothstep(0.10,0.65,original_local_normal.z);
        skin_mask = mix(1.0,inner_ear_fur_multiplier,inside);
    }
    // Original artist masks have nonmatching border pixels. Mirror wrapping
    // closes all tile joins without modifying or resampling their originals.
    vec2 tile_uv = 1.0 - abs(fract(UV * fur_tiling)*2.0 - 1.0);
    // The supplied mask is a grayscale RGB image. Ignore its optional alpha:
    // black pixels must not acquire coverage from an opaque PNG alpha channel.
    float root_density = dot(texture(coat_mask,tile_uv).rgb,vec3(0.2126,0.7152,0.0722));
    float cutoff = mix(0.96,0.08,fur_density);
    float coverage = smoothstep(cutoff, min(1.0,cutoff+0.18), root_density);
    // Higher shells are thinner; lower shells preserve a dense undercoat.
    // Outer shells need stronger clipping for disconnected grayscale flecks.
    // Keep artist pixels untouched; increase alpha coverage threshold outward.
    float tip = shell_fraction * shell_fraction;
    float tip_threshold = mix(0.0,0.45 * tip,shell_tip_fade);
    coverage = smoothstep(tip_threshold, max(0.001,tip_threshold+0.18),coverage);
    coverage *= mix(1.0-shell_fraction*0.67,pow(1.0-shell_fraction,1.65),shell_tip_fade);
    ALPHA = coverage * skin_mask;
    ALPHA_SCISSOR_THRESHOLD = 0.16;
    vec2 mirrored = 1.0 - abs(fract(UV*fur_tiling)*2.0-1.0);
    vec2 clean_uv = vec2(0.36,0.74)+mirrored*vec2(0.17,0.22);
    float detail = dot(texture(fur_color_texture,clean_uv).rgb,vec3(0.2126,0.7152,0.0722));
    ALBEDO = fur_color.rgb * clamp(detail / 0.23,0.42,1.6);
    ROUGHNESS = 0.95;
}

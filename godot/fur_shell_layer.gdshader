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
void vertex() {
    VERTEX += NORMAL * fur_length * shell_fraction;
}
void fragment() {
    vec3 skin = texture(skin_texture,UV).rgb;
    float skin_mask = smoothstep(0.32,0.41,skin.r-skin.b) * smoothstep(0.58,0.78,skin.r);
    // Original artist masks have nonmatching border pixels. Mirror wrapping
    // closes all tile joins without modifying or resampling their originals.
    vec2 tile_uv = 1.0 - abs(fract(UV * fur_tiling)*2.0 - 1.0);
    // The supplied mask is a grayscale RGB image. Ignore its optional alpha:
    // black pixels must not acquire coverage from an opaque PNG alpha channel.
    float root_density = dot(texture(coat_mask,tile_uv).rgb,vec3(0.2126,0.7152,0.0722));
    float cutoff = mix(0.96,0.08,fur_density);
    float coverage = smoothstep(cutoff, min(1.0,cutoff+0.18), root_density);
    // Higher shells are thinner; lower shells preserve a dense undercoat.
    coverage *= 1.0 - shell_fraction * 0.67;
    ALPHA = coverage * skin_mask;
    ALPHA_SCISSOR_THRESHOLD = 0.16;
    vec2 mirrored = 1.0 - abs(fract(UV*fur_tiling)*2.0-1.0);
    vec2 clean_uv = vec2(0.36,0.74)+mirrored*vec2(0.17,0.22);
    float detail = dot(texture(fur_color_texture,clean_uv).rgb,vec3(0.2126,0.7152,0.0722));
    ALBEDO = fur_color.rgb * clamp(detail / 0.23,0.42,1.6);
    ROUGHNESS = 0.95;
}

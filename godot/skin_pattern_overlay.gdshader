shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

// A transparent extra pass over the original, unmodified skinned source.
// Markings are tied to authored surface UVs (not skinned/world-space VERTEX),
// so each skin point retains its exact pattern when every bone animates.
// Original full-resolution skin albedo and normal maps remain untouched.
uniform sampler2D skin_texture : source_color, filter_linear_mipmap;
uniform sampler2D source_normal : hint_normal, filter_linear_mipmap;
uniform vec4 skin_tint : source_color = vec4(1.0,1.0,1.0,1.0);
uniform vec4 skin_reference : source_color = vec4(0.941,0.624,0.447,1.0);
uniform bool olive_head = false;
uniform bool recolor_skin = false;
uniform bool use_source_normal = false;
uniform vec4 pattern_color : source_color = vec4(0.17, 0.13, 0.11, 1.0);
uniform int pattern_type : hint_range(0, 6) = 0;
uniform float pattern_scale : hint_range(0.25, 15.0) = 3.0;
uniform float pattern_coverage : hint_range(0.0, 1.0) = 0.45;
uniform float pattern_softness : hint_range(0.005, 0.35) = 0.08;
uniform float pattern_intensity : hint_range(0.0, 1.0) = 1.0;
uniform float pattern_seed : hint_range(0.0, 999.0) = 0.0;
uniform bool ear_surface = false;


float hash31(vec3 p) {
    return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
vec3 hash33(vec3 p) {
    return vec3(hash31(p + 1.31), hash31(p + 7.89), hash31(p + 23.71));
}
float value_noise(vec3 p) {
    vec3 id = floor(p);
    vec3 q = fract(p);
    q = q * q * (3.0 - 2.0 * q);
    float x00 = mix(hash31(id), hash31(id + vec3(1.0, 0.0, 0.0)), q.x);
    float x10 = mix(hash31(id + vec3(0.0, 1.0, 0.0)), hash31(id + vec3(1.0, 1.0, 0.0)), q.x);
    float x01 = mix(hash31(id + vec3(0.0, 0.0, 1.0)), hash31(id + vec3(1.0, 0.0, 1.0)), q.x);
    float x11 = mix(hash31(id + vec3(0.0, 1.0, 1.0)), hash31(id + vec3(1.0, 1.0, 1.0)), q.x);
    return mix(mix(x00, x10, q.y), mix(x01, x11, q.y), q.z);
}
float organic_noise(vec3 p) {
    return value_noise(p) * 0.56 + value_noise(p * 2.03 + 4.17) * 0.28 + value_noise(p * 4.11 - 3.3) * 0.16;
}
float blob_mask(vec3 p, float coverage, float softness) {
    float field = organic_noise(p);
    // Higher coverage lowers the threshold, never changes original albedo.
    float threshold = mix(0.78, 0.25, coverage);
    return smoothstep(threshold - softness, threshold + softness, field);
}
float spot_mask(vec3 q, float coverage, float softness) {
    vec3 cell = floor(q);
    vec3 local = fract(q) - vec3(0.5);
    vec3 center = (hash33(cell) - vec3(0.5)) * 0.45;
    float radius = mix(0.13, 0.51, coverage) * mix(0.68, 1.18, hash31(cell + 8.0));
    return 1.0 - smoothstep(radius - softness * 0.5, radius + softness * 0.5, length(local - center));
}
void fragment() {
    // The quad body has peach skin; the textured Goblin head has olive skin.
    // Calibrated per-pixel recoloring preserves authored fabric, eyes and lips.
    vec3 source_pixel = texture(skin_texture, UV).rgb;
    // Select peach/tan painted body areas, excluding dark cloth and eyes.
    // Smooth transitions keep natural skin/garment borders soft.
    float warm_chroma = source_pixel.r - source_pixel.b;
    float skin_mask = smoothstep(0.065, 0.18, warm_chroma);
    skin_mask *= smoothstep(0.17, 0.36, source_pixel.r);
    if (olive_head) {
        // The supplied Goblin UV atlas is olive, not peach. Exclude white
        // eye sclera, dark pupils and pink inner mouth from skin recoloring.
        // source_color samplers are linearized: 0.56 sRGB olive red is ~0.27.
        // Earlier sRGB-space thresholds wrongly excluded most facial skin.
        skin_mask = smoothstep(0.07, 0.15, source_pixel.r);
        // For olive skin, green must be present and the blue component low.
        // White eyes/highlights have nearly equal RGB so they are excluded.
        skin_mask *= smoothstep(0.58, 0.82, source_pixel.g / max(source_pixel.r,0.01));
        skin_mask *= 1.0 - smoothstep(0.60, 0.92, source_pixel.b / max(source_pixel.g,0.01));
    }
    if (ear_surface) skin_mask = 1.0;
    float source_light = dot(source_pixel, vec3(0.299,0.587,0.114));
    float base_light = max(0.05,dot(skin_reference.rgb, vec3(0.299,0.587,0.114)));
    // The selected swatch determines hue. Source luminance retains fine texture
    // and shading, so the head and body share the same base skin color.
    vec3 recolored = clamp(skin_tint.rgb * clamp(source_light/base_light,0.72,1.24),vec3(0.0),vec3(1.0));
    float amount = 0.0;
    if (pattern_type > 0 && pattern_intensity > 0.0) {
        // UVs are attached to original vertices even when a skinned mesh
        // bends. No camera/world/object-space projection may affect markings.
        // Extruded 2D atlas coordinates give organic fields without UV seams
        // migrating over the skin while the character walks or attacks.
        vec3 surface_point = vec3(UV.x,UV.y,UV.x*0.43 + UV.y*0.61);
        vec3 point = surface_point * (pattern_scale * 2.5) + vec3(pattern_seed * 0.117, pattern_seed * 0.419, pattern_seed * 0.271);
        if (pattern_type == 1) { // Bovine / irregular Holstein-like patches
            amount = blob_mask(point * 1.45, pattern_coverage, pattern_softness * 0.35);
        } else if (pattern_type == 2) { // Stripes on the body in three dimensions
            float warp = organic_noise(point * 0.8) - 0.5;
            float bands = sin((point.y * 2.4 + point.x * 1.3 + point.z * 1.2 + warp * 3.0) * 3.14159265);
            amount = smoothstep(0.30 - pattern_softness * 2.0, 0.30 + pattern_softness * 2.0, bands);
            amount *= smoothstep(1.0 - pattern_coverage, 1.0, value_noise(point * 0.6) + 0.5);
        } else if (pattern_type == 3) { // Dense spotted markings
            amount = spot_mask(point * 5.0, pattern_coverage, pattern_softness);
        } else if (pattern_type == 4) { // Soft mottling
            amount = blob_mask(point * 2.4, pattern_coverage, pattern_softness * 1.65);
        } else if (pattern_type == 5) { // Large organic pigmentation patches
            amount = blob_mask(point * 0.8, pattern_coverage, pattern_softness * 2.0);
        } else { // Fine freckles
            amount = spot_mask(point * 13.0, pattern_coverage * 0.7, pattern_softness * 0.5);
        }
    }
    if (recolor_skin) {
        ALBEDO = mix(recolored, recolored * pattern_color.rgb, clamp(amount * pattern_intensity,0.0,1.0));
        ALPHA = clamp(skin_mask,0.0,1.0);
    } else {
        // Original non-Goblin marking behavior is unchanged.
        ALBEDO = source_pixel * pattern_color.rgb;
        ALPHA = clamp(amount * pattern_intensity * skin_mask,0.0,1.0);
    }
    if (use_source_normal) {
        NORMAL_MAP = texture(source_normal, UV).rgb;
        NORMAL_MAP_DEPTH = 1.0;
    }
    ROUGHNESS = 0.88;
}

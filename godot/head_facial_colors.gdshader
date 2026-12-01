shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

// Facial pigments sit above the original mesh's opaque body-matched skin.
// The supplied race-head GLBs have no authored eyes/lips material or texture.
// This transparent, per-instance pass keeps every original mesh/UV untouched.
uniform vec4 iris_tint : source_color = vec4(0.40, 0.49, 0.39, 1.0);
uniform vec4 lip_tint : source_color = vec4(0.61, 0.38, 0.38, 1.0);
uniform float gith_vertical_axis = 0.0;
// Close gaps in the source hairstyle's scalp coverage by tinting the original
// head surface itself. No synthetic bones, mesh, or extra downloadable texture.
uniform vec4 hair_tint : source_color = vec4(0.62,0.37,0.24,1.0);
uniform float hair_present = 0.0;
uniform float hairline_height = 0.38;

varying vec3 source_position;

void vertex() {
    source_position = VERTEX;
}

float ellipse_mask(vec2 point, vec2 center, vec2 radii) {
    float r = length((point - center) / radii);
    return 1.0 - smoothstep(0.83, 1.08, r);
}

void fragment() {
    // Most source heads are Z-up with faces toward local +Y; one source
    // (female Gith) is Y-up, facing +Z. These are imported-mesh coordinates.
    float x = source_position.x;
    float elevation = mix(-source_position.z, source_position.y, gith_vertical_axis);
    float forward = mix(source_position.y, source_position.z, gith_vertical_axis);
    float face = smoothstep(0.10, 0.35, forward);

    float eye = ellipse_mask(vec2(abs(x), elevation), vec2(0.230, 0.290), vec2(0.128, 0.049));
    float iris = ellipse_mask(vec2(abs(x), elevation), vec2(0.230, 0.288), vec2(0.039, 0.038));
    float pupil = ellipse_mask(vec2(abs(x), elevation), vec2(0.230, 0.287), vec2(0.017, 0.023));
    // The nose falls near local elevation 0.0; actual lips are below it.
    float lip = ellipse_mask(vec2(x, elevation), vec2(0.0, -0.142), vec2(0.205, 0.051));
    float mouth = ellipse_mask(vec2(x, elevation), vec2(0.0, -0.142), vec2(0.140, 0.011));

    vec3 eye_color = vec3(0.87, 0.85, 0.79);
    eye_color = mix(eye_color, iris_tint.rgb, iris);
    eye_color = mix(eye_color, vec3(0.060, 0.052, 0.049), pupil * 0.94);
    vec3 lip_color = mix(lip_tint.rgb, lip_tint.rgb * 0.46, mouth * 0.75);
    float eye_alpha = eye * face;
    float lip_alpha = lip * face * 0.66;
    // Paint the crown directly on its actual sculpted surface so open areas
    // below the supplied imported hair geometry are never skin-colored bald
    // patches. A softly feathered front hairline ends above the irises.
    float hairline = smoothstep(hairline_height - 0.042, hairline_height + 0.055, elevation);
    float temple = 1.0 - smoothstep(0.43, 0.61, abs(x));
    float hair_alpha = hair_present * hairline * temple * 0.97;
    // Fine layered root strands follow the actual head rather than drawing a
    // smooth, helmet-like patch over exposed source scalp geometry.
    float root_strand = sin(155.0 * x + 35.0 * elevation + 21.0 * forward);
    float fine_strand = sin(275.0 * x - 44.0 * elevation + 11.0 * forward);
    vec3 scalp_hair = hair_tint.rgb * (0.93 + 0.09 * root_strand + 0.035 * fine_strand);
    vec3 pigment = mix(lip_color, eye_color, step(lip_alpha, eye_alpha));
    pigment = mix(pigment, scalp_hair, step(max(eye_alpha, lip_alpha), hair_alpha));
    ALBEDO = pigment;
    ROUGHNESS = 0.72;
    ALPHA = max(max(eye_alpha, lip_alpha), hair_alpha);
}

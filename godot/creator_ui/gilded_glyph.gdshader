shader_type canvas_item;
render_mode unshaded;

// Subtle engraved metal grain on live, scalable UI lettering.
// Retains the source glyph alpha and never rasterizes interface text.
uniform float grain_strength = 0.18;
void fragment() {
    vec4 original = COLOR;
    vec2 pixel = FRAGCOORD.xy;
    float irregular = fract(sin(dot(floor(pixel * 0.8), vec2(127.1, 311.7))) * 43758.5453);
    float scratch = sin(pixel.y * 1.55 + pixel.x * 0.07) * 0.5 + 0.5;
    float patina = mix(0.78, 1.08, irregular * 0.72 + scratch * 0.28);
    COLOR.rgb = original.rgb * mix(1.0, patina, grain_strength);
    COLOR.a = original.a;
}

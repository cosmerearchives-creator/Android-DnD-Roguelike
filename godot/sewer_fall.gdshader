shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
// Falling water.
void fragment() {
	float x = UV.x * 14.0;
	float streak = sin(x + sin(UV.y * 9.0 - TIME * 7.0) * 0.7) * 0.5 + 0.5;
	float drop = fract(UV.y * 2.2 - TIME * 1.6 + sin(floor(x) * 12.7) * 3.0);
	float side = smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x);
	ALBEDO = mix(vec3(0.22, 0.42, 0.40), vec3(0.78, 0.90, 0.88), streak * 0.5 + drop * 0.4);
	ALPHA = side * (0.55 + 0.35 * drop);
}

shader_type spatial;
// Water ground tile: moving ripples with no textures. Based on world position,
// so neighbouring tiles join without seams.
uniform vec3 deep : source_color = vec3(0.07, 0.25, 0.36);
uniform vec3 shallow : source_color = vec3(0.16, 0.44, 0.54);
uniform vec3 foam : source_color = vec3(0.62, 0.82, 0.86);
varying vec2 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float a = sin(spot.x * 2.1 + sin(spot.y * 1.3 + TIME * 0.7) * 1.6 + TIME * 0.9);
	float b = sin(spot.y * 2.7 + sin(spot.x * 1.7 - TIME * 0.6) * 1.4 - TIME * 1.1);
	float wave = (a + b) * 0.25 + 0.5;
	ALBEDO = mix(mix(deep, shallow, wave), foam, smoothstep(0.88, 1.0, wave) * 0.45);
	ROUGHNESS = 0.25;
	SPECULAR = 0.4;
}

shader_type spatial;
render_mode cull_back;
// Cut stone blocks drawn from world position, with no textures. Torch light is
// baked into vertex colour. Stone standing between the camera and the player
// is thinned away so the character stays visible.
uniform vec3 stone : source_color = vec3(0.50, 0.45, 0.36);
uniform vec3 cap : source_color = vec3(0.66, 0.61, 0.50);
uniform vec3 mortar : source_color = vec3(0.13, 0.11, 0.09);
uniform vec3 moss : source_color = vec3(0.13, 0.21, 0.10);
uniform vec3 torch : source_color = vec3(1.0, 0.55, 0.18);
uniform vec2 block = vec2(0.9, 0.55);
uniform float moss_amount = 0.35;
uniform bool see_through = false;
uniform vec3 player_at;
varying vec3 world_at;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (see_through && world_at.y > 0.35) {
		vec3 hero = (VIEW_MATRIX * vec4(player_at, 1.0)).xyz;
		if (-VERTEX.z < -hero.z - 0.5) {
			vec2 off = PROJECTION_MATRIX[3][3] > 0.5 ? VERTEX.xy - hero.xy : VERTEX.xy * (hero.z / VERTEX.z) - hero.xy;
			float keep = smoothstep(1.3, 2.3, length(off));
			if (keep < hash(floor(FRAGCOORD.xy))) {
				discard;
			}
		}
	}
	vec3 n = abs(world_normal);
	vec2 uv = n.y > 0.6 ? world_at.xz : (n.x > n.z ? world_at.zy : world_at.xy);
	// Wall tops (marked in vertex colour) are big pale capstones.
	bool capstone = COLOR.g > 0.5;
	vec2 size = capstone ? vec2(1.0, 1.0) : n.y > 0.6 ? vec2(block.x, block.x) : block;
	float row = floor(uv.y / size.y);
	uv.x += mod(row, 2.0) * size.x * 0.5;
	vec2 cell = floor(uv / size);
	vec2 in_cell = fract(uv / size) * size;
	float edge = min(min(in_cell.x, size.x - in_cell.x), min(in_cell.y, size.y - in_cell.y));
	vec3 colour = (capstone ? cap : stone) * (0.72 + 0.5 * hash(cell)) * (0.85 + 0.3 * noise(uv * 5.0));
	float green = smoothstep(0.55, 0.8, noise(world_at.xz * 0.7 + world_at.y)) * moss_amount;
	colour = mix(colour, moss, green);
	colour = mix(mortar, colour, smoothstep(0.02, capstone ? 0.13 : 0.07, edge));
	ALBEDO = colour;
	ROUGHNESS = 0.92;
	EMISSION = colour * torch * COLOR.r * 1.5;
}

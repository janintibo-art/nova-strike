// Pétales (le jour) et lucioles (la nuit) qui filent autour du vaisseau.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, fog_disabled, shadows_disabled, blend_mix;
uniform float offset = 0.0;
uniform float nuit = 0.0;
varying vec3 pc;
varying float ph;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	ph = INSTANCE_CUSTOM.x * 6.28;
	float t = TIME;
	float z = mod(o.z + offset * 1.1, 240.0) - 210.0;
	vec3 c = vec3(o.x + sin(t * 0.8 + ph) * 2.0, o.y + sin(t * 1.1 + ph * 2.0) * 1.5, z);
	vec3 v = VERTEX - o;
	float a = t * (1.0 + INSTANCE_CUSTOM.y * 2.0) + ph;
	vec3 tourne = vec3(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a) * cos(a * 0.7), v.y * sin(a * 0.7));
	vec3 face = (INV_VIEW_MATRIX * vec4(v, 0.0)).xyz;
	VERTEX = c + mix(tourne, face * 0.8, nuit);
	pc = COLOR.rgb;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float petale = smoothstep(1.0, 0.85, length(vec2(q.x * (1.5 - q.y * 0.5), q.y)));
	float d = length(q);
	float luciole = (smoothstep(1.0, 0.0, d) * 0.5 + smoothstep(0.3, 0.2, d)) * (0.55 + 0.45 * sin(TIME * 3.0 + ph * 3.0));
	ALBEDO = mix(pc * (0.85 + 0.2 * step(0.0, q.x)), mix(vec3(1.0, 0.9, 0.45), pc, 0.3) * 1.8, nuit);
	ALPHA = mix(petale, clamp(luciole, 0.0, 1.0), nuit);
}

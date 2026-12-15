// Anneaux de planète géante sur un simple plan.
shader_type spatial;
render_mode cull_disabled, depth_draw_never;

uniform vec3 ring_color : source_color = vec3(0.85, 0.7, 0.5);
uniform float inner = 0.55;
uniform float outer = 0.98;

float hash(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	if (r < inner || r > outer) {
		discard;
	}
	float t = (r - inner) / (outer - inner);
	float bands = 0.0;
	for (int i = 1; i < 5; i++) {
		float fi = float(i);
		bands += sin(t * 60.0 * fi + hash(fi) * 6.28) * (0.5 / fi);
	}
	bands = bands * 0.5 + 0.5;
	float gap = smoothstep(0.62, 0.64, t) * (1.0 - smoothstep(0.68, 0.70, t));
	float edge = smoothstep(0.0, 0.05, t) * smoothstep(1.0, 0.9, t);
	ALBEDO = ring_color * (0.6 + bands * 0.5);
	ALPHA = clamp(edge * (0.35 + bands * 0.5) * (1.0 - gap * 0.9), 0.0, 1.0);
	ROUGHNESS = 1.0;
}

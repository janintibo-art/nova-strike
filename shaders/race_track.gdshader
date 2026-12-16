shader_type spatial;
// Piste du mode course : route sombre et brillante, bords lumineux, pointillés de voies,
// lignes en travers qui défilent sous le vaisseau. wall = 1 : mur de tranchée (panneaux et bandes).
render_mode cull_disabled;

uniform vec3 base_color : source_color = vec3(0.06, 0.07, 0.1);
uniform vec3 edge_color : source_color = vec3(0.3, 0.8, 1.0);
uniform vec3 line_color : source_color = vec3(1.0, 0.35, 0.85);
uniform float glow = 2.2;
uniform float wall = 0.0;
uniform float flow = 0.0;

void fragment() {
	float x = UV.x;
	float y = UV.y;
	if (wall > 0.5) {
		// Mur : panneaux métalliques, deux bandes lumineuses, joints tous les 16 unités.
		float seam = smoothstep(0.03, 0.0, abs(fract(y * 0.5) - 0.5) - 0.47);
		float strip = smoothstep(0.02, 0.0, abs(x - 0.2) - 0.012) + smoothstep(0.02, 0.0, abs(x - 0.85) - 0.012);
		float panel = step(0.5, fract(y * 0.25 + floor(x * 4.0) * 0.5));
		ALBEDO = base_color * (0.85 + panel * 0.25);
		METALLIC = 0.55;
		ROUGHNESS = 0.55;
		EMISSION = edge_color * strip * glow * 0.9 + vec3(0.02) * seam;
	} else {
		float edge = smoothstep(0.04, 0.0, min(x, 1.0 - x));
		float fx = fract(x * 4.0);
		float lane = smoothstep(0.02, 0.0, min(fx, 1.0 - fx)) * step(0.5, fract(y * 0.5)) * step(0.06, x) * step(x, 0.94);
		float fy = fract(y * 0.25);
		float across = smoothstep(0.05, 0.0, min(fy, 1.0 - fy));
		float pulse = 0.5 + 0.5 * sin(y * 0.4 - flow * 3.0);
		vec3 tint = mix(base_color, base_color * 1.6 + edge_color * 0.03, step(0.5, fract(y * 0.125)));
		ALBEDO = tint;
		METALLIC = 0.75;
		ROUGHNESS = 0.22;
		EMISSION = edge_color * edge * glow * (0.8 + 0.4 * pulse) + line_color * (lane * 0.9 + across * 0.35) * glow * 0.6;
	}
}

shader_type spatial;
// Trou de ver : tube de verre lumineux. Anneaux qui défilent, spirales,
// bords plus brillants vus de biais. Additif : on voit l'espace à travers.
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 col_a : source_color = vec3(0.2, 0.6, 1.0);
uniform vec3 col_b : source_color = vec3(1.0, 0.3, 0.9);
uniform float flow = 0.0;
uniform float energy = 1.0;

void fragment() {
	float rings = pow(0.5 + 0.5 * sin(UV.y * 6.2832 - flow * 2.0), 10.0);
	float spiral = pow(0.5 + 0.5 * sin(UV.x * 6.2832 * 4.0 + UV.y * 3.0 - flow), 14.0);
	float grid = pow(0.5 + 0.5 * sin(UV.x * 6.2832 * 12.0), 40.0) * 0.5;
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 col = mix(col_a, col_b, 0.5 + 0.5 * sin(UV.y * 0.35 + UV.x * 6.2832));
	float g = 0.02 + rings * 0.55 + spiral * 0.35 + grid * 0.4 + pow(rim, 3.0) * 0.3;
	ALBEDO = col * g * energy;
}

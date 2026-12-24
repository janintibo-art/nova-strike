shader_type spatial;
// Porte d'un carrefour : des cercles concentriques qui aspirent vers le centre, comme les sillons d'un disque.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 teinte : source_color = vec3(0.2, 1.0, 0.9);
uniform float temps = 0.0;
uniform float pouls = 0.0;
varying float loin;
void vertex() { loin = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float s = smoothstep(0.55, 0.95, 0.5 + 0.5 * sin(r * 38.0 + temps * 7.0 + 0.6 * sin(atan(p.y, p.x) * 5.0 + temps)));
	float bord = smoothstep(0.9, 0.97, r);
	ALBEDO = teinte * (s * (0.25 + 0.9 * r) + bord * 1.8 + 0.03) * (1.0 + pouls * 0.5) * (1.0 - smoothstep(600.0, 950.0, loin));
}

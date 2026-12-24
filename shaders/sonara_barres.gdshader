shader_type spatial;
// Barres d'égaliseur au bord des routes : chacune danse à sa façon, relancée à chaque temps.
render_mode unshaded, shadows_disabled, fog_disabled;
uniform vec3 teinte_a : source_color = vec3(0.1, 0.9, 1.0);
uniform vec3 teinte_b : source_color = vec3(0.6, 0.3, 1.0);
uniform float pouls = 0.0;
uniform float temps = 0.0;
uniform float silence = 0.0;
varying float h;
varying float y;
varying float loin;
void vertex() {
	float n = float(INSTANCE_ID);
	h = 0.25 + 0.75 * abs(sin(n * 2.37 + temps * (2.0 + mod(n, 5.0) * 0.6))) * (0.45 + 0.55 * pouls);
	y = VERTEX.y * h;
	VERTEX.y = y;
	loin = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
void fragment() {
	float seg = step(0.35, fract(y * 14.0));
	vec3 c = mix(teinte_a, teinte_b, y) * seg * (0.25 + y * 0.9);
	c = mix(c, vec3(dot(c, vec3(0.33))) * 0.35, silence);
	ALBEDO = c * (1.0 - smoothstep(450.0, 900.0, loin));
}

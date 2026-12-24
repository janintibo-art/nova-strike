shader_type spatial;
// Notes, gongs, distorsions, vaisseau : noir au centre, lumineux sur les bords (silhouette tracée).
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 teinte : source_color = vec3(0.2, 1.0, 0.9);
uniform float fond = 0.05;
uniform float force = 1.6;
uniform float hachures = 0.0;
uniform float pouls = 0.0;
uniform float temps = 0.0;
varying vec3 local;
varying float loin;
void vertex() {
	local = VERTEX;
	loin = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
void fragment() {
	float bord = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.8);
	float s = 0.0;
	if (hachures > 0.0) {
		float z = local.y + 0.6 * abs(fract(local.x * 0.7 + floor(temps * 12.0) * 0.37) - 0.5);
		s = step(0.55, fract(z * 1.3 - temps * 2.0)) * hachures;
	}
	ALBEDO = teinte * (fond + bord * force + s) * (1.0 + 0.5 * pouls) * (1.0 - smoothstep(500.0, 900.0, loin));
}

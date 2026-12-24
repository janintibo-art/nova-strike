shader_type spatial;
// Route des karts : bitume mat, vibreurs bicolores, pointillés, damier au départ. UV en mètres (travers, long).
uniform vec3 route : source_color = vec3(0.32, 0.33, 0.4);
uniform vec3 vib_a : source_color = vec3(1.0, 0.25, 0.25);
uniform vec3 vib_b : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 bas : source_color = vec3(0.4, 0.8, 0.35);
uniform float lueur = 0.0;
void fragment() {
	float x = abs(UV.x);
	vec3 c;
	float e = 0.0;
	if (x > 9.0) {
		// Bas-côté : bandes de tonte.
		c = bas * (0.93 + 0.1 * step(0.5, fract(UV.y / 16.0)));
	} else if (x > 8.0) {
		c = mix(vib_a, vib_b, step(0.5, fract(UV.y / 5.0)));
		e = 0.6;
	} else {
		c = route * (0.94 + 0.08 * step(0.5, fract(UV.y / 24.0)));
		if (x < 0.16 && fract(UV.y / 8.0) < 0.45) { c = vib_b * 0.9; e = 0.4; }
		if (x > 7.6) { c = vib_b * 0.95; }
	}
	if (UV.y < 4.0 && x <= 9.0) {
		c = vec3(mod(floor(UV.x / 1.0) + floor(UV.y / 1.0), 2.0) * 0.9 + 0.05);
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
	EMISSION = c * e * lueur;
}

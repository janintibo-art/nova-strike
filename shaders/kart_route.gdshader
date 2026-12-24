shader_type spatial;
// Route des karts : bitume grenu, rustines, traces de gomme, vibreurs usés, damier, bas-côté texturé.
// UV en mètres (travers, long).
uniform vec3 route : source_color = vec3(0.32, 0.33, 0.4);
uniform vec3 vib_a : source_color = vec3(1.0, 0.25, 0.25);
uniform vec3 vib_b : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 bas : source_color = vec3(0.4, 0.8, 0.35);
uniform vec3 bas2 : source_color = vec3(0.3, 0.7, 0.3);
uniform float lueur = 0.0;
// 0 : bitume, 1 : biscuit (gaufrage), 2 : dalles de forge, 3 : pavés de nuit.
uniform float motif = 0.0;
float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float x = abs(UV.x);
	float dist_v = length(VERTEX);
	float pres = exp(-dist_v * 0.035);
	float moyen = n(UV * 0.35) * 0.6 + n(UV * 1.3) * 0.4;
	float grain = n(UV * 14.0) - 0.5;
	vec3 c;
	float e = 0.0;
	float rug = 0.85;
	float aa = clamp(dist_v * 0.0025, 0.01, 0.5);
	if (x > 9.0) {
		// Bas-côté : touffes, taches, transition sableuse au bord du vibreur.
		c = mix(bas, bas2, smoothstep(0.35, 0.7, moyen));
		c *= 1.0 + (n(UV * vec2(9.0, 3.0)) - 0.5) * 0.28 * pres;
		c = mix(c, bas2 * 0.75, smoothstep(10.2, 9.0, x + n(UV * 2.0) * 0.8) * 0.55);
	} else if (x > 8.0) {
		float b = smoothstep(0.5 - aa, 0.5 + aa, abs(fract(UV.y / 5.0) * 2.0 - 1.0));
		c = mix(vib_a, vib_b, b);
		c *= 0.93 + 0.1 * moyen + grain * 0.12 * pres;
		// Bosselage du vibreur et liseré sombre.
		c *= 1.0 - 0.18 * smoothstep(0.75, 1.0, abs(fract(UV.y / 0.625) * 2.0 - 1.0)) * pres;
		c *= smoothstep(8.0, 8.08, x) * 0.35 + 0.65;
		e = 0.6;
	} else {
		c = route * (0.86 + 0.24 * moyen);
		c *= 1.0 + grain * 0.35 * pres;
		// Rustines et joints transversaux.
		vec2 cel = floor(vec2(UV.x / 4.0, UV.y / 13.0));
		if (h(cel) > 0.86) {
			vec2 q = abs(fract(vec2(UV.x / 4.0, UV.y / 13.0)) - 0.5);
			c *= mix(1.0, 0.82, step(max(q.x * 1.25, q.y * 1.6), 0.45));
		}
		if (motif > 0.5 && motif < 1.5) {
			vec2 q = abs(fract(vec2(UV.x + UV.y, UV.x - UV.y) / 2.4) - 0.5);
			c *= 1.0 - 0.13 * smoothstep(0.43, 0.49, max(q.x, q.y)) * mix(0.35, 1.0, pres);
			// Vermicelles de sucre.
			vec2 cv = floor(UV * 3.0);
			float hv = h(cv);
			float an = hv * 40.0;
			vec2 qv = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * (fract(UV * 3.0) - 0.5);
			vec3 sucre = hv > 0.95 ? vec3(1.0, 0.5, 0.7) : (hv > 0.9 ? vec3(1.0, 0.9, 0.5) : vec3(1.0));
			c = mix(c, sucre, step(0.86, hv) * step(abs(qv.x), 0.28) * step(abs(qv.y), 0.075) * 0.8 * pres);
		} else if (motif > 1.5 && motif < 2.5) {
			vec2 q = abs(fract(UV / vec2(4.0, 6.0)) - 0.5);
			float j = smoothstep(0.46, 0.49, max(q.x, q.y));
			c = mix(c, vec3(1.0, 0.35, 0.06), j * 0.55 * step(0.55, n(UV * 0.22)));
			e += j * 0.9 * step(0.55, n(UV * 0.22));
		} else if (motif > 2.5) {
			vec2 q = UV / vec2(1.3, 0.9);
			q.x += 0.5 * mod(floor(q.y), 2.0);
			vec2 w = abs(fract(q) - 0.5);
			c *= 1.0 - 0.22 * smoothstep(0.42, 0.49, max(w.x, w.y)) * pres + (h(floor(q)) - 0.5) * 0.2 * pres;
		}
		// Gomme laissée sur la trajectoire.
		float g = smoothstep(1.6, 0.2, abs(x - 2.6 - 1.6 * sin(UV.y * 0.021))) * (0.4 + 0.6 * n(UV * vec2(3.0, 0.12)));
		c *= 1.0 - 0.2 * g;
		rug = 0.78 - 0.2 * g;
		float ligne = smoothstep(0.17 + aa * 0.3, 0.13, x) * step(fract(UV.y / 8.0), 0.45);
		float bord = smoothstep(7.52, 7.58, x) * smoothstep(7.86, 7.8, x);
		float use = 0.62 + 0.38 * smoothstep(0.25, 0.5, n(UV * 6.0));
		c = mix(c, vib_b * 0.95, max(ligne, bord) * use);
		e = max(e, max(ligne, bord) * 0.45);
	}
	if (UV.y < 4.0 && x <= 8.0) {
		c = vec3(mod(floor(UV.x) + floor(UV.y), 2.0) * 0.85 + 0.06) * (0.9 + 0.15 * moyen);
	}
	ALBEDO = c;
	ROUGHNESS = rug;
	SPECULAR = 0.35;
	EMISSION = c * e * max(lueur, motif > 1.5 && motif < 2.5 ? 0.9 : 0.0);
}

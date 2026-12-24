// Ciel de Luméria : lavis pastel, gros nuages ronds en papier découpé, arc-en-ciel,
// croissant de lune géant et étoiles à quatre branches.
shader_type sky;
uniform vec3 haut : source_color = vec3(0.45, 0.6, 0.95);
uniform vec3 milieu : source_color = vec3(0.85, 0.72, 0.98);
uniform vec3 bas : source_color = vec3(1.0, 0.8, 0.82);
uniform vec3 nuage_clair : source_color = vec3(1.0, 0.97, 0.95);
uniform vec3 nuage_ombre : source_color = vec3(0.93, 0.7, 0.88);
uniform vec3 lune_dir = vec3(-0.42, 0.42, -0.8);
uniform float etoiles = 0.25;
uniform float arc = 1.0;
uniform float voile = 0.0;
float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
// Une rangée de nuages : des boules peintes, éclairées d'en haut à gauche. Rend couleur + opacité.
vec4 rangee(float x, float y, float n, float seed, float relief, vec3 clair, vec3 ombre) {
	vec4 res = vec4(0.0);
	float c = floor(x);
	for (int j = 0; j < 3; j++) {
		float fj = float(j);
		for (float k = -1.0; k <= 1.0; k += 1.0) {
			float id = mod(c + k, n);
			float g = vn(vec2(id * 0.55 + seed, seed)) * relief;
			float r = (0.62 + 0.42 * h1(id + seed + fj * 7.0)) * (1.0 - fj * 0.12);
			vec2 q = vec2(x - (c + k + 0.5 + (h1(id * 3.1 + seed + fj * 3.0) - 0.5) * 0.45), y - g * (1.0 - fj * 0.42) + fj * 0.35);
			float d = length(q) / r;
			if (d < 1.0) {
				float l = dot(q / r, vec2(-0.45, 0.9)) + (vn(q * 5.0 + id) - 0.5) * 0.22;
				vec3 t = mix(ombre, mix(clair, ombre, 0.42), smoothstep(-0.32, -0.24, l));
				t = mix(t, clair, smoothstep(0.18, 0.26, l));
				res = vec4(mix(res.a > 0.5 ? res.rgb : t, t, smoothstep(1.0, 0.975, d)), 1.0);
			}
		}
	}
	return res;
}
float star(vec2 uv, float seuil, float t) {
	vec2 c = floor(uv);
	float r = h2(c);
	if (r < seuil) return 0.0;
	vec2 f = fract(uv) - 0.5 - (vec2(h2(c + 5.0), h2(c + 9.0)) - 0.5) * 0.4;
	float s = 0.6 + 0.4 * sin(t * (1.0 + r * 2.0) + r * 50.0);
	f = abs(f) / (0.35 + 0.65 * fract(r * 77.0));
	return s * smoothstep(0.012, 0.0, f.x * f.y) * smoothstep(0.3, 0.0, f.x + f.y);
}
void sky() {
	vec3 d = EYEDIR;
	float az = atan(d.x, -d.z) / 6.2831853 + 0.5;
	float el = asin(clamp(d.y, -1.0, 1.0));
	float lavis = (vn(vec2(az * 40.0, el * 7.0)) - 0.5) * 0.14 + (vn(vec2(az * 12.0, el * 18.0)) - 0.5) * 0.08;
	float h = el + lavis;
	vec3 col = mix(bas, milieu, smoothstep(0.0, 0.38, h));
	col = mix(col, haut, smoothstep(0.32, 0.95, h));
	// Voiles de lumière (nuit).
	if (voile > 0.0) {
		float v = vn(vec2(az * 26.0 + sin(el * 5.0 + TIME * 0.12) * 1.5, el * 1.5 + TIME * 0.03));
		float m = smoothstep(0.45, 0.85, v) * smoothstep(0.12, 0.4, el) * smoothstep(1.2, 0.5, el);
		col += mix(vec3(0.15, 0.85, 0.75), vec3(0.85, 0.3, 0.9), clamp(el * 1.3 + v * 0.3, 0.0, 1.0)) * m * voile;
	}
	float s = star(vec2(az * 60.0, el * 9.5), 0.72, TIME) + star(vec2(az * 140.0 + 3.0, el * 22.0), 0.8, TIME) * 0.6;
	col += vec3(1.0, 0.96, 0.85) * s * etoiles * smoothstep(0.1, 0.45, el);
	// Croissant de lune.
	vec3 ld = normalize(lune_dir);
	float a1 = acos(clamp(dot(d, ld), -1.0, 1.0));
	vec3 cote = normalize(cross(ld, vec3(0.0, 1.0, 0.0)));
	float a2 = acos(clamp(dot(d, normalize(ld + cote * 0.085 + vec3(0.0, 0.045, 0.0))), -1.0, 1.0));
	float cr = smoothstep(0.171, 0.166, a1) * smoothstep(0.140, 0.146, a2);
	col += vec3(1.0, 0.9, 0.7) * exp(-a1 * 5.5) * 0.3;
	col = mix(col, vec3(1.0, 0.95, 0.78) * (0.95 + 0.1 * vn(vec2(az * 200.0, el * 40.0))), cr);
	// Arc-en-ciel.
	if (arc > 0.0) {
		float ra = acos(clamp(dot(d, normalize(vec3(0.38, -0.12, -1.0))), -1.0, 1.0));
		float k = (ra - 0.60) / 0.11;
		if (k > 0.0 && k < 1.0) {
			vec3 rc = 0.62 + 0.38 * cos(6.2831 * (vec3(0.0, 0.33, 0.67) + (floor(k * 6.0) / 6.0) * 0.8 + 0.42));
			col = mix(col, rc, arc * 0.62 * smoothstep(0.0, 0.06, k) * smoothstep(1.0, 0.94, k) * smoothstep(-0.05, 0.12, el));
		}
	}
	// Trois rangées de nuages, de la plus lointaine à la plus proche.
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float n = 66.0 - fi * 14.0;
		float ech = 6.2831853 / n;
		float x = mod(az * n + TIME * 0.008 * (fi + 1.0), n);
		vec4 r = rangee(x, (el - 0.115 + fi * 0.055) / ech, n, fi * 31.0 + 4.0, 3.4 - fi * 0.9, nuage_clair, nuage_ombre);
		col = mix(col, mix(r.rgb, bas, clamp(0.5 - fi * 0.2 + smoothstep(0.09, -0.02, el) * 0.7, 0.0, 1.0)), r.a);
	}
	COLOR = mix(col, bas, smoothstep(0.02, -0.06, el));
}

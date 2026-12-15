// Ciel spatial procédural : étoiles sur trois couches, nébuleuses colorées,
// bande galactique et halo du soleil (première lumière directionnelle).
shader_type sky;

uniform vec3 nebula_a : source_color = vec3(0.40, 0.06, 0.55);
uniform vec3 nebula_b : source_color = vec3(0.02, 0.30, 0.60);
uniform vec3 nebula_c : source_color = vec3(0.90, 0.35, 0.12);
uniform float nebula_strength = 0.55;
uniform vec3 galaxy_normal = vec3(0.35, 0.9, 0.25);
uniform vec3 sun_color : source_color = vec3(1.0, 0.85, 0.65);
uniform float star_brightness = 1.6;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x),
			mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x),
			mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 6; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return v;
}

vec3 star_layer(vec3 dir, float scale, float density, float size) {
	vec3 p = dir * scale;
	vec3 id = floor(p);
	vec3 f = fract(p) - 0.5;
	float h = hash13(id);
	if (h > density) {
		return vec3(0.0);
	}
	vec3 o = (hash33(id) - 0.5) * 0.6;
	float d = length(f - o);
	float core = smoothstep(size, 0.0, d);
	float glow = smoothstep(size * 4.0, 0.0, d) * 0.15;
	float t = hash13(id + 17.0);
	vec3 tint = mix(vec3(0.65, 0.78, 1.0), vec3(1.0, 0.82, 0.6), t);
	tint = mix(tint, vec3(1.0), 0.4);
	float mag = pow(hash13(id + 5.0), 3.0) * 2.5 + 0.3;
	return tint * (core + glow) * mag;
}

void sky() {
	vec3 dir = normalize(EYEDIR);

	// Bande galactique.
	float g = dot(dir, normalize(galaxy_normal));
	float band = exp(-g * g * 9.0);
	float gal_noise = fbm(dir * 3.5 + vec3(4.0));
	vec3 col = vec3(0.004, 0.005, 0.012);
	col += vec3(0.25, 0.22, 0.3) * band * smoothstep(0.35, 0.85, gal_noise) * 0.35;
	col += vec3(0.05, 0.04, 0.08) * band;

	// Nébuleuses.
	float n1 = fbm(dir * 1.6 + vec3(2.0, 0.0, 5.0));
	float n2 = fbm(dir * 2.4 + vec3(8.0, 3.0, 1.0));
	float n3 = fbm(dir * 4.0 + vec3(1.0, 7.0, 2.0));
	float mask = smoothstep(0.45, 0.8, n1);
	vec3 neb = mix(nebula_a, nebula_b, smoothstep(0.3, 0.7, n2));
	neb = mix(neb, nebula_c, smoothstep(0.62, 0.85, n3) * 0.7);
	col += neb * mask * nebula_strength * (0.4 + 0.6 * n3);
	// Filaments sombres de poussière.
	col *= 1.0 - smoothstep(0.55, 0.75, fbm(dir * 6.0 + 11.0)) * 0.5 * mask;

	// Étoiles (trois couches, de la plus dense à la plus brillante).
	vec3 stars = star_layer(dir, 180.0, 0.10, 0.12);
	stars += star_layer(dir, 90.0, 0.05, 0.10) * 1.4;
	stars += star_layer(dir, 40.0, 0.025, 0.07) * 2.2;
	stars *= 1.0 + band * 1.5;
	col += stars * star_brightness;

	// Soleil.
	if (LIGHT0_ENABLED) {
		float sd = max(dot(dir, LIGHT0_DIRECTION), 0.0);
		col += sun_color * (pow(sd, 6000.0) * 40.0 + pow(sd, 800.0) * 1.2 + pow(sd, 60.0) * 0.18 + pow(sd, 8.0) * 0.04);
	}

	COLOR = col;
}

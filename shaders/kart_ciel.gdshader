shader_type sky;
// Ciel de jouet : dégradé, gros nuages ronds découpés, soleil ou lune, étoiles la nuit.
uniform vec3 haut : source_color = vec3(0.15, 0.5, 0.95);
uniform vec3 bas : source_color = vec3(0.75, 0.93, 1.0);
uniform vec3 nuage : source_color = vec3(1.0);
uniform vec3 astre : source_color = vec3(1.0, 0.95, 0.7);
uniform vec3 dir_astre = vec3(-0.4, 0.5, -0.7);
uniform float etoiles = 0.0;
float h1(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.7))) * 4375.85); }
void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(bas, haut, pow(clamp(d.y * 1.3, 0.0, 1.0), 0.6));
	vec3 g = floor(d * 80.0);
	c += vec3(step(0.997, h1(g))) * etoiles * smoothstep(0.45, 0.1, length(fract(d * 80.0) - 0.5));
	float a = distance(d, normalize(dir_astre));
	c = mix(c, astre, smoothstep(0.13, 0.125, a)) + astre * 0.25 * exp(-a * 5.0);
	// Nuages : des ronds posés sur une ligne, par secteurs d'horizon.
	float ang = atan(d.x, -d.z) / 6.2832 * 14.0;
	float n = 0.0;
	for (int k = -1; k <= 1; k++) {
		float s = mod(floor(ang) + float(k), 14.0);
		float base = 0.12 + 0.3 * h1(vec3(s, 1.0, 2.0));
		float cx = float(k) + 0.5 - fract(ang);
		for (int j = 0; j < 4; j++) {
			vec2 o = vec2(cx + (float(j) - 1.5) * 0.26, base);
			float r = 0.05 + 0.05 * h1(vec3(s, float(j), 5.0));
			vec2 q = vec2(o.x * 0.36, d.y - o.y);
			n = max(n, smoothstep(r, r - 0.004, length(q)) * step(0.0, d.y - base + 0.02));
		}
	}
	COLOR = mix(c, mix(nuage * 0.88, nuage, clamp(d.y * 3.0, 0.0, 1.0)), n * 0.92);
}

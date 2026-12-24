shader_type sky;
// Ciel de jouet : dégradé, cumulus gonflés et ombrés, soleil à halo ou lune à cratères, étoiles.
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
	vec3 cel = floor(d * 90.0);
	float s0 = h1(cel);
	float sc = 0.6 + 0.4 * sin(TIME * (1.0 + s0 * 3.0) + s0 * 40.0);
	c += vec3(step(0.996, s0)) * etoiles * sc * smoothstep(0.45, 0.05, length(fract(d * 90.0) - 0.5));
	vec3 da = normalize(dir_astre);
	float a = distance(d, da);
	float disque = smoothstep(0.13, 0.126, a);
	vec3 ast = astre;
	if (etoiles > 0.5) {
		// Lune : quelques cratères.
		vec3 u = normalize(cross(da, vec3(0.0, 1.0, 0.0)));
		vec2 q = vec2(dot(d, u), dot(d, cross(u, da))) / 0.13;
		for (int i = 0; i < 5; i++) {
			vec2 o = vec2(h1(vec3(float(i), 3.0, 1.0)), h1(vec3(float(i), 7.0, 2.0))) * 1.3 - 0.65;
			ast *= 1.0 - 0.12 * smoothstep(0.24, 0.2, length(q - o) / (0.6 + 0.7 * h1(vec3(float(i), 1.0, 9.0))));
		}
	}
	c = mix(c, ast, disque) + astre * (0.22 * exp(-a * 5.0) + 0.12 * exp(-a * 16.0));
	// Deux rangs de cumulus : chaque bouffée est une boule éclairée du côté de l'astre.
	for (int rang = 0; rang < 2; rang++) {
		float nb = rang == 0 ? 13.0 : 9.0;
		float ang = (atan(d.x, -d.z) / 6.28318 + TIME * (rang == 0 ? 0.0004 : 0.0009) + float(rang) * 0.37) * nb;
		float larg = 6.28318 / nb * max(0.35, sqrt(1.0 - d.y * d.y));
		float ech = rang == 0 ? 0.7 : 1.15;
		float couv = 0.0;
		float lum = 0.0;
		for (int k = -1; k <= 1; k++) {
			float s = mod(floor(ang) + float(k), nb);
			if (h1(vec3(s, float(rang), 8.0)) < 0.18) { continue; }
			float base = (rang == 0 ? 0.07 : 0.24) + 0.16 * h1(vec3(s, 1.0, float(rang) + 2.0));
			float cx = float(k) + 0.5 + (h1(vec3(s, 4.0, float(rang))) - 0.5) * 0.4 - fract(ang);
			for (int j = 0; j < 7; j++) {
				float f = float(j) / 6.0 * 2.0 - 1.0;
				float r = ech * (0.03 + 0.05 * (1.0 - f * f) * (0.6 + 0.6 * h1(vec3(s, float(j), 5.0 + float(rang)))));
				vec2 q = vec2(cx * larg - f * 0.17 * ech, d.y - base - r * 0.55) / r;
				float l2 = dot(q, q);
				float bord = smoothstep(1.0, 0.9, l2) * smoothstep(-0.62, -0.3, q.y);
				if (bord > 0.0) {
					float z = sqrt(max(0.0, 1.0 - l2));
					float l = clamp(0.5 + 0.5 * q.y + 0.25 * z - 0.12 * q.x, 0.0, 1.0);
					lum = max(lum * (1.0 - bord * 0.5), l * bord);
					couv = max(couv, bord);
				}
			}
		}
		vec3 ombre = mix(nuage * 0.72, bas, 0.35);
		c = mix(c, mix(ombre, nuage, smoothstep(0.25, 0.85, lum)), couv * (rang == 0 ? 0.8 : 0.95));
	}
	COLOR = c;
}

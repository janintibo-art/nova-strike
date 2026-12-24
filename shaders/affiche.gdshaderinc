// Aéropolis, la cité-affiche : encres, éventail de rayons et brume, communs au ciel et à tous les objets.
// Les couleurs sont mélangées en sRVB (comme des encres), puis converties à la toute fin par lin().
uniform vec3 ciel_a; uniform vec3 ciel_b; uniform vec3 haut; uniform vec3 astre; uniform vec3 brume_c;
uniform vec3 sombre; uniform vec3 teinte; uniform vec3 orr; uniform vec3 ivoire;
uniform float force_rayons = 0.8;
uniform float aureole = 0.4;
uniform float portee = 620.0;
uniform float offset = 0.0;
const vec3 ASTRE = vec3(0.0, 0.2242, -0.9746);
const vec3 VERMILLON = vec3(0.89, 0.15, 0.106);

float h21(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }

// Couleur du ciel dans la direction d. net = 1 : rayons nets (ciel) ; net = 0 : bords adoucis (brume).
vec3 ciel(vec3 d, float net) {
	vec2 q = vec2(d.x, dot(d, vec3(0.0, 0.9746, 0.2242)));
	float l = length(q);
	vec3 c = mix(ciel_a, haut, smoothstep(0.10, 0.8, d.y));
	float f = abs(fract(atan(q.y, q.x + 0.00001) / 6.28318 * 14.0 + 0.5) - 0.5);
	float w = clamp(0.0126 / max(l, 0.05), 0.0, 0.2) + (1.0 - net) * 0.10;
	float ray = smoothstep(0.25 - w, 0.25 + w, f) * smoothstep(0.196, 0.2, l) * smoothstep(-0.3, 0.35, dot(d, ASTRE));
	c = mix(c, ciel_b, ray * force_rayons * (1.0 - 0.45 * smoothstep(0.5, 1.2, l)));
	c = mix(c, brume_c, smoothstep(0.10, -0.10, d.y) * 0.75);
	if (dot(d, ASTRE) > 0.0) {
		c = mix(c, astre, aureole * 0.6 * smoothstep(0.202, 0.199, l));
		c = mix(c, astre, aureole * smoothstep(0.157, 0.154, l));
		c = mix(c, astre, smoothstep(0.117, 0.114, l));
	}
	return c;
}

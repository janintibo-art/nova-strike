shader_type sky;
// Le ciel de Sonara : noir, un astre fait de barres, de fins cercles d'écho et quelques étoiles.
uniform float pouls = 0.0;
uniform float temps = 0.0;
uniform float silence = 0.0;
float h1(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.7))) * 4375.85); }
void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(vec3(0.012, 0.004, 0.03), vec3(0.0, 0.012, 0.022), d.y * 0.5 + 0.5);
	vec3 axe = normalize(vec3(-0.35, 0.3, -1.0));
	float a = acos(clamp(dot(d, axe), -1.0, 1.0));
	float ech = a * 9.0 - temps * 0.12;
	float l = smoothstep(0.93, 1.0, cos(ech * 6.2832)) * exp(-a * 1.3);
	c += mix(vec3(0.1, 0.5, 0.8), vec3(0.6, 0.15, 0.8), clamp(a, 0.0, 1.0)) * l * (0.12 + 0.12 * pouls);
	if (a < 0.24) {
		// L'astre : un disque rayé dont les bandes s'écartent en rythme.
		float bande = step(0.3 + 0.12 * pouls, fract((d.y - axe.y) * 34.0));
		c = mix(c, mix(vec3(1.0, 0.25, 0.55), vec3(0.2, 0.9, 1.0), (d.y - axe.y) * 2.2 + 0.5) * bande * 0.8, smoothstep(0.24, 0.236, a));
	}
	vec3 g = floor(d * 90.0);
	c += vec3(step(0.9985, h1(g))) * 0.35 * smoothstep(0.5, 0.1, length(fract(d * 90.0) - 0.5));
	COLOR = mix(c, vec3(dot(c, vec3(0.33))) * 0.3, silence);
}

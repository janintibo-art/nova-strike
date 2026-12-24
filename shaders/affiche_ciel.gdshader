// Ciel d'affiche : éventail de rayons fixe, grand astre plat, étoiles à quatre branches la nuit.
shader_type sky;
#include "res://shaders/affiche.gdshaderinc"
uniform float nuit = 0.0;
void sky() {
	vec3 c = ciel(EYEDIR, 1.0);
	if (nuit > 0.01 && EYEDIR.y > 0.3) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.35) * 5.0;
		vec2 k = floor(p);
		vec2 o = fract(p) - 0.5 - (vec2(h21(k), h21(k + 7.0)) - 0.5) * 0.5;
		float s = 0.10 + 0.10 * h21(k + 3.0);
		float e = max(1.0 - (sqrt(abs(o.x) / s) + sqrt(abs(o.y) / s)), 0.0);
		c = mix(c, ivoire, smoothstep(0.0, 0.12, e) * step(0.62, h21(k + 11.0)) * nuit * smoothstep(0.3, 0.45, EYEDIR.y));
	}
	COLOR = lin(c);
}

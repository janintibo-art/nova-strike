// L'avenue de laque noire : filets d'or parallèles au vol, éventails incrustés, reflet peint de l'astre.
shader_type spatial;
render_mode unshaded, world_vertex_coords, fog_disabled, shadows_disabled;
#include "res://shaders/affiche.gdshaderinc"
uniform float vite = 0.0;
varying vec3 wp;
void vertex() { wp = VERTEX; }
float trait_or(float x, float c, float w) {
	float d = abs(abs(x) - c);
	float a = max(fwidth(x), 0.0001);
	return smoothstep(w + a, w - a * 0.2, d) * min(1.0, w / a);
}
void fragment() {
	vec3 v = wp - CAMERA_POSITION_WORLD;
	float dist = length(v);
	v /= max(dist, 0.001);
	vec3 r = reflect(v, vec3(0.0, 1.0, 0.0));
	vec3 col = mix(sombre, teinte, 0.35 * smoothstep(-15.0, 15.0, wp.x));
	col = mix(col, ciel(r, 0.0), (0.10 + 0.55 * pow(1.0 - abs(v.y), 4.0)) * 0.55);
	vec2 p = vec2(wp.x, 14.0 - mod(wp.z - offset, 48.0));
	float l = length(p);
	float f = abs(fract(atan(p.y, p.x + 0.00001) / 3.14159 * 9.0 + 0.5) - 0.5);
	float ev = smoothstep(0.22, 0.28, f) * step(l, 8.2) * step(2.2, l) * step(0.0, p.y);
	col = mix(col, orr, ev * 0.16 * smoothstep(200.0, 60.0, dist) * (1.0 - vite));
	col = mix(col, orr, max(trait_or(wp.x, 14.6, 0.28), trait_or(wp.x, 9.0, 0.11)));
	float h = 1.0 - exp(-pow(dist / portee, 2.0) * 2.2);
	ALBEDO = lin(mix(col, ciel(v, 0.0), h));
}

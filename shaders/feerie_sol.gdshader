// La vallée : prairies en taches d'aquarelle, fleurs, et la rivière de lumière.
shader_type spatial;
render_mode unshaded, world_vertex_coords, fog_disabled, shadows_disabled;
#include "res://shaders/feerie.gdshaderinc"
uniform vec3 herbe_a : source_color = vec3(0.55, 0.85, 0.6);
uniform vec3 herbe_b : source_color = vec3(0.75, 0.93, 0.62);
uniform vec3 herbe_c : source_color = vec3(0.95, 0.72, 0.85);
uniform vec3 eau_a : source_color = vec3(0.3, 0.75, 0.9);
uniform vec3 eau_b : source_color = vec3(0.62, 0.93, 0.95);
uniform float eau_lueur = 0.2;
varying vec3 wp;
void vertex() {
	VERTEX.y = ground_h(vec2(VERTEX.x, VERTEX.z - offset));
	wp = VERTEX;
}
void fragment() {
	vec2 p = vec2(wp.x, wp.z - offset);
	float dist = distance(wp, CAMERA_POSITION_WORLD);
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	n = n.y < 0.0 ? -n : n;
	float bord = abs(p.x - river_x(p.y)) + (fnoise(p * 0.22) - 0.5) * 4.0;
	float a = fnoise(p * 0.035) + fnoise(p * 0.11) * 0.35;
	vec3 col = mix(herbe_a, herbe_b, smoothstep(0.58, 0.62, a));
	col = mix(col, herbe_c, smoothstep(0.93, 0.96, a));
	// Coups de pinceau.
	col *= 0.94 + 0.12 * smoothstep(0.45, 0.55, fnoise(p * vec2(1.6, 0.35)));
	float glow = 0.0;
	// Fleurs : un point par case, qui s'efface au loin.
	vec2 c = floor(p * 0.55);
	vec2 f = fract(p * 0.55) - 0.5;
	float r = fhash(c);
	vec2 q = f - (vec2(fhash(c + 7.1), fhash(c + 3.7)) - 0.5) * 0.5;
	float petales = 0.13 + 0.05 * cos(atan(q.y, q.x) * 5.0);
	float fl = step(0.62, r) * smoothstep(petales, petales - 0.05, length(q)) * smoothstep(170.0, 60.0, dist);
	vec3 fc = r > 0.9 ? vec3(1.0, 0.85, 0.3) : (r > 0.76 ? vec3(1.0, 0.45, 0.65) : vec3(0.98, 0.95, 1.0));
	fc = mix(fc, vec3(1.0, 0.7, 0.15), smoothstep(0.06, 0.04, length(q)));
	col = mix(col, fc, fl);
	glow = fl * eau_lueur * 0.8;
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.25));
	// Rivière : bandes de couleur, liserés d'écume qui dansent, éclats.
	if (bord < 15.5) {
		float t = TIME;
		float w = fnoise(vec2(p.x * 0.28 + sin(p.y * 0.08 + t) * 0.6, p.y * 0.07 + t * 0.5));
		vec3 eau = mix(eau_a, eau_b, smoothstep(0.48, 0.52, w + (bord / 15.0) * 0.18));
		float lisere = smoothstep(0.035, 0.015, abs(fract(w * 4.0) - 0.5)) * smoothstep(320.0, 90.0, dist);
		eau = mix(eau, vec3(1.0), lisere * 0.75);
		float ecume = smoothstep(12.2, 12.9, bord + sin(t * 1.4 + p.y * 0.2) * 0.5) * smoothstep(14.6, 14.0, bord);
		eau = mix(eau, vec3(1.0, 0.98, 0.95), ecume);
		vec2 ec = floor(p * 0.8);
		float ecl = step(0.965, fhash(ec)) * pow(max(sin(t * 2.5 + fhash(ec + 2.0) * 6.28), 0.0), 6.0);
		vec2 ef = abs(fract(p * 0.8) - 0.5);
		eau += vec3(1.0, 0.95, 0.8) * ecl * smoothstep(0.012, 0.0, ef.x * ef.y) * smoothstep(0.5, 0.2, ef.x + ef.y) * smoothstep(220.0, 80.0, dist);
		float eaum = smoothstep(14.6, 14.3, bord);
		col = mix(vec3(1.0, 0.9, 0.72), eau, eaum);
		glow = mix(0.0, eau_lueur, eaum);
		n = vec3(0.0, 1.0, 0.0);
	}
	ALBEDO = paint(col, n, glow, wp, CAMERA_POSITION_WORLD);
}

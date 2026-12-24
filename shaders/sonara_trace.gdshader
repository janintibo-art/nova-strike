shader_type spatial;
// Sonara : la matière est noire, seules les ondes se voient. Une ligne de lumière tous les 12 m,
// plus forte à chaque temps de la musique (72 m) ; le relief ondule comme un son qu'on dessine.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 teinte_a : source_color = vec3(0.1, 0.9, 1.0);
uniform vec3 teinte_b : source_color = vec3(0.6, 0.3, 1.0);
uniform float pouls = 0.0;
uniform float temps = 0.0;
// 0 = tout va bien ; 1 = le Silence est là, les couleurs s'éteignent.
uniform float silence = 0.0;
varying float loin;
varying float haut;

float h1(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 4375.85); }
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	// COLOR.r = part de relief, COLOR.g = hauteur maximale / 100. UV.x en mètres, UV.y = distance.
	float rang = floor(UV.y / 12.0 + 0.5);
	float n = bruit(vec2(UV.x * 0.09 + rang * 0.13, rang * 0.35));
	float fin = bruit(vec2(UV.x * 0.4, rang * 1.7 + floor(temps * 6.0) * 0.3));
	haut = COLOR.r * (n * n * 1.3 + fin * 0.25) * (0.75 + 0.35 * pouls);
	VERTEX += NORMAL * haut * COLOR.g * 100.0;
	loin = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

float trait(float x, float large) {
	float w = max(fwidth(x), 0.0001);
	float d = abs(fract(x - 0.5) - 0.5);
	return (1.0 - smoothstep(large, large + w * 1.5, d)) * clamp(0.6 / w, 0.0, 1.0);
}

void fragment() {
	float rang = trait(UV.y / 12.0, 0.022);
	float temps_fort = trait(UV.y / 72.0, 0.008);
	float longs = trait(UV.x / 6.5, 0.012) * (1.0 - COLOR.r);
	vec3 teinte = mix(teinte_a, teinte_b, clamp(haut * 1.1 + 0.25 + 0.25 * sin(UV.y * 0.004), 0.0, 1.0));
	vec3 c = teinte * (rang * (0.55 + haut * 1.6) + longs * 0.28 + temps_fort * (0.9 + 1.8 * pouls));
	c += teinte * 0.012;
	float gris = dot(c, vec3(0.3, 0.5, 0.2));
	c = mix(c, vec3(gris) * 0.35, silence);
	ALBEDO = c * (1.0 - smoothstep(450.0, 900.0, loin));
}

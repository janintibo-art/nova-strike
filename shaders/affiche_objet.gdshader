// Tout ce qui est solide dans Aéropolis : dégradés d'aérographe au pochoir, sans contour ni halo.
// UV.x = dégradé (0 arête cachée, 1 arête exposée). COLOR = doses d'encre : r teinte, g or, b ivoire,
// a danger (1 = toujours vermillon, 0,5 = vermillon seulement pendant l'alerte).
// UV.y : 1 = fenêtres (UV2 en cases), 2 = tête de colosse, 3 = aile rapide, 4 = aile lente.
// CUSTOM0 = centre du panneau + hasard : sert à la vue éclatée (dégâts et destruction).
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, fog_disabled, shadows_disabled;
#include "res://shaders/affiche.gdshaderinc"
uniform float defile = 0.0;
uniform float longueur = 1680.0;
uniform float nuit = 0.0;
uniform float grain_on = 0.0;
uniform float brume = 1.0;
uniform vec3 joueur = vec3(0.0);
uniform float coupe = 0.0; // enfoncement dans la brume, en mètres
uniform float vague = 0.0; // flottement (dirigeables lointains)
uniform float dose_on = 0.0; // maillage sans encres (vaisseau, cockpit, lettres)
uniform vec4 dose = vec4(0.0);
uniform float plat_on = 0.0;
uniform vec3 plat = vec3(1.0);
instance uniform float eclat : instance_index(0) = 0.0;
instance uniform float alerte : instance_index(1) = 0.0;
instance uniform float touche : instance_index(2) = 0.0;
instance uniform float phase : instance_index(3) = 0.0;
varying vec3 wp;
varying vec3 wn;
varying vec2 m;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	if (defile > 0.0) {
		float z = mod(o.z + offset * defile, longueur) - longueur + 80.0;
		VERTEX.z += z - o.z;
		o.z = z;
	}
	VERTEX.y += vague * sin(TIME * 0.3 + o.x) - coupe;
	if (dose_on < 0.5 && UV.y > 1.5) {
		if (UV.y < 2.5) {
			// Les colosses tournent la tête vers le vaisseau (jamais vers l'œil : les deux yeux voient la même chose).
			vec3 c = vec3(o.x, o.y + 137.0 * length(MODEL_MATRIX[1].xyz) - coupe, o.z);
			vec3 v = joueur - c;
			float a = clamp(atan(v.x, max(v.z, 1.0)), -1.05, 1.05);
			float b = clamp(atan(-v.y, length(v.xz)), 0.0, 0.5);
			vec3 p = VERTEX - c;
			p = vec3(p.x, p.y * cos(b) - p.z * sin(b), p.y * sin(b) + p.z * cos(b));
			VERTEX = c + vec3(p.x * cos(a) + p.z * sin(a), p.y, -p.x * sin(a) + p.z * cos(a));
		} else if (eclat < 0.2) {
			vec3 cote = MODEL_MATRIX[0].xyz;
			float x = dot(VERTEX - o, cote) / dot(cote, cote);
			float a = UV.y < 3.5 ? sin(TIME * 13.0 + phase) * 0.6 * smoothstep(0.1, 0.6, sin(TIME * 1.7 + phase)) + 0.1
				: sin(TIME * 2.6 + phase - abs(x) * 0.35) * 0.45;
			VERTEX += (cos(a) - 1.0) * x * cote + normalize(MODEL_MATRIX[1].xyz) * abs(x) * sin(a) * length(cote);
		}
	}
	if (eclat > 0.0) {
		vec3 c = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
		float r = CUSTOM0.w;
		vec3 ax = normalize(vec3(sin(r * 40.0), cos(r * 70.0), sin(r * 90.0) + 0.01));
		float an = eclat * eclat * (2.0 + 5.0 * r);
		vec3 p = VERTEX - c;
		p = p * cos(an) + cross(ax, p) * sin(an) + ax * dot(ax, p) * (1.0 - cos(an));
		VERTEX = c + p * (1.0 - smoothstep(0.6, 1.0, eclat)) + normalize(c - o + 0.001) * length(MODEL_MATRIX[0].xyz) * 6.0 * (1.0 - exp(-2.0 * eclat));
	}
	wp = VERTEX;
	wn = NORMAL;
	m = UV2;
}

void fragment() {
	vec3 v = CAMERA_POSITION_WORLD - wp;
	float dist = length(v);
	v /= max(dist, 0.001);
	vec4 enc = dose_on > 0.5 ? dose : clamp(COLOR, 0.0, 1.0);
	float g = clamp(UV.x, 0.0, 1.0);
	float fen = dose_on > 0.5 ? 0.0 : step(0.5, UV.y) * step(UV.y, 1.5);
	if (dose_on > 0.5) {
		// La face visible regarde toujours la caméra, même si le modèle a des normales retournées.
		g = clamp(0.5 + 0.55 * dot(normalize((dot(wn, v) < 0.0 ? -wn : wn) + vec3(0.0, 0.0001, 0.0)), vec3(-0.42, 0.85, 0.31)), 0.0, 1.0) * 0.72;
	}
	if (grain_on > 0.0) {
		float grain = h21(floor((fen > 0.5 ? m * vec2(2.4, 4.2) : m) * 8.0));
		g = clamp(g + grain_on * (grain - 0.5) * 2.2 * g * (1.0 - g) * smoothstep(70.0, 25.0, dist), 0.0, 1.0);
	}
	g = g * g * (3.0 - 2.0 * g);
	vec3 base = mix(mix(mix(sombre, teinte, enc.r), orr, enc.g), ivoire, enc.b);
	// La laque nue reste noire : elle ne prend qu'un léger reflet.
	float reflet = 0.12 + 0.28 * max(enc.r, max(enc.g, enc.b));
	vec3 col = mix(mix(sombre, base, 0.22), mix(base, ivoire, reflet), g);
	if (fen > 0.5) {
		// Fenêtres : reflets sourds le jour, un quart d'entre elles allumées la nuit. Fondues au loin.
		vec2 c = floor(m);
		vec2 f = fract(m);
		float lod = smoothstep(420.0, 160.0, dist);
		float vitre = step(0.22, f.x) * step(f.x, 0.82) * step(0.3, f.y) * step(f.y, 0.76);
		col = mix(col, mix(sombre, ciel_b, 0.35), 0.34 * vitre * lod * (1.0 - nuit * 0.5));
		float al = step(0.74, h21(c + 17.0)) * vitre;
		col = mix(col, vec3(1.0, 0.85, 0.54), mix(0.045, al, lod) * nuit);
	}
	col = mix(col, plat, plat_on);
	float rouge = enc.a > 0.9 ? 1.0 : (enc.a > 0.2 ? alerte : 0.0);
	col = mix(col, VERMILLON, rouge * (1.0 - plat_on));
	col = mix(col, ivoire, touche * 0.7);
	float h = (1.0 - exp(-pow(dist / portee, 2.0) * 2.2)) * brume;
	// Le pied des tours se perd dans la brume ; jamais le vaisseau ni le cockpit (brume = 0).
	h = max(h, smoothstep(-38.0, -85.0, wp.y) * step(0.001, brume));
	ALBEDO = lin(mix(col, ciel(-v, 0.0), h));
}

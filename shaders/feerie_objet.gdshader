// Créatures, vaisseau et tirs de Luméria. COLOR.rgb = peinture, COLOR.a = lueur, UV.y = battement d'ailes.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, fog_disabled, shadows_disabled;
#include "res://shaders/feerie.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0);
uniform float lueur = 0.0;
uniform float ailes = 0.0;
uniform float motif = 0.0;
varying vec3 lp;
instance uniform float phase : instance_index(0) = 0.0;
varying vec3 wn;
varying vec3 wp;
void vertex() {
	if (UV.y * ailes > 0.0) {
		vec3 axe = normalize(MODEL_MATRIX[1].xyz);
		vec3 cote = MODEL_MATRIX[0].xyz;
		float x = dot(VERTEX - MODEL_MATRIX[3].xyz, cote) / dot(cote, cote);
		float a = sin(TIME * UV.y * 10.0 + phase) * 0.85 + 0.15;
		VERTEX += (cos(a) - 1.0) * x * cote + axe * abs(x) * sin(a) * length(cote);
	}
	lp = VERTEX - MODEL_MATRIX[3].xyz;
	wn = NORMAL;
	wp = VERTEX;
}
void fragment() {
	vec3 n = normalize(wn) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 col = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * tint.rgb; // max : l'anticrénelage peut extrapoler sous 0
	if (motif > 0.0) {
		// Haies et pavés du tunnel : écailles de feuilles peintes, en quinconce.
		vec2 q = (abs(n.x) > 0.6 ? lp.zy : (abs(n.y) > 0.6 ? lp.xz : lp.xy)) / motif;
		q.y *= 1.5;
		float bas = 9.0;
		float ton = 0.0;
		for (float k = 0.0; k < 2.0; k += 1.0) {
			float rang = floor(q.y) + k;
			float cx = q.x + mod(rang, 2.0) * 0.5;
			vec2 c = vec2(fract(cx) - 0.5, q.y - rang + 0.35);
			float r = length(c * vec2(1.0, 0.75));
			if (r < 0.62 && c.y < 0.62) {
				bas = r;
				ton = fhash(vec2(floor(cx), rang) + 40.0);
				break;
			}
		}
		float net = smoothstep(150.0, 60.0, distance(wp, CAMERA_POSITION_WORLD));
		col *= 1.0 + net * ((ton - 0.5) * 0.4 - 0.4 * smoothstep(0.5, 0.58, bas));
	}
	ALBEDO = paint(col, n, clamp(COLOR.a * (1.0 - step(0.999, COLOR.a)) + lueur, 0.0, 1.0), wp, CAMERA_POSITION_WORLD);
}

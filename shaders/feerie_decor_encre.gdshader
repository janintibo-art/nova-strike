// Décor de Luméria (decor_encre) : tout défile sur la carte graphique (aucun calcul par objet).
// INSTANCE_CUSTOM : x = phase, y = vitesse (1 = au sol, moins = lointain), z = 1 si ça flotte.
shader_type spatial;
render_mode unshaded, cull_front, world_vertex_coords, fog_disabled, shadows_disabled;
#include "res://shaders/feerie.gdshaderinc"
uniform vec3 encre : source_color = vec3(0.22, 0.1, 0.3);
uniform float longueur = 1500.0;
varying vec3 wn;
varying vec3 wp;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float z = mod(o.z + offset * INSTANCE_CUSTOM.y, longueur) - longueur + 60.0;
	vec3 dep = vec3(0.0, 0.0, z - o.z);
	float t = TIME + INSTANCE_CUSTOM.x * 6.28;
	if (INSTANCE_CUSTOM.z < 0.5) {
		float pz = z - offset;
		float x = o.x + river_x(pz);
		dep.x = x - o.x;
		dep.y = ground_h(vec2(x, pz));
	} else {
		dep.y = sin(t * 0.5) * 2.5;
	}
	// Balancement au vent.
	dep.xz += vec2(sin(t * 1.3), cos(t * 0.9) * 0.6) * UV.x * 0.9;
	VERTEX += dep;
	float d = distance(VERTEX, CAMERA_POSITION_WORLD);
	// Au loin le trait disparaît (il fourmillerait) : le peintre ne détaille que le premier plan.
	VERTEX += normalize(NORMAL) * clamp(d * 0.0021, 0.03, 0.5) * smoothstep(620.0, 380.0, d);
	wp = VERTEX;
}
void fragment() {
	ALBEDO = paint(encre, vec3(0.0, 1.0, 0.0), 0.0, wp, CAMERA_POSITION_WORLD);
}

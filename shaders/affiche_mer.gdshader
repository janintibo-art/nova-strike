// La mer de brume sous l'avenue : larges lames au bord net, qui cachent le vide et le pied des tours.
shader_type spatial;
render_mode unshaded, world_vertex_coords, fog_disabled, shadows_disabled, cull_disabled;
#include "res://shaders/affiche.gdshaderinc"
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	vec3 c = ciel(normalize(wp - CAMERA_POSITION_WORLD), 0.0);
	// Périodes entières sur 84000 m (la boucle du décor) : pas de saut quand le compteur repart à zéro.
	float z = (wp.z - offset * 0.5) * 0.01107036;
	float n = sin(wp.x * 0.012 + sin(z * 2.0)) * 0.6 + sin(z * 3.0 + wp.x * 0.004);
	float b = fract(n * 0.8);
	float dist = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	c = mix(c, ivoire, 0.28 * smoothstep(0.0, 0.02, b) * (1.0 - b) * smoothstep(700.0, 150.0, dist));
	ALBEDO = lin(c);
}

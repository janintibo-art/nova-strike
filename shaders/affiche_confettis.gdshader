// Confettis de papier (matin) ou poussière d'or (minuit) : losanges qui tournoient dans l'air.
shader_type spatial;
render_mode unshaded, world_vertex_coords, fog_disabled, shadows_disabled, cull_disabled;
#include "res://shaders/affiche.gdshaderinc"
varying float dore;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float t = TIME * (0.8 + INSTANCE_CUSTOM.y) + INSTANCE_CUSTOM.x * 40.0;
	vec3 c = vec3(o.x + sin(t) * 1.5, mod(o.y - TIME * (0.8 + INSTANCE_CUSTOM.y) + 15.0, 39.0) - 15.0, mod(o.z + offset * 0.6, 240.0) - 225.0);
	vec3 p = VERTEX - o;
	float a = t * 2.0;
	p = vec3(p.x * cos(a), p.y, p.x * sin(a));
	p = vec3(p.x, p.y * cos(t) - p.z * sin(t), p.y * sin(t) + p.z * cos(t));
	// Rien juste devant les yeux.
	VERTEX = c + p * smoothstep(3.0, 9.0, distance(c, CAMERA_POSITION_WORLD));
	dore = step(0.5, INSTANCE_CUSTOM.x);
}
void fragment() { ALBEDO = lin(mix(ivoire, orr, dore)); }

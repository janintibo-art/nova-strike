// Contour à l'encre des créatures : la même forme, un peu gonflée, vue de l'intérieur.
shader_type spatial;
render_mode unshaded, cull_front, world_vertex_coords, fog_disabled, shadows_disabled;
#include "res://shaders/feerie.gdshaderinc"
uniform vec3 encre : source_color = vec3(0.22, 0.1, 0.3);
uniform float ailes = 0.0;
uniform float trait_px = 0.0022;
instance uniform float phase : instance_index(0) = 0.0;
varying vec3 wp;
void vertex() {
	float d = distance(VERTEX, CAMERA_POSITION_WORLD);
	if (UV.y * ailes > 0.0) {
		VERTEX = MODEL_MATRIX[3].xyz;
	} else {
		VERTEX += normalize(NORMAL) * clamp(d * trait_px, 0.012, 0.35);
	}
	wp = VERTEX;
}
void fragment() {
	ALBEDO = paint(encre, vec3(0.0, 1.0, 0.0), 0.0, wp, CAMERA_POSITION_WORLD);
}

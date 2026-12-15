// Rayon du super tir : cœur blanc, gaine colorée, ondulations qui défilent.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;

uniform vec3 beam_color : source_color = vec3(0.2, 0.7, 1.0);
uniform float power = 1.0;
uniform float half_length = 160.0;

varying float along;

void vertex() {
	// -1 au départ du rayon (vaisseau), +1 au bout.
	along = VERTEX.y / half_length;
}

void fragment() {
	// Le rayon est vu presque dans l'axe depuis la caméra : pas d'effet de bord,
	// ce sont les cylindres empilés (large et sombre, fin et blanc) qui font le dégradé.
	float waves = sin(along * 260.0 + TIME * 70.0) * 0.5 + 0.5;
	float fade = smoothstep(1.0, 0.2, along) * smoothstep(-1.0, -0.93, along);
	ALBEDO = beam_color * (0.8 + waves * 0.9) * power * fade;
}

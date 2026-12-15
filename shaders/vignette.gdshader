shader_type spatial;
// Vignette anti-nausée pour la VR : une sphère autour de la tête qui assombrit
// le bord du champ de vision quand le décor défile vite. Calculée par œil.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 dir = normalize(VERTEX);
	float ang = acos(clamp(dot(dir, vec3(0.0, 0.0, -1.0)), -1.0, 1.0));
	float inner = mix(1.4, 0.45, intensity);
	float a = smoothstep(inner, inner + 0.35, ang) * smoothstep(0.0, 0.05, intensity);
	ALBEDO = vec3(0.0);
	ALPHA = a;
}

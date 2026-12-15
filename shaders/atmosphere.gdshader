// Halo d'atmosphère additif, plus fort sur le bord éclairé de la planète.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;

uniform vec3 atmo_color : source_color = vec3(0.3, 0.6, 1.0);
uniform float intensity = 2.5;
uniform vec3 sun_dir = vec3(0.0, 0.3, -1.0);

varying vec3 world_normal;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float lit = smoothstep(-0.35, 0.6, dot(world_normal, normalize(sun_dir)));
	float a = pow(rim, 3.0) * (0.15 + lit);
	ALBEDO = atmo_color * a * intensity;
}

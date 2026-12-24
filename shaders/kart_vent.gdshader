shader_type spatial;
// Herbes, fleurs et fanions qui bougent au vent.
render_mode cull_disabled;
uniform float force = 0.25;
uniform float lueur = 0.0;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float a = VERTEX.y * VERTEX.y * force;
	VERTEX.x += sin(TIME * 2.2 + w.x * 0.3 + w.z * 0.21) * a;
	VERTEX.z += cos(TIME * 1.7 + w.x * 0.17) * a * 0.6;
}
void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
	EMISSION = ALBEDO * lueur;
	ROUGHNESS = 0.8;
}

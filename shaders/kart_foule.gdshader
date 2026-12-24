shader_type spatial;
// Spectateurs : chacun saute et se balance à son rythme ; la couleur vient de l'instance.
uniform float joie = 0.5;
void vertex() {
	float id = float(INSTANCE_ID);
	float t = TIME * (5.0 + fract(id * 0.37) * 3.0) + id * 1.7;
	VERTEX.y += max(0.0, sin(t)) * (0.12 + 0.4 * joie) * step(0.25, fract(id * 0.618));
	VERTEX.x += sin(t * 0.5) * 0.12 * VERTEX.y;
}
void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = c;
	ROUGHNESS = 0.8;
}

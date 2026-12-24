shader_type spatial;
// Mer, sirop ou lave : aplats de couleur et festons d'écume qui dérivent.
render_mode shadows_disabled;
uniform vec3 fond : source_color = vec3(0.1, 0.65, 0.85);
uniform vec3 ecume : source_color = vec3(0.7, 0.97, 1.0);
uniform float lueur = 0.0;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w.xz * 0.05;
	float v = sin(p.x * 2.0 + sin(p.y * 1.7 + TIME * 0.5) * 1.4) + sin(p.y * 2.3 + sin(p.x * 1.9 - TIME * 0.4) * 1.5);
	float t = smoothstep(0.12, 0.05, abs(v - 0.5)) * exp(-length(w - CAMERA_POSITION_WORLD) * 0.006);
	vec3 c = mix(fond, ecume, t);
	ALBEDO = c;
	EMISSION = c * lueur * (1.0 + t);
	ROUGHNESS = 0.4;
}

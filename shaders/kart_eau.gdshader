shader_type spatial;
// Mer, sirop ou lave : houle, reflets du ciel, écume dessinée et paillettes.
render_mode shadows_disabled;
uniform vec3 fond : source_color = vec3(0.1, 0.65, 0.85);
uniform vec3 ecume : source_color = vec3(0.7, 0.97, 1.0);
uniform vec3 reflet : source_color = vec3(0.7, 0.9, 1.0);
uniform float lueur = 0.0;
varying vec3 w;
float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = length(w - CAMERA_POSITION_WORLD);
	float pres = exp(-d * 0.006);
	vec2 p = w.xz * 0.07;
	float t = TIME * 0.25;
	float a = n(p + vec2(t, t * 0.6)), b = n(p * 1.9 - vec2(t * 0.8, -t));
	float v = abs(a - b);
	float trait = smoothstep(0.055, 0.02, v) * pres;
	float larges = n(w.xz * 0.012 + t * 0.1);
	vec3 c = mix(fond * 0.72, fond * 1.15, larges * 0.6 + a * 0.4);
	vec3 vue = normalize(CAMERA_POSITION_WORLD - w);
	float fr = pow(1.0 - clamp(vue.y, 0.0, 1.0), 4.0);
	c = mix(c, reflet, fr * 0.6 * (1.0 - min(lueur, 1.0) * 0.8));
	c = mix(c, ecume, trait * 0.85);
	float eclat = step(0.985, h(floor(w.xz * 1.6) + floor(TIME * 3.0))) * pres;
	c += ecume * eclat * 0.5;
	ALBEDO = c;
	EMISSION = c * lueur * (0.8 + trait + 0.4 * a);
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
}

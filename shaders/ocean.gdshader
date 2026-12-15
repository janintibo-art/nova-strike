// Mer extraterrestre d'Élysion : vagues qui défilent sous le vaisseau, reflets du soleil,
// et petites lueurs bioluminescentes.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 deep : source_color = vec3(0.02, 0.12, 0.16);
uniform vec3 shallow : source_color = vec3(0.05, 0.35, 0.38);
uniform vec3 glow_color : source_color = vec3(0.2, 1.0, 0.9);
uniform float offset = 0.0;
uniform float glow = 1.0;

varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float waves(vec2 p) {
	float t = TIME;
	float h = sin(p.x * 0.05 + t * 0.9) * 0.6 + sin(p.y * 0.07 + p.x * 0.02 + t * 1.3) * 0.5;
	h += (noise(p * 0.12 + vec2(t * 0.3, 0.0)) - 0.5) * 1.2;
	h += (noise(p * 0.5 - vec2(0.0, t * 0.6)) - 0.5) * 0.35;
	return h;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = vec2(w.x, w.z - offset);
	VERTEX.y += waves(p) * 0.8;
	wpos = w;
}

void fragment() {
	vec2 p = vec2(wpos.x, wpos.z - offset);
	float e = 0.6;
	float hx = waves(p + vec2(e, 0.0)) - waves(p - vec2(e, 0.0));
	float hz = waves(p + vec2(0.0, e)) - waves(p - vec2(0.0, e));
	vec3 nw = normalize(vec3(-hx * 1.4, 2.0 * e, -hz * 1.4));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(deep, shallow, clamp(waves(p) * 0.3 + 0.4, 0.0, 1.0));
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
	METALLIC = 0.0;
	// Lueurs vivantes dans l'eau.
	float g = smoothstep(0.93, 0.99, noise(p * 0.35 + vec2(0.0, TIME * 0.2)));
	EMISSION = glow_color * g * glow * 1.5 + shallow * fres * 0.15;
}

shader_type spatial;
// Disque d'accrétion du trou noir : anneau de gaz qui tourbillonne, plus chaud vers le centre.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 hot : source_color = vec4(1.0, 0.85, 0.7, 1.0);
uniform vec4 cool : source_color = vec4(0.6, 0.15, 0.9, 1.0);
uniform float inner = 0.3;
uniform float intensity = 2.2;
uniform float spin = 0.5;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float k = clamp((r - inner) / (1.0 - inner), 0.0, 1.0);
	float swirl = a + 2.5 / (r + 0.15) - TIME * spin;
	float n = noise(vec2(swirl * 3.0, r * 14.0)) * 0.6 + noise(vec2(swirl * 7.0, r * 30.0)) * 0.4;
	float mask = smoothstep(1.0, 0.75, r) * smoothstep(inner, inner + 0.05, r);
	vec3 col = mix(hot.rgb, cool.rgb, pow(k, 0.7));
	// Le côté qui vient vers nous est plus lumineux (effet Doppler).
	float doppler = 1.0 + 0.6 * sin(a);
	ALBEDO = col * mask * (0.35 + 0.9 * n) * doppler * intensity * (1.4 - k);
}

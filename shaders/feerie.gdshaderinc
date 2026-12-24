// Boîte à outils du monde de Luméria : rendu « livre d'images » (aplats peints, trois tons,
// grain de pinceau, brume pastel) et relief de la vallée, partagés par le sol et le décor.
uniform vec3 sun = vec3(0.3, 0.6, -0.6);
uniform vec3 light_tint : source_color = vec3(1.0, 0.97, 0.88);
uniform vec3 shade_tint : source_color = vec3(0.62, 0.55, 0.85);
uniform vec3 haze : source_color = vec3(1.0, 0.8, 0.82);
uniform float haze_far = 1150.0;
uniform float glow_gain = 1.0;
uniform float offset = 0.0;

const float SOL_Y = -18.0;

float fhash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float fnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(fhash(i), fhash(i + vec2(1.0, 0.0)), f.x), mix(fhash(i + vec2(0.0, 1.0)), fhash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Milieu de la rivière, selon la distance parcourue.
float river_x(float z) {
	return sin(z * 0.0047) * 6.5 + sin(z * 0.0113) * 3.5;
}

// Relief : rivière plate au milieu, berges, puis collines rondes de plus en plus hautes.
float ground_h(vec2 p) {
	float d = abs(p.x - river_x(p.y));
	float bank = smoothstep(13.0, 24.0, d);
	float hills = smoothstep(38.0, 260.0, d);
	float r = sin(p.x * 0.021 + p.y * 0.008) + sin(p.y * 0.017 - p.x * 0.011) + 1.6;
	return SOL_Y + bank * 1.6 + hills * r * 17.0 + bank * sin(p.x * 0.11) * sin(p.y * 0.09) * 0.9;
}

vec3 paint(vec3 col, vec3 n, float glow, vec3 wpos, vec3 cam) {
	float grain = fnoise(wpos.xy * 0.9 + wpos.zz * vec2(0.7, 0.4));
	float dist = distance(wpos, cam);
	grain = mix(grain, 0.5, smoothstep(50.0, 160.0, dist));
	float l = dot(n, normalize(sun)) * 0.5 + 0.5 + (grain - 0.5) * 0.16;
	vec3 c = mix(col * shade_tint, col, smoothstep(0.36, 0.42, l));
	c = mix(c, min(col * light_tint * 1.12 + 0.02, vec3(1.0)), smoothstep(0.70, 0.75, l));
	c = mix(c, col * (1.0 + 1.3 * glow_gain), glow);
	float d = dist / haze_far;
	float f = 1.0 - exp(-d * d * 3.2);
	c = mix(c, haze, f * (1.0 - glow * 0.35));
	// Une normale nulle (particule réduite à rien) donnerait un point noir.
	return any(isnan(c)) ? col : c;
}

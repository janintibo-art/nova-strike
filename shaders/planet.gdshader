// Planète procédurale : continents ou bandes gazeuses, éclairée par la scène,
// avec lumières nocturnes optionnelles sur la face sombre.
shader_type spatial;
render_mode cull_back;

uniform vec3 color_low : source_color = vec3(0.05, 0.15, 0.4);
uniform vec3 color_mid : source_color = vec3(0.2, 0.45, 0.2);
uniform vec3 color_high : source_color = vec3(0.85, 0.8, 0.7);
uniform bool gas_giant = false;
uniform float seed = 1.0;
uniform float detail = 3.0;
uniform vec3 sun_dir = vec3(0.0, 0.3, -1.0);
uniform vec3 night_lights : source_color = vec3(1.0, 0.7, 0.35);
uniform float night_strength = 0.0;

varying vec3 local_pos;
varying vec3 world_normal;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x),
			mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x),
			mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 6; i++) {
		v += a * noise(p);
		p = p * 2.1 + 3.7;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	local_pos = normalize(VERTEX);
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = local_pos * detail + vec3(seed * 13.1, seed * 7.7, seed * 3.3);
	vec3 albedo;
	float rough = 0.85;
	if (gas_giant) {
		float warp = fbm(p * 1.5) * 1.2;
		float bands = sin(local_pos.y * 18.0 + warp * 4.0) * 0.5 + 0.5;
		float fine = fbm(vec3(local_pos.y * 30.0, p.x * 0.6, p.z * 0.6));
		albedo = mix(color_low, color_mid, bands);
		albedo = mix(albedo, color_high, smoothstep(0.55, 0.8, fine) * 0.7);
		rough = 0.95;
	} else {
		float h = fbm(p);
		float land = smoothstep(0.48, 0.52, h);
		albedo = mix(color_low, color_mid, land);
		albedo = mix(albedo, color_high, smoothstep(0.66, 0.74, h));
		float ice = smoothstep(0.75, 0.9, abs(local_pos.y));
		albedo = mix(albedo, vec3(0.92, 0.95, 1.0), ice);
		float clouds = smoothstep(0.55, 0.75, fbm(p * 1.7 + 50.0));
		albedo = mix(albedo, vec3(1.0), clouds * 0.75);
		rough = mix(0.35, 0.9, max(land, clouds));
		if (night_strength > 0.0) {
			float dark = smoothstep(0.05, -0.25, dot(world_normal, normalize(sun_dir)));
			float cities = smoothstep(0.8, 0.86, noise(p * 22.0)) * land * (1.0 - clouds);
			EMISSION = night_lights * cities * dark * night_strength;
		}
	}
	ALBEDO = albedo;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}

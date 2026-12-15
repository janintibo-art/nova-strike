// Ciel du monde d'Élysion (après le trou noir) : dégradé de coucher de soleil, soleil bas,
// nuages en bandes, une planète géante à anneaux, étoiles et aurores la nuit.
shader_type sky;

uniform vec3 zenith : source_color = vec3(0.12, 0.1, 0.35);
uniform vec3 horizon : source_color = vec3(1.0, 0.45, 0.25);
uniform vec3 sun_color : source_color = vec3(1.0, 0.7, 0.4);
uniform vec3 cloud_color : source_color = vec3(0.55, 0.3, 0.45);
uniform vec3 moon_dir = vec3(-0.5, 0.35, -0.8);
uniform vec3 moon_color : source_color = vec3(0.75, 0.6, 0.8);
uniform vec3 ring_color : source_color = vec3(0.9, 0.8, 0.7);
uniform float moon_size = 0.16;
uniform float stars = 0.0;
uniform float aurora = 0.0;
uniform vec3 aurora_color : source_color = vec3(0.2, 1.0, 0.6);
uniform float sun_size = 0.9994;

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
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.07 + vec3(3.1, 1.7, 5.3);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = EYEDIR;
	float h = dir.y;
	vec3 sun = LIGHT0_DIRECTION;
	float sd = max(dot(dir, sun), 0.0);
	vec3 col = mix(horizon, zenith, smoothstep(-0.02, 0.55, h));
	col += horizon * 0.6 * pow(1.0 - abs(h), 12.0);
	col = mix(col, horizon * 0.35, smoothstep(0.0, -0.2, h));

	// Étoiles (surtout la nuit).
	if (stars > 0.0) {
		vec3 p = dir * 260.0;
		float s = step(0.9975, hash13(floor(p)));
		col += vec3(s) * stars * smoothstep(0.05, 0.4, h);
	}
	// Aurores : rideaux qui ondulent.
	if (aurora > 0.0) {
		float a = fbm(vec3(dir.x * 2.5 + TIME * 0.03, dir.z * 2.5, TIME * 0.05));
		float curtain = smoothstep(0.45, 0.75, a) * smoothstep(0.08, 0.3, h) * smoothstep(0.75, 0.35, h);
		col += aurora_color * curtain * aurora * (0.6 + 0.4 * sin(dir.x * 40.0 + TIME));
	}

	// Planète géante à anneaux.
	vec3 md = normalize(moon_dir);
	float r = moon_size;
	float cosang = dot(dir, md);
	float edge = cos(r);
	bool on_planet = cosang > edge;
	if (on_planet) {
		vec3 off = dir - md * cosang;
		float rr = length(off) / sin(r);
		float lit = clamp(dot(normalize(off), sun) * 1.2 + 0.35, 0.05, 1.0);
		float bands = fbm(vec3(dot(dir, vec3(0.0, 1.0, 0.0)) * 60.0, 0.0, 1.0));
		vec3 pc = moon_color * (0.7 + 0.5 * bands) * lit;
		pc += horizon * 0.25 * smoothstep(0.7, 1.0, rr);
		col = mix(col, pc, smoothstep(1.0, 0.985, rr));
	}
	// Anneau : intersection du regard avec le plan de l'anneau autour de la planète.
	vec3 rn = normalize(vec3(0.25, 1.0, 0.35));
	float dn = dot(dir, rn);
	if (abs(dn) > 0.0001) {
		float t = dot(md, rn) / dn;
		if (t > 0.0) {
			vec3 hit = dir * t - md;
			float d = length(hit) / sin(r);
			float band = smoothstep(1.45, 1.55, d) * smoothstep(2.5, 2.3, d) * (0.6 + 0.4 * sin(d * 40.0));
			bool behind = on_planet && t > 1.0;
			if (!behind) {
				col = mix(col, ring_color * (0.4 + 0.6 * sd + 0.3), band * 0.75);
			}
		}
	}

	// Nuages en bandes, éclairés par le soleil couchant.
	vec2 uv = dir.xz / (h + 0.12);
	float c = fbm(vec3(uv.x * 0.7 + TIME * 0.004, uv.y * 2.5, 2.0));
	float cm = smoothstep(0.5, 0.78, c) * smoothstep(0.0, 0.08, h) * smoothstep(0.6, 0.15, h);
	vec3 cc = mix(cloud_color, sun_color * 1.3, pow(sd, 4.0));
	col = mix(col, cc, cm * 0.85);

	// Soleil et son halo.
	col += sun_color * (pow(sd, 6.0) * 0.45 + pow(sd, 90.0) * 1.2);
	col += sun_color * 12.0 * smoothstep(sun_size, sun_size + 0.0003, sd);
	COLOR = col;
}

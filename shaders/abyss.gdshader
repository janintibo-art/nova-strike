shader_type spatial;
// L'abîme : mer de nuages très loin sous le vaisseau, qui défile à toute vitesse.
// Deux couches (nuages troués au-dessus, fond lumineux en dessous) : la parallaxe
// entre les deux donne la sensation de hauteur et de vitesse (mode VR Extrême).
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;

uniform vec3 col_deep : source_color = vec3(0.05, 0.02, 0.1);
uniform vec3 col_cloud : source_color = vec3(0.5, 0.35, 0.7);
uniform vec3 col_light : source_color = vec3(1.0, 0.8, 0.6);
uniform float offset = 0.0;
uniform float scale = 0.004;
uniform float holes = 0.45;
uniform float glow = 0.6;
uniform float fade_dist = 3200.0;
uniform float opacity = 1.0;
uniform vec3 sun_dir = vec3(-0.5, 0.3, -1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.07 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Le motif file vers le joueur (+Z) : on vole au-dessus à grande vitesse.
	vec2 p = (wp.xz - vec2(0.0, offset)) * scale;
	float n = fbm(p);
	float n2 = fbm(p * 2.4 + vec2(n * 2.0, 3.1));
	float dens = smoothstep(holes, holes + 0.22, n * 0.7 + n2 * 0.3);
	// Relief éclairé par le soleil (normale approchée par la pente du bruit).
	vec2 sd = normalize(sun_dir.xz + vec2(0.0001));
	float slope = fbm(p + sd * 0.03) - n;
	float light = clamp(0.75 + slope * 14.0, 0.25, 1.4);
	vec3 col = mix(col_deep, col_cloud * light, dens);
	col += col_light * pow(clamp(n2, 0.0, 1.0), 3.0) * glow * (1.0 - dens * 0.6);
	float dist = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	float fade = 1.0 - smoothstep(fade_dist * 0.35, fade_dist, dist);
	ALBEDO = col;
	ALPHA = clamp(mix(dens, 1.0, 1.0 - holes) * fade * opacity, 0.0, 1.0);
}

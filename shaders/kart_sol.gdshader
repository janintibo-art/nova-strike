shader_type spatial;
// Terrain : la couleur vient des sommets ; ici le détail. style 0 sable ridé, 1 pelouse à pois, 2 roche en strates et braises, 3 mousse bleue.
uniform float style = 0.0;
uniform float niveau_eau = -1.6;
uniform vec3 roche : source_color = vec3(0.6, 0.45, 0.3);
varying vec3 w;
varying vec3 nw;
float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nw = NORMAL; }
void fragment() {
	vec3 c = COLOR.rgb;
	c = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
	float pres = exp(-length(VERTEX) * 0.02);
	float m = n(w.xz * 0.09) * 0.6 + n(w.xz * 0.31) * 0.4;
	c *= 0.84 + 0.32 * m;
	c *= 1.0 + (n(w.xz * 5.0) - 0.5) * 0.22 * pres;
	float pente = 1.0 - normalize(nw).y;
	float e = 0.0;
	if (style < 0.5) {
		c *= 1.0 + 0.07 * sin(w.x * 1.7 + w.z * 0.8 + 5.0 * n(w.xz * 0.16)) * pres;
	} else if (style < 1.5) {
		vec2 q = w.xz * 0.6;
		float d = length(fract(q) - 0.5 + (h(floor(q)) - 0.5) * 0.5);
		float ch = h(floor(q) + 7.0);
		vec3 bonbon = ch < 0.33 ? vec3(1.0, 0.45, 0.65) : (ch < 0.66 ? vec3(1.0, 0.85, 0.4) : vec3(1.0));
		c = mix(c, bonbon, smoothstep(0.13, 0.1, d) * step(0.8, h(floor(q) + 3.0)) * sqrt(pres));
	} else if (style < 2.5) {
		c *= 0.86 + 0.22 * smoothstep(0.35, 0.65, fract(w.y * 0.42 + n(w.xz * 0.12) * 1.5));
		float f = abs(n(w.xz * 0.14 + 20.0) - 0.5);
		float v = smoothstep(0.03, 0.0, f) * smoothstep(0.5, 0.62, n(w.xz * 0.045));
		c = mix(c, vec3(1.0, 0.4, 0.08), v);
		e = v * 1.3;
	} else {
		float p = smoothstep(0.55, 0.75, n(w.xz * 0.5));
		c = mix(c, c * vec3(0.8, 1.2, 1.15), p * 0.6);
	}
	c = mix(c, roche * (0.8 + 0.4 * n(vec2(w.y * 1.2, w.x * 0.2 + w.z * 0.2))), smoothstep(0.16, 0.34, pente) * 0.8);
	// Bord de l'eau : mouillé, plus sombre et brillant.
	float mouille = smoothstep(1.3, 0.1, w.y - niveau_eau);
	c *= 1.0 - 0.32 * mouille;
	ALBEDO = c;
	EMISSION = c * e;
	ROUGHNESS = mix(0.92, 0.35, mouille);
	SPECULAR = 0.3;
}

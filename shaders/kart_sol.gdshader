shader_type spatial;
// Terrain : la couleur vient des sommets ; ici le détail. style 0 sable ridé, 1 pelouse à pois, 2 roche en strates et braises, 3 mousse bleue,
// 4 champs, 5 neige, 6 sous-bois, 7 strates du désert, 8 sable sous la mer, 9 pelouse de fête, 10 cimetière, 11 tapis de jeu, 12 poussière de lune, 13 nuages.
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
	} else if (style > 3.5 && style < 4.5) {
		// Sillons par grandes parcelles, blé ou verdure.
		vec2 pa = floor(w.xz / 46.0 + 0.3 * n(w.xz * 0.02));
		float hp = h(pa + 11.0);
		c = mix(c, hp > 0.62 ? vec3(0.78, 0.55, 0.13) : c * vec3(0.8, 1.05, 0.7), 0.6 * step(0.3, hp));
		float r = hp > 0.5 ? w.x : w.z;
		c *= 1.0 + 0.2 * sin(r * 3.2) * step(0.3, hp) * sqrt(pres);
	} else if (style > 4.5 && style < 5.5) {
		c *= 1.06 + 0.05 * sin(w.x * 0.8 + w.z * 1.3 + 6.0 * n(w.xz * 0.1));
		e = step(0.985, h(floor(w.xz * 7.0))) * step(0.5, fract(h(floor(w.xz * 7.0) + 3.0) * 7.0 + TIME * 0.5)) * pres * 0.8;
	} else if (style > 5.5 && style < 6.5) {
		c *= 0.78 + 0.5 * smoothstep(0.3, 0.7, n(w.xz * 0.8));
		c = mix(c, vec3(0.42, 0.3, 0.1), step(0.86, h(floor(w.xz * 2.2))) * 0.5 * pres);
	} else if (style > 6.5 && style < 7.5) {
		c *= 0.8 + 0.34 * smoothstep(0.35, 0.65, fract(w.y * 0.3 + n(w.xz * 0.06) * 1.2));
		c *= 1.0 + 0.06 * sin(w.x * 1.1 - w.z * 1.6 + 5.0 * n(w.xz * 0.12)) * pres;
	} else if (style > 7.5 && style < 8.5) {
		c *= 1.0 + 0.09 * sin(w.x * 1.5 + w.z * 0.9 + 5.0 * n(w.xz * 0.16)) * pres;
		float ca = pow(1.0 - abs(n(w.xz * 0.3 + TIME * 0.22) - n(w.xz * 0.3 - TIME * 0.18 + 13.0)), 9.0);
		c += vec3(0.1, 0.24, 0.26) * ca;
	} else if (style > 8.5 && style < 9.5) {
		c *= 0.92 + 0.16 * step(0.5, fract((w.x + w.z) / 14.0));
		vec2 q = w.xz * 0.8;
		float hc = h(floor(q));
		c = mix(c, hc > 0.95 ? vec3(1.0, 0.75, 0.15) : (hc > 0.9 ? vec3(1.0, 0.25, 0.45) : vec3(0.2, 0.65, 1.0)), step(0.86, hc) * smoothstep(0.17, 0.12, length(fract(q) - 0.5)) * sqrt(pres));
	} else if (style > 9.5 && style < 10.5) {
		c = mix(c, vec3(0.16, 0.2, 0.12), smoothstep(0.5, 0.7, n(w.xz * 0.35)) * 0.5);
		c = mix(c, vec3(0.5, 0.42, 0.75), smoothstep(0.55, 0.8, n(w.xz * 0.07 + TIME * 0.05)) * 0.3);
	} else if (style > 10.5 && style < 11.5) {
		// Tapis : grands carreaux, routes dessinées et poils.
		vec2 q = w.xz / 22.0;
		float da = mod(floor(q.x) + floor(q.y), 2.0);
		c = mix(c, da > 0.5 ? vec3(0.93, 0.55, 0.42) : vec3(0.3, 0.55, 0.85), 0.62);
		vec2 b = abs(fract(q) - 0.5);
		c = mix(c, vec3(1.0, 0.9, 0.72), smoothstep(0.445, 0.45, max(b.x, b.y)));
		c = mix(c, vec3(1.0, 0.82, 0.3), smoothstep(0.2, 0.19, length(fract(q) - 0.5)) * step(0.6, h(floor(q))));
		c *= 1.0 + (n(w.xz * 11.0) - 0.5) * 0.35 * pres;
	} else if (style > 11.5 && style < 12.5) {
		for (int i = 0; i < 2; i++) {
			vec2 q = w.xz / (i == 0 ? 19.0 : 6.5) + float(i) * 5.3;
			vec2 ce = floor(q);
			float ra = 0.16 + 0.24 * h(ce + 2.0);
			float d = length(fract(q) - 0.5 - (vec2(h(ce), h(ce + 9.0)) - 0.5) * 0.2) / ra;
			c *= 1.0 - 0.26 * smoothstep(1.0, 0.85, d) + 0.28 * smoothstep(0.12, 0.0, abs(d - 1.05));
		}
	} else if (style > 12.5) {
		c = mix(c, vec3(1.0), 0.25);
		c *= 0.93 + 0.12 * smoothstep(0.3, 0.7, n(w.xz * 0.12));
		e = 0.08;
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

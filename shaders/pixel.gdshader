// Passage en pixel art : couleurs ramenées à une palette fixe avec un léger tramage ordonné.
shader_type canvas_item;
uniform vec2 taille = vec2(520.0, 240.0);
uniform float tramage = 0.05;
uniform float palette_force : hint_range(0.0, 1.0) = 1.0;
uniform vec3 palette[40];
uniform int n_palette = 0;
global uniform float a_pluie;
global uniform vec3 a_mousse_mi;

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

void fragment() {
	ivec2 p = ivec2(floor(UV * taille));
	vec3 c = texelFetch(TEXTURE, p, 0).rgb;
	if (a_pluie > 0.0) {
		// Pluie : traits obliques d'un pixel, deux plans.
		for (int k = 0; k < 2; k++) {
			float col = float(p.x) + float(p.y) * 0.22 + float(k) * 37.0;
			float pas = k == 0 ? 3.0 : 7.0;
			float v = k == 0 ? 330.0 : 470.0;
			float id = floor(col / pas);
			float y = float(p.y) - TIME * v * (0.85 + 0.3 * hasard(vec2(id, 1.0)));
			float t = fract(y / 90.0 + hasard(vec2(id, 2.0)));
			if (int(mod(col, pas)) == 0 && t < (k == 0 ? 0.10 : 0.20) && hasard(vec2(id, floor(y / 90.0 + hasard(vec2(id, 2.0))))) < 0.5)
				c = mix(c, a_mousse_mi, (k == 0 ? 0.22 : 0.42) * a_pluie);
		}
	}
	vec3 q = c + ((BAYER[(p.y & 3) * 4 + (p.x & 3)] + 0.5) / 16.0 - 0.5) * tramage;
	vec3 mieux = c;
	float dmin = 1e9;
	for (int i = 0; i < n_palette; i++) {
		vec3 e = (q - palette[i]) * vec3(0.55, 0.77, 0.45);
		float d = dot(e, e);
		if (d < dmin) { dmin = d; mieux = palette[i]; }
	}
	COLOR = vec4(mix(c, mieux, palette_force), 1.0);
}

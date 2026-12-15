// Vue rapprochée : dessine l'eau simulée (masse par nœud de grille), y compris quand elle se replie (tube).
// densite : r = masse (1 = cellule pleine), g = écume pondérée par la masse.
shader_type canvas_item;

uniform sampler2D densite : filter_nearest;
uniform vec2 taille;
uniform vec2 grille;
uniform float y_mer;
uniform float hl;
uniform float pente;
uniform float xp;
uniform float xq;
uniform float pente_abs;
uniform float seuil_eau = 0.5;
uniform float x_debut = 0.0;   // on cache la zone du batteur

const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

vec2 lire(vec2 g) {   // interpolation bilinéaire à la main (textures flottantes pas toujours filtrables sur mobile)
	vec2 q = g - 0.5;
	ivec2 i = ivec2(floor(q));
	vec2 f = fract(q);
	ivec2 m = ivec2(grille) - 1;
	vec2 a = texelFetch(densite, clamp(i, ivec2(0), m), 0).rg;
	vec2 b = texelFetch(densite, clamp(i + ivec2(1, 0), ivec2(0), m), 0).rg;
	vec2 c = texelFetch(densite, clamp(i + ivec2(0, 1), ivec2(0), m), 0).rg;
	vec2 d = texelFetch(densite, clamp(i + ivec2(1, 1), ivec2(0), m), 0).rg;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fond(float x) { return max(y_mer - min(hl, min(pente * (xp - x), pente_abs * (xq - x))), 2.0); }

vec3 bandes(vec3 a, vec3 b, float t, float s) {
	float q = clamp(t, 0.0, 1.0) * 3.0;
	return mix(a, b, (floor(q) + step(s, fract(q))) / 3.0);
}

void fragment() {
	ivec2 px = ivec2(floor(UV * taille));
	float cpp = (grille.x - x_debut) / taille.x;   // cellules par pixel, même échelle en x et en y (pas d'exagération)
	vec2 g = vec2(x_debut + (float(px.x) + 0.5) * cpp, (taille.y - float(px.y) - 0.5) * cpp);
	float s = (BAYER[(px.y & 3) * 4 + (px.x & 3)] + 0.5) / 16.0;
	vec3 ciel = bandes(vec3(0.30, 0.61, 0.90), vec3(0.66, 0.85, 0.94), float(px.y) / taille.y, s);
	vec3 c = ciel;
	if (g.y < fond(g.x)) {
		bool sec = g.y > fond(g.x) - 2.0 * cpp && lire(g + vec2(0.0, cpp)).r < seuil_eau;
		c = sec ? vec3(0.89, 0.77, 0.54) : vec3(0.55, 0.47, 0.32);
	} else if (g.y < grille.y) {
		vec2 d = lire(g);
		if (d.r > seuil_eau) {
			c = bandes(vec3(0.25, 0.66, 0.79), vec3(0.07, 0.29, 0.42), (y_mer + 4.0 - g.y) / 40.0, s);
			if (lire(g + vec2(0.0, cpp)).r <= seuil_eau) c = vec3(0.78, 0.94, 1.0);   // liseré de surface
			float ecume = d.g / max(d.r, 1e-3);
			if (s < ecume * 1.6 - 0.15) c = ecume > 0.6 ? vec3(0.96, 0.97, 0.98) : vec3(0.79, 0.86, 0.9);
		} else if (d.r > 0.06 && s < d.r * 1.5) {
			c = vec3(0.92, 0.96, 0.98);   // embruns
		} else if (lire(g + vec2(0.0, 3.0)).r > seuil_eau && g.y > y_mer - 4.0) {
			c = vec3(0.20, 0.42, 0.55);   // air sous une lame d'eau : l'intérieur du tube
		}
	}
	COLOR = vec4(c, 1.0);
}

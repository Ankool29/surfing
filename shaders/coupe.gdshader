// Coloriage de la coupe : ciel, eau, mousse, sable. Le profil arrive par colonne :
// r = surface (m), g = profondeur (m, négative = terre), b = mousse (0..1).
shader_type canvas_item;

uniform sampler2D profil : filter_nearest;
uniform vec2 taille;
uniform float niveau_mer;
uniform float echelle;

const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

// Dégradé en 4 bandes, tramé (pixel art).
vec3 bandes(vec3 a, vec3 b, float t, float s) {
	float q = clamp(t, 0.0, 1.0) * 3.0;
	return mix(a, b, (floor(q) + step(s, fract(q))) / 3.0);
}

void fragment() {
	ivec2 px = ivec2(floor(UV * taille));
	vec4 d = texelFetch(profil, ivec2(px.x, 0), 0);
	float y = float(px.y);
	float surface = floor(niveau_mer - d.r * echelle);
	float fond = floor(niveau_mer + d.g * echelle);
	float s = (BAYER[(px.y & 3) * 4 + (px.x & 3)] + 0.5) / 16.0;
	vec3 c;
	if (y >= fond) {
		bool sous_eau = surface < fond;
		c = (!sous_eau && y < fond + 2.0) ? vec3(0.89, 0.77, 0.54) : vec3(0.55, 0.47, 0.32);
		float grain = step(0.92, fract(sin(dot(vec2(px), vec2(12.9898, 78.233))) * 43758.5453));
		c *= (1.0 - 0.12 * grain) * (1.0 - 0.15 * step(fond + 3.0, y));
	} else if (y >= surface) {
		c = bandes(vec3(0.25, 0.66, 0.79), vec3(0.07, 0.29, 0.42), (y - surface) / (echelle * 10.0), s);
		if (y < surface + 1.0) c = vec3(0.78, 0.94, 1.0);
		float m = d.b;
		if (m > 0.0 && y < surface + 1.0 + m * 7.0 && s < m * 1.3) {
			c = y < surface + m * 3.0 ? vec3(0.96, 0.97, 0.98) : vec3(0.79, 0.86, 0.9);
		}
	} else {
		c = bandes(vec3(0.30, 0.61, 0.90), vec3(0.66, 0.85, 0.94), y / niveau_mer, s);
		if (d.b > 0.9 && y > surface - d.b * 3.0 && s < 0.3) c = vec3(0.96);  // embruns
	}
	COLOR = vec4(c, 1.0);
}

// Passage en pixel art : couleurs ramenées à une palette fixe avec un léger tramage ordonné.
shader_type canvas_item;
uniform vec2 taille = vec2(520.0, 240.0);
uniform float tramage = 0.05;
uniform float palette_force : hint_range(0.0, 1.0) = 1.0;
uniform vec3 palette[40];
uniform int n_palette = 0;

const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

void fragment() {
	ivec2 p = ivec2(floor(UV * taille));
	vec3 c = texelFetch(TEXTURE, p, 0).rgb;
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

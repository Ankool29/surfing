// Vue de face : vague paramétrique dessinée pixel par pixel. La géométrie (tube, lèvre, épaule, mousse)
// est calculée par VueVague à partir de la physique ; ce shader ne fait que la dessiner, avec la palette
// de l'image d'ancrage (art/reference/style_ancrage.png) et un tramage ordonné.
// Repère : pixels, y vers le bas ; d = x − x_rouleau (> 0 épaule pas encore cassée, < 0 côté cassé).
shader_type canvas_item;

uniform vec2 taille = vec2(312.0, 144.0);
uniform float base = 132.0;          // pied de la vague
uniform float H = 90.0;              // hauteur de la vague (px)
uniform float x_rouleau = 190.0;     // début de la lèvre
uniform vec2 c_tube = vec2(140.0, 90.0);
uniform vec2 r_tube = vec2(40.0, 38.0);   // trou du tube
uniform vec2 r_ext = vec2(56.0, 52.0);    // bord extérieur de la lèvre
uniform float creux = 1.0;           // 0 : la crête s'écroule (pas de tube), 1 : tube bien creux
uniform float cassee = 1.0;          // 0 : vague pas encore cassée, 1 : déferlement établi
uniform float L_epaule = 180.0;
uniform float L_mousse = 130.0;
uniform float temps = 0.0;
uniform float decalage = 0.0;        // défilement de la mousse (px)
uniform sampler2D mousse : filter_nearest, repeat_enable;
uniform vec2 taille_mousse = vec2(168.0, 64.0);

const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

// Palette tirée de l'image d'ancrage.
const vec3 TUBE[3] = {vec3(0.051, 0.098, 0.216), vec3(0.059, 0.122, 0.243), vec3(0.106, 0.200, 0.322)};
const vec3 FACE[5] = {vec3(0.106, 0.200, 0.322), vec3(0.075, 0.251, 0.349), vec3(0.114, 0.310, 0.388), vec3(0.176, 0.404, 0.427), vec3(0.267, 0.459, 0.431)};
const vec3 LUEUR[4] = {vec3(0.565, 0.455, 0.388), vec3(0.906, 0.447, 0.212), vec3(0.961, 0.580, 0.220), vec3(0.957, 0.753, 0.463)};
const vec3 CREME[3] = {vec3(0.792, 0.690, 0.627), vec3(0.976, 0.812, 0.604), vec3(0.965, 0.839, 0.592)};

float hasard(vec2 i) { return fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5); }

// Niveau tramé : t dans [0, 1] → indice entier dans [0, n − 1].
int niveau(float t, float s, int n) {
	float q = clamp(t, 0.0, 0.999) * float(n - 1);
	return min(int(floor(q) + step(s, fract(q))), n - 1);
}

vec4 echantillon_mousse(vec2 p, float haut) {
	// La bande de mousse (64 px) est posée du pied de la vague jusqu'à `haut`, et défile avec la vague.
	// Seuls les trois quarts hauts de l'image servent : le bas de l'image PixelLab est de la mer opaque.
	float h = max(base + 4.0 - haut, 4.0);
	vec2 uv = vec2((p.x + decalage) / taille_mousse.x, 0.72 * (1.0 - (base + 4.0 - p.y) / h));
	if (uv.y < 0.0 || uv.y > 0.72) return vec4(0.0);
	return texture(mousse, uv);
}

void fragment() {
	vec2 p = floor(UV * taille) + 0.5;
	ivec2 ip = ivec2(p);
	float s = (BAYER[(ip.y & 3) * 4 + (ip.x & 3)] + 0.5) / 16.0;
	float d = p.x - x_rouleau;
	bool tube_ouvert = cassee > 0.5 && creux > 0.15;
	vec2 dp = p - c_tube;
	vec2 q = dp / r_tube;
	float e = length(q);                                  // 1 sur le bord du trou
	float phi = atan(-dp.x, -dp.y);                       // 0 en haut, π/2 à gauche, π en bas
	// Épaisseur de la lèvre : épaisse en haut (le dos), fine dans le rideau qui retombe à gauche.
	float ep_rel = max((H - 1.0) / r_tube.y - 2.0, 0.15);
	float f = mix(1.0, 0.28, clamp((phi + 0.2) / 2.6, 0.0, 1.0));
	bool dans_trou = tube_ouvert && e < 1.0 && p.y <= base;
	bool dans_levre = tube_ouvert && !dans_trou && phi > -1.2 && e < 1.0 + ep_rel * f && p.y <= base;
	float crete = base - H * (0.3 + 0.7 * exp(-max(d, 0.0) / L_epaule));
	bool dans_face = p.y <= base && p.y >= crete && (!tube_ouvert || p.x >= c_tube.x);
	float h_mousse = cassee * H * 0.55 * exp((p.x - (c_tube.x - r_ext.x)) / L_mousse);
	vec4 col = vec4(0.0);

	if (dans_trou) {
		// Intérieur du tube : sombre, paroi du fond éclairée à contre-jour sur la droite.
		float t = clamp((dp.x + r_tube.x) / (2.0 * r_tube.x), 0.0, 1.0);
		col = vec4(TUBE[niveau(t * 0.7 + 0.1, s, 3)], 1.0);
		if (e > 0.8 && dp.x > 0.2 * r_tube.x && dp.y < 0.6 * r_tube.y) col = vec4(LUEUR[niveau((e - 0.8) * 4.0 + 0.1, s, 4)], 1.0);
	} else if (dans_levre || dans_face) {
		// Eau : du pied sombre au haut plus clair ; stries concentriques autour du tube, presque
		// horizontales sur l'épaule ; lueur orange du soleil à travers l'eau, à droite du tube.
		float hf = (base - p.y) / H;
		float pres = tube_ouvert ? exp(-max(p.x - c_tube.x, 0.0) / (1.5 * r_ext.x)) : 0.0;
		float strie = fract(mix(hf * 7.0, e * 4.0, pres) - temps * 0.7 + hasard(vec2(floor(p.x / 9.0), 0.0)) * 0.12);
		float decal = strie < 0.10 ? 0.2 : (strie > 0.55 && strie < 0.60 ? -0.18 : 0.0);
		vec2 g = c_tube + vec2(1.1 * r_tube.x, -0.2 * r_tube.y);
		float lueur = (1.0 - length((p - g) / vec2(0.8 * H, 0.5 * H))) * 1.5;
		if (dans_levre) lueur = max(lueur, (1.0 - f) * 0.9 - (e - 1.0) * 2.0);   // rideau fin, traversé par la lumière
		if (lueur > 0.2 && cassee > 0.2) col = vec4(LUEUR[niveau(lueur * 0.7 + decal, s, 4)], 1.0);
		else col = vec4(FACE[niveau(hf * 0.9 + 0.08 + decal, s, 5)], 1.0);
		// Écume sur le bord extérieur de la lèvre (épaisse en haut, mince dans le rideau).
		float bruit = hasard(floor(p / vec2(2.0, 1.0)) + vec2(floor(temps * 5.0), 0.0));
		if (dans_levre && e > 1.0 + ep_rel * f * (0.55 + 0.25 * bruit)) col = vec4(CREME[niveau(0.4 + bruit * 0.6, s, 3)], 1.0);
		if (dans_face && p.y - crete < 1.0 && d >= 0.0) col = vec4(CREME[1], 1.0);   // liseré de crête
		// Vague glissante : la crête s'écroule en écume sur l'avant, près du point de cassure.
		if (cassee > 0.5 && creux <= 0.15 && d < 0.5 * L_epaule) {
			float prof = H * 0.55 * clamp(1.0 - d / (0.5 * L_epaule), 0.0, 1.0);
			if (p.y - crete < prof) {
				vec4 m = echantillon_mousse(p + vec2(0.0, H * 0.3), crete - 4.0);
				if (m.a > 0.5) col = m;
			}
		}
	}
	// Bouillon de mousse derrière la cassure (image PixelLab animée), qui monte contre le rideau de la lèvre.
	float x_mousse = tube_ouvert ? c_tube.x - 0.75 * r_tube.x : x_rouleau - 0.2 * L_epaule;
	if (cassee > 0.0 && p.x < x_mousse && p.y > base - h_mousse - 2.0) {
		vec4 m = echantillon_mousse(p, base - h_mousse);
		if (m.a > 0.5) col = m;
	}
	COLOR = col;
}

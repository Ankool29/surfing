// Vague dessinée en 2D, vue de face depuis la plage (pixel art). Chaque colonne de l'écran est une tranche
// le long de la plage, à l'instant maintenant − s / v_déroulement du cycle enregistré : la cassure traverse l'écran.
// La forme (crête, tube, lèvre, mousse) vient des traits résumés des profils ; le dessin est illustré.
shader_type canvas_item;

uniform sampler2D traits : filter_nearest;   // images × 2 (voir ProfilsVague)
uniform int images = 200;
uniform float periode = 10.0;
uniform float maintenant = 0.0;
uniform float v_deroule = 4.0;
uniform float sens = 1.0;
uniform vec2 taille = vec2(480.0, 270.0);
uniform float px_par_m = 28.0;     // même échelle en largeur et en hauteur
uniform float ligne_base = 190.0;  // pied de la vague à l'écran (px)
uniform float horizon = 92.0;

const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

float hasard(vec2 i) { return fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5); }
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1.0, 0.0)), f.x), mix(hasard(i + vec2(0.0, 1.0)), hasard(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec4 trait(int ligne, float colonne) {
	float temps = maintenant - sens * (colonne - 0.5 * taille.x) / px_par_m / v_deroule;
	float q = fract(temps / periode) * float(images);
	int a = int(q) % images;
	return mix(texelFetch(traits, ivec2(a, ligne), 0), texelFetch(traits, ivec2((a + 1) % images, ligne), 0), fract(q));
}

vec3 bandes4(vec3 c0, vec3 c1, vec3 c2, vec3 c3, float t, float s) {
	float q = clamp(t, 0.0, 0.999) * 3.0;
	float k = floor(q) + step(s, fract(q));
	return k < 1.0 ? c0 : (k < 2.0 ? c1 : (k < 3.0 ? c2 : c3));
}

void fragment() {
	vec2 p = floor(UV * taille);
	float s = (BAYER[(int(p.y) & 3) * 4 + (int(p.x) & 3)] + 0.5) / 16.0;
	vec4 a = trait(0, p.x);
	vec4 b = trait(1, p.x);
	float crete = ligne_base - a.r * px_par_m;               // haut de la vague à l'écran
	float creux = ligne_base - b.b * px_par_m * 0.6;          // niveau de l'eau devant la vague
	float tube = a.g * px_par_m;
	float levre = max(a.b * px_par_m, tube > 1.0 ? 2.0 : 0.0);
	vec3 c;

	if (p.y < horizon) {
		// Ciel : bandes et nuages en paquets.
		c = bandes4(vec3(0.32, 0.60, 0.88), vec3(0.45, 0.72, 0.92), vec3(0.66, 0.84, 0.94), vec3(0.86, 0.91, 0.90), p.y / horizon, s);
		float nu = bruit(vec2(p.x * 0.04 + TIME * 0.05, p.y * 0.12)) * 0.7 + bruit(p * 0.15) * 0.3;
		if (nu > 0.68 - p.y / horizon * 0.1) c = vec3(0.97, 0.97, 0.96);
		else if (nu > 0.62 - p.y / horizon * 0.1) c = vec3(0.82, 0.88, 0.93);
	} else if (p.y < crete) {
		// Mer au loin, derrière la vague.
		float loin = (p.y - horizon) / max(crete - horizon, 1.0);
		c = bandes4(vec3(0.42, 0.68, 0.82), vec3(0.24, 0.55, 0.70), vec3(0.14, 0.44, 0.60), vec3(0.10, 0.38, 0.54), loin, s);
		if (bruit(vec2(p.x * 0.3 + TIME, p.y * 2.0)) > 0.86) c = vec3(0.60, 0.80, 0.90);   // petites vagues au loin
		// Embruns au-dessus de la crête qui casse.
		if (b.r > 0.35 && p.y > crete - 10.0 && hasard(p + floor(TIME * 12.0)) < b.r * 0.25 * (1.0 - (crete - p.y) / 10.0)) c = vec3(0.95, 0.97, 0.98);
	} else if (p.y < max(creux, crete + 1.0)) {
		// Mur de la vague : sombre au pied, turquoise translucide vers la crête.
		float f = (creux - p.y) / max(creux - crete, 1.0);
		c = bandes4(vec3(0.03, 0.18, 0.28), vec3(0.05, 0.33, 0.44), vec3(0.11, 0.52, 0.58), vec3(0.34, 0.76, 0.72), f * (0.75 + 0.25 * b.g), s);
		// Lignes d'eau qui remontent la face.
		if (bruit(vec2(p.x * 0.08, p.y * 0.5 + TIME * 3.0)) > 0.78) c = mix(c, vec3(0.40, 0.80, 0.78), 0.5);
		float dans = p.y - crete;
		if (dans < 1.0) c = vec3(0.80, 0.96, 0.92);                                     // liseré de crête
		if (tube > 1.0 && dans < levre) c = mix(vec3(0.42, 0.82, 0.78), vec3(0.86, 0.97, 0.94), step(s, 0.4));   // lèvre, lumière à travers
		if (tube > 1.0 && dans >= levre && dans < levre + tube) {                        // intérieur du tube
			float k = (dans - levre) / tube;
			c = mix(vec3(0.01, 0.08, 0.13), vec3(0.04, 0.20, 0.27), step(s, k * 0.8));
		}
		// Écume qui dévale la face sur une vague qui casse.
		float e = b.r * 1.3 - bruit(vec2(p.x * 0.12, p.y * 0.25 - TIME * 1.5));
		if (dans < 14.0 && e > 0.45) c = vec3(0.97, 0.98, 0.99);
	} else if (p.y < taille.y - 14.0) {
		// Eau devant la vague et mousse (whitewater).
		float pres = (p.y - creux) / max(taille.y - 14.0 - creux, 1.0);
		c = bandes4(vec3(0.07, 0.36, 0.46), vec3(0.11, 0.46, 0.54), vec3(0.18, 0.56, 0.60), vec3(0.30, 0.66, 0.66), pres, s);
		float e = a.a * 1.6 - pres * 1.2 - bruit(vec2(p.x * 0.1, p.y * 0.3 - TIME)) * 0.6;
		if (e > 0.35) c = vec3(0.97, 0.98, 0.99);
		else if (e > 0.2) c = vec3(0.78, 0.88, 0.91);
	} else {
		c = mix(vec3(0.82, 0.70, 0.50), vec3(0.93, 0.84, 0.64), step(s, 0.5));   // plage
	}
	COLOR = vec4(c, 1.0);
}

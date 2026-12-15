// Vue de face : nappe d'eau 3D en pixel art. Chaque rangée de sommets le long de la plage (z) lit le profil
// d'une tranche de vague à l'instant maintenant − (z + L/2) / v_déroulement : la cassure traverse l'écran.
// Profils : soit l'anneau de la simulation en direct, soit un cycle enregistré rejoué en boucle (cyclique).
// nappe 0 = face (sous la lèvre), 1 = dessous de la lèvre, 2 = dessus de l'eau. Hauteurs : 0 = niveau de la mer.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2DArray profils : filter_nearest;   // r = face, g = dessous de lèvre, b = dessus, a = écume (cellules)
uniform int nappe = 0;
uniform int couches = 320;
uniform int tete = 0;
uniform int remplies = 1;
uniform bool cyclique = false;
uniform float periode = 10.0;      // durée du cycle enregistré (mode cyclique)
uniform float cadence = 0.08;
uniform float maintenant = 0.0;
uniform float v_deroule = 4.0;
uniform float sens = 1.0;
uniform float longueur_m = 40.0;
uniform float cellule = 0.1;
uniform float nx = 480.0;
uniform float x_debut = 0.0;
uniform float y_mer = 40.0;
uniform float h_vague = 20.0;      // hauteur de la vague en cellules, pour les couleurs
uniform vec3 soleil = vec3(-0.5, 0.8, 0.35);

varying float v_ecume;
varying float v_surplomb;
varying float v_coupe;
varying float v_rel;
varying vec3 v_pos;

const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

vec4 profil_couche(int x, int couche) { return texelFetch(profils, ivec3(clamp(x, 0, int(nx) - 1), 0, couche), 0); }

// Profil à un instant quelconque : mélange des deux couches voisines (sinon la face fait des marches).
vec4 profil(int x, ivec2 c, float melange) { return mix(profil_couche(x, c.x), profil_couche(x, c.y), melange); }

float hauteur(vec4 p) {
	float sur = p.b - p.r;
	if (nappe == 0) return sur < 1.0 ? p.r - 0.6 : p.r;   // caché sous la surface quand il n'y a pas de lèvre
	if (nappe == 1) return sur < 1.0 ? p.r - 0.6 : p.g;
	return p.b;
}

float hasard(vec2 i) { return fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5); }

float bruit(vec2 p) {   // bruit de valeur, pour une écume en paquets
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1.0, 0.0)), f.x), mix(hasard(i + vec2(0.0, 1.0)), hasard(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float xg = mix(x_debut, nx - 2.0, UV.x);
	float z = (UV.y - 0.5) * longueur_m;
	float temps = maintenant - (sens * z + 0.5 * longueur_m) / v_deroule;
	ivec2 c;
	float melange;
	if (cyclique) {
		float q = fract(temps / periode) * float(couches);
		c = ivec2(int(q) % couches, (int(q) + 1) % couches);
		melange = fract(q);
	} else {
		float recul = clamp((maintenant - temps) / cadence, 0.0, float(remplies - 1));
		int ca = (tete - int(floor(recul)) + couches * 64) % couches;
		c = ivec2(ca, (ca - 1 + couches) % couches);
		melange = fract(recul);
	}
	int xi = int(xg);
	vec4 p = profil(xi, c, melange);
	float h = hauteur(p);
	// Pas de rideau d'eau fictif au bout d'une lèvre : seulement là où une lèvre commence ou finit.
	vec4 pa = profil(xi + 1, c, melange);
	vec4 pr = profil(xi - 1, c, melange);
	bool levre = (p.b - p.r > 1.0) != (pa.b - pa.r > 1.0) || (p.b - p.r > 1.0) != (pr.b - pr.r > 1.0);
	v_coupe = (nappe > 0 && levre && (abs(h - hauteur(pa)) > 3.0 || abs(h - hauteur(pr)) > 3.0)) ? 1.0 : 0.0;
	v_surplomb = p.b - p.r;
	v_ecume = p.a;
	v_rel = (h - y_mer) / h_vague;
	VERTEX = vec3(xg * cellule, (h - y_mer) * cellule, z);
	v_pos = VERTEX;
}

void fragment() {
	if (v_coupe > 0.99) discard;
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VIEW) < 0.0) n = -n;
	vec3 sol = normalize((VIEW_MATRIX * vec4(soleil, 0.0)).xyz);
	vec3 haut = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ivec2 f = ivec2(FRAGCOORD.xy);
	float s = (BAYER[(f.y & 3) * 4 + (f.x & 3)] + 0.5) / 16.0;

	// Palette en hauteur : pied de vague sombre, turquoise translucide vers la crête.
	float t = clamp(v_rel * 0.8 + 0.35, 0.0, 1.0) * 3.0;
	float k = floor(t) + step(s, fract(t));
	vec3 c = k < 1.0 ? vec3(0.03, 0.17, 0.27) : (k < 2.0 ? vec3(0.05, 0.32, 0.43) : (k < 3.0 ? vec3(0.12, 0.52, 0.58) : vec3(0.36, 0.77, 0.73)));
	float lum = clamp(dot(n, sol), 0.0, 1.0);
	c *= lum * 0.5 + 0.7 > 0.95 + s * 0.15 ? 1.12 : 0.92;
	float plat = clamp(dot(n, haut), 0.0, 1.0);
	float reflet = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0) * plat;   // eau à plat vue de loin : reflet du ciel
	if (s < reflet) c = vec3(0.55, 0.76, 0.90);
	if (nappe == 2 && plat < 0.45 && v_rel > 0.55) c = vec3(0.70, 0.93, 0.88);   // liseré clair de la lèvre
	if (nappe == 0 && v_surplomb > 1.0) c = mix(vec3(0.02, 0.11, 0.17), vec3(0.06, 0.24, 0.30), step(s, 0.3));   // tube
	if (nappe == 1) c = vec3(0.04, 0.22, 0.30);
	// Écume en paquets qui suit la mousse des profils.
	float paquets = bruit(v_pos.xz * 2.2 + vec2(0.0, TIME * 0.6)) * 0.6 + bruit(v_pos.xz * 6.0) * 0.4;
	float e = v_ecume * 1.4 - paquets;
	if (e > 0.35) c = vec3(0.97, 0.98, 0.99);
	else if (e > 0.2) c = vec3(0.74, 0.86, 0.90);
	// Scintillement du soleil sur l'eau à plat.
	float eclat = hasard(floor(v_pos.xz * 3.0) + floor(TIME * 6.0));
	if (plat > 0.9 && lum > 0.75 && eclat > 0.992) c = vec3(1.0);
	ALBEDO = c;
}

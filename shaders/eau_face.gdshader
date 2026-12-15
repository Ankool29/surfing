// Vue de face : nappe d'eau 3D. Chaque rangée de sommets le long de la plage (z) lit le profil d'une tranche
// de la simulation 2D, pris à l'instant t_ref − z / v_déroulement (vague qui déroule, caméra qui suit la cassure).
// nappe 0 = face (sous la lèvre), 1 = dessous de la lèvre, 2 = dessus de l'eau.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2DArray profils : filter_nearest;   // r = face, g = dessous de lèvre, b = dessus, a = écume (cellules)
uniform int nappe = 0;
uniform int couches = 320;
uniform int tete = 0;
uniform int remplies = 1;
uniform float cadence = 0.08;
uniform float maintenant = 0.0;
uniform float t_ref = 0.0;
uniform float v_deroule = 4.0;
uniform float sens = 1.0;
uniform float longueur_m = 40.0;
uniform float cellule = 0.1;
uniform float nx = 480.0;
uniform float x_debut = 0.0;
uniform vec3 soleil = vec3(-0.5, 0.8, 0.35);

varying float v_ecume;
varying float v_surplomb;
varying float v_coupe;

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

vec3 bandes(vec3 a, vec3 b, float t, float s) {
	float q = clamp(t, 0.0, 1.0) * 3.0;
	return mix(a, b, (floor(q) + step(s, fract(q))) / 3.0);
}

void vertex() {
	float xg = mix(x_debut, nx - 2.0, UV.x);
	float z = (UV.y - 0.5) * longueur_m;
	float temps = t_ref - sens * z / v_deroule;
	float recul = clamp((maintenant - temps) / cadence, 0.0, float(remplies - 1));
	int ca = (tete - int(floor(recul)) + couches * 64) % couches;
	ivec2 c = ivec2(ca, (ca - 1 + couches) % couches);
	float melange = fract(recul);
	int xi = int(xg);
	vec4 p = profil(xi, c, melange);
	float h = hauteur(p);
	// Pas de rideau d'eau fictif au bout d'une lèvre : on coupe les mailles où la surface saute.
	// Seulement là où une lèvre commence ou finit : une face raide normale garde ses mailles.
	vec4 pa = profil(xi + 1, c, melange);
	vec4 pr = profil(xi - 1, c, melange);
	bool levre = (p.b - p.r > 1.0) != (pa.b - pa.r > 1.0) || (p.b - p.r > 1.0) != (pr.b - pr.r > 1.0);
	v_coupe = (nappe > 0 && levre && (abs(h - hauteur(pa)) > 3.0 || abs(h - hauteur(pr)) > 3.0)) ? 1.0 : 0.0;
	v_surplomb = p.b - p.r;
	v_ecume = p.a;
	VERTEX = vec3(xg * cellule, h * cellule, z);
}

void fragment() {
	if (v_coupe > 0.99) discard;
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VIEW) < 0.0) n = -n;
	vec3 sol = normalize((VIEW_MATRIX * vec4(soleil, 0.0)).xyz);
	ivec2 f = ivec2(FRAGCOORD.xy);
	float s = (BAYER[(f.y & 3) * 4 + (f.x & 3)] + 0.5) / 16.0;
	float lum = clamp(dot(n, sol), 0.0, 1.0);
	float reflet = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.0);   // eau rasante : reflet du ciel
	vec3 c = bandes(vec3(0.04, 0.24, 0.33), vec3(0.22, 0.64, 0.70), lum, s);
	if (s < reflet * 0.5) c = mix(c, vec3(0.62, 0.82, 0.93), 0.6);
	if (nappe == 0 && v_surplomb > 1.0) c *= 0.45;   // intérieur du tube, à l'ombre de la lèvre
	if (nappe == 1) c *= 0.75;
	if (v_ecume > 0.45 && s < v_ecume * 1.6 - 0.5) c = v_ecume > 0.7 ? vec3(0.96, 0.97, 0.98) : vec3(0.80, 0.87, 0.90);
	ALBEDO = c;
}

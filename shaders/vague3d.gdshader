// Vague 3D (vue de face). Chaque rangée de la nappe est une coupe de data/vague3d.bin, choisie selon l'âge
// du déferlement à cet endroit de la crête : l'eau passe en surplomb, le tube est un vrai volume.
// Repère : x vers la plage (la vague est fixe, l'eau défile à la vitesse c), y haut, z le long de la crête.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/ciel.gdshaderinc"

uniform bool plan_eau = false;                         // mer au loin : même eau, sans la vague
uniform sampler2DArray formes : filter_nearest, repeat_disable;
uniform sampler2D eau : repeat_enable, filter_linear_mipmap;
uniform vec3 soleil;
uniform float temps;
uniform float H = 2.2;          // hauteur de la vague (m)
uniform float vie = 1.0;        // 0 : houle plate, 1 : pleine hauteur
uniform float reste = 1.0;       // écume restante, s'efface en fin de vague
uniform float creux = 1.0;      // 1 : tube, 0 : crête qui s'écroule
uniform sampler2D spot : filter_nearest, repeat_disable;   // par mètre de crête : heure de cassure, hauteur, creux, casse
uniform float spot_z0 = -100.0;
uniform float age_s = 0.0;      // secondes depuis le début de la cassure
uniform float tf = 0.7;         // temps de chute de la lèvre (s)
uniform float c_onde = 5.0;
uniform float z_vue = 0.0;      // centre du maillage le long de la crête
uniform float z_monde = 0.0;    // décalage cumulé, pour que l'eau ne saute pas d'une vague à l'autre
uniform float etendue = 90.0;
uniform int nu = 176;
uniform int na = 256;
uniform int nz = 300;
const vec2 BORDS = vec2(-76.0, 49.0);    // étendue d'une coupe en x, en H : data/vague3d.bin et ondule() compris
uniform vec2 ages = vec2(-7.0, 13.0);

// Sillage : derniers passages de la planche (z, abscisse de l'eau, âge en s, force), du plus récent au plus ancien.
uniform vec4 sillage[40];
uniform int n_sillage = 0;
uniform vec4 sillage_zones[5];  // cadre (min, max) de chaque paquet de huit segments : loin de tous, rien à calculer

// Vent du spot (m/s) : x vers la plage, y le long de la crête. clapot : 0 à 1. huile : eau lissée quand l'air est calme.
uniform vec2 vent = vec2(0.0);
uniform float clapot = 0.0;
uniform float huile = 0.0;
uniform vec4 ombre_vol = vec4(0.0); // point de l'eau sous le surfeur en l'air, et 1 s'il vole
uniform vec4 surfeur = vec4(0.0);   // milieu du corps, et 1 s'il faut le laisser voir à travers le rideau du tube

// Mode plage : les crêtes d'un spot vues du rivage, une par instance. Voir VuePlage.
uniform bool plage = false;
uniform sampler2D crete : filter_nearest, repeat_disable;   // x (m) de la crête selon la ligne et la phase
uniform sampler2D ligne : filter_nearest, repeat_disable;   // par ligne : phase et x de la cassure, hauteur, creux ; 2e rangée : 1 si elle casse
uniform vec2 phases = vec2(0.0, 60.0);                      // bornes de la table crete
uniform float omega = 0.5;
uniform float premiere = 0.0;                               // phase / 2π de la première crête suivie
uniform float serie[64];                                    // taille de chaque vague (Series)
uniform vec4 echelle = vec4(0.5, 0.5, 2.0, 600.0);          // resserrement x et z, relief, rivage (m)
uniform float brume = 260.0;
uniform float grain = 1.0;                                  // échelle des textures d'eau

varying float v_la;          // vue de la plage : 1 = vague entière, 0 = la nappe a pris le relais
varying vec3 v_pos;
varying vec3 v_n;
varying vec4 v_mat;             // écume, translucidité, ombre, abscisse de l'eau
varying float v_bout;           // 1 au bord de la lèvre
varying float v_haut;
varying float v_u;              // indice le long de la coupe

// Le spot à l'abscisse z (même calcul que VagueForme.spot_en).
vec4 spot_en(float z) {
	int n = textureSize(spot, 0).x;
	float x = clamp(z - spot_z0, 0.0, float(n) - 1.001);
	int i = int(x);
	return mix(texelFetch(spot, ivec2(i, 0), 0), texelFetch(spot, ivec2(i + 1, 0), 0), x - float(i));
}

float age_en(float z, vec4 s) {
	float a = (age_s - s.x) / tf;
	float g = textureLod(eau, vec2((z + z_monde) * 0.045, 0.37), 0.0).a - 0.5;   // cassure un peu irrégulière
	a += g * 1.6 * smoothstep(-3.0, 0.5, a);
	return mix(min(a, -3.5), a, s.w);
}

vec4 lire(int plan, int u, float a, float cr) {
	float q = clamp((a - ages.x) / (ages.y - ages.x), 0.0, 1.0) * float(na - 1);
	int i = min(int(q), na - 2);
	float f = q - float(i);
	vec4 p = mix(texelFetch(formes, ivec3(u, i, plan), 0), texelFetch(formes, ivec3(u, i + 1, plan), 0), f);
	// L'autre forme : glissante, ou grand tube si creux > 1. Une seule des deux est lue, pour ne pas ralentir les vagues creuses.
	int autre = cr > 1.0 ? plan + 4 : plan + 2;
	vec4 o = mix(texelFetch(formes, ivec3(u, i, autre), 0), texelFetch(formes, ivec3(u, i + 1, autre), 0), f);
	return mix(p, o, abs(cr - 1.0));
}

// Une vraie crête n'est pas une règle : bosses et creux le long de la vague (x : avance, y : hauteur, en H).
// Des sinus et non une texture, pour que le jeu puisse refaire le même calcul hors du shader.
vec2 ondule(float z) {
	float q = (z + z_monde) / H;
	return vec2(0.16 * sin(q * 0.47 + temps * 0.21 + 1.3) + 0.07 * sin(q * 1.31 - temps * 0.33),
		0.085 * sin(q * 0.62 + temps * 0.17) + 0.055 * sin(q * 1.43 - temps * 0.29 + 0.7) + 0.028 * sin(q * 3.10 + temps * 0.55 + 2.1))
		+ clapot * vec2(0.050 * sin(q * 4.3 - temps * 2.1), 0.045 * sin(q * 5.7 + temps * 2.6 + 0.9));
}

// p : ce que lire(0, …) donne pour ce point de la coupe.
vec3 position(vec4 p, float z, float a, vec4 s) {
	// L'épaule s'abaisse en s'éloignant de la cassure.
	float h = H * s.y * vie * mix(0.30, 1.0, exp(min(a + 1.5, 0.0) / 9.0));
	float l = H * s.y * mix(1.25, 1.0, vie);
	vec2 o = ondule(z) * mix(1.0, 0.55, smoothstep(-2.0, 1.0, a));   // plus calme là où ça casse
	return vec3(p.x * l + o.x * H * vie * smoothstep(0.0, 1.0, p.y), p.y * h * (1.0 + o.y), z);
}

// Tout ce qui ne dépend que de la ligne (z), calculé une fois pour tous les points de la coupe.
struct Rang {
	float x;                    // place de la crête à l'écran
	float a;
	float cr;
	float h;                    // taille à l'écran, 0 : la nappe prend le relais
	float haut;                 // facteur de hauteur
	float avance;
	float z;
	float present;
	float large;                // 1 : vague entière, 0 : la nappe a pris le relais côté large
};

Rang rang_plage(float z, float phi, float hasard) {
	float n = float(textureSize(ligne, 0).x);
	float q = clamp(z / echelle.y / 4.0 + 0.5 * (n - 1.0), 0.0, n - 1.001);
	int j = int(q);
	q -= float(j);
	float np = float(textureSize(crete, 0).y);
	float r = clamp((phi - phases.x) / (phases.y - phases.x) * (np - 1.0), 0.0, np - 1.001);
	int i = int(r);
	float x = mix(mix(texelFetch(crete, ivec2(j, i), 0).x, texelFetch(crete, ivec2(j + 1, i), 0).x, q),
		mix(texelFetch(crete, ivec2(j, i + 1), 0).x, texelFetch(crete, ivec2(j + 1, i + 1), 0).x, q), r - float(i));
	vec4 l = mix(texelFetch(ligne, ivec2(j, 0), 0), texelFetch(ligne, ivec2(j + 1, 0), 0), q);
	float b = x - l.y;                                         // mètres depuis la cassure
	Rang g;
	g.x = (x - echelle.w) * echelle.x;
	g.z = z;
	g.large = smoothstep(-82.0, -64.0, b);
	// Vers le sable, elle s'affaisse longuement au lieu de s'arrêter ; le reste s'efface par tramage.
	float sable = (1.0 - smoothstep(34.0, 100.0, b)) * smoothstep(echelle.w - 30.0, echelle.w - 105.0, x);
	g.present = g.large * sable;
	if (g.present < 0.14) return g;
	float casse = mix(texelFetch(ligne, ivec2(j, 1), 0).x, texelFetch(ligne, ivec2(j + 1, 1), 0).x, q);
	g.large = min(g.large, 0.30 + 0.70 * smoothstep(0.14, 0.42, sable));
	float a = (phi - l.x) / omega / tf;
	a += (textureLod(eau, vec2(z * 0.03 + hasard * 0.37, 0.37), 0.0).a - 0.5) * 1.6 * smoothstep(-3.0, 0.5, a);
	g.a = mix(min(a, -2.5), a, casse);                         // l'épaule reste entière là où rien ne casse
	g.cr = max(l.w, 0.0);
	float v = textureLod(eau, vec2((z / echelle.y + 2.0 * (n - 1.0)) * 0.0021 + hasard * 0.37, hasard * 0.219), 0.0).a - 0.5;
	g.h = l.z * echelle.z * (1.0 + 0.25 * v) * serie[int(mod(-hasard, 64.0) + 0.5) % 64] * mix(1.0, g.large, 0.5) * sable * mix(1.0, exp(-max(b - 14.0, 0.0) / 30.0), casse);
	vec2 o = ondule(z + hasard * 41.0) * mix(1.0, 0.55, smoothstep(-2.0, 1.0, g.a));
	g.avance = o.x;
	g.haut = mix(0.72, 1.0, exp(min(g.a + 1.5, 0.0) / 9.0)) * (1.0 + o.y);
	return g;
}

vec3 pose(vec4 p, Rang g) {
	return vec3(g.x + (p.x + g.avance * smoothstep(0.0, 1.0, p.y)) * g.h, p.y * g.h * g.haut - 0.10, g.z);
}

void vertex() {
	v_la = 1.0;
	if (plage) {
		int u = int(UV.x * float(nu - 1) + 0.5);
		float bord = UV.y * 2.0 - 1.0;       // les derniers rangs prolongent la vague au-delà du relevé
		float e = max(abs(bord) - 0.88, 0.0) / 0.12;
		float z = sign(bord) * (min(abs(bord) / 0.88, 1.0) + e * (0.3 + 0.7 * e)) * 0.5 * float(textureSize(ligne, 0).x - 1) * 4.0 * echelle.y;
		float n = premiere + float(INSTANCE_ID) - floor(omega * temps / TAU);
		float phi = omega * temps + TAU * n;
		Rang g = rang_plage(z, phi, n);
		// Hors de l'écran, ou relayée par la nappe : rien d'autre à calculer.
		vec4 ici = PROJECTION_MATRIX * VIEW_MATRIX * vec4(g.x, 0.0, z, 1.0);
		if (g.present < 0.14 || abs(ici.x) > max(ici.w, 0.0) * 1.05 + 22.0 * PROJECTION_MATRIX[0][0]) {
			VERTEX = vec3(g.x, -3.0, z);
			v_la = 0.0;
			v_pos = VERTEX;
			v_n = vec3(0.0, 1.0, 0.0);
			v_mat = vec4(0.0);
			v_bout = 0.0;
			v_haut = 0.0;
			v_u = 0.0;
		} else {
		float dz = 0.24 * H;
		Rang g1 = rang_plage(z + dz, phi, n);
		vec4 q0 = lire(0, u, g.a, g.cr);
		vec4 q1 = lire(1, u, g.a, g.cr);
		vec3 p = pose(q0, g);
		vec3 du = pose(lire(0, min(u + 2, nu - 1), g.a, g.cr), g) - pose(lire(0, max(u - 2, 0), g.a, g.cr), g);
		vec3 dv = g1.present < 0.14 ? vec3(0.0, 0.0, 1.0) : pose(lire(0, u, g1.a, g1.cr), g1) - p;
		vec3 nor = cross(du, dv);
		nor = length(nor) > 1e-7 ? normalize(nor) : vec3(0.0, 1.0, 0.0);
		float arc = q1.y * H;
		if (q1.z > 0.01) {
			vec2 m = vec2(z, arc - c_onde * temps * 0.55) * grain;
			float b = textureLod(eau, m * 0.11, 0.0).a + 0.6 * textureLod(eau, m * 0.31 + 0.4, 0.0).b - 0.75;
			p += nor * b * q1.z * 0.15 * H * g.present;
		}
		v_pos = p;
		v_n = nor;
		v_mat = vec4(q0.z, q0.w, q1.x, arc);
		v_la = g.large;
		v_bout = (u >= 80 && u < 128) ? (1.0 - abs(float(u) - 103.5) / 23.5) * smoothstep(0.02, 0.25, g.a) * smoothstep(0.2, 0.35, g.cr) : 0.0;
		v_haut = p.y / H;
		v_u = float(u);
		VERTEX = p;
		}
	} else if (plan_eau) {
		v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		v_n = vec3(0.0, 1.0, 0.0);
		v_mat = vec4(0.0, 0.0, 0.0, -v_pos.x);
		v_bout = 0.0;
		v_haut = 0.0;
		v_u = 0.0;
	} else {
		int u = int(UV.x * float(nu - 1) + 0.5);
		float w = UV.y * 2.0 - 1.0;
		float z = z_vue + sinh(w * 4.2) / sinh(4.2) * etendue;   // mailles serrées autour de la cassure
		// Rangée tout entière à gauche ou à droite de l'écran, marge comprise (rangée voisine, mousse) : rien d'autre à calculer.
		vec4 b0 = PROJECTION_MATRIX * VIEW_MATRIX * vec4(BORDS.x * H, 0.0, z, 1.0);
		vec4 b1 = PROJECTION_MATRIX * VIEW_MATRIX * vec4(BORDS.y * H, 0.0, z, 1.0);
		float marge = (0.4 * H + 2.0 * etendue * 4.2 * cosh(w * 4.2) / sinh(4.2) * 2.0 / float(nz)) * (PROJECTION_MATRIX[0][0] + 1.0);
		if ((b0.x > b0.w + marge && b1.x > b1.w + marge) || (b0.x < -b0.w - marge && b1.x < -b1.w - marge)) {
			VERTEX = vec3(0.0, 0.0, z);
			v_pos = VERTEX;
			v_n = vec3(0.0, 1.0, 0.0);
			v_mat = vec4(0.0);
			v_bout = 0.0;
			v_haut = 0.0;
			v_u = 0.0;
		} else {
		vec4 s = spot_en(z);
		float cr = creux * s.z;
		float a = age_en(z, s);
		vec4 q0 = lire(0, u, a, cr);
		vec3 p = position(q0, z, a, s);
		vec4 q1 = lire(1, u, a, cr);
		float dz = 0.12 * H;
		vec3 du = position(lire(0, min(u + 2, nu - 1), a, cr), z, a, s) - position(lire(0, max(u - 2, 0), a, cr), z, a, s);
		vec4 s1 = spot_en(z + dz);
		vec4 s0 = spot_en(z - dz);
		float a1 = age_en(z + dz, s1);
		float a0 = age_en(z - dz, s0);
		vec3 dv = position(lire(0, u, a1, creux * s1.z), z + dz, a1, s1) - position(lire(0, u, a0, creux * s0.z), z - dz, a0, s0);
		vec3 n = cross(du, dv);
		n = length(n) > 1e-7 ? normalize(n) : vec3(0.0, 1.0, 0.0);
		float arc = q1.y * H;
		// Mousse bosselée : la surface est réellement déplacée.
		vec2 m = vec2(z + z_monde, arc - c_onde * temps * 0.55);
		float b = textureLod(eau, m * 0.11, 0.0).a + 0.6 * textureLod(eau, m * 0.31 + 0.4, 0.0).b - 0.75;
		p += n * b * q1.z * reste * 0.34 * H * vie;
		// Clapotis fin sur l'arête, avant la cassure.
		float arete = smoothstep(0.72, 1.0, q0.y) * (1.0 - q1.z) * vie;
		p.y += (textureLod(eau, vec2((z + z_monde) * 0.16, arc * 0.05 + temps * 0.05), 0.0).a - 0.5) * 0.16 * H * arete;
		v_pos = p;
		v_n = n;
		v_mat = vec4(q0.z * reste, q0.w, q1.x * reste, arc);
		v_bout = (u >= 80 && u < 128) ? (1.0 - abs(float(u) - 103.5) / 23.5) * smoothstep(0.02, 0.25, a) * smoothstep(0.2, 0.35, cr) : 0.0;
		v_haut = p.y / H;
		v_u = float(u);
		VERTEX = p;
		}
	}
}

void fragment() {
	vec3 vers = v_pos - CAMERA_POSITION_WORLD;
	float dist = length(vers);
	vec3 V = -vers / dist;
	if (surfeur.w > 0.0 && v_u > 82.0) {   // la lèvre seulement, jamais la face
		// Eau tramée entre la caméra et lui, pleine à 1,5 m autour.
		vec3 cs = surfeur.xyz - CAMERA_POSITION_WORLD;
		float loin = length(cs);
		float ecart = length(cross(cs / loin, -V)) * loin;
		ivec2 q = ivec2(FRAGCOORD.xy) & ivec2(3);
		int b = ((q.x ^ q.y) & 1) * 8 + (q.y & 1) * 4 + (((q.x ^ q.y) >> 1) & 1) * 2 + ((q.y >> 1) & 1);
		if (dist < loin - 0.45 && (float(b) + 0.5) / 16.0 < 0.80 * surfeur.w * smoothstep(1.5, 0.8, ecart)) discard;
	}
	if (plage) {   // fondu par tramage entre la vraie vague et la nappe
		ivec2 q = ivec2(FRAGCOORD.xy) & ivec2(3);
		int b = ((q.x ^ q.y) & 1) * 8 + (q.y & 1) * 4 + (((q.x ^ q.y) >> 1) & 1) * 2 + ((q.y >> 1) & 1);
		if ((float(b) + 0.5) / 16.0 > smoothstep(0.30, 0.98, v_la)) discard;
	}
	vec2 m = vec2(v_pos.z + z_monde, v_mat.w - c_onde * temps) * grain;   // l'eau est aspirée vers la crête
	vec4 t1 = texture(eau, m * vec2(0.10, 0.055));
	vec4 t2 = texture(eau, m * vec2(0.27, 0.13) + vec2(0.31, temps * 0.02));
	vec4 t3 = texture(eau, m * vec2(0.055, 0.022) + vec2(0.6, 0.1));
	float ec = v_mat.x;

	// Bord de la lèvre déchiqueté.
	if (v_bout > 0.80 && t2.b * 0.6 + t1.b * 0.4 < (v_bout - 0.80) * 3.2) discard;

	// Écume : réseau de bulles qui se remplit quand la quantité augmente ; veines étirées sur l'eau aspirée.
	float reseau = t1.b * 0.55 + t2.b * 0.45;
	float dense = smoothstep(0.0, 0.16, reseau - (1.0 - ec) * 0.98);
	dense = max(dense, smoothstep(0.80, 0.95, ec));

	float trace = 0.0;
	if (!plan_eau) {
		float bulles = texture(eau, m * vec2(0.62, 0.34) + 0.2).b * 0.6 + texture(eau, m * vec2(1.7, 0.95)).b * 0.4;
		for (int i = 0; i + 1 < n_sillage; i++) {
			if (i % 8 == 0) {
				vec4 zone = sillage_zones[i / 8];
				if (any(lessThan(m, zone.xy)) || any(greaterThan(m, zone.zw))) {
					i += 7;
					continue;
				}
			}
			vec4 s0 = sillage[i];
			vec4 s1 = sillage[i + 1];
			vec2 ab = s1.xy - s0.xy;
			float k = clamp(dot(m - s0.xy, ab) / max(dot(ab, ab), 1e-5), 0.0, 1.0);
			float age = mix(s0.z, s1.z, k);
			float largeur = 0.07 + 0.24 * age;
			float d = length(m - s0.xy - ab * k) / largeur + (0.5 - bulles) * 0.9 * min(age * 2.0, 1.0);   // bords déchirés
			// Trait blanc sous la planche, puis deux filets d'écume qui s'écartent et une dentelle entre eux.
			float force = mix(s0.w, s1.w, k) * (1.0 - age / 2.6);
			float profil = mix(1.0 - d, max(0.62 * (1.0 - d), 1.0 - abs(d - 0.75) * 4.5), clamp(age * 2.5, 0.0, 1.0));
			trace = max(trace, force * profil * mix(1.35, 0.92, clamp(age * 1.2, 0.0, 1.0)));
		}
		dense = max(dense, smoothstep(0.0, 0.07, trace - (1.0 - bulles) * 1.25));
	}

	vec3 N = normalize(v_n);
	vec2 r = (t1.rg - 0.5) * 1.1 + (t2.rg - 0.5) * 0.8 + (t3.rg - 0.5) * 0.7;
	// Vent : facettes du clapot, qui courent avec lui ; eau d'huile quand il tombe.
	vec2 mv = (v_pos.zx + vec2(z_monde, 0.0)) * (plage ? 1.6 : 1.0) - vent.yx * temps * 0.10;
	vec4 k1 = texture(eau, mv * vec2(0.17, 0.42) + vec2(0.0, v_pos.y * 0.45));
	vec4 k2 = texture(eau, mv * vec2(0.45, 1.05) + vec2(0.4, v_pos.y * 1.10));
	r *= 1.0 - 0.75 * huile;
	r += ((k1.rg - 0.5) * 1.0 + (k2.rg - 0.5) * 1.3) * clapot;
	r *= mix(1.0, 0.35 + 0.35 * clapot, smoothstep(15.0, 90.0, dist));
	// Moutons : crêtes blanches éparses, au large et sur la face.
	float mouton = smoothstep(0.0, 0.16, texture(eau, mv * vec2(0.12, 0.27) + vec2(0.2, v_pos.y * 0.28)).a - mix(0.95, 0.64, clapot));
	dense = max(dense, smoothstep(0.0, 0.16, k2.b * 0.6 + t2.b * 0.4 - (1.0 - mouton * 0.62)));
	vec3 T = vec3(0.0, 0.0, 1.0);
	vec3 B = normalize(cross(T, N));
	N = normalize(N + (T * r.x + B * r.y) * mix(0.42, 0.95, dense));

	float ndv = clamp(dot(N, V), 0.0, 1.0);
	float fresnel = 0.03 + 0.97 * pow(1.0 - ndv, 4.0);
	vec3 R = reflect(-V, N);
	R.y = abs(R.y) + 0.02;
	vec3 reflet = ciel(normalize(R), soleil, eau, temps, 0.6);

	// Corps de l'eau : bleu nuit, vert d'eau quand il s'amincit, doré quand le soleil passe au travers.
	float mince = v_mat.y * smoothstep(0.05, 0.95, v_haut + (t3.a - 0.5) * 0.35);
	float contre = pow(clamp(dot(-V, soleil) * 0.5 + 0.5, 0.0, 1.0), 3.0);
	vec3 corps = mix(a_eau_fond, a_eau_mi, smoothstep(0.0, 0.50, mince));
	corps = mix(corps, a_eau_mince, smoothstep(0.35, 0.9, mince));
	corps += a_eau_soleil * contre * pow(mince, 2.2);
	// Filets d'eau étirés, aspirés vers la crête : ils dessinent le galbe de la face.
	// Leur écartement varie le long de la crête, et ils ondulent un peu.
	vec2 mf = m + vec2((texture(eau, m * vec2(0.031, 0.045)).a - 0.5) * 2.6, 0.0);
	float filet = texture(eau, mf * vec2(0.47, 0.036) + vec2(0.17, 0.0)).a * 0.5 + texture(eau, mf * vec2(0.19, 0.018)).a * 0.5;
	filet = mix(0.5, filet, 0.45 + 0.55 * smoothstep(0.35, 0.65, texture(eau, vec2(m.x * 0.017, 0.4)).a));
	float galbe = smoothstep(0.06, 0.45, v_haut) * smoothstep(-0.2, 0.5, 1.0 - abs(v_n.y));
	corps *= 1.0 + (filet - 0.5) * mix(0.4, 1.5, galbe) * (1.0 - 0.6 * clapot);
	corps *= 1.0 + (k1.a - 0.5) * 1.1 * clapot;
	corps += a_eau_filet * galbe * smoothstep(0.56, 0.72, filet);

	vec3 c = mix(corps, reflet, fresnel * 0.85 * (1.0 - 0.75 * v_mat.z));
	// Bas de la vague : le ciel s'y étire en longues traînées, et l'écume des vagues passées remonte avec l'eau.
	if (!plan_eau) {
		float bas = smoothstep(0.42, 0.02, v_haut) * (1.0 - v_mat.z) * (plage ? 0.5 : 1.0);
		vec2 mb = vec2(m.x + (t3.a - 0.5) * 3.0, m.y);
		float bande = texture(eau, mb * vec2(0.045, 0.30)).a * 0.65 + texture(eau, mb * vec2(0.11, 0.85) + 0.3).a * 0.35;
		c = mix(c, mix(a_bas, a_milieu, 0.65), smoothstep(0.52, 0.64, bande) * bas * 0.34);
		// Vue de la plage : le pied de la vague s'aplatit et prend peu à peu le reflet de l'eau devant elle.
		if (plage) {
			vec3 plat = reflect(-V, normalize(vec3(r.y * 0.25, 1.0, r.x * 0.25)));
			plat.y = abs(plat.y) + 0.015;
			c = mix(c, mix(a_eau_mi, ciel(plat, soleil, eau, temps, 0.5), 0.80), smoothstep(0.30, 0.04, v_haut + (bande - 0.5) * 0.5) * (1.0 - v_mat.z) * 0.9);
		}
		float veine = texture(eau, mb * vec2(0.075, 0.21) + 0.6).b * 0.55 + texture(eau, mb * vec2(0.30, 0.62)).b * 0.45;
		dense = max(dense, smoothstep(0.0, 0.10, veine - 0.77 + 0.10 * (t1.a - 0.5)) * bas * 0.85);
	}
	float eclat = pow(max(dot(normalize(R), soleil), 0.0), 220.0);
	c += a_eclat * eclat * 1.6 * (1.0 - v_mat.z);
	c *= 1.0 - 0.60 * v_mat.z;   // ombre dans le tube

	// Mousse : crème au soleil, mauve à l'ombre, lumière qui traverse les crêtes.
	float lum = clamp(dot(N, normalize(soleil + vec3(0.25, 0.55, 0.0))) * 0.62 + 0.38, 0.0, 1.0);
	lum *= 0.72 + 0.5 * t1.b;
	vec3 mousse = mix(a_mousse_ombre, a_mousse_mi, smoothstep(0.10, 0.50, lum));
	mousse = mix(mousse, a_mousse_jour, smoothstep(0.42, 0.85, lum));
	// Lèvre et crêtes d'écume minces : le soleil les traverse.
	mousse += a_mousse_contre * contre * smoothstep(0.35, 1.05, v_haut + (t2.b - 0.5) * 0.5) * (0.35 + 0.65 * v_mat.y);
	mousse *= 1.0 - 0.45 * v_mat.z;
	c = mix(c, mousse, dense * 0.96);

	if (ombre_vol.w > 0.0) {   // ombre du surfeur en l'air
		vec3 q = (v_pos - ombre_vol.xyz) * vec3(1.6, 1.0, 1.0);
		c *= 1.0 - 0.38 * smoothstep(0.72, 0.40, length(q));
	}

	// Brume dorée au loin.
	vec3 fond = ciel(normalize(vec3(vers.x, 0.0, vers.z)), soleil, eau, temps, 0.0);
	c = mix(c, fond * a_brume.rgb, 1.0 - exp(-pow(dist * a_brume.a / brume, 1.3)));
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));   // couleurs écrites en sRGB
}

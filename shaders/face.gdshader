// Vue de face en 3/4 : chaque colonne = une tranche de la vague le long de la plage, qui rejoue la
// simulation 2D avec un retard (déroulement). Lancer de rayon dans la tranche, du bord vers le large.
shader_type canvas_item;

uniform sampler2DArray historique : filter_nearest;   // r = masse, g = écume pondérée
uniform vec2 taille;
uniform vec2 grille;
uniform int couches = 96;
uniform int couche_recente = 0;
uniform float cadence = 0.0625;     // secondes entre deux couches
uniform float v_deroule = 5.0;      // m/s le long de la crête
uniform float sens = 1.0;
uniform float m_par_px = 0.043;
uniform float cellule = 0.1;
uniform float inclinaison = 0.21;   // radians, caméra qui regarde vers le bas
uniform float x_debut = 0.0;
uniform float y_mer;
uniform float hl;
uniform float pente;
uniform float xp;
uniform float xq;
uniform float pente_abs;
uniform float seuil_eau = 0.5;
uniform float pas_rayon = 1.5;
uniform int pas_max = 300;

const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

float fond(float x) { return max(y_mer - min(hl, min(pente * (xp - x), pente_abs * (xq - x))), 2.0); }

vec2 lire(int couche, vec2 g) {
	return texelFetch(historique, ivec3(clamp(ivec2(g), ivec2(0), ivec2(grille) - 1), couche), 0).rg;
}

float masse_lisse(int couche, vec2 g) {   // interpolation bilinéaire de la masse
	vec2 q = g - 0.5;
	vec2 f = fract(q);
	return mix(mix(lire(couche, q).r, lire(couche, q + vec2(1.0, 0.0)).r, f.x),
		mix(lire(couche, q + vec2(0.0, 1.0)).r, lire(couche, q + vec2(1.0, 1.0)).r, f.x), f.y);
}

vec3 bandes(vec3 a, vec3 b, float t, float s) {
	float q = clamp(t, 0.0, 1.0) * 3.0;
	return mix(a, b, (floor(q) + step(s, fract(q))) / 3.0);
}

void fragment() {
	ivec2 px = ivec2(floor(UV * taille));
	float s = (BAYER[(px.y & 3) * 4 + (px.x & 3)] + 0.5) / 16.0;
	// Retard de la tranche : 0 du côté déjà cassé, croissant vers l'épaule.
	float col = sens > 0.0 ? float(px.x) : taille.x - 1.0 - float(px.x);
	float retard = min(col * m_par_px / v_deroule, cadence * float(couches - 1));
	int couche = (couche_recente - int(retard / cadence) + couches * 4) % couches;

	float si = sin(inclinaison);
	float co = cos(inclinaison);
	float cpp = m_par_px / cellule;
	float v = (taille.y - float(px.y)) * cpp + y_mer * co - 6.0;   // bas de l'écran : la plage au premier plan
	vec3 c = bandes(vec3(0.30, 0.61, 0.90), vec3(0.66, 0.85, 0.94), float(px.y) / (taille.y * 0.45), s);
	float d = max(0.0, (v - grille.y * co) / si);
	float z = 0.0;
	for (int i = 0; i < pas_max; i++) {
		float x = xq + 2.0 - d;
		z = (v - d * si) / co;
		if (x < x_debut) {
			if (z < y_mer + 1.0) c = vec3(0.30, 0.62, 0.74);   // la mer au loin
			break;
		}
		if (z < fond(x)) {
			c = z > y_mer - 1.0 ? vec3(0.89, 0.77, 0.54) : vec3(0.55, 0.47, 0.32);
			break;
		}
		vec2 e = lire(couche, vec2(x, z));
		if (e.r > seuil_eau) {
			float dessus = 0.0;   // eau au-dessus du point touché : on voit sous la lèvre, dans le tube
			for (int k = 3; k <= 24; k += 3) dessus = max(dessus, lire(couche, vec2(x, z + float(k))).r);
			// Point de surface affiné (dichotomie entre le pas précédent et celui-ci), puis normale lissée.
			float da = d - pas_rayon;
			float db = d;
			for (int b = 0; b < 5; b++) {
				float dm = 0.5 * (da + db);
				if (masse_lisse(couche, vec2(xq + 2.0 - dm, (v - dm * si) / co)) > seuil_eau) db = dm; else da = dm;
			}
			x = xq + 2.0 - db;
			z = (v - db * si) / co;
			vec2 n = -vec2(masse_lisse(couche, vec2(x + 6.0, z)) - masse_lisse(couche, vec2(x - 6.0, z)),
				masse_lisse(couche, vec2(x, z + 6.0)) - masse_lisse(couche, vec2(x, z - 6.0)));
			n = length(n) > 1e-3 ? normalize(n) : vec2(0.0, 1.0);
			// Face raide tournée vers nous : turquoise (on voit dans l'eau) ; eau à plat : reflet du ciel.
			float raide = clamp((n.x - 0.35) * 2.0, 0.0, 1.0);
			c = bandes(vec3(0.42, 0.70, 0.82), vec3(0.10, 0.45, 0.52), raide, s);
			c = mix(c, vec3(0.45, 0.78, 0.80), clamp((z - y_mer - 8.0) / 20.0, 0.0, 0.6) * raide);   // lèvre fine et claire
			if (dessus > seuil_eau && z > y_mer - 3.0) c = vec3(0.06, 0.20, 0.27);   // intérieur du tube
			float ecume = e.g / max(e.r, 1e-3);
			if (ecume > 0.55 && s < ecume * 1.6 - 0.6) c = ecume > 0.75 ? vec3(0.96, 0.97, 0.98) : vec3(0.79, 0.86, 0.9);
			c = mix(c, vec3(0.62, 0.80, 0.90), clamp(d / 900.0, 0.0, 0.4));   // brume avec la distance
			break;
		}
		// Embruns : gouttes isolées, pas la fine couche partiellement remplie juste au-dessus de la surface.
		if (e.r > 0.06 && s < e.r * 1.5 && lire(couche, vec2(x, z - 2.0)).r < seuil_eau && lire(couche, vec2(x - 2.0, z)).r < seuil_eau) {
			c = vec3(0.92, 0.96, 0.98);
			break;
		}
		d += z > y_mer + 32.0 ? 4.0 : pas_rayon;   // pas plus long au-dessus des crêtes
	}
	COLOR = vec4(c, 1.0);
}

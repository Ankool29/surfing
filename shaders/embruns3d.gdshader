// Embruns : chaque goutte est un tir balistique calculé d'après l'heure (aucun état à garder).
// 60 % arrachés à la crête par le vent de terre, 40 % projetés là où la lèvre s'abat.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float temps;
uniform float H = 2.2;
uniform float vie = 1.0;
uniform float creux = 1.0;
uniform float casse = 1.0;
uniform float age_s = 0.0;
uniform float v_deroule = 4.0;
uniform float tf = 0.7;
varying float v_a;
varying float v_l;

float h(float n) { return fract(sin(n * 91.3458) * 47453.5453); }

void vertex() {
	float id = UV2.x;
	float duree = 0.8 + 0.9 * h(id + 0.1);
	float q = temps / duree + h(id + 0.2);
	float k = id + floor(q) * 17.13;
	float t = fract(q) * duree;
	float ne = age_s - t;                       // heure de naissance, depuis le début de la cassure
	bool crete = h(id + 0.3) < 0.6;
	float a = crete ? mix(-0.3, 3.5, h(k + 0.4)) : mix(0.9, 4.5, h(k + 0.4));
	float z = (ne - a * tf) * v_deroule;
	vec3 p0 = crete ? vec3(mix(-0.1, 0.5, h(k + 0.5)) * creux, 1.08, 0.0) * H : vec3(mix(0.9, 1.7, h(k + 0.5)), 0.25, 0.0) * H;
	p0.y *= vie;
	p0.y *= mix(1.0, 0.72, clamp((a - 1.5) / 3.0, 0.0, 1.0));
	vec3 vit = crete ? vec3(-3.2 * h(k + 0.6) - 0.6, 0.6 + 2.0 * h(k + 0.7), 1.2 * (h(k + 0.8) - 0.5))
		: vec3(3.0 * (h(k + 0.6) - 0.35), 1.2 + 3.4 * h(k + 0.7) * h(k + 0.75), 2.0 * (h(k + 0.8) - 0.5));
	vit *= sqrt(H / 2.2);
	vec3 p = p0 + vit * t - vec3(0.0, (crete ? 1.6 : 4.9) * t * t, 0.0);
	p.z += z;
	bool vu = ne > a * tf && casse > 0.5 && vie > 0.5 && p.y > 0.0 && (crete || creux > 0.3);
	float taille = H * mix(0.010, 0.030, h(k + 0.9)) * (vu ? 1.0 : 0.0);
	vec3 droite = INV_VIEW_MATRIX[0].xyz;
	vec3 haut = INV_VIEW_MATRIX[1].xyz;
	VERTEX = p + (droite * (UV.x - 0.5) + haut * (UV.y - 0.5)) * taille;
	v_a = 1.0 - t / duree;
	v_l = h(k + 0.95);
}

void fragment() {
	if (v_a < 0.15 + 0.5 * v_l) discard;
	ALBEDO = pow(mix(vec3(1.0, 0.70, 0.42), vec3(1.0, 0.92, 0.78), v_l), vec3(2.2));   // couleurs écrites en sRGB
}

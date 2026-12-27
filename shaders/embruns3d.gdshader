// Embruns : chaque goutte est un tir balistique calculé d'après l'heure (aucun état à garder).
// 60 % arrachés à la crête par le vent de terre, 40 % projetés là où la lèvre s'abat.
shader_type spatial;
#include "res://shaders/ambiance.gdshaderinc"
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float temps;
uniform float H = 2.2;
uniform float vie = 1.0;
uniform float creux = 1.0;
uniform sampler2D spot : filter_nearest, repeat_disable;
uniform float spot_z0 = -100.0;
uniform float z_vue = 0.0;
uniform vec2 vent = vec2(0.0);   // m/s : x vers la plage, y le long de la crête
uniform float age_s = 0.0;
uniform float tf = 0.7;
varying float v_a;
varying float v_l;

float h(float n) { return fract(sin(n * 91.3458) * 47453.5453); }

void vertex() {
	float id = UV2.x;
	float terre = clamp(-vent.x / 9.0, 0.0, 1.0);   // panache arraché vers le large
	float duree = (0.8 + 0.9 * h(id + 0.1)) * (1.0 + 0.9 * terre);
	float q = temps / duree + h(id + 0.2);
	float k = id + floor(q) * 17.13;
	float t = fract(q) * duree;
	float ne = age_s - t;                       // heure de naissance, depuis le début de la cassure
	// Gouttes en réserve pour le panache : rien à calculer quand il ne souffle pas.
	if (h(id + 0.77) >= mix(0.33, 1.0, terre)) {
		VERTEX = vec3(0.0);
	} else {
	bool crete = h(id + 0.3) < mix(0.6, 0.86, terre);
	// Place fixe le long de la crête, dans une fenêtre qui suit la caméra ; la goutte part si la vague y casse.
	const float LARGE = 44.0;
	float z = h(k + 0.4) * LARGE;
	z += LARGE * floor((z_vue - 10.0 - z) / LARGE + 0.5);
	vec4 s = texelFetch(spot, ivec2(clamp(int(z - spot_z0), 0, textureSize(spot, 0).x - 1), 0), 0);
	float a = (ne - s.x) / tf;
	float cr = creux * s.z;
	bool actif = crete ? (a > -0.3 - 1.6 * terre && a < 3.5) : (a > 0.9 && a < 4.5);
	float hl = H * s.y;
	vec3 p0 = crete ? vec3(mix(-0.1, 0.5, h(k + 0.5)) * cr, 1.08, 0.0) * hl : vec3(mix(0.9, 1.7, h(k + 0.5)), 0.25, 0.0) * hl;
	p0.y *= vie;
	p0.y *= mix(1.0, 0.72, clamp((a - 1.5) / 3.0, 0.0, 1.0));
	vec3 vit = crete ? vec3(-3.2 * h(k + 0.6) - 0.6, 0.6 + 2.0 * h(k + 0.7), 1.2 * (h(k + 0.8) - 0.5))
		: vec3(3.0 * (h(k + 0.6) - 0.35), 1.2 + 3.4 * h(k + 0.7) * h(k + 0.75), 2.0 * (h(k + 0.8) - 0.5));
	vit *= sqrt(H / 2.2);
	if (crete) vit += vec3(vent.x * (0.25 + 0.45 * h(k + 0.65)) , 1.7 * terre * h(k + 0.72), vent.y * 0.5);
	vec3 p = p0 + vit * t - vec3(0.0, (crete ? mix(1.6, 0.9, terre) : 4.9) * t * t, 0.0);
	p.z += z;
	bool vu = actif && s.w > 0.5 && vie > 0.5 && p.y > 0.0 && (crete || cr > 0.3);
	float taille = H * mix(0.010, mix(0.030, 0.022, terre), h(k + 0.9)) * (vu ? 1.0 : 0.0);
	vec3 droite = INV_VIEW_MATRIX[0].xyz;
	vec3 haut = INV_VIEW_MATRIX[1].xyz;
	VERTEX = p + (droite * (UV.x - 0.5) + haut * (UV.y - 0.5)) * taille;
	v_a = 1.0 - t / duree;
	v_l = h(k + 0.95);
	}
}

void fragment() {
	if (v_a < 0.15 + 0.5 * v_l) discard;
	ALBEDO = pow(mix(mix(a_mousse_mi, a_mousse_jour, 0.5), a_mousse_jour, v_l), vec3(2.2));   // couleurs écrites en sRGB
}

// Ouvrages de bois de la plage : ganivelles des Landes, poste de secours californien. COLOR : r bois ou peinture, g usure.
shader_type spatial;
#include "res://shaders/ambiance.gdshaderinc"
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 soleil;
varying vec3 v_n;
varying vec3 v_p;
void vertex() {
	v_n = NORMAL;
	v_p = VERTEX;
}
void fragment() {
	float lum = clamp(dot(normalize(v_n), normalize(soleil + vec3(0.0, 0.35, 0.0))) * 0.55 + 0.45, 0.0, 1.0);
	vec3 bois = mix(a_roche_ombre, a_roche_jour * vec3(1.05, 0.90, 0.74), lum * (0.65 + 0.5 * COLOR.g));
	vec3 peint = mix(mix(a_eau_fond, a_roche_ombre, 0.35), mix(a_eau_mi, a_corps_jour, 0.45), lum);
	peint *= 1.0 - 0.16 * step(0.80, fract(v_p.y * 3.2));         // planches
	ALBEDO = pow(COLOR.r > 0.75 ? mix(a_corps_ombre, a_corps_jour, lum) : (COLOR.r > 0.25 ? peint : bois), vec3(2.2));
}

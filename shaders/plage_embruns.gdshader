// Embruns vus de loin : gouttes tirées le long de la ligne de cassure, visibles quand une crête y passe.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/plage_champ.gdshaderinc"
uniform float grain = 0.3;
varying float v_a;
float h(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
void vertex() {
	float id = UV2.x;
	float terre = clamp(-vent.x / 9.0, 0.0, 1.0);
	float duree = 0.9 + 1.2 * h(id + 0.1) + terre;
	float q = temps / duree + h(id + 0.2);
	float k = id + floor(q) * 17.13;
	float t = fract(q) * duree;
	float z = h(k + 0.3) * float(textureSize(champ, 0).x - 1) * pas.y;
	float xb = rivage - 4.0 - lis(champ, vec2(rivage - 4.0, z)).z;          // place de la cassure sur cette ligne
	vec2 m = vec2(xb + mix(-14.0 * terre, 26.0, h(k + 0.4)), z);
	vec4 c = lis(champ, m);
	float psi = c.x - TAU * (temps - t) / periode;             // crête à l'heure où la goutte est partie
	psi -= floor(psi / TAU + 0.5) * TAU;
	bool vu = xb > 20.0 && xb < rivage - 30.0 && c.y > 0.5 && abs(psi) < 0.13 + 0.08 * terre;
	vec3 vit = vec3(vent.x * (0.3 + 0.5 * h(k + 0.6)) * serre, 1.2 + 2.6 * h(k + 0.7), vent.y * 0.4 + h(k + 0.8) - 0.5);
	vec3 p = vec3((m.x - rivage) * serre, c.y * relief * 0.95, (z - 0.5 * float(textureSize(champ, 0).x - 1) * pas.y) * serre_z);
	p += vit * t - vec3(0.0, mix(2.2, 1.0, terre) * t * t, 0.0);
	float taille = (vu && p.y > 0.0) ? grain : 0.0;
	taille = min(taille, length(p - CAMERA_POSITION_WORLD) * grain * 0.018);   // de près, une goutte reste une goutte
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) + INV_VIEW_MATRIX[1].xyz * (UV.y - 0.5)) * taille;
	v_a = 1.0 - t / duree;
}
void fragment() {
	if (v_a < 0.25) discard;
	ALBEDO = pow(vec3(1.0, 0.88, 0.72), vec3(2.2));
}

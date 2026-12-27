// Embruns vus de loin : gouttes tirées le long de la ligne de cassure, visibles quand une crête y passe.
shader_type spatial;
#include "res://shaders/ambiance.gdshaderinc"
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/plage_champ.gdshaderinc"
uniform float grain = 0.3;
uniform sampler2D crete : filter_nearest, repeat_disable;   // voir vague3d.gdshader, mode plage
uniform sampler2D ligne : filter_nearest, repeat_disable;
uniform vec2 phases = vec2(0.0, 60.0);
uniform float omega = 0.5;
varying float v_a;
float h(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
void vertex() {
	float id = UV2.x;
	float terre = clamp(-vent.x / 9.0, 0.0, 1.0);
	float duree = 0.9 + 1.2 * h(id + 0.1) + terre;
	float q = temps / duree + h(id + 0.2);
	float k = id + floor(q) * 17.13;
	float t = fract(q) * duree;
	// Une ligne au hasard, et la crête qui y passait le plus près de la cassure quand la goutte est partie.
	float n = float(textureSize(ligne, 0).x);
	float q0 = h(k + 0.3) * (n - 1.001);
	int j = int(q0);
	vec4 l = texelFetch(ligne, ivec2(j, 0), 0);
	float phi = omega * (temps - t);
	float crete_n = floor((l.x + 0.12 * TAU * h(k + 0.4) - phi) / TAU + 0.5);
	phi += TAU * crete_n;
	l.z *= taille_vague(crete_n);
	float np = float(textureSize(crete, 0).y);
	float r = clamp((phi - phases.x) / (phases.y - phases.x) * (np - 1.0), 0.0, np - 1.001);
	int i = int(r);
	float x = mix(texelFetch(crete, ivec2(j, i), 0).x, texelFetch(crete, ivec2(j, i + 1), 0).x, r - float(i));
	float b = x - l.y;
	vec2 m = vec2(x, q0 * pas.y);
	bool vu = b > -14.0 * terre && b < 26.0 && texelFetch(ligne, ivec2(j, 1), 0).x > 0.5 && x < rivage - 45.0 && l.z > 0.5;
	if (!vu) {
		VERTEX = vec3(0.0, -50.0, 0.0);
		v_a = 0.0;
	} else {
	float z = m.y;
	vec3 vit = vec3(vent.x * (0.3 + 0.5 * h(k + 0.6)) * serre, 1.2 + 2.6 * h(k + 0.7), vent.y * 0.4 + h(k + 0.8) - 0.5);
	vec3 p = vec3((m.x - rivage) * serre, l.z * relief * 0.95, (z - 0.5 * float(textureSize(champ, 0).x - 1) * pas.y) * serre_z);
	p += vit * t - vec3(0.0, mix(2.2, 1.0, terre) * t * t, 0.0);
	float taille = p.y > 0.0 ? grain : 0.0;
	taille = min(taille, length(p - CAMERA_POSITION_WORLD) * grain * 0.018);   // de près, une goutte reste une goutte
	VERTEX = p + (INV_VIEW_MATRIX[0].xyz * (UV.x - 0.5) + INV_VIEW_MATRIX[1].xyz * (UV.y - 0.5)) * taille;
	v_a = 1.0 - t / duree;
	}
}
void fragment() {
	if (v_a < 0.25) discard;
	ALBEDO = pow(a_mousse_jour, vec3(2.2));
}

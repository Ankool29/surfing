// Gerbe du rail : une nappe d'eau lancée par la planche, qui s'ouvre en éventail puis se déchire.
// Colonnes : instants de départ (0 = maintenant) ; rangées : de l'eau restée au pied à la plus rapide.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/ambiance.gdshaderinc"
uniform sampler2D eau : repeat_enable, filter_linear_mipmap;
uniform vec4 depart[32];     // point de départ, et force (0 à 1)
uniform vec4 elan[32];       // vitesse de l'eau la plus rapide, et âge (s)
uniform float tete = 0.0;    // instant du premier départ
varying vec4 v_q;            // force, rangée, âge, instant de départ

void vertex() {
	int i = int(UV.x * 31.0 + 0.5);
	float s = UV.y;
	float age = elan[i].w;
	vec3 p = depart[i].xyz + elan[i].xyz * s * age * (1.0 - 0.35 * age);
	p.y -= 4.9 * age * age * smoothstep(0.0, 0.3, s);
	v_q = vec4(depart[i].w, s, age, tete - age);
	VERTEX = p;
}

void fragment() {
	float s = v_q.y;
	vec2 m = vec2(v_q.w * 4.2, s * 0.42 - v_q.z * 0.35);              // stries dans le sens du jet
	float n = texture(eau, m).b * 0.5 + texture(eau, m * vec2(2.3, 2.6) + 0.37).b * 0.5;
	float doigts = texture(eau, vec2(v_q.w * 1.9, 0.2)).a;          // des langues plus longues que d'autres
	float plein = v_q.x * (1.38 - s * (0.75 + 1.1 * (1.0 - doigts))) - v_q.z * (1.35 + 1.6 * smoothstep(0.35, 0.0, s));   // le pied retombe le premier
	plein -= 1.2 * smoothstep(0.80, 1.0, s);                        // jamais de bord droit
	if (v_q.x < 0.02 || n > plein) discard;
	float lum = 0.30 + 0.55 * s + (n - 0.4) * 0.9 - 0.25 * v_q.z;
	vec3 c = lum > 0.70 ? a_mousse_jour : (lum > 0.46 ? a_mousse_mi : mix(a_mousse_ombre, a_eau_mince, 0.6));
	ALBEDO = pow(c, vec3(2.2));
}

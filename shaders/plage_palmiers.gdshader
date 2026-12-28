// Cocotiers de la plage : troncs penchés vers la mer, palmes découpées et balancées par le vent.
shader_type spatial;
#include "res://shaders/ambiance.gdshaderinc"
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D eau : repeat_enable, filter_linear_mipmap;
uniform float temps;
uniform vec2 vent = vec2(0.0);
uniform vec3 soleil;
varying vec3 v_n;
varying vec3 v_p;
void vertex() {
	// UV : le long, en travers (−1 à 1) ; COLOR : r palme ou tronc, g hasard, b hauteur dans l'arbre.
	float raf = textureLod(eau, VERTEX.zx * 0.011 - vent.yx * temps * 0.012, 0.0).a - 0.35;
	float pli = clamp(length(vent) / 12.0, 0.06, 1.0);
	float souple = COLOR.b * COLOR.b * 0.45 + COLOR.r * UV.x * UV.x * 1.5;
	VERTEX.xz += normalize(vent + vec2(0.001)) * souple * pli * (0.5 + 1.6 * raf);
	VERTEX.y -= COLOR.r * UV.x * UV.x * pli * (0.3 + 0.8 * raf) + COLOR.r * 0.10 * UV.x * sin(temps * 2.1 + COLOR.g * 40.0);
	v_n = NORMAL;
	v_p = VERTEX;
}
void fragment() {
	vec3 vert = a_roche_jour * vec3(0.55, 0.98, 0.40);
	vec3 sombre = a_roche_ombre * vec3(0.62, 1.12, 0.78);
	vec3 c;
	if (COLOR.r > 0.5) {
		float l = UV.x;
		float w = abs(UV.y);
		if (w > 0.10 && fract(l * 17.0 - w * 1.3 + COLOR.g * 5.0) > 0.70) discard;       // folioles
		if (w > sin(PI * clamp(l * 0.86 + 0.14, 0.0, 1.0)) * 0.95 + 0.06) discard;
		float lum = clamp(abs(dot(normalize(v_n), soleil)) * 0.7 + 0.25 + 0.25 * step(0.0, UV.y) - 0.1, 0.0, 1.0);
		c = mix(sombre, vert, smoothstep(0.25, 0.85, lum));
		c = mix(c, vert * 1.18 + a_sable_jour * 0.10, smoothstep(0.10, 0.04, w) * 0.7);
		c = mix(c, a_sable_jour * vec3(0.80, 0.62, 0.35), step(0.86, COLOR.g) * 0.75);         // quelques palmes sèches
	} else {
		float lum = clamp(dot(normalize(v_n), normalize(soleil + vec3(-0.4, 0.1, 0.0))) * 0.6 + 0.45, 0.0, 1.0);
		c = mix(a_roche_ombre * 0.95, a_roche_jour * vec3(0.95, 0.90, 0.82), lum);
		c *= 1.0 - 0.28 * step(0.62, fract(UV.x * 26.0));                                       // anneaux du tronc
		if (COLOR.b > 0.93) c = mix(c, vert, 0.35);
	}
	ALBEDO = pow(c, vec3(2.2));
}

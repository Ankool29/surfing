// Pins maritimes derrière la dune : tronc nu et roux, houppier en parasol fait de boules d'aiguilles tournées vers nous.
shader_type spatial;
#include "res://shaders/ambiance.gdshaderinc"
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D eau : repeat_enable, filter_linear_mipmap;
uniform float temps;
uniform vec2 vent = vec2(0.0);
uniform vec3 soleil;
varying vec3 v_n;
void vertex() {
	// COLOR : r boule d'aiguilles ou tronc, g hasard, b hauteur dans l'arbre ; UV2.x : rayon de la boule.
	float raf = textureLod(eau, VERTEX.zx * 0.011 - vent.yx * temps * 0.012, 0.0).a - 0.35;
	VERTEX.xz += normalize(vent + vec2(0.001)) * COLOR.b * COLOR.b * clamp(length(vent) / 12.0, 0.05, 1.0) * (0.25 + 0.9 * raf);
	v_n = NORMAL;
	if (COLOR.r > 0.5) {
		vec3 vers = normalize(vec3(CAMERA_POSITION_WORLD.x - VERTEX.x, 0.0, CAMERA_POSITION_WORLD.z - VERTEX.z));
		vec3 droite = vec3(vers.z, 0.0, -vers.x);
		VERTEX += (droite * UV.x + vec3(0.0, 0.62, 0.0) * UV.y) * UV2.x;
		v_n = vers;
	}
}
void fragment() {
	vec3 c;
	if (COLOR.r > 0.5) {
		float d = length(UV);
		float touffe = texture(eau, UV * 0.13 + COLOR.g * 7.0).a * 0.6 + texture(eau, UV * 0.37 + COLOR.g * 3.0).a * 0.4;
		if (d > 0.55 + touffe * 0.72) discard;
		vec3 vers = normalize(v_n);
		vec3 N = normalize(vec3(vers.z, 0.0, -vers.x) * UV.x + vec3(0.0, 1.0, 0.0) * UV.y + vers * sqrt(max(1.0 - d * d, 0.05)));
		float lum = clamp(dot(N, normalize(soleil + vec3(0.0, 0.45, 0.0))) * 0.55 + 0.38 + (touffe - 0.5) * 1.5, 0.0, 1.0);
		c = mix(a_roche_ombre * vec3(0.55, 1.02, 0.74), a_roche_jour * vec3(0.50, 0.80, 0.42), smoothstep(0.30, 0.85, lum));
	} else {
		float lum = clamp(dot(normalize(v_n), normalize(soleil + vec3(-0.4, 0.1, 0.0))) * 0.6 + 0.45, 0.0, 1.0);
		lum *= 0.7 + 0.6 * texture(eau, vec2(UV.y * 0.16, UV.x * 2.4 + COLOR.g)).a;
		c = mix(a_roche_ombre, a_roche_jour * vec3(1.05, 0.72, 0.54), lum);
	}
	ALBEDO = pow(c, vec3(2.2));
}

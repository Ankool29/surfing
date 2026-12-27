// Fond de la vue de face : ciel et disque du soleil, sur un grand cube centré sur la caméra.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/ciel.gdshaderinc"
uniform sampler2D eau : repeat_enable, filter_linear_mipmap;
uniform vec3 soleil;
uniform float temps;
varying vec3 dir;

void vertex() { dir = VERTEX; }

void fragment() {
	vec3 d = normalize(dir);
	vec3 c = ciel(d, soleil, eau, temps, 1.0);
	c = mix(c, a_disque.rgb, smoothstep(a_disque.a, a_disque.a + 0.00025, dot(d, soleil)));
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));   // couleurs écrites en sRGB
}

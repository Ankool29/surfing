// Herbes de la dune : couchées par le vent, agitées par les rafales.
shader_type spatial;
#include "res://shaders/ambiance.gdshaderinc"
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D eau : repeat_enable, filter_linear_mipmap;
uniform float temps;
uniform vec2 vent = vec2(0.0);
varying float v_h;
varying float v_t;
void vertex() {
	float h = UV.y;
	float force = length(vent);
	vec2 dir = force > 0.1 ? vent / force : vec2(0.0);
	float raf = textureLod(eau, VERTEX.zx * 0.02 - dir.yx * temps * 0.06, 0.0).a;
	float pli = clamp(force / 14.0, 0.0, 1.0) * (0.55 + 0.9 * raf) + 0.05 * sin(temps * 1.7 + UV2.x * 40.0);
	VERTEX.xz += dir * pli * h * h * UV2.y * 1.1 + vec2(sin(UV2.x * 71.0), cos(UV2.x * 57.0)) * 0.22 * h * h * UV2.y;
	VERTEX.y -= pli * pli * h * h * UV2.y * 0.45;
	v_h = h;
	v_t = UV2.x;
}
void fragment() {
	vec3 c = mix(a_roche_ombre, a_roche_jour * vec3(0.72, 0.85, 0.62), v_h);
	c = mix(c, a_sable_jour, smoothstep(0.55, 1.0, v_h) * (0.35 + 0.65 * fract(v_t * 13.7)));
	ALBEDO = pow(c, vec3(2.2));
}

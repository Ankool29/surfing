#include "res://shaders/ambiance.gdshaderinc"
// Ciel, partagé par le fond et les reflets de l'eau.
vec3 ciel(vec3 d, vec3 soleil, sampler2D bruit, float temps, float nuages) {
	float y = max(d.y, 0.0);
	vec3 c = mix(a_horizon, a_bas, smoothstep(0.0, 0.14, y));
	c = mix(c, a_milieu, smoothstep(0.10, 0.34, y));
	c = mix(c, a_zenith, smoothstep(0.28, 0.75, y));
	float s = max(dot(d, soleil), 0.0);
	c += a_halo * (pow(s, 10.0) + 0.9 * pow(s, 90.0));
	if (nuages > 0.0) {
		// Bancs de nuages étirés le long de l'horizon.
		vec2 p = vec2(atan(d.z, -d.x) * 0.42 + temps * 0.0006, log(y + 0.06) * 0.34);
		float n = textureLod(bruit, p * a_nuages.zw, 0.0).a * 0.62 + textureLod(bruit, p * a_nuages.zw * vec2(3.09, 2.87) + 0.3, 0.0).a * 0.38;
		// Dos à la mer, les deux bouts du ciel se fondent l'un dans l'autre : pas de couture.
		float dos = smoothstep(0.80, 1.0, abs(atan(d.z, -d.x)) / PI) * 0.5;
		if (dos > 0.0) {
			p.x -= sign(d.z) * TAU * 0.42;
			n = mix(n, textureLod(bruit, p * a_nuages.zw, 0.0).a * 0.62 + textureLod(bruit, p * a_nuages.zw * vec2(3.09, 2.87) + 0.3, 0.0).a * 0.38, dos);
		}
		float m = smoothstep(a_nuages.x, a_nuages.y, n) * smoothstep(0.01, 0.07, y);
		float bord = m * (1.0 - smoothstep(a_nuages.x + 0.06, a_nuages.y + 0.06, n));   // liseré éclairé par le soleil
		c = mix(c, a_nuage_ombre.rgb, m * a_nuage_ombre.a * nuages);
		c = mix(c, a_nuage_jour.rgb, bord * min(a_nuage_jour.a * (0.6 + pow(s, 3.0)), 1.0) * nuages);
	}
	return c;
}

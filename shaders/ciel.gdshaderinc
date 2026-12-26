// Ciel du couchant, partagé par le fond et les reflets de l'eau (palette de art/reference/style_ancrage.png).
vec3 ciel(vec3 d, vec3 soleil, sampler2D bruit, float temps, float nuages) {
	float y = max(d.y, 0.0);
	vec3 c = mix(vec3(0.99, 0.66, 0.30), vec3(0.89, 0.38, 0.23), smoothstep(0.0, 0.14, y));
	c = mix(c, vec3(0.56, 0.25, 0.33), smoothstep(0.10, 0.34, y));
	c = mix(c, vec3(0.25, 0.19, 0.37), smoothstep(0.28, 0.75, y));
	float s = max(dot(d, soleil), 0.0);
	c += vec3(1.0, 0.55, 0.18) * (0.55 * pow(s, 10.0) + 0.5 * pow(s, 90.0));
	if (nuages > 0.0) {
		// Bancs de nuages étirés le long de l'horizon.
		vec2 p = vec2(atan(d.z, -d.x) * 0.42 + temps * 0.0006, log(y + 0.06) * 0.34);
		float n = textureLod(bruit, p * vec2(0.55, 1.5), 0.0).a * 0.62 + textureLod(bruit, p * vec2(1.7, 4.3) + 0.3, 0.0).a * 0.38;
		float m = smoothstep(0.47, 0.60, n) * smoothstep(0.01, 0.07, y);
		float bord = m * (1.0 - smoothstep(0.53, 0.66, n));   // liseré éclairé par le soleil
		c = mix(c, vec3(0.36, 0.20, 0.36), m * 0.75 * nuages);
		c = mix(c, vec3(1.0, 0.64, 0.33), bord * (0.35 + 0.6 * pow(s, 3.0)) * nuages);
	}
	return c;
}

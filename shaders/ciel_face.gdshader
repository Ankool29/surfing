// Ciel de la vue de face : dégradé en bandes tramées, soleil, nuages en paquets (pixel art).
shader_type sky;

uniform vec3 soleil = vec3(-0.5, 0.8, 0.35);

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void sky() {
	float y = clamp(EYEDIR.y, 0.0, 1.0);
	float t = clamp(y * 4.0, 0.0, 1.0) * 3.0;
	float k = floor(t);
	vec3 c = k < 1.0 ? vec3(0.86, 0.90, 0.88) : (k < 2.0 ? vec3(0.66, 0.84, 0.94) : (k < 3.0 ? vec3(0.45, 0.72, 0.92) : vec3(0.32, 0.60, 0.88)));
	// Nuages : bruit projeté sur un plafond, seuillé en deux tons.
	vec2 p = EYEDIR.xz / max(EYEDIR.y, 0.05) * 1.5 + vec2(TIME * 0.01, 0.0);
	float nu = bruit(p) * 0.65 + bruit(p * 3.0) * 0.35;
	if (EYEDIR.y > 0.02 && nu > 0.66) c = vec3(0.97, 0.97, 0.96);
	else if (EYEDIR.y > 0.02 && nu > 0.60) c = vec3(0.82, 0.88, 0.93);
	float d = dot(normalize(EYEDIR), normalize(soleil));
	if (d > 0.9985) c = vec3(1.0, 0.98, 0.85);
	else if (d > 0.995) c = mix(c, vec3(1.0, 0.95, 0.75), 0.5);
	COLOR = c;
}

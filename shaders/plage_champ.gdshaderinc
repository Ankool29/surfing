// Les champs d'un spot vus de la plage (VuePlage) : même houle, même cassure que la vague surfée.
// Repère de l'écran : x vers la plage, resserré (serre) ; 0 au rivage ; z le long de la plage, 0 au milieu.
uniform sampler2D champ : filter_nearest, repeat_disable;   // phase, hauteur (m), mètres depuis la cassure, creux
uniform sampler2D fond : filter_nearest, repeat_disable;    // profondeur, terre (m), k au large, mètres depuis la ligne suivie par la vague 3D
uniform sampler2D eau : repeat_enable, filter_linear_mipmap;
uniform vec3 soleil;
uniform float temps;
uniform float periode = 12.0;
uniform float serre = 0.35;
uniform float serre_z = 0.5;
uniform float relief = 1.7;
uniform float rivage = 600.0;
uniform vec2 pas = vec2(2.0, 4.0);
uniform vec2 vent = vec2(0.0);      // m/s, x vers la plage
uniform float clapot = 0.0;
uniform float serie[64];            // taille de chaque vague dans l'ordre d'arrivée (Series) ; la crête n arrive au rang -n

float taille_vague(float n) {
	return serie[int(mod(-n, 64.0) + 0.5) % 64];
}

vec4 lis(sampler2D t, vec2 m) {     // bilinéaire à la main : la phase demande toute la précision
	vec2 n = vec2(textureSize(t, 0));
	vec2 p = clamp(vec2(m.y / pas.y, m.x / pas.x), vec2(0.0), n - 1.001);
	ivec2 i = ivec2(p);
	vec2 f = p - vec2(i);
	return mix(mix(texelFetch(t, i, 0), texelFetch(t, i + ivec2(1, 0), 0), f.x),
		mix(texelFetch(t, i + ivec2(0, 1), 0), texelFetch(t, i + ivec2(1, 1), 0), f.x), f.y);
}

vec2 metres(vec2 v) {               // écran (x, z) vers la grille du spot
	return vec2(v.x / serre + rivage, v.y / serre_z + 0.5 * float(textureSize(champ, 0).x - 1) * pas.y);
}

// Autour de la cassure, la vraie vague 3D (vague3d.gdshader, mode plage) remplace la nappe : 1 = nappe à plat.
float relais(float b) {
	return smoothstep(-66.0, -48.0, b) * (1.0 - smoothstep(44.0, 60.0, b));
}

// La vague au point m : hauteur (m), écart à la crête (m, > 0 devant), cassé (0 à 1), H local.
vec4 onde(vec2 m, out vec4 c, out vec4 f) {
	c = lis(champ, m);
	f = lis(fond, m);
	float phase = c.x + min(m.x, 0.0) * f.z;                    // au large de la grille, houle régulière
	float psi = phase - TAU * temps / periode;
	float n = floor(psi / TAU + 0.5);
	float prof = max(f.x, 0.05);
	float cel = min(sqrt(9.81 * (prof + c.y)), 1.56 * periode);
	float s = (psi - n * TAU) / TAU * cel * periode;
	// Vagues inégales, et crête jamais tout à fait régulière.
	float g = textureLod(eau, vec2(m.y * 0.0021 + n * 0.37, n * 0.219), 0.0).a - 0.5;
	float H = c.y * (1.0 + 0.25 * g) * taille_vague(n);
	s += (textureLod(eau, vec2(m.y * 0.011 + n * 0.13, 0.4 + n * 0.31), 0.0).a - 0.5) * 6.0;
	float raide = smoothstep(-75.0, 0.0, c.z);
	float casse = smoothstep(0.0, 7.0, c.z);
	float L = cel * periode;
	float w = s > 0.0 ? mix(0.17 * L, 1.3 * H + 1.5, raide) : mix(0.20 * L, 5.0 * H + 3.0, raide);
	float e = H * exp(-(s / w) * (s / w));
	return vec4(e * (1.0 - relais(f.w)), s, casse, H);
}

// Vue de face : fond (même formule que la simulation) et mer lointaine plate. mode 0 = fond, 1 = mer au loin.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform int mode = 0;
uniform float cellule = 0.1;
uniform float x0 = 0.0;          // bornes en cellules du plan (le long de la coupe)
uniform float x1 = 480.0;
uniform float longueur_m = 60.0;
uniform float y_mer;
uniform float hl;
uniform float pente;
uniform float xp;
uniform float xq;
uniform float pente_abs;
uniform vec3 soleil = vec3(-0.5, 0.8, 0.35);

const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

void vertex() {
	float x = mix(x0, x1, UV.x);
	float y = mode == 0 ? max(y_mer - min(hl, min(pente * (xp - x), pente_abs * (xq - x))), 2.0) : y_mer - 0.3;
	VERTEX = vec3(x * cellule, (y - y_mer) * cellule, (UV.y - 0.5) * longueur_m);   // 0 = niveau de la mer
}

void fragment() {
	ivec2 f = ivec2(FRAGCOORD.xy);
	float s = (BAYER[(f.y & 3) * 4 + (f.x & 3)] + 0.5) / 16.0;
	if (mode == 0) {
		vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		if (dot(n, VIEW) < 0.0) n = -n;
		float lum = clamp(dot(n, normalize((VIEW_MATRIX * vec4(soleil, 0.0)).xyz)), 0.0, 1.0);
		ALBEDO = mix(vec3(0.62, 0.52, 0.36), vec3(0.93, 0.83, 0.62), step(s, lum));
	} else {
		// Mer au loin : bandes horizontales tramées, plus claires vers l'horizon.
		float loin = clamp(-VERTEX.z / 300.0, 0.0, 1.0);
		ALBEDO = mix(vec3(0.08, 0.36, 0.48), vec3(0.45, 0.70, 0.84), step(s, loin));
	}
}

// Plage, dune et rochers. La lumière rase vient du soleil couchant, face à nous : bords dorés, ombres mauves.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/ciel.gdshaderinc"
#include "res://shaders/plage_champ.gdshaderinc"
uniform float tropique = 0.0;         // 1 : sable jusqu'aux cocotiers, végétation vive
uniform vec2 boite = vec2(-300.0, 60.0);
varying vec3 v_pos;
// Vrai spot : relief relevé, au-dessus de la mer du jour (Cote.relief). Il déborde largement de la grille des vagues.
uniform bool reel = false;
uniform sampler2D relief_reel : filter_nearest, repeat_disable;
uniform vec4 place_reel;             // rang et colonne du coin de la grille, points par mètre, mètres dont la terre est ramenée

float solide(vec2 m) {
	m.x += place_reel.w * smoothstep(rivage - 95.0, rivage, m.x);
	vec2 n = vec2(textureSize(relief_reel, 0));
	vec2 p = clamp(place_reel.yx + m.yx * place_reel.z, vec2(0.0), n - 1.001);
	ivec2 i = ivec2(p);
	vec2 f = p - vec2(i);
	float h = mix(mix(texelFetch(relief_reel, i, 0).r, texelFetch(relief_reel, i + ivec2(1, 0), 0).r, f.x),
		mix(texelFetch(relief_reel, i + ivec2(0, 1), 0).r, texelFetch(relief_reel, i + ivec2(1, 1), 0).r, f.x), f.y);
	return min(h, 4.0 + (h - 4.0) * 0.55);      // les hauteurs suivent l'échelle resserrée du paysage
}

// Dune sous nos pieds, creux et bosses, arrière-dune. Même calcul dans VuePlage._dune : tout changement va dans les deux.
float dune(vec2 v) {
	float n = textureLod(eau, v.yx * vec2(0.009, 0.012), 0.0).a - 0.5;
	float crete = mix(7.5, 14.0, smoothstep(0.35, 0.65, textureLod(eau, vec2(v.y * 0.0035 + 0.2, 0.71), 0.0).a));
	crete *= 1.0 - 0.62 * tropique;
	return 1.6 * smoothstep(-1.0, 30.0, v.x) - 0.6 * smoothstep(3.0, -12.0, v.x)
		+ smoothstep(27.0 + n * 7.0, 50.0 + n * 6.0, v.x) * crete
		+ smoothstep(24.0, 40.0, v.x) * (textureLod(eau, v.yx * 0.021, 0.0).a - 0.5) * 2.6
		- smoothstep(54.0, 78.0, v.x) * crete * 0.45
		+ (v.x > 80.0 ? smoothstep(80.0, 260.0, v.x) * (textureLod(eau, v.yx * 0.0031 + 0.4, 0.0).a - 0.42) * 46.0 : 0.0);
}

float haut(vec2 v, out float roc) {
	vec4 f = lis(fond, metres(v));
	if (reel) f.y = solide(metres(v));
	roc = 0.0;
	if (f.y < 0.02) return dune(v);      // pas de roche ici
	float n = textureLod(eau, v.yx * vec2(0.013, 0.021), 0.0).a + 0.5 * textureLod(eau, v.yx * vec2(0.047, 0.071) + 0.3, 0.0).a - 0.75;
	float cailloux = textureLod(eau, v.yx * vec2(0.035, 0.05) + 0.6, 0.0).b;
	// Falaise trapue, têtes de roche plus découpées ; rien ne déborde sur le sable.
	float r = f.y * (1.0 + mix(1.3, 0.55, smoothstep(2.0, 7.0, f.y)) * n * (reel ? 3.0 / max(f.y, 3.0) : 1.0)) + smoothstep(0.02, 0.4, f.y) * (cailloux - 0.4) * 1.1 - 0.5;
	float d = dune(v);
	r = mix(r, -5.0, smoothstep(-14.0, 2.0, v.x) * (1.0 - smoothstep(3.0, 8.0, f.y)));
	roc = step(d, r) * step(0.02, f.y);
	return max(d, r);
}

void vertex() {
	// Mailles serrées près de nous ; quelques rangées portent la terre et la côte jusqu'à l'horizon.
	float w = 1.0 - UV.y;
	float x = w < 0.15 ? mix(900.0, boite.y, pow(w / 0.15, 0.3)) : mix(boite.y, boite.x, pow((w - 0.15) / 0.85, 1.7));
	float c = UV.x * 2.0 - 1.0;
	vec2 v = vec2(x, sign(c) * (min(abs(c) / 0.9, 1.0) * 320.0 + smoothstep(0.9, 1.0, abs(c)) * 1500.0));
	float roc;
	float y = haut(v, roc);
	v_pos = vec3(v.x, y, v.y);
	VERTEX = v_pos;
}

void fragment() {
	vec2 v = v_pos.xz;
	float roc;
	float d = 0.35;
	float r0;
	float y0 = haut(v, r0);
	if (reel && v_pos.y > y0 + 0.5) r0 = 1.0;   // pied de falaise, entre deux mailles : de la roche, pas du sable
	if (v.x < -8.0 && r0 < 0.5) {        // sable sous la mer : jamais vu
		ALBEDO = a_sable_ombre;
	} else {
	vec3 N = normalize(vec3(y0 - haut(v + vec2(d, 0.0), roc), d, y0 - haut(v + vec2(0.0, d), roc)));
	vec3 vers = v_pos - CAMERA_POSITION_WORLD;
	vec4 t = texture(eau, v.yx * vec2(0.12, 0.16));
	vec4 t2 = texture(eau, v.yx * vec2(0.5, 0.7));
	N = normalize(N + vec3(t.g + t2.g - 1.0, 0.0, t.r + t2.r - 1.0) * 0.35);
	float lum = clamp(dot(N, normalize(soleil + vec3(0.0, 0.32, 0.0))), 0.0, 1.0);
	bool en_mer = r0 > 0.5;
	vec3 sable = mix(a_sable_ombre, a_sable_jour, smoothstep(0.05, 0.75, lum));
	// Sable sec : rides du vent, creux à l'ombre, traces de pas, laisse de mer, herbe rase derrière la crête.
	float dist = length(vers);
	float pres = exp(-dist / 24.0);
	float sec = smoothstep(14.0, 21.0, v.x);
	float phase = v.x * 8.0 + (t.a - 0.5) * 4.5 + sin(v.y * 0.5 + t.a * 3.0) * 1.1;
	sable = mix(sable, a_sable_ombre, (0.46 * smoothstep(0.25, 0.9, sin(phase)) * pres + 0.22 * smoothstep(0.47, 0.60, texture(eau, v.yx * vec2(0.031, 0.047) + 0.4).a)) * sec);
	sable = mix(sable, a_sable_jour * 1.06, 0.5 * smoothstep(0.6, 1.0, -sin(phase)) * pres * sec);
	for (int k = 0; k < 2; k++) {
		float x0 = (k == 0 ? 15.0 : 23.0) + (textureLod(eau, vec2(v.y * 0.008, 0.3 + float(k) * 0.37), 0.0).a - 0.5) * 9.0;
		float m = v.y / 0.62;
		float pied = length(vec2(v.x - x0 - (mod(floor(m), 2.0) - 0.5) * 0.42, (fract(m) - 0.5) * 0.62) / vec2(0.13, 0.25));
		sable = mix(sable, a_sable_ombre * 0.85, smoothstep(1.0, 0.75, pied) * 0.75 * smoothstep(45.0, 15.0, dist));
	}
	float laisse = smoothstep(1.3, 0.0, abs(v.x - 19.5 - (textureLod(eau, vec2(v.y * 0.017, 0.8), 0.0).a - 0.5) * 9.0));
	sable = mix(sable, a_roche_ombre, laisse * smoothstep(0.50, 0.62, t2.b * 0.6 + t.b * 0.4) * 0.8);
	float herbe = smoothstep(46.0, 62.0, v.x + (t.a - 0.5) * 34.0);
	if (herbe > 0.0) {   // herbe rase, buissons sombres, clairières de sable
		float large = texture(eau, v.yx * 0.011 + 0.2).a;
		vec3 lande = mix(a_roche_ombre, a_roche_jour * vec3(0.72, 0.88, 0.60), clamp(0.25 + 0.6 * lum + (t2.a - 0.5) * 0.7, 0.0, 1.0));
		lande = mix(lande, a_roche_ombre * vec3(0.9, 1.25, 0.95), smoothstep(0.54, 0.62, large * 0.6 + t.a * 0.4) * 0.7);
		if (tropique > 0.5) {          // liserons et arbustes, sable clair entre les touffes
			lande = mix(a_roche_ombre * vec3(0.62, 1.12, 0.78), a_roche_jour * vec3(0.55, 0.98, 0.40), clamp(0.15 + 0.7 * lum + (t2.a - 0.5) * 1.3, 0.0, 1.0));
			lande = mix(lande, a_roche_ombre * vec3(0.55, 0.95, 0.65), smoothstep(0.52, 0.60, large * 0.5 + t.a * 0.5) * 0.8);
		}
		sable = mix(sable, lande, herbe * 0.88 * (1.0 - 0.7 * smoothstep(0.46, 0.36, large)));
	}
	vec3 rocher = mix(a_roche_ombre, a_roche_jour, smoothstep(0.25, 0.95, lum));
	rocher = mix(rocher, a_roche_jour * vec3(0.55, 0.80, 0.55), smoothstep(0.55, 0.75, t.a) * smoothstep(3.5, 6.0, v_pos.y) * 0.8);
	if (tropique > 0.5) {              // les hauteurs sont couvertes d'arbres
		float feuilles = texture(eau, v.yx * 0.055 + vec2(0.0, v_pos.y * 0.05)).a * 0.6 + texture(eau, v.yx * 0.19 + v_pos.y * 0.11).a * 0.4;
		vec3 foret = mix(a_roche_ombre * vec3(0.55, 0.98, 0.68), a_roche_jour * vec3(0.55, 0.98, 0.40), smoothstep(0.40, 0.62, feuilles * 0.8 + lum * 0.22));
		rocher = mix(rocher, foret, smoothstep(2.6, 4.2, v_pos.y));
	}
	vec3 col = en_mer ? rocher : sable;
	// Sable mouillé : il renvoie le ciel. La lame monte et descend au rythme des vagues.
	float lame = 5.0 + 4.0 * sin(TAU * temps / periode + v.y * 0.02 + t.a * 3.0) + (textureLod(eau, vec2(v.y * 0.02, temps * 0.01), 0.0).a - 0.5) * 9.0;
	float mouille = smoothstep(17.0, 9.0, v.x) * (en_mer ? 0.0 : 1.0);
	vec3 R = reflect(normalize(vers), normalize(vec3(N.x * 0.15, 1.0, N.z * 0.15)));
	col = mix(col, ciel(R, soleil, eau, temps, 0.6) * a_brume.rgb, mouille * 0.72);
	float bord = smoothstep(1.6, 0.0, abs(v.x - lame)) + smoothstep(0.0, 0.2, t2.b * 0.5 + t.b * 0.5 - 0.52) * step(v.x, lame) * smoothstep(lame - 12.0, lame, v.x);
	col = mix(col, a_mousse_jour, en_mer ? 0.0 : clamp(bord, 0.0, 1.0) * 0.85);
	// Écume au pied des rochers.
	if (en_mer) col = mix(col, mix(a_mousse_mi, a_mousse_jour, 0.6), smoothstep(0.75 + 0.35 * sin(TAU * temps / periode + v.x * 0.1), 0.15, v_pos.y - t.a * 0.5) * smoothstep(0.42, 0.55, t.b));
	// Au loin, la même brume que sur la mer.
	vec3 horizon = ciel(normalize(vec3(vers.x, 0.0, vers.z)), soleil, eau, temps, 0.0);
	col = mix(col, horizon * a_brume.rgb, 0.85 * (1.0 - exp(-pow(dist * a_brume.a / 1100.0, 1.4))));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	}
}

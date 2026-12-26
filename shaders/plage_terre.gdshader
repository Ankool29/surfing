// Plage, dune et rochers. La lumière rase vient du soleil couchant, face à nous : bords dorés, ombres mauves.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/ciel.gdshaderinc"
#include "res://shaders/plage_champ.gdshaderinc"
uniform vec2 boite = vec2(-300.0, 60.0);
varying vec3 v_pos;

float dune(vec2 v) {
	float b = 1.6 * smoothstep(-1.0, 30.0, v.x) - 0.6 * smoothstep(3.0, -12.0, v.x);
	float n = textureLod(eau, v.yx * vec2(0.009, 0.012), 0.0).a - 0.5;
	// Dune sous nos pieds, avec un passage au milieu qui descend vers la plage (même calcul dans VuePlage._dune).
	float passage = smoothstep(2.0, 11.0, abs(v.y + 1.5));
	return b + smoothstep(27.0 + n * 7.0, 50.0, v.x) * mix(6.5, 13.6, passage);
}

float haut(vec2 v, out float roc) {
	vec4 f = lis(fond, metres(v));
	roc = f.w;
	float n = textureLod(eau, v.yx * vec2(0.013, 0.021), 0.0).a + 0.5 * textureLod(eau, v.yx * vec2(0.047, 0.071) + 0.3, 0.0).a - 0.75;
	float cailloux = textureLod(eau, v.yx * vec2(0.035, 0.05) + 0.6, 0.0).b;
	// Falaise trapue, têtes de roche plus découpées ; rien ne déborde sur le sable.
	float r = f.y * (1.0 + mix(1.3, 0.55, smoothstep(2.0, 7.0, f.y)) * n) + smoothstep(0.02, 0.4, f.y) * (cailloux - 0.4) * 1.1 - 0.5;
	float d = dune(v);
	r = mix(r, -5.0, smoothstep(-14.0, 2.0, v.x) * (1.0 - smoothstep(3.0, 8.0, f.y)));
	roc = step(d, r) * step(0.02, f.y);
	return max(d, r);
}

void vertex() {
	float x = mix(boite.y, boite.x, pow(1.0 - UV.y, 1.7));
	vec2 v = vec2(x, (UV.x - 0.5) * 640.0);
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
	haut(v, r0);
	vec3 N = normalize(vec3(haut(v - vec2(d, 0.0), roc) - haut(v + vec2(d, 0.0), roc), 2.0 * d, haut(v - vec2(0.0, d), roc) - haut(v + vec2(0.0, d), roc)));
	vec3 vers = v_pos - CAMERA_POSITION_WORLD;
	vec4 t = texture(eau, v.yx * vec2(0.12, 0.16));
	vec4 t2 = texture(eau, v.yx * vec2(0.5, 0.7));
	N = normalize(N + vec3(t.g + t2.g - 1.0, 0.0, t.r + t2.r - 1.0) * 0.35);
	float lum = clamp(dot(N, normalize(soleil + vec3(0.0, 0.32, 0.0))), 0.0, 1.0);
	bool en_mer = r0 > 0.5;
	vec3 sable = mix(vec3(0.36, 0.22, 0.34), vec3(0.93, 0.62, 0.42), smoothstep(0.05, 0.75, lum));
	vec3 rocher = mix(vec3(0.14, 0.10, 0.20), vec3(0.62, 0.36, 0.33), smoothstep(0.25, 0.95, lum));
	rocher = mix(rocher, vec3(0.20, 0.30, 0.24), smoothstep(0.55, 0.75, t.a) * smoothstep(3.5, 6.0, v_pos.y) * 0.8);
	vec3 col = en_mer ? rocher : sable;
	// Sable mouillé : il renvoie le ciel. La lame monte et descend au rythme des vagues.
	float lame = 5.0 + 4.0 * sin(TAU * temps / periode + v.y * 0.02 + t.a * 3.0) + (textureLod(eau, vec2(v.y * 0.02, temps * 0.01), 0.0).a - 0.5) * 9.0;
	float mouille = smoothstep(17.0, 9.0, v.x) * (en_mer ? 0.0 : 1.0);
	vec3 R = reflect(normalize(vers), normalize(vec3(N.x * 0.15, 1.0, N.z * 0.15)));
	col = mix(col, ciel(R, soleil, eau, temps, 0.6) * vec3(0.80, 0.68, 0.76), mouille * 0.72);
	float bord = smoothstep(1.6, 0.0, abs(v.x - lame)) + smoothstep(0.0, 0.2, t2.b * 0.5 + t.b * 0.5 - 0.52) * step(v.x, lame) * smoothstep(lame - 12.0, lame, v.x);
	col = mix(col, vec3(0.98, 0.84, 0.70), en_mer ? 0.0 : clamp(bord, 0.0, 1.0) * 0.85);
	// Écume au pied des rochers.
	if (en_mer) col = mix(col, vec3(0.90, 0.78, 0.74), smoothstep(0.75 + 0.35 * sin(TAU * temps / periode + v.x * 0.1), 0.15, v_pos.y - t.a * 0.5) * smoothstep(0.42, 0.55, t.b));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
}

// La mer vue de la plage : la nappe donne le relief, chaque pixel recalcule la vague pour un dessin net.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/ciel.gdshaderinc"
#include "res://shaders/plage_champ.gdshaderinc"
uniform int pays = 0;                // 1 (tropiques) : le récif se devine sous l'eau claire
uniform float x_large = -1000.0;
varying vec3 v_pos;

void vertex() {
	float u = 1.0 - UV.y;
	float c0 = UV.x * 2.0 - 1.0;      // les derniers rangs portent la mer jusqu'à l'horizon, des deux côtés
	vec2 v = vec2(mix(3.0, x_large, pow(u, 3.0)), sign(c0) * (min(abs(c0) / 0.95, 1.0) * mix(210.0, 1500.0, u * u) + smoothstep(0.95, 1.0, abs(c0)) * 1700.0));
	vec4 c, f;
	vec4 o = onde(metres(v), c, f);
	v_pos = vec3(v.x, o.x * relief * smoothstep(1.0, -6.0, v.x), v.y);
	VERTEX = v_pos;
}

void fragment() {
	vec2 v = v_pos.xz;
	vec2 m = metres(v);
	vec3 vers = v_pos - CAMERA_POSITION_WORLD;
	float dist = length(vers);
	vec3 V = -vers / dist;
	vec4 c, f, c1, f1;
	vec4 o = onde(m, c, f);
	float d = 0.6 + dist * 0.0022;
	float ex = 2.0 * (onde(m + vec2(d, 0.0), c1, f1).x - o.x);
	float ez = 2.0 * (onde(m + vec2(0.0, d * 2.0), c1, f1).x - o.x);
	vec3 N = vec3(-ex * relief / (2.0 * d), 1.0, -ez * relief / (4.0 * d));

	// Risées, clapot.
	vec2 q = vec2(m.y, m.x);
	vec2 der = vent.yx * temps * 0.12;
	vec4 t1 = texture(eau, (q - der) * vec2(0.030, 0.055) + vec2(0.0, temps * 0.010));
	vec4 t2 = texture(eau, (q - der * 1.4) * vec2(0.085, 0.16) + vec2(0.3, -temps * 0.014));
	float loin = smoothstep(120.0, 900.0, dist);
	vec2 r = ((t1.rg - 0.5) * 0.55 + (t2.rg - 0.5) * 0.45) * mix(0.55, 1.5, clapot) * mix(1.0, 0.45, loin);
	N = normalize(N + vec3(r.y, 0.0, r.x) * 0.55);

	float s = o.y;
	float H = o.w;
	float nappe = 1.0 - relais(f.w);
	float face = nappe * smoothstep(2.2 * H + 2.0, 0.2, s) * step(0.0, s) * smoothstep(-45.0, 0.0, c.z) * smoothstep(0.35, 1.0, H);   // face creuse, devant la crête ; une vaguelette n'en a pas
	float ndv = clamp(dot(N, V), 0.0, 1.0);
	float fresnel = 0.03 + 0.97 * pow(1.0 - ndv, 4.0);
	vec3 R = reflect(-V, N);
	R.y = abs(R.y) + 0.015;
	vec3 reflet = ciel(normalize(R), soleil, eau, temps, 0.5);
	// Corps de l'eau : bleu nuit au large, turquoise sur les hauts-fonds, vert lumineux dans la face mince.
	// Soleil rasant : la lumière glisse sur l'eau et n'éclaire presque plus le fond.
	float entre = mix(0.12, 1.0, smoothstep(0.08, 0.40, soleil.y));
	float bas = exp(-f.x * 0.55) * (1.0 - loin) * mix(0.35, 1.0, entre);
	vec3 corps = mix(a_eau_fond, a_eau_mi * 1.1, bas);
	// Au bord, le sable se voit à travers l'eau, avec les rides de lumière.
	float clair = 0.75 * entre * exp(-f.x * 1.1) * (1.0 - face) * smoothstep(110.0, 40.0, dist);
	corps = mix(corps, a_sable_jour * mix(vec3(1.0), a_eau_mince, 0.55) * (0.80 + 0.5 * smoothstep(0.50, 0.62, t2.a)), clair);
	if (pays == 1) {
		float corail = texture(eau, m.yx * vec2(0.010, 0.017) + 0.37).a * 0.65 + texture(eau, m.yx * vec2(0.045, 0.07)).a * 0.35;
		float tache = smoothstep(0.50, 0.56, corail) * exp(-f.x * 0.22) * smoothstep(0.25, 0.9, f.x) * (1.0 - face) * smoothstep(420.0, 120.0, dist);
		corps = mix(corps, mix(a_roche_ombre * vec3(0.75, 1.0, 0.85), a_eau_mi, 0.45), tache * 0.75 * entre);
		corps = mix(corps, a_eau_mince * vec3(0.92, 1.0, 1.0), 0.45 * entre * exp(-f.x * 0.30) * (1.0 - face) * (1.0 - tache) * smoothstep(500.0, 60.0, dist));
	}
	float mince = face * smoothstep(0.35, 1.0, o.x / max(H, 0.1));
	corps = mix(corps, a_eau_fond * 0.9, face * 0.8);
	corps = mix(corps, a_eau_mince, mince * 0.85);
	// Filets d'eau aspirés vers la crête : ils dessinent le galbe, comme dans la vague surfée.
	float haut = o.x / max(H, 0.1);
	float filet = texture(eau, vec2(m.y * 0.085 + 0.2, haut * 0.10 - temps * 0.05)).a * 0.6 + texture(eau, vec2(m.y * 0.23, haut * 0.16 - temps * 0.08)).a * 0.4;
	corps *= 1.0 + (filet - 0.5) * 1.9 * face * (1.0 - 0.5 * clapot);
	corps += a_eau_filet * face * smoothstep(0.54, 0.70, filet) * smoothstep(0.15, 0.6, haut);
	vec3 col = mix(corps, reflet, fresnel * mix(0.85, 0.35, face) * (1.0 - 0.30 * clair));
	// Chemin de lumière sous le soleil.
	float az = dot(normalize(vers.xz), normalize(soleil.xz));
	float eclat = pow(max(dot(normalize(R), soleil), 0.0), 60.0);
	float route = smoothstep(0.985, 1.0, az);
	col += a_eclat * 0.9 * (eclat * 0.9 + route * smoothstep(0.52, 0.70, t2.a * 0.5 + t1.a * 0.5 + route * 0.06) * 0.55) * (1.0 - face) * (1.0 - smoothstep(0.08, 0.30, abs(ex) * relief / (2.0 * d)));

	// Mousse : la lèvre et le rouleau, puis la dentelle laissée derrière, que la vague suivante efface.
	float reseau = t1.b * 0.4 + t2.b * 0.6;
	float cass = o.z;
	float ouverte = smoothstep(26.0, 0.0, c.z);
	float rouleau = nappe * cass * smoothstep(-(4.0 * H + 5.0), -1.0, s) * smoothstep(1.5 * H + 2.0, 0.6 * H, s);
	float derriere = s < 0.0 ? exp(s / 26.0) : 0.0;
	float avant = s > 0.0 ? 0.30 * exp(-(7.0 * 14.0 - s) / 40.0) : 0.0;
	float ec = max(rouleau * 1.15, cass * max(derriere * 0.78, avant) * smoothstep(0.0, 25.0, c.z + 8.0));
	ec *= smoothstep(0.10, 0.55, c.y);                          // les rouleaux usés ne blanchissent plus l'eau
	float dense = smoothstep(0.0, 0.18, reseau - (1.0 - ec) * 0.98);
	// Tube : ombre sous la lèvre juste après la cassure, liseré clair sur la crête qui va casser.
	float tube = nappe * ouverte * cass * smoothstep(0.35, 1.0, c.w) * smoothstep(0.3 * H, 0.8 * H, s) * smoothstep(2.0 * H + 1.5, 1.0 * H, s);
	dense *= 1.0 - 0.85 * tube;
	col = mix(col, a_eau_fond * 0.5, tube * 0.85);
	float lisere = nappe * smoothstep(-20.0, 0.0, c.z) * (1.0 - cass) * smoothstep(1.2, 0.0, abs(s + 0.3)) * smoothstep(320.0, 150.0, dist);
	dense = max(dense, lisere * 0.8);
	// Dentelle laissée par les vagues passées : de longs filets qui dérivent vers le sable.
	vec2 md = vec2(q.x + (t1.a - 0.5) * 9.0, q.y - temps * 0.35);
	float lacet = texture(eau, md * vec2(0.034, 0.050)).b * 0.6 + texture(eau, md * vec2(0.11, 0.15) + 0.3).b * 0.4;
	float ou = smoothstep(0.42, 0.62, texture(eau, md * vec2(0.006, 0.011) + 0.15).a) * smoothstep(-130.0, -60.0, v.x / serre) * (1.0 - face);
	dense = max(dense, smoothstep(0.0, 0.10, lacet - 0.84 + 0.34 * ou) * 0.9 * step(0.01, ou));
	// Moutons du vent de mer.
	float mouton = smoothstep(0.0, 0.14, textureLod(eau, (q - der) * vec2(0.034, 0.10), 0.0).a - mix(1.0, 0.57, clapot));
	dense = max(dense, smoothstep(0.0, 0.16, reseau - (1.0 - mouton * 0.70)));

	float lum = clamp(dot(N, normalize(soleil + vec3(0.35, 0.75, 0.0))) * 0.7 + 0.30, 0.0, 1.0) * (0.72 + 0.5 * t2.b);
	lum *= mix(1.0, 0.60, smoothstep(0.0, 1.2 * H + 1.0, s) * cass);        // le devant du rouleau est à l'ombre
	vec3 mousse = mix(a_mousse_ombre, a_mousse_mi, smoothstep(0.10, 0.45, lum));
	mousse = mix(mousse, a_mousse_jour, smoothstep(0.42, 0.75, lum));
	col = mix(col, mousse, dense * 0.96);

	vec3 horizon = ciel(normalize(vec3(vers.x, 0.0, vers.z)), soleil, eau, temps, 0.0);
	col = mix(col, horizon * a_brume.rgb, 0.85 * (1.0 - exp(-pow(dist * a_brume.a / 1100.0, 1.4))));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
}

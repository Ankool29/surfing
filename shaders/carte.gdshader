// Carte d'une région : mer, houle du jour qui avance et s'efface dans les abris, côte et relief. Un texel = un pixel.
shader_type canvas_item;
#include "ambiance.gdshaderinc"
uniform sampler2D cote : filter_nearest;      // rouge : distance à la côte, vert : lumière, bleu : altitude (tools/generer_carte.py)
uniform sampler2D bruit : filter_nearest;
uniform float direction = 0.0;                // d'où vient la houle, radians au nord de l'ouest
uniform float creux = 1.0;                    // force des crêtes, selon la hauteur de la houle
uniform float direction2 = 0.0;               // seconde houle du jour, quand il y en a une
uniform float creux2 = 0.0;
uniform float lande = 1.0;                    // 1 : les hauteurs brunissent (Bretagne), 0 : vertes jusqu'en haut
uniform float ombre_est = 1.0;                // 1 : l'est est hors de la région
uniform float temps = 0.0;
const float ONDE = 11.0;                      // pixels entre deux crêtes

float loin(ivec2 p) {
	return (texelFetch(cote, clamp(p, ivec2(0), textureSize(cote, 0) - 1), 0).r - 0.5) * 64.0;
}

// Une terre du côté d'où vient la houle l'arrête en partie.
float abri_en(ivec2 p, vec2 u) {
	float a = 1.0;
	for (int k = 1; k <= 24; k++)
		a *= loin(p - ivec2(round(u * float(k) * 6.0))) < 0.0 ? 0.55 : 1.0;
	return a;
}

void cretes(inout vec3 c, ivec2 p, vec2 u, float force, float n, float vitesse) {
	float rang = (dot(vec2(p), u) + n * 2.2 - temps * vitesse) / ONDE;
	float q = float(p.y) * u.x - float(p.x) * u.y;
	float bout = smoothstep(-0.1, 0.75, sin(q * 0.055 + floor(rang) * 2.4 + n * 0.8)) * force;
	c = mix(c, a_bas * 0.45 + a_eau_mince * 0.55, smoothstep(0.80, 0.98, sin(rang * TAU)) * bout * 0.55);
	c *= 1.0 - 0.13 * smoothstep(0.6, 0.95, sin(rang * TAU - 1.1)) * bout;
}

void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy);
	vec2 u = vec2(cos(direction), sin(direction));
	vec3 carte = texelFetch(cote, p, 0).rgb;
	vec3 n = (texelFetch(bruit, p, 0).rgb - 0.5) * 8.0;
	float d = loin(p);
	float abri = abri_en(p, u);
	float abri2 = 0.0;
	vec2 u2 = vec2(cos(direction2), sin(direction2));
	if (creux2 > 0.0) abri2 = abri_en(p, u2);
	vec3 c;
	if (d > 0.0) {
		c = mix(a_eau_fond, a_eau_mi, clamp(0.15 + exp(-(d + n.y * 1.5) / 9.0) + n.z * 0.05, 0.0, 1.0));
		c = mix(c, a_eau_mince, smoothstep(0.55, 1.0, exp(-d / 3.2)) * 0.75);
		cretes(c, p, u, abri * smoothstep(3.0, 16.0, d) * creux, n.z, 2.5);
		if (creux2 > 0.0) {                    // chaque côte montre la houle qui l'atteint
			cretes(c, p, u2, abri2 * (1.0 - 0.8 * abri) * smoothstep(3.0, 16.0, d) * creux2, n.z, 2.5);
			abri = max(abri, abri2);
		}
		// Écume contre la côte exposée : elle va et vient.
		float souffle = 0.35 * sin(temps * 1.3 + n.y * 2.0);
		if (d < 1.5 && n.x > -0.6)
			c = mix(c, a_mousse_jour, 0.35 + 0.65 * abri);
		else if (d < 3.3 && n.x > 0.45 - souffle)
			c = mix(c, a_mousse_mi, abri * 0.7);
	} else {
		float lum = carte.g;
		float alt = carte.b * 400.0;
		vec3 vert = a_roche_jour * vec3(0.80, 1.06, 0.62);
		vec3 ombre = a_roche_ombre * vec3(0.95, 1.25, 1.05);
		c = mix(ombre, vert, clamp(lum * 1.15 + n.x * 0.05, 0.0, 1.0));
		c = mix(c, vert * 1.12 + a_sable_jour * 0.06, smoothstep(0.4, 1.4, n.x) * 0.45);
		c = mix(c, ombre * 1.15, smoothstep(0.7, 1.6, n.y) * 0.55);
		c = mix(c, mix(a_roche_ombre * 1.2, a_roche_jour * vec3(1.05, 0.82, 0.72), clamp(lum * 1.2, 0.0, 1.0)), smoothstep(150.0, 300.0, alt) * 0.8 * lande);
		if (d > -1.5)
			c = n.x > -0.2 ? (abri > 0.3 ? mix(c, a_sable_jour, 0.9) : c) : mix(c, a_roche_ombre * 1.1, 0.8);
		// Au bord droit, la Bretagne hors du Finistère reste dans l'ombre.
		c = mix(c, a_roche_ombre * vec3(1.0, 1.15, 1.2) * (0.75 + 0.5 * dot(c, vec3(1.0 / 3.0))), smoothstep(425.0, 505.0, float(p.x) + n.z * 7.0) * 0.72 * ombre_est);
	}
	COLOR = vec4(c * (1.0 - 0.13 * smoothstep(0.75, 1.1, n.z)), 1.0);
}

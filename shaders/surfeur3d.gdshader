// Corps et planche du surfeur. Les couleurs dépendent de la position de repos (CUSTOM0), donc elles suivent la peau.
// Trois tons francs par matière (ombre teintée, clair, lumière), plus un liseré du côté du soleil.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 soleil = vec3(-0.93, 0.17, -0.33);
uniform float ombre = 0.0;       // 1 dans le tube
uniform bool planche = false;
uniform int tenue = 0;           // 0 short, 1 combinaison
uniform int decor = 0;           // décor de la planche
uniform vec3 lumiere = vec3(1.0, 0.86, 0.66);
uniform vec3 obscur = vec3(0.50, 0.42, 0.62);
uniform vec3 lisere = vec3(1.0, 0.60, 0.26);
varying vec3 v_n;
varying vec3 v_p;
varying vec4 v_r;

void vertex() {
	v_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_r = CUSTOM0;
}

vec3 couleur_planche(vec3 r) {
	float q = (r.z + 1.02) / 1.85;              // 0 nez, 1 arrière
	vec3 blanc = vec3(0.98, 0.94, 0.84);
	if (r.y < -0.012 && q > 0.78) return vec3(0.16, 0.18, 0.28);                   // dérives
	if (abs(r.x) < 0.006) return vec3(0.55, 0.42, 0.34);                            // latte
	bool dessus = v_n.y > 0.0;
	if (dessus && q > 0.80 && q < 0.96 && abs(r.x) < 0.13) return vec3(0.20, 0.20, 0.30);   // tampon du pied arrière
	if (decor == 0) return abs(q - 0.30) < 0.035 ? vec3(0.87, 0.36, 0.23) : (abs(q - 0.40) < 0.02 ? vec3(0.17, 0.42, 0.43) : blanc);
	if (decor == 1) return q < 0.34 + 0.9 * abs(r.x) ? vec3(0.18, 0.47, 0.50) : blanc;                // nez en pointe
	if (decor == 2) return abs(r.x) > 0.135 ? vec3(0.97, 0.75, 0.30) : (abs(r.x) > 0.115 ? vec3(0.80, 0.27, 0.27) : blanc);  // rails
	return fract((r.z + r.x * 0.9) * 2.6) < 0.45 && q > 0.18 && q < 0.72 ? vec3(0.36, 0.28, 0.50) : blanc;   // diagonales
}

vec3 couleur_corps(vec4 r4) {
	vec3 r = r4.xyz;
	vec3 peau = vec3(0.80, 0.52, 0.37);
	if (r4.w > 0.5) return vec3(0.20, 0.13, 0.15);                                  // cheveux
	float bras = dot(abs(r.xy - vec2(0.0, 1.435)) - vec2(0.185, 0.0), vec2(0.7071));   // distance le long du bras
	bool est_bras = abs(r.x) > 0.17 && r.y > 0.85 && bras > 0.02;
	if (r.y > 1.555) {
		if (r.z > 0.06 && abs(abs(r.x) - 0.032) < 0.015 && abs(r.y - 1.688) < 0.011) return vec3(0.13, 0.10, 0.16);   // yeux
		if (r.z > 0.055 && abs(abs(r.x) - 0.034) < 0.022 && abs(r.y - 1.713) < 0.007) return vec3(0.24, 0.15, 0.15);  // sourcils
		if (r.z > 0.07 && abs(r.x) < 0.022 && abs(r.y - 1.628) < 0.006) return vec3(0.55, 0.28, 0.25);                 // bouche
		return peau;
	}
	if (tenue == 0) {
		if (!est_bras && r.y < 1.045 && r.y > 0.60) {
			if (r.y > 1.02) return vec3(0.97, 0.90, 0.78);                              // ceinture
			return abs(r.z) < 0.020 && abs(r.x) > 0.12 && r.y < 1.0 ? vec3(0.97, 0.90, 0.78) : vec3(0.80, 0.27, 0.25);
		}
		return peau;
	}
	bool main_nue = est_bras && bras > 0.53;
	if (main_nue || r.y < 0.105) return peau;
	vec3 neo = vec3(0.17, 0.20, 0.31);
	if (est_bras) return bras > 0.12 && bras < 0.20 ? vec3(0.95, 0.52, 0.22) : neo;   // bande au bras
	if (r.y > 1.24 && r.y < 1.50 && abs(r.x) < 0.17) return r.y < 1.285 ? vec3(0.95, 0.52, 0.22) : vec3(0.20, 0.42, 0.48);   // poitrine
	return neo;
}

void fragment() {
	vec3 n = normalize(v_n);
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_p);
	if (dot(n, vue) < 0.0) n = -n;
	vec3 base = planche ? couleur_planche(v_r.xyz) : couleur_corps(v_r);
	float lum = dot(n, normalize(soleil + vec3(0.9, 0.9, 0.5)));
	vec3 c = base * (lum > 0.45 ? lumiere * 1.18 : (lum > -0.10 ? mix(lumiere, obscur, 0.30) : obscur));
	float bord = pow(1.0 - clamp(dot(n, vue), 0.0, 1.0), 1.6) * clamp(dot(n, soleil) + 0.35, 0.0, 1.0);
	c = mix(c, lisere * 1.1, smoothstep(0.30, 0.42, bord) * (planche ? 0.35 : 0.85));
	c *= 1.0 - 0.40 * ombre;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
}

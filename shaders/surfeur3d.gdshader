// Corps et planche du surfeur : aplats éclairés par le couchant, liseré orange à contre-jour.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 couleur = vec3(0.77, 0.48, 0.35);
uniform vec3 soleil = vec3(-0.93, 0.17, -0.33);
uniform float ombre = 0.0;       // 1 dans le tube
varying vec3 v_n;
varying vec3 v_p;

void vertex() {
	v_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(v_n);
	vec3 vue = normalize(CAMERA_POSITION_WORLD - v_p);
	float lum = clamp(dot(n, normalize(soleil + vec3(0.9, 0.9, 0.5))) * 0.5 + 0.5, 0.0, 1.0);
	vec3 c = couleur * mix(vec3(0.42, 0.40, 0.58), vec3(1.12, 1.02, 0.92), smoothstep(0.25, 0.8, lum));
	float bord = pow(1.0 - clamp(dot(n, vue), 0.0, 1.0), 2.0) * clamp(dot(n, soleil) + 0.45, 0.0, 1.0);
	c += vec3(1.0, 0.52, 0.18) * bord * 1.1;
	c *= 1.0 - 0.45 * ombre;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
}

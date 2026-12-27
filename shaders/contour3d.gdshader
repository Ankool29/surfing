// Contour d'un pixel autour du surfeur : la même forme, gonflée d'un pixel et vue de l'intérieur.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec3 couleur = vec3(0.10, 0.08, 0.17);

void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 n = (PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xy;
	n /= max(length(n), 1e-5);
	p.xy += n * 2.0 / VIEWPORT_SIZE * p.w * 1.1;
	POSITION = p;
}

void fragment() { ALBEDO = pow(couleur, vec3(2.2)); }

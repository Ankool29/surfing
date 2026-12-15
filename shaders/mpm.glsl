#[compute]
#version 450

// MLS-MPM 2D (Hu et al. 2018) : l'eau de la zone de déferlement.
// Unités : cellules de grille et secondes. Modes : 0 vider la grille, 1 particules → grille,
// 2 mise à jour de la grille, 3 grille → particules, 4 export masse/écume pour l'affichage,
// 5 profil de chaque colonne (surfaces de l'eau, lèvre comprise) pour la vue de face.
layout(local_size_x = 64) in;

struct Particule { vec2 x; vec2 v; vec4 C; vec4 e; };   // e.x = J (volume relatif), e.y = écume

layout(set = 0, binding = 0, std430) restrict buffer Parts { Particule p[]; } P;
layout(set = 0, binding = 1, std430) restrict buffer GrilleI { int g[]; } GI;   // 4 entiers par nœud : qx, qy, masse, écume
layout(set = 0, binding = 2, std430) restrict buffer GrilleV { vec2 v[]; } GV;
layout(set = 0, binding = 3, std430) restrict buffer Sortie { vec2 d[]; } S;
layout(set = 0, binding = 4, std430) restrict buffer Profils { vec4 c[]; } PR;   // par colonne : face, dessous de lèvre, dessus, écume

layout(push_constant, std430) uniform Params {
	int mode; int n_part; int nx; int ny;
	float dt; float g; float E; float t;
	float u_piston; float pente_abs; float w; float y_mer;
	float hl; float pente; float xp; float x_piston;
	float xq; float ecume_seuil; float ecume_gain; float ecume_perte;
} pc;

const float ECHELLE = 1048576.0;   // virgule fixe pour les additions atomiques entières
const float PMASSE = 0.25;         // 4 particules par cellule, masse volumique 1
const float PVOL = 0.25;

// Fond réel du spot, puis plage absorbante raide au bout de la fenêtre (xq) pour que l'eau ne s'entasse pas au bord.
float profondeur(float x) { return min(pc.hl, min(pc.pente * (pc.xp - x), pc.pente_abs * (pc.xq - x))); }
float fond(float x) { return max(pc.y_mer - profondeur(x), 2.0); }
float pente_fond(float x) {
	float p = profondeur(x);
	if (p >= pc.hl || pc.y_mer - p <= 2.0) return 0.0;
	return pc.pente * (pc.xp - x) <= pc.pente_abs * (pc.xq - x) ? pc.pente : pc.pente_abs;
}

void main() {
	int i = int(gl_GlobalInvocationID.x);
	int n_noeuds = pc.nx * pc.ny;

	if (pc.mode == 0) {
		if (i >= n_noeuds) return;
		GI.g[i * 4] = 0; GI.g[i * 4 + 1] = 0; GI.g[i * 4 + 2] = 0; GI.g[i * 4 + 3] = 0;

	} else if (pc.mode == 1) {
		if (i >= pc.n_part) return;
		Particule q = P.p[i];
		ivec2 base = ivec2(floor(q.x - 0.5));
		vec2 fx = q.x - vec2(base);
		vec2 w[3] = vec2[3](0.5 * (1.5 - fx) * (1.5 - fx), 0.75 - (fx - 1.0) * (fx - 1.0), 0.5 * (fx - 0.5) * (fx - 0.5));
		// Pression seulement en compression : pas de tension, l'eau peut se détacher (lame, embruns).
		float contrainte = -pc.dt * 4.0 * pc.E * PVOL * min(q.e.x - 1.0, 0.0);
		mat2 affine = mat2(contrainte) + PMASSE * mat2(q.C.xy, q.C.zw);
		for (int ia = 0; ia < 3; ia++) {
			for (int ib = 0; ib < 3; ib++) {
				ivec2 n = base + ivec2(ia, ib);
				if (n.x < 0 || n.y < 0 || n.x >= pc.nx || n.y >= pc.ny) continue;
				vec2 dpos = vec2(ia, ib) - fx;
				float wt = w[ia].x * w[ib].y;
				vec2 qm = wt * (PMASSE * q.v + affine * dpos);
				int id = (n.y * pc.nx + n.x) * 4;
				atomicAdd(GI.g[id], int(round(qm.x * ECHELLE)));
				atomicAdd(GI.g[id + 1], int(round(qm.y * ECHELLE)));
				atomicAdd(GI.g[id + 2], int(round(wt * PMASSE * ECHELLE)));
				atomicAdd(GI.g[id + 3], int(round(wt * PMASSE * q.e.y * ECHELLE)));
			}
		}

	} else if (pc.mode == 2) {
		if (i >= n_noeuds) return;
		float m = float(GI.g[i * 4 + 2]) / ECHELLE;
		vec2 v = vec2(0.0);
		if (m > 1e-5) {
			v = vec2(float(GI.g[i * 4]), float(GI.g[i * 4 + 1])) / ECHELLE / m;
			v.y -= pc.dt * pc.g;
			float x = float(i % pc.nx);
			float y = float(i / pc.nx);
			// Batteur à piston (canal à houle) : la plaque pousse l'eau à la vitesse calculée par le CPU.
			if (x <= pc.x_piston + 1.0) v.x = pc.u_piston;
			// Fond : l'eau glisse dessus mais ne le traverse pas.
			if (y < fond(x) + 1.0) {
				vec2 nrm = normalize(vec2(-pente_fond(x), 1.0));
				float vn = dot(v, nrm);
				if (vn < 0.0) v -= vn * nrm;
			}
			if (x < 2.0 && v.x < 0.0) v.x = 0.0;
			if (x > float(pc.nx) - 3.0 && v.x > 0.0) v.x = 0.0;
			if (y < 2.0 && v.y < 0.0) v.y = 0.0;
			if (y > float(pc.ny) - 3.0 && v.y > 0.0) v.y = 0.0;
			float vmax = 0.9 / pc.dt;
			float lv = length(v);
			if (lv > vmax) v *= vmax / lv;
		}
		GV.v[i] = v;

	} else if (pc.mode == 3) {
		if (i >= pc.n_part) return;
		Particule q = P.p[i];
		ivec2 base = ivec2(floor(q.x - 0.5));
		vec2 fx = q.x - vec2(base);
		vec2 w[3] = vec2[3](0.5 * (1.5 - fx) * (1.5 - fx), 0.75 - (fx - 1.0) * (fx - 1.0), 0.5 * (fx - 0.5) * (fx - 0.5));
		vec2 nv = vec2(0.0);
		mat2 nC = mat2(0.0);
		for (int ia = 0; ia < 3; ia++) {
			for (int ib = 0; ib < 3; ib++) {
				ivec2 n = base + ivec2(ia, ib);
				if (n.x < 0 || n.y < 0 || n.x >= pc.nx || n.y >= pc.ny) continue;
				vec2 dpos = vec2(ia, ib) - fx;
				float wt = w[ia].x * w[ib].y;
				vec2 gv = GV.v[n.y * pc.nx + n.x];
				nv += wt * gv;
				nC += 4.0 * wt * outerProduct(gv, dpos);
			}
		}
		q.v = nv;
		q.x += pc.dt * nv;
		q.e.x = clamp(q.e.x * (1.0 + pc.dt * (nC[0][0] + nC[1][1])), 0.5, 1.6);
		float yb = fond(q.x.x);
		if (q.x.y < yb) {
			q.x.y = yb;
			vec2 nrm = normalize(vec2(-pente_fond(q.x.x), 1.0));
			float vn = dot(q.v, nrm);
			if (vn < 0.0) q.v -= vn * nrm;
		}
		if (q.x.x < pc.x_piston) {
			q.x.x = pc.x_piston;
			q.v.x = max(q.v.x, pc.u_piston);
		}
		q.x = clamp(q.x, vec2(2.0), vec2(float(pc.nx) - 3.0, float(pc.ny) - 3.0));
		// Écume : là où l'eau tourbillonne (déferlement). Le gonflement en surface n'est pas utilisé : il marquait toute la surface.
		float agitation = abs(nC[0][1] - nC[1][0]);
		q.e.y = clamp(q.e.y + pc.dt * (pc.ecume_gain * max(agitation - pc.ecume_seuil, 0.0) - pc.ecume_perte * q.e.y), 0.0, 1.0);
		q.C = vec4(nC[0], nC[1]);
		P.p[i] = q;

	} else if (pc.mode == 4) {
		if (i >= n_noeuds) return;
		S.d[i] = vec2(float(GI.g[i * 4 + 2]), float(GI.g[i * 4 + 3])) / ECHELLE;

	} else {
		// Colonne x parcourue de haut en bas : dessus de l'eau (c3), dessous d'une lèvre (c2), face sous la lèvre (c1).
		if (i >= pc.nx) return;
		float c1 = -1.0, c2 = -1.0, c3 = -1.0, ecume = 0.0, m_av = 0.0;
		int etat = 0;
		for (int y = pc.ny - 1; y >= 0; y--) {
			float m = S.d[y * pc.nx + i].x;
			float coupe = float(y) + (0.5 - m) / (m_av - m + 1e-6);   // passage à 0,5 entre y et y + 1
			if (etat == 0 && m > 0.5) {
				c3 = coupe; etat = 1;
				ecume = S.d[y * pc.nx + i].y / max(m, 1e-3);
			} else if (etat == 1 && m < 0.5 && y > 0 && S.d[(y - 1) * pc.nx + i].x < 0.5) {
				c2 = float(y) + 1.0 - (0.5 - m) / (m_av - m + 1e-6); etat = 2;
			} else if (etat == 2 && m > 0.5) {
				c1 = coupe; etat = 3;
				break;
			}
			m_av = m;
		}
		float b = fond(float(i));
		if (etat == 0) { c3 = b; c2 = b; c1 = b; }
		else if (etat == 1) { c2 = c3; c1 = c3; }
		else if (etat == 2) { c1 = b; }
		PR.c[i] = vec4(c1, c2, c3, ecume);
	}
}

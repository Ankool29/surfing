#[compute]
#version 450

// Test de faisabilité : calcul en flottants + addition atomique entière (indispensable au MPM).
layout(local_size_x = 64) in;

layout(set = 0, binding = 0, std430) restrict buffer Donnees { float v[]; } d;
layout(set = 0, binding = 1, std430) restrict buffer Compteur { int total; } c;

void main() {
	uint i = gl_GlobalInvocationID.x;
	float x = d.v[i];
	for (int k = 0; k < 64; k++) {
		x = x * 1.0001 + 0.5;
	}
	d.v[i] = x;
	atomicAdd(c.total, 1);
}

## Test de faisabilité du calcul sur GPU (compute shader) avant la simulation du tube.
class_name TestGPU
extends RefCounted

const N := 65536
const PASSES := 20

## Renvoie un texte lisible : « Calcul GPU OK … » ou la cause de l'échec.
static func lancer() -> String:
	var rd := RenderingServer.create_local_rendering_device()
	if rd == null:
		return "Échec : pas de calcul GPU (RenderingDevice absent)"
	var spirv: RDShaderSPIRV = (load("res://shaders/test_gpu.glsl") as RDShaderFile).get_spirv()
	if spirv.compile_error_compute != "":
		rd.free()
		return "Échec de compilation : " + spirv.compile_error_compute
	var shader := rd.shader_create_from_spirv(spirv)
	var pipeline := rd.compute_pipeline_create(shader)
	var zeros := PackedFloat32Array()
	zeros.resize(N)
	var buf := rd.storage_buffer_create(N * 4, zeros.to_byte_array())
	var cpt := rd.storage_buffer_create(4, PackedInt32Array([0]).to_byte_array())
	var uniformes: Array[RDUniform] = []
	for paire in [[0, buf], [1, cpt]]:
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		u.binding = paire[0]
		u.add_id(paire[1])
		uniformes.append(u)
	var jeu := rd.uniform_set_create(uniformes, shader, 0)

	var debut := Time.get_ticks_usec()
	for _p in PASSES:
		var liste := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(liste, pipeline)
		rd.compute_list_bind_uniform_set(liste, jeu, 0)
		rd.compute_list_dispatch(liste, N / 64, 1, 1)
		rd.compute_list_end()
		rd.submit()
		rd.sync()
	var ms := (Time.get_ticks_usec() - debut) / 1000.0 / PASSES

	var resultat := rd.buffer_get_data(buf).to_float32_array()
	var total := rd.buffer_get_data(cpt).to_int32_array()[0]
	var nom := rd.get_device_name()
	for rid in [jeu, buf, cpt, pipeline, shader]:
		rd.free_rid(rid)
	rd.free()

	var attendu := 0.0
	for _k in PASSES * 64:
		attendu = attendu * 1.0001 + 0.5
	if total != N * PASSES:
		return "Échec : additions atomiques fausses (%d au lieu de %d)" % [total, N * PASSES]
	if absf(resultat[N - 1] - attendu) / attendu > 0.001:
		return "Échec : calcul faux (%.3f au lieu de %.3f)" % [resultat[N - 1], attendu]
	return "Calcul GPU OK : %.2f ms par passe (%s)" % [ms, nom]

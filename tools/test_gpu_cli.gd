## Lance TestGPU sans scène : godot --rendering-driver vulkan --path . -s res://tools/test_gpu_cli.gd
extends SceneTree

func _initialize() -> void:
	print(TestGPU.lancer())
	quit()

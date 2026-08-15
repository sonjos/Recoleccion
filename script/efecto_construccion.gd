extends GPUParticles3D

func _ready() -> void:
	one_shot = true
	restart()
	finished.connect(queue_free)

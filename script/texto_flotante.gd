extends Label3D

@export var velocidad_subida: float = 1.5
@export var tiempo_vida: float = 0.8
@onready var label: Label3D = $"." # O la ruta a tu Label3D / Label
var contador_tiempo: float = 0.0


func mostrar_texto(texto: String) -> void:
	if label: 
		label.text = texto


func _process(delta: float) -> void:
	# Hace que el texto ascienda lentamente en el eje Y
	position.y += velocidad_subida * delta
	
	contador_tiempo += delta
	
	# Transparencia paulatina al final de su vida
	var alfa: float = 1.0 - (contador_tiempo / tiempo_vida)
	modulate.a = max(alfa, 0.0)
	
	# Se autodestruye al terminar el tiempo
	if contador_tiempo >= tiempo_vida:
		queue_free()

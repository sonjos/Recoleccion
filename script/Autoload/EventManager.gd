extends Node

@export var sonido_evento: AudioStream = preload("res://assets/kenney_interface-sounds/Audio/toggle_002.ogg")

signal evento_iniciado(nombre: String, descripcion: String, duracion: float)
signal evento_finalizado(id_evento: String)

# Evento actualmente activo ("" si ninguno)
var evento_activo: String = ""
var timer_evento: Timer
var timer_duracion: Timer

# Eventos disponibles
var eventos: Dictionary = {
	"bono_cantera": {
		"nombre": "¡Fiebre del Mineral!",
		"descripcion": "La producción de Piedra se duplica.",
		"duracion": 15.0
	},
	"sobrecarga_red": {
		"nombre": "¡Sobrecarga en la Red!",
		"descripcion": "Los generadores producen un 50% extra.",
		"duracion": 20.0
	}
}

func _ready() -> void:
	# Timer para intentar lanzar eventos periodicamente
	timer_evento = Timer.new()
	timer_evento.wait_time = 20.0 # Intentar evento cada 20 segundos para pruebas
	timer_evento.one_shot = false # 👈 ¡OJO! Debe estar en FALSE para que no se detenga
	timer_evento.autostart = true
	timer_evento.timeout.connect(_intentar_lanzar_evento)
	add_child(timer_evento)
	
	# Timer para controlar la duración del evento activo
	timer_duracion = Timer.new()
	timer_duracion.one_shot = true
	timer_duracion.timeout.connect(_finalizar_evento_actual)
	add_child(timer_duracion)
	
	print("🎲 EventManager activado. Comprobando cada 20 segundos...")


func _intentar_lanzar_evento() -> void:
	# Si ya hay un evento en curso, esperamos al siguiente ciclo
	if evento_activo != "":
		return
		
	# 70% de probabilidad para probar rápido (ajusta luego al % que quieras)
	if randf() < 0.7:
		var claves = eventos.keys()
		var id_elegido = claves[randi() % claves.size()]
		lanzar_evento(id_elegido)
	else:
		print("🎲 Comprobación de evento: No ha saltado esta vez.")


func lanzar_evento(id_evento: String) -> void:
	if not eventos.has(id_evento): return
	
	evento_activo = id_evento
	var datos = eventos[id_evento]
	
	print("🎲 Evento iniciado: ", datos.nombre)
	evento_iniciado.emit(datos.nombre, datos.descripcion, datos.duracion)
	
	# Iniciar cuenta atrás para que finalice
	timer_duracion.wait_time = datos.duracion
	timer_duracion.start()
	if typeof(AudioManager) != TYPE_NIL and sonido_evento:
		AudioManager.jugar_sfx(sonido_evento)

func _finalizar_evento_actual() -> void:
	print("🏁 Evento finalizado: ", evento_activo)
	var id_temp = evento_activo
	evento_activo = ""
	evento_finalizado.emit(id_temp)


func esta_evento_activo(id_evento: String) -> bool:
	return evento_activo == id_evento

extends Edificio

# Ruta a la escena del ítem que produce este edificio específico
const ESCENA_ITEM = preload("res://escena/edificios/item_carbon.tscn") # Cambia por item_madera.tscn según corresponda

@export var tiempo_produccion: float = 3.0
var temporizador: float = 0.0
var esta_produciendo: bool = true

func _process(delta: float) -> void:
	if not esta_parado and esta_produciendo:
		temporizador += delta
		if temporizador >= tiempo_produccion:
			temporizador = 0.0
			instanciar_item_fisico()

func instanciar_item_fisico() -> void:
	if ESCENA_ITEM == null:
		return
	
	# Buscamos el Marker3D de forma segura dentro de este edificio
	var punto_salida = get_node_or_null("PuntoSalida")
	if punto_salida != null:
		var nuevo_item = ESCENA_ITEM.instantiate()
		get_tree().current_scene.add_child(nuevo_item)
		nuevo_item.global_position = punto_salida.global_position
		
		# Si el ítem es un RigidBody3D, le damos un pequeño impulso hacia el frente
		if nuevo_item is RigidBody3D:
			var direccion_frente = -punto_salida.global_transform.basis.z
			var fuerza_impulso = (direccion_frente + Vector3(0, 0.5, 0)) * 2.0
			nuevo_item.apply_central_impulse(fuerza_impulso)
	else:
		print("⚠️ [ADVERTENCIA] El edificio ", name, " no tiene un nodo hijo llamado 'PuntoSalida' (Marker3D).")

func cambiar_estado(activo: bool) -> void:
	esta_produciendo = activo
	var indicador_luz = get_node_or_null("IndicadorEstado")
	if indicador_luz and indicador_luz is OmniLight3D:
		if activo:
			indicador_luz.light_color = Color.GREEN
			indicador_luz.light_energy = 2.0
		else:
			indicador_luz.light_color = Color.RED
			indicador_luz.light_energy = 1.0

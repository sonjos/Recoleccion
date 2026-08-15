extends Node

const RUTA_GUARDADO = "user://partida_guardada.json"
const TIEMPO_AUTOGUARDADO: float = 60.0 # Guardar cada 60 segundos

var temporizador_autosave: Timer


func _ready() -> void:
	temporizador_autosave = Timer.new()
	temporizador_autosave.wait_time = TIEMPO_AUTOGUARDADO
	temporizador_autosave.autostart = true
	temporizador_autosave.one_shot = false
	temporizador_autosave.timeout.connect(_al_timeout_autosave)
	add_child(temporizador_autosave)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		print("🚪 Cerrando o pausando app... Guardando automáticamente.")
		guardar_partida()


func _al_timeout_autosave() -> void:
	print("⏱️ Auto-guardado periódico...")
	guardar_partida()


func guardar_partida() -> void:
	var datos_guardado: Dictionary = {
		"recursos": ResourceManager.recursos,
		"edificios": [],
		"investigaciones": ResearchManager.obtener_datos_guardado() if typeof(ResearchManager) != TYPE_NIL else []
	}
	
	for celda in GridManager.datos_cuadricula:
		var valor_celda = GridManager.datos_cuadricula[celda]
		var nodo_edificio = valor_celda.nodo if valor_celda is Dictionary else valor_celda
		
		if is_instance_valid(nodo_edificio) and nodo_edificio is Edificio:
			if nodo_edificio.datos != null:
				var info_edificio = {
					"celda_x": celda.x,
					"celda_y": celda.y,
					"ruta_recurso": nodo_edificio.datos.resource_path,
					"nivel": nodo_edificio.nivel_actual
				}
				datos_guardado["edificios"].append(info_edificio)
				
	var archivo = FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	if archivo:
		var json_string = JSON.stringify(datos_guardado, "\t")
		archivo.store_string(json_string)
		archivo.close()
		print("💾 ¡Partida guardada automáticamente!")


func cargar_partida() -> Dictionary:
	if not FileAccess.file_exists(RUTA_GUARDADO):
		print("ℹ️ No hay partida guardada previa.")
		return {}
		
	var archivo = FileAccess.open(RUTA_GUARDADO, FileAccess.READ)
	if not archivo:
		return {}
		
	var contenido = archivo.get_as_text()
	archivo.close()
	
	var json = JSON.new()
	var error = json.parse(contenido)
	if error == OK:
		print("📂 Partida cargada correctamente.")
		var datos: Dictionary = json.data
		
		if datos.has("investigaciones") and typeof(ResearchManager) != TYPE_NIL:
			ResearchManager.cargar_datos_guardado(datos["investigaciones"])
			
		return datos
	else:
		print("❌ Error al leer el archivo de guardado.")
		return {}

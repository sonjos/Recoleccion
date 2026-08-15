extends Node

const ESCENA_EFECTO = preload("res://escena/efecto_construccion.tscn")
const TAMANO_CELDA: float = 2.0
var datos_cuadricula: Dictionary = {}
var edificio_a_construir: EdificioData = null


func _ready() -> void:
	print("[GestorCuadricula] Inicializado correctamente. Tamaño de celda: ", TAMANO_CELDA, "m.")


func esta_ocupada_celda(celda: Vector2i) -> bool:
	return datos_cuadricula.has(celda)


# Actualizado para recibir opcionalmente la posición de salida del edificio
func registrar_edificio(celda: Vector2i, edificio: Node, pos_salida: Vector3 = Vector3.ZERO) -> bool:
	if esta_ocupada_celda(celda):
		print("[GestorCuadricula] ERROR: La celda ", celda, " ya está ocupada.")
		return false
	
	# 1. Primero posicionamos el nodo 3D en el mundo según la celda
	if edificio is Node3D:
		edificio.position = celda_a_mundo(celda)
	
	# 2. Después lo metemos al árbol de la escena si no estaba
	if edificio.get_parent() == null:
		add_child(edificio)
		
	# 3. Guardamos los datos en el diccionario
	datos_cuadricula[celda] = {
		"nodo": edificio,
		"punto_salida": pos_salida
	}
	
	# --- EFECTO VISUAL DE PARTÍCULAS ---
	if ESCENA_EFECTO != null and edificio is Node3D:
		var efecto = ESCENA_EFECTO.instantiate()
		get_parent().call_deferred("add_child", efecto)
		efecto.set_deferred("global_position", edificio.global_position + Vector3(0, 2.0, 0))
	
	ResourceManager.recargar_capacidad_maxima()
	print("[GestorCuadricula] Edificio registrado en celda: ", celda)
	return true


func desregistrar_edificio(celda: Vector2i) -> bool:
	if not datos_cuadricula.has(celda):
		return false
	
	var datos_celda = datos_cuadricula[celda]
	var edificio = datos_celda.nodo
	
	# 1. DEVOLVER RECURSOS (Reembolso del 50%)
	if is_instance_valid(edificio) and "datos" in edificio and edificio.datos:
		var datos_edificio = edificio.datos
		if "coste" in datos_edificio:
			for tipo in datos_edificio.coste:
				var reembolso = int(datos_edificio.coste[tipo] * 0.5)
				if reembolso > 0:
					ResourceManager.sumar_recursos(tipo, reembolso)
					print("♻️ Reembolsado ", reembolso, " de ", tipo)
	
	# 2. DESTRUIR NODO
	if is_instance_valid(edificio):
		edificio.queue_free()
	
	# 3. LIMPIAR DATOS
	datos_cuadricula.erase(celda)
	ResourceManager.recargar_capacidad_maxima()
	
	print("[GestorCuadricula] Celda liberada: ", celda)
	return true


func mundo_a_celda(posicion_mundo: Vector3) -> Vector2i:
	var celda_x: int = int(floor(posicion_mundo.x / TAMANO_CELDA))
	var celda_z: int = int(floor(posicion_mundo.z / TAMANO_CELDA))
	return Vector2i(celda_x, celda_z)


func celda_a_mundo(celda: Vector2i, altura_y: float = 0.0) -> Vector3:
	var centro_offset: float = TAMANO_CELDA * 0.5
	var pos_x: float = (celda.x * TAMANO_CELDA) + centro_offset
	var pos_z: float = (celda.y * TAMANO_CELDA) + centro_offset
	return Vector3(pos_x, altura_y, pos_z)


func seleccionar_edificio_para_construir(datos: EdificioData) -> void:
	if not datos: return
	edificio_a_construir = datos
	print("🏗️ Modo construcción ACTIVADO para: ", datos)


func _on_celda_pulsada(celda: Vector2i) -> void:
	if edificio_a_construir != null:
		if esta_ocupada_celda(celda):
			print("⚠️ Celda ocupada")
			return

		var coste_construccion = {}
		if "coste" in edificio_a_construir:
			coste_construccion = edificio_a_construir.coste

		if ResourceManager.gastar_recursos(coste_construccion):
			var escena_a_instanciar: PackedScene = null
			
			if "escena" in edificio_a_construir:
				escena_a_instanciar = edificio_a_construir.escena
			elif "escena_edificio" in edificio_a_construir:
				escena_a_instanciar = edificio_a_construir.escena_edificio

			if escena_a_instanciar != null:
				var nuevo_edificio = escena_a_instanciar.instantiate()
				
				if "datos" in nuevo_edificio:
					nuevo_edificio.datos = edificio_a_construir
				
				# Añade estas dos líneas aquí mismo:
				if nuevo_edificio.has_method("inicializar"):
					nuevo_edificio.inicializar(edificio_a_construir)
				
				# Obtenemos la posición de salida si el edificio la tiene definida
				var pos_salida = Vector3.ZERO
				
				
				if "punto_salida" in nuevo_edificio and nuevo_edificio.punto_salida:
					pos_salida = nuevo_edificio.punto_salida.global_position
				
				registrar_edificio(celda, nuevo_edificio, pos_salida)
				print("✅ Edificio instanciado correctamente en celda: ", celda)
			else:
				print("❌ ERROR: escena_a_instanciar es nula para este edificio.")
				
			edificio_a_construir = null
		return

	if esta_ocupada_celda(celda):
		print("¡Es un edificio! Abriendo panel...")
	else:
		print("La celda está vacía, ocultando panel.")


func imprimir_mapa() -> void:
	print("--- 🗺️ ESTADO DE LA CUADRÍCULA ---")
	if datos_cuadricula.is_empty():
		print("La cuadrícula está completamente vacía.")
		return
		
	for celda in datos_cuadricula:
		var datos_celda = datos_cuadricula[celda]
		var edificio = datos_celda.nodo if datos_celda is Dictionary else datos_celda
		
		if is_instance_valid(edificio) and "datos" in edificio and edificio.datos:
			print("📍 Celda ", celda, " -> ", edificio.datos.nombre)
		else:
			print("📍 Celda ", celda, " -> Objeto desconocido o no válido")
	print("---------------------------------")

extends Node

signal tecnologia_desbloqueada(id_tech: String)

# Diccionario donde guardamos el estado REAL (true/false)
var investigaciones_desbloqueadas: Dictionary = {}

var datos_investigaciones: Dictionary = {
	"tecnologia_fundicion": {
		"nombre": "Procesamiento de Minerales",
		"descripcion": "Desbloquea la construcción de Fundiciones para crear Carbón.",
		"coste": {"madera": 50, "piedra": 30}
	},
	"almacenamiento_avanzado": {
		"nombre": "Logística y Almacén",
		"descripcion": "Desbloquea la construcción de Almacenes para ampliar capacidad.",
		"coste": {"madera": 100, "piedra": 100}
	},
	"electrificacion": {
		"nombre": "Electrificación",
		"descripcion": "Desbloquea los Generadores de Energía.",
		"coste": {"madera": 80, "piedra": 50}
	}
}


func esta_desbloqueada(id_tech: String) -> bool:
	return investigaciones_desbloqueadas.get(id_tech, false)


func investigar(id_tech: String) -> bool:
	if not datos_investigaciones.has(id_tech): return false
	if esta_desbloqueada(id_tech): return true
	
	var datos = datos_investigaciones[id_tech]
	var coste = datos.coste
	
	# 1. Comprobar si tenemos suficientes recursos
	if typeof(ResourceManager) != TYPE_NIL:
		for recurso in coste:
			var cantidad_necesaria = coste[recurso]
			if ResourceManager.recursos.get(recurso, 0) < cantidad_necesaria:
				print("❌ Recursos insuficientes de ", recurso, " para investigar: ", id_tech)
				return false
		
		# 2. Descontar recursos
		for recurso in coste:
			ResourceManager.recursos[recurso] -= coste[recurso]
			
		# Si tienes un método de emitir cambio de recursos, llámalo
		if ResourceManager.has_signal("recursos_actualizados"):
			ResourceManager.recursos_actualizados.emit()
		
		# 3. Marcar como completada y emitir señal
		investigaciones_desbloqueadas[id_tech] = true
		
		print("✅ ¡Investigación completada!: ", datos.nombre)
		tecnologia_desbloqueada.emit(id_tech)
		return true
		
	return false


# --- MÉTODOS DE GUARDADO Y CARGA ---

func obtener_datos_guardado() -> Array:
	var lista_guardar: Array = []
	for id_tech in investigaciones_desbloqueadas:
		if investigaciones_desbloqueadas[id_tech] == true:
			lista_guardar.append(id_tech)
	print("💾 Investigaciones a guardar:", lista_guardar)
	return lista_guardar


func cargar_datos_guardado(lista_cargada: Array) -> void:
	print("📂 Cargando investigaciones:", lista_cargada)
	investigaciones_desbloqueadas.clear()
	for id_tech in lista_cargada:
		investigaciones_desbloqueadas[id_tech] = true
		tecnologia_desbloqueada.emit(id_tech)

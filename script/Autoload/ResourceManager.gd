extends Node

signal recursos_actualizados(recursos_actuales: Dictionary, capacidades_maximas: Dictionary)

# Recursos actuales
var recursos: Dictionary = {
	"madera": 100.0,
	"piedra": 50.0,
	"energia": 0.0,
	"carbon": 0.0
}
# Capacidades máximas calculadas
var capacidad_maxima: Dictionary = {
	"madera": CAPACIDAD_BASE,
	"piedra": CAPACIDAD_BASE,
	"energia": CAPACIDAD_BASE,
	"carbon": CAPACIDAD_BASE
}
var temporizador_tick: float = 0.0
var energia_producida_total: float = 0.0
var energia_demandada_total: float = 0.0
var red_electrica_estable: bool = true

# Almacenamiento base predeterminado
const CAPACIDAD_BASE: float = 200.0
const TIEMPO_TICK: float = 1.0


func _process(delta: float) -> void:
	temporizador_tick += delta
	if temporizador_tick >= TIEMPO_TICK:
		# 1. Actualizamos el estado de la red antes de producir
		calcular_balance_energetico()
		
		# 2. Decimos a los edificios que generen sus recursos
		procesar_tick_produccion(TIEMPO_TICK)
		
		# 3. Descontamos el tiempo transcurrido
		temporizador_tick -= TIEMPO_TICK


func recargar_capacidad_maxima() -> void:
	# Reseteamos al límite base
	for tipo in capacidad_maxima:
		capacidad_maxima[tipo] = CAPACIDAD_BASE

	# Sumamos las capacidades de todos los almacenes construidos
	for celda in GridManager.datos_cuadricula:
		# CORRECCIÓN: Accedemos al nodo a través de la clave "nodo" que usa tu GridManager
		var datos_celda = GridManager.datos_cuadricula[celda]
		var nodo_edificio = datos_celda.nodo if (datos_celda is Dictionary and "nodo" in datos_celda) else datos_celda
		
		# Ahora nodo_edificio es el edificio, y ya tiene su variable 'datos' cargada (.tres)
		if is_instance_valid(nodo_edificio) and "datos" in nodo_edificio and nodo_edificio.datos:
			# Accedemos a la propiedad .tres (datos) igual que cualquier otro edificio
			if "capacidad_almacen" in nodo_edificio.datos:
				for tipo_res in nodo_edificio.datos.capacidad_almacen:
					var bonos = nodo_edificio.datos.capacidad_almacen[tipo_res] * nodo_edificio.nivel_actual
					if capacidad_maxima.has(tipo_res):
						capacidad_maxima[tipo_res] += bonos
					else:
						capacidad_maxima[tipo_res] = CAPACIDAD_BASE + bonos

	recursos_actualizados.emit(recursos, capacidad_maxima)


func procesar_tick_produccion(intervalo: float) -> void:
	for celda in GridManager.datos_cuadricula:
		var nodo_edificio = GridManager.datos_cuadricula[celda]
		if is_instance_valid(nodo_edificio) and not nodo_edificio.is_queued_for_deletion():
			if nodo_edificio.has_method("generar_recursos_tick"):
				nodo_edificio.generar_recursos_tick(intervalo)
	
func tiene_recursos_suficientes(coste: Dictionary) -> bool:
	for tipo in coste:
		var cantidad_requerida: float = float(coste[tipo])
		var cantidad_actual: float = recursos.get(tipo, 0.0)
		if cantidad_actual < cantidad_requerida:
			return false
	return true


func gastar_recursos(coste: Dictionary) -> bool:
	if not tiene_recursos_suficientes(coste):
		print("[GestorRecursos] ERROR: Recursos insuficientes para pagar ", coste)
		return false
	
	for tipo in coste:
		recursos[tipo] -= float(coste[tipo])
	
	recursos_actualizados.emit(recursos, capacidad_maxima)
	return true


func sumar_recursos(tipo: String, cantidad: float) -> void:
	agregar_recurso(tipo, cantidad)


func agregar_recurso(tipo: String, cantidad: float) -> void:
	if not recursos.has(tipo):
		recursos[tipo] = 0.0
	if not capacidad_maxima.has(tipo):
		capacidad_maxima[tipo] = CAPACIDAD_BASE

	# Si añadimos recursos, respetamos el tope del almacenamiento
	if cantidad > 0:
		var limite = capacidad_maxima[tipo]
		recursos[tipo] = min(recursos[tipo] + cantidad, limite)
	else:
		recursos[tipo] = max(0.0, recursos[tipo] + cantidad)
		
	recursos_actualizados.emit(recursos, capacidad_maxima)


func esta_almacen_lleno(tipo: String) -> bool:
	var actual = recursos.get(tipo, 0.0)
	var maximo = capacidad_maxima.get(tipo, CAPACIDAD_BASE)
	return actual >= maximo

func calcular_balance_energetico() -> void:
	energia_producida_total = 0.0
	energia_demandada_total = 0.0
	
	# Recorremos todos los edificios activos en la cuadrícula
	for celda in GridManager.datos_cuadricula:
		var edificio = GridManager.datos_cuadricula[celda]
		if is_instance_valid(edificio) and edificio is Edificio and edificio.datos:
			# Sumamos lo que producen los generadores
			if edificio.datos.tipo_recurso_producido == "energia":
				var prod = edificio.obtener_produccion_actual() if edificio.has_method("obtener_produccion_actual") else edificio.datos.cantidad_producida
				energia_producida_total += prod
				
			# Sumamos el consumo de energía de los edificios
			if "energia" in edificio.datos.coste_por_tick:
				energia_demandada_total += edificio.datos.coste_por_tick["energia"]

	# La red se considera estable si producimos igual o más de lo que demandamos
	# o si la reserva de energía acumulada es mayor que 0
	var energia_almacenada = recursos.get("energia", 0.0)
	red_electrica_estable = (energia_producida_total >= energia_demandada_total) or (energia_almacenada > 0)

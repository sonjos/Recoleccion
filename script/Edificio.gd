extends Node3D
class_name Edificio

@export var datos: EdificioData
var nivel_actual: int = 1
var nodo_indicador: OmniLight3D = null
var escena_texto_flotante: PackedScene = preload("res://escena/texto_flotante.tscn")

var esta_parado: bool = false
var nodo_alerta: Label3D = null

# --- TEMPORIZADOR DE PRODUCCIÓN AUTOMÁTICA ---
var tiempo_acumulado_tick: float = 0.0
const INTERVALO_TICK: float = 1.0


func _ready() -> void:
	nodo_alerta = Label3D.new()
	nodo_alerta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nodo_alerta.position = Vector3(0, 2.0, 0)
	nodo_alerta.font_size = 32
	nodo_alerta.outline_size = 8
	nodo_alerta.modulate = Color(1.0, 0.3, 0.2)
	nodo_alerta.visible = false
	
	nodo_indicador = OmniLight3D.new()
	nodo_indicador.position = Vector3(0, 1.0, 0)
	nodo_indicador.omni_range = 2
	nodo_indicador.light_energy = 0.0 # Nace apagado
	nodo_indicador.visible = false
	nodo_indicador.shadow_enabled = false
	add_child(nodo_indicador)
	add_child(nodo_alerta)
	
	var area = Area3D.new()
	area.name = "AreaClicAutomatica"
	var col = CollisionShape3D.new()
	var shape = BoxShape3D.new()
	shape.size = Vector3(2.2, 2.5, 2.2)
	col.shape = shape
	area.add_child(col)
	area.position = Vector3(0, 1.0, 0)
	add_child(area)
	
	if not area.input_event.is_connected(_on_area_input_event):
		area.input_event.connect(_on_area_input_event)


# --- NUEVA FUNCIÓN AUXILIAR PARA CONTROL VISUAL LIMPIO ---
func actualizar_indicador_visual(color: Color, activo: bool) -> void:
	if not nodo_indicador: return
	nodo_indicador.visible = activo
	if activo:
		nodo_indicador.light_color = color
		nodo_indicador.light_energy = 2.01 # Fuerza el refresco en el motor de Godot
	else:
		nodo_indicador.light_energy = 0.0


func mostrar_alerta_fija(mensaje: String) -> void:
	esta_parado = true
	if nodo_alerta:
		nodo_alerta.text = mensaje
		nodo_alerta.visible = true
	
	# Alerta fija = ROJO seguro
	actualizar_indicador_visual(Color.RED, true)


func ocultar_alerta() -> void:
	esta_parado = false
	if nodo_alerta:
		nodo_alerta.visible = false
		
	# Produciendo = VERDE seguro
	actualizar_indicador_visual(Color.GREEN, true)


func _process(delta: float) -> void:
	if not esta_parado or (nodo_alerta and nodo_alerta.text == "📦 Almacén lleno"):
		tiempo_acumulado_tick += delta
		if tiempo_acumulado_tick >= INTERVALO_TICK:
			tiempo_acumulado_tick = 0.0
			generar_recursos_tick(INTERVALO_TICK)


func obtener_produccion_actual() -> int:
	if not datos: return 0
	
	var base: float = float(datos.cantidad_producida)
	
	if datos.tipo_recurso_producido == "piedra":
		if typeof(EventManager) != TYPE_NIL and EventManager.esta_evento_activo("bono_cantera"):
			base *= 2
	
	var mult: float = 1.0
	
	if "multiplicador_produccion" in datos and datos.multiplicador_produccion > 0:
		mult = datos.multiplicador_produccion
	elif "multiplicador_produccion_mejora" in datos and datos.multiplicador_produccion_mejora > 0:
		mult = datos.multiplicador_produccion_mejora
		
	var incremento_por_nivel: int = max(1, roundi(base * (mult - 1.0)))
	return int(base) + (nivel_actual - 1) * incremento_por_nivel


func inicializar(p_datos: EdificioData) -> void:
	datos = p_datos
	if not datos: return

	if datos.escena_edificio:
		var instancia_escena = datos.escena_edificio.instantiate()
		add_child(instancia_escena)

func generar_recursos_tick(_intervalo: float) -> void:
	if not datos or datos.tipo_recurso_producido == "": return

	if ResourceManager.esta_almacen_lleno(datos.tipo_recurso_producido):
		mostrar_alerta_fija("📦 Almacén lleno")
		return

	if "energia" in datos.coste_por_tick and not ResourceManager.red_electrica_estable:
		mostrar_alerta_fija("⚡ Sin energía")
		return

	if not datos.coste_por_tick.is_empty():
		if not ResourceManager.tiene_recursos_suficientes(datos.coste_por_tick):
			mostrar_alerta_fija("⚠️ Sin insumos")
			return
		
		for tipo_coste in datos.coste_por_tick:
			var cantidad_coste = datos.coste_por_tick[tipo_coste]
			ResourceManager.agregar_recurso(tipo_coste, -cantidad_coste)
		
	ocultar_alerta()

	var cant = obtener_produccion_actual()
	if cant > 0:
		ResourceManager.agregar_recurso(datos.tipo_recurso_producido, cant)
		
		# --- FORZAMOS EL VERDE AQUÍ DIRECTAMENTE ---
		if nodo_indicador:
			nodo_indicador.visible = true
			nodo_indicador.light_color = Color.GREEN
			nodo_indicador.light_energy = 10.0
			
		if escena_texto_flotante:
			var txt = escena_texto_flotante.instantiate()
			get_parent().add_child(txt)
			txt.global_position = global_position + Vector3(0, 1.5, 0)
			
			if txt.has_method("mostrar_texto"):
				txt.mostrar_texto("+" + str(cant) + " " + datos.tipo_recurso_producido)

func mejorar_edificio() -> bool:
	if not datos: return false

	if nivel_actual >= datos.nivel_maximo:
		return false

	nivel_actual += 1
	ResourceManager.recargar_capacidad_maxima()
	
	if escena_texto_flotante:
		var txt = escena_texto_flotante.instantiate()
		get_parent().add_child(txt)
		txt.global_position = global_position + Vector3(0, 2.0, 0)
		
		if txt.has_method("mostrar_texto"):
			txt.mostrar_texto("⭐ Nivel " + str(nivel_actual))

	return true


func _on_area_input_event(_camera: Node, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		
		var interfaz = get_tree().get_first_node_in_group("interfaz")
		if interfaz and interfaz.has_method("mostrar_panel_detalle"):
			interfaz.mostrar_panel_detalle(self)
		else:
			var main_ui = get_node_or_null("/root/Node3D/InterfazJuego")
			if main_ui and main_ui.has_method("mostrar_panel_detalle"):
				main_ui.mostrar_panel_detalle(self)

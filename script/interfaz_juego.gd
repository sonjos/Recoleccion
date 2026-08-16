extends Control

@export var sonido_click: AudioStream
@export var sonido_construir: AudioStream

signal edificio_seleccionado(datos_edificio: EdificioData)
signal modo_demoler_activado()
signal modo_cancelar_activado()
signal guardar_presionado()
signal cargar_presionado()

@onready var label_madera: Label = $PanelContainer/HBoxContainer/LabelMadera
@onready var label_piedra: Label = $PanelContainer/HBoxContainer/LabelPiedra
@onready var label_energia: Label = $PanelContainer/HBoxContainer/LabelEnergia

# Carga uniforme de recursos
var edificio_recolector: EdificioData = preload("res://Datos/RecolectorMadera.tres")
var edificio_generador: EdificioData = preload("res://Datos/GeneradorEnergia.tres")
var edificio_cantera: EdificioData = preload("res://Datos/Cantera.tres")
var edificio_fundicion: EdificioData = preload("res://Datos/Fundicion.tres")
var edificio_almacen: EdificioData = preload("res://Datos/Almacen.tres")
var edificio_cinta: EdificioData = preload("res://Datos/cinta recta.tres") # <-- NUEVO: Recurso para la cinta

var edificio_actual_inspeccionado: Edificio = null


func _ready() -> void:
	ResourceManager.recursos_actualizados.connect(_actualizar_recursos_ui)
	ResourceManager.recargar_capacidad_maxima()
	
	# --- CONEXIÓN DE INVESTIGACIONES (FASE 6) ---
	if typeof(ResearchManager) != TYPE_NIL and ResearchManager.has_signal("tecnologia_desbloqueada"):
		ResearchManager.tecnologia_desbloqueada.connect(_on_tecnologia_desbloqueada)
	
	actualizar_estado_botones_construccion()
	_ready_investigaciones()
	
	# --- CONEXIÓN DE BOTONES DE CONSTRUCCIÓN ---
	if has_node("%BotonRecolector"):
		%BotonRecolector.pressed.connect(func(): _intentar_seleccionar_edificio(edificio_recolector, ""))
	if has_node("%BotonGenerador"):
		%BotonGenerador.pressed.connect(func(): _intentar_seleccionar_edificio(edificio_generador, "electrificacion"))
	if has_node("%BotonCantera"):
		%BotonCantera.pressed.connect(func(): _intentar_seleccionar_edificio(edificio_cantera, ""))
	if has_node("%BotonFundicion"):
		%BotonFundicion.pressed.connect(func(): _intentar_seleccionar_edificio(edificio_fundicion, "tecnologia_fundicion"))
	if has_node("%BotonAlmacen"):
		%BotonAlmacen.pressed.connect(func(): _intentar_seleccionar_edificio(edificio_almacen, "almacenamiento_avanzado"))
	if has_node("%BotonCinta"):
		%BotonCinta.pressed.connect(func(): _intentar_seleccionar_edificio(edificio_cinta, "")) # <-- NUEVO: Conexión del botón cinta

	# --- CONEXIÓN DE BOTONES DE HERRAMIENTAS Y SISTEMA ---
	if has_node("%BotonDemoler"):
		%BotonDemoler.pressed.connect(func(): modo_demoler_activado.emit())
	if has_node("%BotonCancelar"):
		%BotonCancelar.pressed.connect(func(): modo_cancelar_activado.emit())
	if has_node("%BotonGuardar"):
		%BotonGuardar.pressed.connect(func(): guardar_presionado.emit())
	if has_node("%BotonCargar"):
		%BotonCargar.pressed.connect(func(): cargar_presionado.emit())
		
	# --- CONEXIÓN DEL PANEL DE DETALLES ---
	if has_node("%BotonMejorarUI"):
		%BotonMejorarUI.pressed.connect(_on_boton_mejorar_ui_pressed)
	if has_node("%BotonCerrarPanel"):
		%BotonCerrarPanel.pressed.connect(ocultar_panel_detalle)
	# Si la señal se emite más tarde, la escuchamos
	if typeof(ResearchManager) != TYPE_NIL:
		ResearchManager.tecnologia_desbloqueada.connect(func(_id): refrescar_lista_investigaciones())
	
	# Refrescamos de inicio por si la carga ocurrió antes de que la UI se creara
	refrescar_lista_investigaciones()
	if typeof(EventManager) != TYPE_NIL:
		EventManager.evento_iniciado.connect(_on_evento_iniciado)
		EventManager.evento_finalizado.connect(_on_evento_finalizado)

# --- SISTEMA DE PANEL DE INVESTIGACIÓN ---
func _ready_investigaciones() -> void:
	if has_node("%BotonInvestigacion"):
		%BotonInvestigacion.pressed.connect(toggle_panel_investigacion)
	if has_node("%BotonCerrarInvestigacion"):
		%BotonCerrarInvestigacion.pressed.connect(func(): if has_node("%PanelInvestigacion"): %PanelInvestigacion.visible = false)

func toggle_panel_investigacion() -> void:
	if not has_node("%PanelInvestigacion"): return
	
	var panel = %PanelInvestigacion
	panel.visible = not panel.visible
	
	if panel.visible:
		refrescar_lista_investigaciones()

func refrescar_lista_investigaciones() -> void:
	if not has_node("%ListaTecnologias") or typeof(ResearchManager) == TYPE_NIL: return
	
	var scroll = %ListaTecnologias
	scroll.clip_contents = true
	
	var contenedor = scroll.get_node_or_null("ContenidoLista")
	if not contenedor:
		contenedor = VBoxContainer.new()
		contenedor.name = "ContenidoLista"
		contenedor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		contenedor.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.add_child(contenedor)
		
	for child in contenedor.get_children():
		child.queue_free()
		
	for id_tech in ResearchManager.datos_investigaciones:
		var datos = ResearchManager.datos_investigaciones[id_tech]
		var ya_investigado = ResearchManager.esta_desbloqueada(id_tech)
		
		var fila = HBoxContainer.new()
		fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		var label_info = Label.new()
		var texto_coste = str(datos.coste).replace("{", "").replace("}", "").replace('"', '')
		label_info.text = datos.nombre + "\n" + datos.descripcion + "\nCoste: " + texto_coste
		
		label_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(label_info)
		
		var btn_investigar = Button.new()
		btn_investigar.custom_minimum_size = Vector2(100, 35)
		
		if ya_investigado:
			btn_investigar.text = "✅ Hecho"
			btn_investigar.disabled = true
		else:
			btn_investigar.text = "🔬 Investigar"
			btn_investigar.pressed.connect(func(): _on_click_investigar(id_tech))
			
		fila.add_child(btn_investigar)
		contenedor.add_child(fila)
		contenedor.add_child(HSeparator.new())

func _on_click_investigar(id_tech: String) -> void:
	var exito = ResearchManager.investigar(id_tech)
	if exito:
		refrescar_lista_investigaciones()


# --- DESBLOQUEO DE BOTONES ---
func actualizar_estado_botones_construccion() -> void:
	if typeof(ResearchManager) == TYPE_NIL: return
		
	if has_node("%BotonFundicion"):
		%BotonFundicion.disabled = not ResearchManager.esta_desbloqueada("tecnologia_fundicion")
	if has_node("%BotonGenerador"):
		%BotonGenerador.disabled = not ResearchManager.esta_desbloqueada("electrificacion")
	if has_node("%BotonAlmacen"):
		%BotonAlmacen.disabled = not ResearchManager.esta_desbloqueada("almacenamiento_avanzado")
	# Si la cinta requiere alguna tecnología en el futuro, puedes añadirla aquí (ej: %BotonCinta.disabled = ...)

func _on_tecnologia_desbloqueada(_id_tech: String) -> void:
	actualizar_estado_botones_construccion()

func _intentar_seleccionar_edificio(datos: EdificioData, id_tech_requerida: String) -> void:
	print("DEBUG -> Intentando construir con ID requerido: '", id_tech_requerida, "'")
	if id_tech_requerida != "":
		if typeof(ResearchManager) != TYPE_NIL:
			var desbloqueada = ResearchManager.esta_desbloqueada(id_tech_requerida)
			print("DEBUG -> ¿Está desbloqueada según ResearchManager?: ", desbloqueada)
			if not desbloqueada:
				print("🔒 Necesitas investigar esta tecnología antes de construir.")
				return
	edificio_seleccionado.emit(datos)


# --- RECURSOS Y DETALLES ---
func _actualizar_recursos_ui(recursos: Dictionary = {}, capacidades: Dictionary = {}) -> void:
	if recursos.is_empty() and typeof(ResourceManager) != TYPE_NIL:
		recursos = ResourceManager.recursos
	
	var cap_default: int = 200
	if typeof(ResourceManager) != TYPE_NIL and "CAPACIDAD_BASE" in ResourceManager:
		cap_default = int(ResourceManager.CAPACIDAD_BASE)
	
	var max_m = int(capacidades.get("madera", cap_default))
	var max_p = int(capacidades.get("piedra", cap_default))
	var max_e = int(capacidades.get("energia", cap_default))
	
	if label_madera: label_madera.text = "Madera: " + str(int(recursos.get("madera", 0))) + "/" + str(max_m)
	if label_piedra: label_piedra.text = "Piedra: " + str(int(recursos.get("piedra", 0))) + "/" + str(max_p)
	if label_energia: label_energia.text = "Energía: " + str(int(recursos.get("energia", 0))) + "/" + str(max_e)
	
	if has_node("%LabelCarbon"):
		var max_c = int(capacidades.get("carbon", cap_default))
		%LabelCarbon.text = " Carbón: " + str(int(recursos.get("carbon", 0))) + "/" + str(max_c)

func mostrar_panel_detalle(edificio: Edificio) -> void:
	print("🔍 [DIAGNÓSTICO] Se ha pulsado el edificio y se intenta abrir el panel. Edificio recibido: ", edificio)
	
	if not edificio or not edificio.datos:
		print("❌ [DIAGNÓSTICO] El edificio o sus datos son nulos (null).")
		return
	
	edificio_actual_inspeccionado = edificio
	
	if has_node("%PanelDetalles"):
		%PanelDetalles.visible = true
		print("✅ [DIAGNÓSTICO] PanelDetalles encontrado y puesto a visible.")
	else:
		print("❌ [DIAGNÓSTICO] NO se encuentra el nodo %PanelDetalles en la escena.")
	
	if has_node("%LabelNombre"):
		%LabelNombre.text = str(edificio.datos.nombre)
		
	if has_node("%LabelNivel"):
		%LabelNivel.text = "Nivel: " + str(edificio.nivel_actual)
		
	if has_node("%LabelProduccion"):
		%LabelProduccion.text = "Prod: " + str(edificio.datos.cantidad_producida) + " " + edificio.datos.tipo_recurso_producido
		
	if has_node("%LabelConsumo"):
		var texto_consumo = "Ninguno"
		if "coste_por_tick" in edificio.datos and edificio.datos.coste_por_tick != null:
			if not edificio.datos.coste_por_tick.is_empty():
				texto_consumo = str(edificio.datos.coste_por_tick)
				
		%LabelConsumo.text = "Consumo: " + texto_consumo

func ocultar_panel_detalle() -> void:
	if has_node("%PanelDetalles"):
		%PanelDetalles.visible = false
		%PanelDetalles.hide()
	edificio_actual_inspeccionado = null

func _on_boton_mejorar_ui_pressed() -> void:
	if is_instance_valid(edificio_actual_inspeccionado):
		if edificio_actual_inspeccionado.has_method("mejorar_edificio") and edificio_actual_inspeccionado.mejorar_edificio():
			mostrar_panel_detalle(edificio_actual_inspeccionado)

func _ready_eventos() -> void:
	if typeof(EventManager) != TYPE_NIL:
		EventManager.evento_iniciado.connect(_on_evento_iniciado)
		EventManager.evento_finalizado.connect(_on_evento_finalizado)

func _on_evento_iniciado(nombre: String, descripcion: String, _duracion: float) -> void:
	print("📺 Interfaz intentando mostrar evento: ", nombre)
	
	if has_node("%PanelEvento") and has_node("%LabelEvento"):
		%LabelEvento.text = "📢 " + nombre + ": " + descripcion
		%PanelEvento.visible = true
		print("✅ Banner mostrado con éxito")
	else:
		print("❌ ERROR: No se encuentran los nodos %PanelEvento o %LabelEvento en la escena")

func _on_evento_finalizado(_id_evento: String) -> void:
	if has_node("%PanelEvento"):
		%PanelEvento.visible = false

func _on_boton_investigacion_pressed() -> void:
	%PanelInvestigacion.visible = true
	refrescar_lista_investigaciones()

func _reproducir_click() -> void:
	if typeof(AudioManager) != TYPE_NIL and sonido_click:
		AudioManager.jugar_sfx(sonido_click)

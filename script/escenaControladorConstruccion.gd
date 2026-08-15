extends Node3D

var bloque_fantasma: MeshInstance3D
var edificio_a_colocar: EdificioData = null
var modo_demolicion: bool = false

func _ready() -> void:
	bloque_fantasma = MeshInstance3D.new()
	bloque_fantasma.mesh = BoxMesh.new()
	bloque_fantasma.mesh.size = Vector3(GridManager.TAMANO_CELDA * 0.98, 1.0, GridManager.TAMANO_CELDA * 0.98)
	
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.0, 1.0, 0.0, 0.5)
	bloque_fantasma.material_override = material
	
	add_child(bloque_fantasma)
	
	# Conectamos con la UI de forma segura
	if has_node("InterfazJuego"):
		var ui = $InterfazJuego
		if not ui.edificio_seleccionado.is_connected(_al_seleccionar_edificio):
			ui.edificio_seleccionado.connect(_al_seleccionar_edificio)
		if not ui.modo_demoler_activado.is_connected(_activar_modo_demoler):
			ui.modo_demoler_activado.connect(_activar_modo_demoler)
		if not ui.modo_cancelar_activado.is_connected(desactivar_modo_actual):
			ui.modo_cancelar_activado.connect(desactivar_modo_actual)
		if not ui.guardar_presionado.is_connected(_al_guardar):
			ui.guardar_presionado.connect(_al_guardar)
		if not ui.cargar_presionado.is_connected(_al_cargar):
			ui.cargar_presionado.connect(_al_cargar)
			
	# Cargar la partida automáticamente al iniciar
	#call_deferred("_al_cargar")


func _process(_delta: float) -> void:
	actualizar_posicion_bloque_fantasma()


func _input(event: InputEvent) -> void:
	# Detectamos tanto clics de ratón como toques en la pantalla (clave para Android)
	var es_clic_o_toque = false
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		es_clic_o_toque = true
	elif event is InputEventScreenTouch and event.pressed:
		es_clic_o_toque = true
		
	if es_clic_o_toque:
		# Si el cursor o el dedo está tocando la interfaz, ignoramos el mundo 3D
		if _esta_el_dedo_o_raton_en_ui():
			return
		intentar_accion_celda()
		
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		desactivar_modo_actual()


func _esta_el_dedo_o_raton_en_ui() -> bool:
	# Comprueba si hay cualquier control (botón, panel, etc.) recibiendo el puntero o si el ratón está sobre la UI
	var viewport = get_viewport()
	return viewport.gui_get_hovered_control() != null

# Función auxiliar para detectar si el cursor está encima de un control de la interfaz
func _esta_el_raton_en_ui() -> bool:
	var viewport = get_viewport()
	var _gui = viewport.gui_get_focused_window() # O comprobamos si hay control bajo el ratón
	# Una forma directa y segura en Godot es comprobar si la interfaz absorbe el evento o si hay un Control mouse-entered
	# Vamos a usar el sistema de GUI de Godot preguntando si hay un control bajo el ratón:
	return viewport.gui_get_hovered_control() != null


func _al_seleccionar_edificio(edificio_data: EdificioData) -> void:
	edificio_a_colocar = edificio_data
	modo_demolicion = false
	bloque_fantasma.visible = true


func _activar_modo_demoler() -> void:
	edificio_a_colocar = null
	modo_demolicion = true
	bloque_fantasma.visible = false


func desactivar_modo_actual() -> void:
	edificio_a_colocar = null
	modo_demolicion = false
	bloque_fantasma.visible = false


func _al_solicitar_mejora(_edificio) -> void:
	pass


func actualizar_posicion_bloque_fantasma() -> void:
	if not edificio_a_colocar:
		return
	
	var camara = get_viewport().get_camera_3d()
	if not camara:
		return
		
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_origin = camara.project_ray_origin(mouse_pos)
	var ray_normal = camara.project_ray_normal(mouse_pos)
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_normal * 1000)
	var result = space_state.intersect_ray(query)
	
	if result:
		var punto_colision = result.position
		var celda = GridManager.mundo_a_celda(punto_colision)
		var pos_mundo = GridManager.celda_a_mundo(celda, 0.0)
		bloque_fantasma.global_position = pos_mundo


func intentar_accion_celda() -> void:
	var camara = get_viewport().get_camera_3d()
	if not camara:
		return
		
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_origin = camara.project_ray_origin(mouse_pos)
	var ray_normal = camara.project_ray_normal(mouse_pos)
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_normal * 1000)
	var result = space_state.intersect_ray(query)
	
	if result:
		var punto_colision = result.position
		var celda = GridManager.mundo_a_celda(punto_colision)
		
		if edificio_a_colocar:
			if not GridManager.esta_ocupada_celda(celda):
				if ResourceManager.gastar_recursos(edificio_a_colocar.coste):
					var nuevo_edificio = Edificio.new()
					nuevo_edificio.inicializar(edificio_a_colocar)
					
					# Llamamos a registrar edificio usando el GridManager original que ya gestiona la posición y el add_child
					var pos_salida = Vector3.ZERO
					if "punto_salida" in nuevo_edificio and nuevo_edificio.punto_salida:
						pos_salida = nuevo_edificio.punto_salida.global_position
						
					GridManager.registrar_edificio(celda, nuevo_edificio, pos_salida)
					print("¡[", edificio_a_colocar.nombre, "] construido en celda: ", celda, "!")
				else:
					print("❌ Recursos insuficientes.")
					
		elif modo_demolicion:
			if GridManager.esta_ocupada_celda(celda):
				GridManager.desregistrar_edificio(celda)


func _al_guardar() -> void:
	SaveManager.guardar_partida()


func _al_cargar() -> void:
	var datos = SaveManager.cargar_partida()
	if datos.is_empty():
		return
		
	# Restaurar recursos
	if datos.has("recursos"):
		ResourceManager.recursos = datos["recursos"]
		
	# Restaurar edificios
	if datos.has("edificios"):
		for info in datos["edificios"]:
			var celda = Vector2i(info["celda_x"], info["celda_y"])
			var ruta_res = info["ruta_recurso"]
			
			if ResourceLoader.exists(ruta_res):
				var datos_edificio: EdificioData = load(ruta_res)
				var nuevo_edificio: Edificio = Edificio.new()
				nuevo_edificio.inicializar(datos_edificio)
				
				if info.has("nivel"):
					nuevo_edificio.nivel_actual = info["nivel"]
				
				var pos_salida = Vector3.ZERO
				if "punto_salida" in nuevo_edificio and nuevo_edificio.punto_salida:
					pos_salida = nuevo_edificio.punto_salida.global_position
					
				GridManager.registrar_edificio(celda, nuevo_edificio, pos_salida)

class_name EdificioData
extends Resource

@export var nombre: String = "Edificio"
@export var coste: Dictionary = {"madera": 10}
enum TipoConstruccion { EDIFICIO, TRANSPORTADOR }
@export var tipo_construccion: TipoConstruccion = TipoConstruccion.EDIFICIO
# Producción
@export var tipo_recurso_producido: String = "madera"
@export var cantidad_producida: int = 1
@export var tasa_produccion: float = 1.0 # Ticks por segundo

# Cadenas de Transformación
@export var coste_por_tick: Dictionary = {} # Ej: {"madera": 2}

# Almacenamiento (Para Almacenes o Depósitos)
@export var capacidad_almacen: Dictionary = {} # Ej: {"madera": 300, "piedra": 300}

# Mejoras
@export var nivel_maximo: int = 3
@export var multiplicador_coste_mejora: float = 1.5
@export var multiplicador_produccion_mejora: float = 1.3

@export var modelo_mesh: Mesh
@export var escena_edificio: PackedScene

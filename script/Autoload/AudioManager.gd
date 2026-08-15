extends Node

# Reproductores de audio en memoria
var reproductor_sfx: AudioStreamPlayer
var reproductor_musica: AudioStreamPlayer


func _ready() -> void:
	# Configurar reproductor para efectos de sonido
	reproductor_sfx = AudioStreamPlayer.new()
	reproductor_sfx.bus = &"SFX" if AudioServer.get_bus_index("SFX") != -1 else &"Master"
	add_child(reproductor_sfx)
	
	# Configurar reproductor para música de fondo
	reproductor_musica = AudioStreamPlayer.new()
	reproductor_musica.bus = &"Music" if AudioServer.get_bus_index("Music") != -1 else &"Master"
	add_child(reproductor_musica)


func jugar_sfx(stream: AudioStream, volumen_db: float = 0.0) -> void:
	if stream == null: return
	
	# Crear reproductor temporal para permitir múltiples sonidos simultáneos
	var asp = AudioStreamPlayer.new()
	asp.stream = stream
	asp.volume_db = volumen_db
	asp.finished.connect(asp.queue_free)
	add_child(asp)
	asp.play()


func jugar_musica(stream: AudioStream, volumen_db: float = -5.0) -> void:
	if stream == null: return
	reproductor_musica.stream = stream
	reproductor_musica.volume_db = volumen_db
	reproductor_musica.play()

extends Node2D

# Audio local del nivel final. No modifica la fisica, las vidas ni el HUD.
const RUTA: String = "res://espacio_jugador/nivel_final/recursos/audio_final/"

@export var activar_audio: bool = true
@export_range(-40.0, 0.0, 0.5) var volumen_musica_db: float = -13.0
@export_range(-40.0, 0.0, 0.5) var volumen_efectos_db: float = -9.0

@onready var nivel: Node2D = get_parent()
@onready var jugador: CharacterBody2D = nivel.get_node("CantunaPlataformas")
@onready var diablo: Node2D = nivel.get_node("Enemigos/DiabloFinal")
@onready var obstaculos: Node2D = nivel.get_node("Obstaculos")
@onready var puntos: Node2D = nivel.get_node("PuntosControl")

var musica: AudioStreamPlayer
var efectos: Dictionary = {}
var fases_aereas: Dictionary = {}
var fase_diablo: int = 0
var en_suelo: bool = false
var velocidad_y_anterior: float = 0.0
var vida_anterior: float = -1.0
var inicializado: bool = false
var terminado: bool = false

func _ready() -> void:
	if not activar_audio:
		set_process(false)
		return
	musica = AudioStreamPlayer.new()
	musica.name = "MusicaPersecucion"
	musica.volume_db = volumen_musica_db
	add_child(musica)
	var pista := load(RUTA + "persecucion.ogg") as AudioStreamOggVorbis
	if pista != null:
		var copia := pista.duplicate() as AudioStreamOggVorbis
		copia.loop = true
		musica.stream = copia
		musica.play()
	for nombre in ["salto", "aterrizaje", "aviso_diablo", "embestida", "aviso_aereo", "caida_proyectil", "impacto", "dano", "victoria", "derrota"]:
		var reproductor := AudioStreamPlayer.new()
		reproductor.stream = load(RUTA + String(nombre) + ".ogg") as AudioStream
		reproductor.max_polyphony = 2
		add_child(reproductor)
		efectos[nombre] = reproductor
	if puntos.has_signal("escape_completado"):
		puntos.connect("escape_completado", _al_escapar)
	print("Audio del nivel final listo")

func _process(delta: float) -> void:
	if not is_instance_valid(jugador) or not is_instance_valid(musica):
		return
	if terminado:
		musica.volume_db = move_toward(musica.volume_db, -60.0, 45.0 * delta)
		if musica.volume_db <= -59.0 and musica.playing:
			musica.stop()
		return
	var vida: float = float(jugador.get("vida_actual"))
	var suelo: bool = jugador.is_on_floor()
	var fase: int = int(diablo.get("presion"))
	if not inicializado:
		vida_anterior = vida
		en_suelo = suelo
		fase_diablo = fase
		inicializado = true
	if vida < vida_anterior:
		sonar("dano", 1.0)
	if jugador.get("muerto") == true:
		finalizar_audio(false)
		return
	if puntos.get("completado") == true:
		finalizar_audio(true)
		return
	if puntos.get("reapareciendo") == true:
		vida_anterior = vida
		fases_aereas.clear()
		en_suelo = suelo
		velocidad_y_anterior = 0.0
		fase_diablo = fase
		return
	# El salto real se reconoce por la velocidad, no por pulsar una tecla.
	if en_suelo and not suelo and jugador.velocity.y < -240.0 and vida >= vida_anterior:
		sonar("salto", -5.0)
	elif not en_suelo and suelo and velocidad_y_anterior > 180.0:
		sonar("aterrizaje", -7.0)
	if fase != fase_diablo:
		if fase == 1:
			sonar("aviso_diablo", 2.0)
		elif fase == 2:
			sonar("embestida", 0.0)
	actualizar_ataques_aereos()
	var etapa: float = clampf(float(diablo.get("tramo_actual")), 0.0, 4.0)
	musica.volume_db = move_toward(musica.volume_db, volumen_musica_db + etapa * 0.6, 4.0 * delta)
	vida_anterior = vida
	en_suelo = suelo
	velocidad_y_anterior = jugador.velocity.y
	fase_diablo = fase

func actualizar_ataques_aereos() -> void:
	var actuales: Dictionary = {}
	var ataques: Array = obstaculos.get("ataques")
	for ataque in ataques:
		var minion = ataque.get("minion")
		if not is_instance_valid(minion):
			continue
		var id: int = minion.get_instance_id()
		var fase: int = int(ataque["fase"])
		var anterior: int = int(fases_aereas.get(id, -1))
		actuales[id] = fase
		if anterior == fase:
			continue
		# Evitar que proyectiles fuera de pantalla saturen el audio.
		if absf(float(ataque["x"]) - jugador.global_position.x) > 850.0:
			continue
		match fase:
			0:
				sonar("aviso_aereo", 0.0)
			1:
				sonar("caida_proyectil", -2.0)
			2:
				if anterior == 1:
					sonar("impacto", -1.0)
	fases_aereas = actuales

func sonar(nombre: String, ajuste_db: float = 0.0) -> void:
	if not efectos.has(nombre):
		return
	var reproductor: AudioStreamPlayer = efectos[nombre]
	if reproductor.stream == null:
		return
	reproductor.volume_db = volumen_efectos_db + ajuste_db
	reproductor.play()

func _al_escapar() -> void:
	finalizar_audio(true)

func finalizar_audio(victoria: bool) -> void:
	if terminado:
		return
	terminado = true
	for nombre in efectos:
		var reproductor: AudioStreamPlayer = efectos[nombre]
		reproductor.stop()
	sonar("victoria" if victoria else "derrota", 1.0)

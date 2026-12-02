extends CharacterBody2D

signal movimiento_terminado

enum Modo { ALEATORIO, CINEMATICA, DETENIDO }

@export var modo_inicial: Modo = Modo.ALEATORIO
@export var velocidad: float = 40.0
@export var velocidad_cinematica: float = 60.0
@export var distancia_maxima: float = 64.0  # radio del deambular aleatorio
@export var tiempo_caminar_min: float = 0.6
@export var tiempo_caminar_max: float = 1.8
@export var tiempo_quieto_min: float = 0.5
@export var tiempo_quieto_max: float = 2.0
@export var tiempo_hablar: float = 2.0  # segundos por defecto

const DIRECCIONES = [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var modo: Modo = Modo.DETENIDO
var inicio: Vector2
var direccion: Vector2 = Vector2.ZERO
var caminando: bool = false
var temporizador: float = 0.0
var destino_cinematica: Vector2


func _ready() -> void:
	inicio = global_position
	if modo_inicial == Modo.ALEATORIO:
		activar_aleatorio(false)
	else:
		detener()


func _physics_process(delta: float) -> void:
	match modo:
		Modo.ALEATORIO:
			_proceso_aleatorio(delta)
		Modo.CINEMATICA:
			_proceso_cinematica(delta)
		Modo.DETENIDO:
			velocity = Vector2.ZERO

# ---------- FUNCIONES QUE LLAMAS DESDE FUERA ----------

# Camina una distancia exacta. Se puede usar con await.
func caminar_distancia(desplazamiento: Vector2, vel: float = 0.0) -> void:
	if vel > 0.0:
		velocidad_cinematica = vel
	destino_cinematica = global_position + desplazamiento
	modo = Modo.CINEMATICA
	_animar(desplazamiento)
	await movimiento_terminado

# Camina hasta una posición global concreta.
func caminar_a(posicion: Vector2) -> void:
	await caminar_distancia(posicion - global_position)

# Vuelve a deambular. Con recentrar = true, el radio se cuenta desde donde está ahora.
func activar_aleatorio(recentrar: bool = true) -> void:
	if recentrar:
		inicio = global_position
	modo = Modo.ALEATORIO
	_quedarse_quieto()

# Se queda parado (por ejemplo durante un diálogo).
func detener() -> void:
	modo = Modo.DETENIDO
	velocity = Vector2.ZERO
	caminando = false
	sprite.stop()
	sprite.frame = 0
	
	# Se queda quieto con la animación de hablar. Se puede usar con await.
func hablar(duracion: float = -1.0) -> void:
	if duracion < 0.0:
		duracion = tiempo_hablar
	detener()
	sprite.play("hablar")
	await get_tree().create_timer(duracion).timeout
	_postura_neutral()

func _postura_neutral() -> void:
	sprite.play("caminar_abajo")
	sprite.stop()
	sprite.frame = 0


# ---------- CINEMÁTICA ----------

func _proceso_cinematica(delta: float) -> void:
	var falta: Vector2 = destino_cinematica - global_position
	if falta.length() <= velocidad_cinematica * delta:
		global_position = destino_cinematica
		_terminar_cinematica()
		return
	velocity = falta.normalized() * velocidad_cinematica
	move_and_slide()
	if get_slide_collision_count() > 0:  # chocó con algo: termina igual
		_terminar_cinematica()


func _terminar_cinematica() -> void:
	detener()
	movimiento_terminado.emit()


# ---------- DEAMBULAR ALEATORIO ----------

func _proceso_aleatorio(delta: float) -> void:
	temporizador -= delta
	if caminando:
		velocity = direccion * velocidad
		move_and_slide()
		if is_on_wall() or global_position.distance_to(inicio) > distancia_maxima:
			_quedarse_quieto()
			return
	else:
		velocity = Vector2.ZERO
	if temporizador <= 0.0:
		if caminando:
			_quedarse_quieto()
		else:
			_empezar_a_caminar()


func _empezar_a_caminar() -> void:
	direccion = _elegir_direccion()
	if direccion == Vector2.ZERO:
		_quedarse_quieto()
		return
	caminando = true
	temporizador = randf_range(tiempo_caminar_min, tiempo_caminar_max)
	_animar(direccion)


func _quedarse_quieto() -> void:
	if sprite.animation == "hablar":
		sprite.animation = "caminar_abajo"
	caminando = false
	velocity = Vector2.ZERO
	temporizador = randf_range(tiempo_quieto_min, tiempo_quieto_max)
	sprite.stop()
	sprite.frame = 0


func _elegir_direccion() -> Vector2:
	var validas: Array[Vector2] = []
	for d in DIRECCIONES:
		var destino: Vector2 = global_position + d * velocidad * tiempo_caminar_max
		if destino.distance_to(inicio) <= distancia_maxima:
			validas.append(d)
	if validas.is_empty():
		var hacia: Vector2 = inicio - global_position
		if absf(hacia.x) > absf(hacia.y):
			return Vector2(signf(hacia.x), 0.0)
		return Vector2(0.0, signf(hacia.y))
	return validas.pick_random()


# ---------- ANIMACIÓN ----------

func _animar(dir: Vector2) -> void:
	if absf(dir.x) > absf(dir.y):
		sprite.play("caminar")
		sprite.flip_h = dir.x < 0.0  # el sprite original mira a la derecha
	else:
		sprite.flip_h = false
		sprite.play("caminar_abajo")  # también se usa para subir

extends CharacterBody2D

enum Estado { CAMINAR, LANZAR, RECOGER }

@export var roca_escena: PackedScene
@export var velocidad: float = 40.0
@export var distancia_izquierda: float = 80.0
@export var distancia_derecha: float = 80.0
@export var tiempo_entre_lanzamientos: float = 2.0
@export var tiempo_con_vision: float = 1.0
@export var tiempo_reaccion: float = 0.4
@export var frame_lanzamiento: int = 2
@export var frame_recoger: int = 5  # frame de "recoger" en que la roca vuelve a la mano
@export var offsets_caminar: Array[Vector2] = []  # uno por cada frame de "caminar"

@onready var giro: Node2D = $Giro
@onready var sprite: AnimatedSprite2D = $Giro/AnimatedSprite2D
@onready var roca_mano: Sprite2D = $Giro/RocaMano
@onready var zona_vision: Area2D = $Giro/ZonaVision
@onready var temporizador: Timer = $TemporizadorLanzar

var gravedad: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var estado: Estado = Estado.CAMINAR
var direccion: int = 1
var limite_izquierdo: float
var limite_derecho: float
var jugador: Node2D = null
var _base_roca: Vector2

func _ready() -> void:
	_base_roca = roca_mano.position
	limite_izquierdo = global_position.x - distancia_izquierda
	limite_derecho = global_position.x + distancia_derecha
	zona_vision.body_entered.connect(_on_vision_entro)
	zona_vision.body_exited.connect(_on_vision_salio)
	temporizador.timeout.connect(_on_temporizador_timeout)
	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_finished.connect(_on_animacion_terminada)
	_cambiar_estado(Estado.CAMINAR)
	temporizador.start(tiempo_entre_lanzamientos)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravedad * delta
	if estado == Estado.CAMINAR:
		velocity.x = direccion * velocidad
		if direccion == 1 and global_position.x >= limite_derecho:
			_girar(-1)
		elif direccion == -1 and global_position.x <= limite_izquierdo:
			_girar(1)
		elif is_on_wall():
			_girar(-direccion)
	else:
		velocity.x = 0.0
	move_and_slide()

func _girar(nueva: int) -> void:
	direccion = nueva
	giro.scale.x = nueva

func _cambiar_estado(nuevo: Estado) -> void:
	estado = nuevo
	match estado:
		Estado.CAMINAR:
			sprite.play("caminar")
			roca_mano.visible = true
		Estado.LANZAR:
			sprite.play("lanzar")
		Estado.RECOGER:
			sprite.play("recoger")
			roca_mano.visible = false  # reaparece en frame_recoger

func _iniciar_lanzamiento() -> void:
	if jugador:
		var dx := jugador.global_position.x - global_position.x
		if dx != 0.0:
			_girar(1 if dx > 0.0 else -1)  # se voltea hacia el jugador
	_cambiar_estado(Estado.LANZAR)

func _lanzar_roca() -> void:
	var roca = roca_escena.instantiate()
	get_parent().add_child(roca)
	roca.global_position = roca_mano.global_position  # sale desde la roca de la mano
	roca.direccion = direccion
	roca_mano.visible = false  # ya no la sostiene

func _on_temporizador_timeout() -> void:
	if estado == Estado.CAMINAR:
		_iniciar_lanzamiento()

func _on_vision_entro(body: Node2D) -> void:
	if body.is_in_group("jugador"):
		jugador = body
		if estado == Estado.CAMINAR and temporizador.time_left > tiempo_reaccion:
			temporizador.start(tiempo_reaccion)  # reacciona rápido al verlo

func _on_vision_salio(body: Node2D) -> void:
	if body == jugador:
		jugador = null

func _on_frame_changed() -> void:
	if sprite.animation == "caminar" and sprite.frame < offsets_caminar.size():
		roca_mano.position = _base_roca + offsets_caminar[sprite.frame]
	if estado == Estado.LANZAR and sprite.animation == "lanzar" and sprite.frame == frame_lanzamiento:
		_lanzar_roca()
	elif estado == Estado.RECOGER and sprite.animation == "recoger" and sprite.frame == frame_recoger:
		roca_mano.visible = true

func _on_animacion_terminada() -> void:
	match sprite.animation:
		"lanzar":
			_cambiar_estado(Estado.RECOGER)
		"recoger":
			_cambiar_estado(Estado.CAMINAR)
			temporizador.start(tiempo_con_vision if jugador else tiempo_entre_lanzamientos)

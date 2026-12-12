
extends CharacterBody2D

enum Estado { CAMINAR, LANZAR, RECOGER }

# CONFIGURACION

@export var roca_escena: PackedScene = preload(
	"res://espacio_jugador/nivel_1/escenas/roca_plataformas.tscn"
)

@export var velocidad: float = 50.0
@export var gravedad: float = 980.0

@export var distancia_izquierda: float = 70.0
@export var distancia_derecha: float = 70.0

@export var distancia_vision: float = 230.0
@export var tolerancia_vertical: float = 45.0

@export var tiempo_entre_lanzamientos: float = 4.0
@export var velocidad_roca: float = 150.0

@export var frame_lanzamiento: int = 2
@export var frame_recoger: int = 5

# REFERENCIAS

@onready var giro: Node2D = $Giro
@onready var sprite: AnimatedSprite2D = $Giro/AnimatedSprite2D
@onready var roca_mano: Sprite2D = $Giro/RocaMano
@onready var zona_vision: Area2D = $Giro/ZonaVision
@onready var temporizador: Timer = $TemporizadorLanzar

# VARIABLES INTERNAS

var estado: Estado = Estado.CAMINAR

var direccion: int = 1

var limite_izquierdo: float
var limite_derecho: float

var jugador: Node2D = null

var tiempo_ataque: float = 0.0
var roca_lanzada: bool = false

var escala_giro: Vector2


func _ready() -> void:

	add_to_group("enemigo")

	escala_giro = giro.scale

	limite_izquierdo = (
		global_position.x - distancia_izquierda
	)

	limite_derecho = (
		global_position.x + distancia_derecha
	)

	zona_vision.monitoring = false
	zona_vision.monitorable = false

	temporizador.stop()

	sprite.frame_changed.connect(
		_al_cambiar_frame
	)

	sprite.animation_finished.connect(
		_al_terminar_animacion
	)

	tiempo_ataque = tiempo_entre_lanzamientos

	cambiar_estado(Estado.CAMINAR)


func _physics_process(delta: float) -> void:

	if not is_on_floor():
		velocity.y += gravedad * delta
	else:
		velocity.y = 0.0

	buscar_jugador()

	tiempo_ataque = maxf(
		0.0,
		tiempo_ataque - delta
	)

	if estado == Estado.CAMINAR:

		patrullar()

		if is_instance_valid(jugador):

			if tiempo_ataque <= 0.0:

				iniciar_lanzamiento()

	else:

		velocity.x = 0.0

	move_and_slide()


# PATRULLAJE

func patrullar() -> void:

	if direccion > 0:

		if global_position.x >= limite_derecho:
			girar(-1)

	elif direccion < 0:

		if global_position.x <= limite_izquierdo:
			girar(1)

	if is_on_wall():
		girar(-direccion)

	# Evitar caer por los bordes

	if is_on_floor():

		if not hay_suelo_delante():

			girar(-direccion)

			if not hay_suelo_delante():

				velocity.x = 0.0
				return

	velocity.x = direccion * velocidad


# DETECTAR BORDES

func hay_suelo_delante() -> bool:

	var origen := global_position + Vector2(
		direccion * 20.0,
		10.0
	)

	var destino := origen + Vector2(
		0.0,
		40.0
	)

	var consulta := PhysicsRayQueryParameters2D.create(
		origen,
		destino
	)

	consulta.collision_mask = 9
	consulta.exclude = [get_rid()]

	var resultado := (
		get_world_2d()
		.direct_space_state
		.intersect_ray(consulta)
	)

	return not resultado.is_empty()


# DETECTAR A CANTUNA

func buscar_jugador() -> void:

	jugador = null

	var candidato := get_tree().get_first_node_in_group(
		"jugador"
	) as Node2D

	if not is_instance_valid(candidato):
		return

	var diferencia := (
		candidato.global_position
		- global_position
	)

	if absf(diferencia.x) > distancia_vision:
		return

	if absf(diferencia.y) > tolerancia_vertical:
		return

	jugador = candidato


# CAMBIAR DIRECCION

func girar(nueva_direccion: int) -> void:

	direccion = nueva_direccion

	giro.scale.x = (
		absf(escala_giro.x) * direccion
	)


# ESTADOS Y ANIMACIONES

func cambiar_estado(nuevo: Estado) -> void:

	estado = nuevo

	match estado:

		Estado.CAMINAR:

			sprite.play("caminar")
			roca_mano.hide()

		Estado.LANZAR:

			velocity.x = 0.0
			roca_lanzada = false

			sprite.stop()
			sprite.play("lanzar")

		Estado.RECOGER:

			roca_mano.hide()

			sprite.stop()
			sprite.play("recoger")


# INICIAR ATAQUE

func iniciar_lanzamiento() -> void:

	if not is_instance_valid(jugador):
		return

	var diferencia_x := (
		jugador.global_position.x
		- global_position.x
	)

	if diferencia_x > 0.0:
		girar(1)

	elif diferencia_x < 0.0:
		girar(-1)

	cambiar_estado(Estado.LANZAR)


# LANZAR PROYECTIL

func lanzar_roca() -> void:

	if roca_lanzada:
		return

	if roca_escena == null:
		return

	roca_lanzada = true

	var roca = roca_escena.instantiate()

	roca.direccion = direccion
	roca.velocidad = velocidad_roca

	get_parent().add_child(roca)

	# Lanzamiento a baja altura

	roca.global_position = (
		global_position + Vector2(
			direccion * 25.0,
			14.0
		)
	)

	roca_mano.hide()


# SINCRONIZAR CON LAS ANIMACIONES

func _al_cambiar_frame() -> void:

	if estado == Estado.LANZAR:

		if sprite.animation == "lanzar":

			if sprite.frame == frame_lanzamiento:

				lanzar_roca()

	elif estado == Estado.RECOGER:

		if sprite.animation == "recoger":

			if sprite.frame == frame_recoger:

				roca_mano.show()


func _al_terminar_animacion() -> void:

	match estado:

		Estado.LANZAR:

			if not roca_lanzada:
				lanzar_roca()

			cambiar_estado(Estado.RECOGER)

		Estado.RECOGER:

			tiempo_ataque = (
				tiempo_entre_lanzamientos
			)

			cambiar_estado(Estado.CAMINAR)


# DIFICULTAD PROGRESIVA

func configurar_dificultad(nivel: int) -> void:

	nivel = clampi(nivel, 1, 4)

	velocidad = 40.0 + nivel * 10.0

	velocidad_roca = (
		120.0 + nivel * 30.0
	)

	tiempo_entre_lanzamientos = maxf(
		2.5,
		4.5 - nivel * 0.5
	)


extends Area2D

@export var velocidad: float = 150.0
@export var tiempo_recto: float = 2.0
@export var gravedad: float = 950.0
@export var dano: int = 1
@export var tiempo_maximo: float = 6.0

const TAMANO_ROCA: float = 44.0
const RADIO_ROCA: float = 17.0
const TAMANO_IMPACTO: float = 52.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var direccion: int = 1
var velocidad_y: float = 0.0
var tiempo: float = 0.0
var destruida: bool = false

var caida_vertical: bool = false
var altura_impacto: float = 0.0


func _ready() -> void:

	if not body_entered.is_connected(_al_impactar):
		body_entered.connect(_al_impactar)

	sprite.show()
	sprite.stop()
	sprite.animation = "roca_caida"
	sprite.frame = 0

	if caida_vertical:

		velocidad_y = 120.0

		sprite.position = Vector2.ZERO
		sprite.offset = Vector2.ZERO
		sprite.centered = true

		ajustar_tamano(TAMANO_ROCA)

		var colision := $CollisionShape2D as CollisionShape2D

		var circulo := CircleShape2D.new()
		circulo.radius = RADIO_ROCA

		colision.shape = circulo
		colision.position = Vector2.ZERO
		colision.scale = Vector2.ONE


func _physics_process(delta: float) -> void:

	if destruida:
		return

	tiempo += delta

	if tiempo >= tiempo_maximo:
		queue_free()
		return

	if caida_vertical:

		velocidad_y += gravedad * delta

		position.y = minf(
			position.y + velocidad_y * delta,
			altura_impacto - RADIO_ROCA
		)

		sprite.rotation += delta * 4.0

		if position.y >= altura_impacto - RADIO_ROCA:
			destruir()

		return

	# Movimiento horizontal original

	if tiempo > tiempo_recto:
		velocidad_y += gravedad * delta

	global_position += Vector2(
		direccion * velocidad,
		velocidad_y
	) * delta

	sprite.rotation += direccion * 6.0 * delta


func ajustar_tamano(tamano: float) -> void:

	var textura := sprite.sprite_frames.get_frame_texture(
		sprite.animation,
		sprite.frame
	)

	if textura == null:
		return

	var dimension := textura.get_size()

	var factor := tamano / maxf(
		dimension.x,
		dimension.y
	)

	sprite.scale = Vector2.ONE * factor


func _al_impactar(cuerpo: Node2D) -> void:

	if destruida:
		return

	if cuerpo.is_in_group("enemigo"):
		return

	if cuerpo.is_in_group("jugador"):

		if cuerpo.has_method("recibir_dano"):

			cuerpo.call_deferred(
				"recibir_dano",
				dano,
				global_position
			)

		destruir()
		return

	if caida_vertical:
		return

	destruir()


func destruir() -> void:

	if destruida:
		return

	destruida = true

	set_deferred("monitoring", false)

	sprite.rotation = 0.0
	sprite.stop()

	sprite.frame = (
		sprite.sprite_frames.get_frame_count(
			"roca_caida"
		) - 1
	)

	if caida_vertical:
		ajustar_tamano(TAMANO_IMPACTO)

	await get_tree().create_timer(0.25).timeout

	queue_free()

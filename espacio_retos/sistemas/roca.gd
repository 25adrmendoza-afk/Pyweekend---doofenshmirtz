extends Area2D

@export var velocidad: float = 220.0
@export var tiempo_recto: float = 2.0  # segundos que va recta antes de caer
@export var gravedad: float = 900.0
@export var dano: int = 1

var direccion: int = 1
var velocidad_y: float = 0.0
var tiempo: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	$VisibleOnScreenNotifier2D.screen_exited.connect(queue_free)
	$AnimatedSprite2D.play("roca_caida")  # usa el nombre de tu animación

func _physics_process(delta: float) -> void:
	tiempo += delta
	if tiempo > tiempo_recto:
		velocidad_y += gravedad * delta
	position += Vector2(direccion * velocidad, velocidad_y) * delta

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemigo"):
		return  # ignora al diablillo que la lanzó
	if body.is_in_group("jugador") and body.has_method("recibir_dano"):
		body.recibir_dano(dano)
	queue_free()  # desaparece al dañar o al chocar con el suelo

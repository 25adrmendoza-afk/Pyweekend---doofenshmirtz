extends Node2D

@export var amplitud_sacudida: float = 0.08 # Radianes (~4.5 grados)
@export var velocidad_sacudida: float = 28.0
@export var duracion_sacudida: float = 0.35
@export var cooldown_paso: float = 0.25

@onready var sprite_arbusto: Node2D = $AnimatedSprite2D
@onready var zona_paso: Area2D = $DeteccionPaso

var tiempo_restante: float = 0.0
var cooldown_restante: float = 0.0
var fase: float = 0.0
var rotacion_base: float = 0.0

func _ready() -> void:
	if sprite_arbusto:
		rotacion_base = sprite_arbusto.rotation

	if zona_paso:
		if not zona_paso.body_entered.is_connected(_on_body_entered):
			zona_paso.body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if cooldown_restante > 0.0:
		cooldown_restante -= delta

	if not sprite_arbusto:
		return

	if tiempo_restante > 0.0:
		tiempo_restante -= delta
		fase += delta * velocidad_sacudida
		# Va perdiendo fuerza de forma suave hasta detenerse
		var factor := clampf(tiempo_restante / duracion_sacudida, 0.0, 1.0)
		sprite_arbusto.rotation = rotacion_base + sin(fase) * amplitud_sacudida * factor
	else:
		sprite_arbusto.rotation = lerp(sprite_arbusto.rotation, rotacion_base, min(1.0, delta * 12.0))

func _on_body_entered(body: Node) -> void:
	if cooldown_restante > 0.0:
		return

	# Si quieres asegurarte de que solo reaccione a Cantuna o a cuerpos con velocidad:
	if body is CharacterBody2D:
		iniciar_sacudida(body)

func iniciar_sacudida(cuerpo: Node2D = null) -> void:
	tiempo_restante = duracion_sacudida
	cooldown_restante = cooldown_paso
	fase = 0.0

	# Si el cuerpo tiene velocidad horizontal, inclina el primer empujón hacia ese lado
	if cuerpo is CharacterBody2D and abs(cuerpo.velocity.x) > 5.0:
		fase = 0.0 if cuerpo.velocity.x > 0.0 else PI

extends Node2D

@export var amplitud_rotacion: float = 0.035 # Radianes (~2 grados)
@export var velocidad_vaiven: float = 4.0
@export var tiempo_movimiento_min: float = 0.8
@export var tiempo_movimiento_max: float = 2.0
@export var tiempo_quieto_min: float = 2.5
@export var tiempo_quieto_max: float = 6.5

@onready var sprite_visual: Node2D = $AnimacionArbol

var rng := RandomNumberGenerator.new()
var moviendose: bool = false
var tiempo_restante: float = 0.0
var fase: float = 0.0
var rotacion_base: float = 0.0

func _ready() -> void:
	rng.randomize()
	if sprite_visual:
		rotacion_base = sprite_visual.rotation
	# Desfase aleatorio inicial para que cada árbol empiece en un momento distinto
	tiempo_restante = rng.randf_range(0.0, tiempo_quieto_max)
	moviendose = rng.randf() < 0.35

func _process(delta: float) -> void:
	tiempo_restante -= delta
	if tiempo_restante <= 0.0:
		moviendose = not moviendose
		if moviendose:
			tiempo_restante = rng.randf_range(tiempo_movimiento_min, tiempo_movimiento_max)
			fase = rng.randf_range(0.0, TAU)
		else:
			tiempo_restante = rng.randf_range(tiempo_quieto_min, tiempo_quieto_max)

	if not sprite_visual:
		return

	if moviendose:
		fase += delta * velocidad_vaiven
		sprite_visual.rotation = rotacion_base + sin(fase) * amplitud_rotacion
	else:
		# Vuelve suavemente a su postura quieta
		sprite_visual.rotation = lerp(sprite_visual.rotation, rotacion_base, min(1.0, delta * 8.0))

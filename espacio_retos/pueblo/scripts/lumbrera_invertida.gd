extends Node2D

@export var energia_minima: float = 0.7
@export var energia_maxima: float = 1.4
@export var duracion_ciclo: float = 1.2
@export var desfase_maximo: float = 0.6

@onready var luz: PointLight2D = get_node_or_null("PointLight2D")

func _ready() -> void:
	if not luz:
		return

	if desfase_maximo > 0.0:
		await get_tree().create_timer(randf_range(0.0, desfase_maximo)).timeout
		if not is_inside_tree() or not luz:
			return

	luz.energy = energia_minima
	var tween := create_tween().set_loops()
	tween.tween_property(luz, "energy", energia_maxima, duracion_ciclo * 0.5)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(luz, "energy", energia_minima, duracion_ciclo * 0.5)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN_OUT)

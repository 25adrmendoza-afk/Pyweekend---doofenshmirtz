extends StaticBody2D

@export var energia_minima: float = 0.85
@export var energia_maxima: float = 1.05
@export var duracion_ciclo: float = 3.0
@export var desfase_maximo: float = 0.6

@onready var luz: PointLight2D = $PointLight2D

var _tiempo: float = 0.0
var _desfase: float = 0.0

func _ready() -> void:
	_desfase = randf_range(0.0, desfase_maximo)

func _process(delta: float) -> void:
	if luz == null:
		return
	_tiempo += delta
	var pulso := (sin((_tiempo + _desfase) * TAU / maxf(0.1, duracion_ciclo)) + 1.0) * 0.5
	luz.energy = lerpf(energia_minima, energia_maxima, pulso)

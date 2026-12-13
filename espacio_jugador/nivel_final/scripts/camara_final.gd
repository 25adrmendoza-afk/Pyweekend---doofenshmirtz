extends Camera2D
@onready var jugador: CharacterBody2D = get_parent().get_node("CantunaPlataformas")
@onready var terreno: Node2D = get_parent().get_node("Terreno")
@export var anticipacion: float = 170.0
@export var suavidad: float = 8.0
func _ready() -> void:
	enabled = true
	zoom = Vector2.ONE
	limit_left = 0
	limit_right = int(terreno.call("obtener_longitud"))
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	position_smoothing_enabled = true
	position_smoothing_speed = suavidad
	global_position = Vector2(jugador.global_position.x + anticipacion,324.0)
	reset_smoothing()
func _physics_process(_delta: float) -> void:
	global_position = Vector2(jugador.global_position.x + anticipacion,324.0)

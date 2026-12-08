extends Node2D

@export var distancia_desde_jugador: float = 66.0
@export var distancia_ocultar: float = 110.0
@export var velocidad_parpadeo: float = 6.0
@export var brillo_minimo: float = 0.55
@export var pulso_escala: float = 0.14

var jugador: Node2D
var objetivo: Node2D
var tiempo: float = 0.0
var eliminada_definitivamente: bool = false

func _ready() -> void:
	add_to_group("flecha_guia")
	await get_tree().process_frame
	jugador = get_tree().get_first_node_in_group("jugador") as Node2D
	objetivo = get_tree().get_first_node_in_group("objetivo_padre") as Node2D

func _process(delta: float) -> void:
	if eliminada_definitivamente or objetivo == null or jugador == null:
		visible = false
		return

	var distancia: float = jugador.global_position.distance_to(objetivo.global_position)
	if distancia <= distancia_ocultar:
		visible = false
		return

	visible = true
	tiempo += delta * velocidad_parpadeo

	var direccion: Vector2 = (objetivo.global_position - jugador.global_position).normalized()
	var radio_actual: float = distancia_desde_jugador + sin(tiempo) * 5.0
	global_position = jugador.global_position + direccion * radio_actual
	rotation = direccion.angle()

	var onda: float = (sin(tiempo) + 1.0) * 0.5
	modulate.a = lerp(brillo_minimo, 1.0, onda)
	var factor_escala: float = 1.0 + sin(tiempo) * pulso_escala
	scale = Vector2(factor_escala, factor_escala)

func desactivar_para_siempre() -> void:
	eliminada_definitivamente = true
	visible = false
	set_process(false)

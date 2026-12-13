
extends Node2D

@onready var diablo = get_parent()

const FASE_AVISO: int = 1
const FASE_EMBESTIDA: int = 2

var fase: int = 0
var tiempo: float = 0.0
var avance: float = 0.0

var posicion_aviso: Vector2 = Vector2.ZERO


func _ready() -> void:

	z_index = 20


func _process(delta: float) -> void:

	tiempo += delta

	fase = int(diablo.get("presion"))

	var jugador = diablo.get("jugador")

	if not is_instance_valid(jugador):
		fase = 0
		queue_redraw()
		return

	if jugador.get("muerto") == true:
		fase = 0
		queue_redraw()
		return

	posicion_aviso = to_local(
		jugador.global_position
		- Vector2(0, 85)
	)

	var duracion: float = maxf(
		0.01,
		float(diablo.get("duracion_aviso"))
	)

	var restante: float = float(
		diablo.get("tiempo_fase")
	)

	avance = clampf(
		1.0 - restante / duracion,
		0.0,
		1.0
	)

	queue_redraw()


func _draw() -> void:

	if fase == FASE_AVISO:

		dibujar_aura()

		dibujar_advertencia()

	elif fase == FASE_EMBESTIDA:

		dibujar_velocidad()


# AURA DEL DIABLO

func dibujar_aura() -> void:

	var radio: float = (
		70.0 + sin(tiempo * 14.0) * 5.0
	)

	draw_circle(
		Vector2.ZERO,
		radio,
		Color(1.0, 0.45, 0.05, 0.13)
	)

	draw_arc(
		Vector2.ZERO,
		radio,
		0.0,
		TAU,
		64,
		Color(1.0, 0.65, 0.10, 0.85),
		3.0,
		true
	)


# EXCLAMACION SOBRE CANTUNA

func dibujar_advertencia() -> void:

	var centro: Vector2 = (
		posicion_aviso
		+ Vector2(0, sin(tiempo * 8.0) * 3.0)
	)

	draw_circle(
		centro,
		20.0,
		Color(0.12, 0.07, 0.03, 0.95)
	)

	draw_circle(
		centro,
		16.0,
		Color(1.0, 0.75, 0.08)
	)

	draw_line(
		centro + Vector2(0, -9),
		centro + Vector2(0, 2),
		Color(0.20, 0.10, 0.03),
		5.0,
		true
	)

	draw_circle(
		centro + Vector2(0, 9),
		2.5,
		Color(0.20, 0.10, 0.03)
	)

	if avance > 0.0:

		draw_arc(
			centro,
			23.0,
			-PI / 2.0,
			-PI / 2.0 + TAU * avance,
			64,
			Color.WHITE,
			4.0,
			true
		)


# LINEAS DE VELOCIDAD

func dibujar_velocidad() -> void:

	for i in range(5):

		var altura: float = (
			-50.0 + i * 25.0
		)

		var longitud: float = (
			35.0 + sin(tiempo * 20.0 + i) * 15.0
		)

		var inicio := Vector2(
			-85.0 - longitud,
			altura
		)

		var final := Vector2(
			-85.0,
			altura
		)

		draw_line(
			inicio,
			final,
			Color(1.0, 0.65, 0.25, 0.65),
			3.0,
			true
		)

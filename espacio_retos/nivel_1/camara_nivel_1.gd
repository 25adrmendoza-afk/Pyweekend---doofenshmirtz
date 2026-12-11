
extends Camera2D

const TAMANO_MAPA := Vector2(1152.0, 648.0)

func _ready() -> void:
	get_viewport().size_changed.connect(ajustar_camara)
	ajustar_camara()

func ajustar_camara() -> void:
	var pantalla := get_viewport_rect().size

	var escala_x := pantalla.x / TAMANO_MAPA.x
	var escala_y := pantalla.y / TAMANO_MAPA.y

	var factor := maxf(escala_x, escala_y)

	zoom = Vector2(factor, factor)
	position = TAMANO_MAPA / 2.0

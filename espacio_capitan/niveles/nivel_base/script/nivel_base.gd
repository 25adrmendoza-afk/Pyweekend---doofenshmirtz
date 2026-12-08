extends Node2D

@export var zoom_objetivo: Vector2 = Vector2(1.8, 1.5)
@export var duracion_zoom: float = 0.8

func _ready() -> void:
	await get_tree().process_frame
	var camara: Camera2D = get_viewport().get_camera_2d()
	if camara == null:
		return

	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(camara, "zoom", zoom_objetivo, duracion_zoom)

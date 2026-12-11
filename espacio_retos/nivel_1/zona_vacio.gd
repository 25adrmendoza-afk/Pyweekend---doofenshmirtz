
extends Area2D


func _ready() -> void:
	body_entered.connect(_al_caer)


func _al_caer(cuerpo: Node2D) -> void:

	if not cuerpo.is_in_group("jugador"):
		return

	if cuerpo.has_method("caer_al_vacio"):
		cuerpo.call_deferred("caer_al_vacio")

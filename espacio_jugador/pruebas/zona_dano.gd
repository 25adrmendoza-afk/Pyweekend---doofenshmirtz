
extends Area2D

@export var dano: int = 1


func _physics_process(_delta: float):

	for cuerpo in get_overlapping_bodies():

		if cuerpo.has_method("recibir_dano"):
			cuerpo.recibir_dano(dano, global_position)

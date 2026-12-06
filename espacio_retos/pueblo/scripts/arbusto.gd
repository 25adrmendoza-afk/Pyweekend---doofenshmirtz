extends Node2D

@export var nombre_animacion: String = "movimiento_arbusto"
@export var animacion_reposo: String = "default"
@export var repetir_mientras_cerca: bool = true

@onready var anim: AnimatedSprite2D = get_node_or_null("AnimacionArbusto") as AnimatedSprite2D
@onready var zona: Area2D = get_node_or_null("ZonaCercania") as Area2D

var cantuna_cerca: bool = false

func _ready() -> void:
	if anim and anim.sprite_frames:
		if anim.sprite_frames.has_animation(animacion_reposo):
			anim.play(animacion_reposo)
		else:
			anim.stop()

	if zona:
		if not zona.body_entered.is_connected(_al_entrar_cuerpo):
			zona.body_entered.connect(_al_entrar_cuerpo)
		if not zona.body_exited.is_connected(_al_salir_cuerpo):
			zona.body_exited.connect(_al_salir_cuerpo)
		if not zona.area_entered.is_connected(_al_entrar_area):
			zona.area_entered.connect(_al_entrar_area)
		if not zona.area_exited.is_connected(_al_salir_area):
			zona.area_exited.connect(_al_salir_area)

	if anim and not anim.animation_finished.is_connected(_al_terminar_animacion):
		anim.animation_finished.connect(_al_terminar_animacion)

func _al_entrar_cuerpo(body: Node) -> void:
	if body is CharacterBody2D:
		cantuna_cerca = true
		_reproducir_movimiento()

func _al_salir_cuerpo(body: Node) -> void:
	if body is CharacterBody2D:
		cantuna_cerca = false
		if not repetir_mientras_cerca:
			return
		_volver_a_reposo()

func _al_entrar_area(area: Area2D) -> void:
	if area.name == "AreaInteraccion" or (area.get_parent() is CharacterBody2D):
		cantuna_cerca = true
		_reproducir_movimiento()

func _al_salir_area(area: Area2D) -> void:
	if area.name == "AreaInteraccion" or (area.get_parent() is CharacterBody2D):
		cantuna_cerca = false
		if repetir_mientras_cerca:
			_volver_a_reposo()

func _reproducir_movimiento() -> void:
	if not anim or not anim.sprite_frames:
		return
	if anim.sprite_frames.has_animation(nombre_animacion):
		anim.play(nombre_animacion)

func _al_terminar_animacion() -> void:
	if not anim or anim.animation != nombre_animacion:
		return
	if repetir_mientras_cerca and cantuna_cerca:
		anim.play(nombre_animacion)
	else:
		_volver_a_reposo()

func _volver_a_reposo() -> void:
	if not anim or not anim.sprite_frames:
		return
	if anim.sprite_frames.has_animation(animacion_reposo):
		anim.play(animacion_reposo)
	else:
		anim.stop()
		anim.frame = 0

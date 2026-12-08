extends Node2D

signal llego_a_destino

@export var velocidad: float = 90.0
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var _objetivo: Vector2
var _moviendo: bool = false

func _ready() -> void:
	poner_quieto()

func caminar_a(destino: Vector2, nombre_anim: String = "caminar_abajo") -> void:
	_objetivo = destino
	_moviendo = true
	set_physics_process(true)
	_reproducir_animacion(nombre_anim)

func regresar_a(destino: Vector2, nombre_anim: String = "regresa") -> void:
	caminar_a(destino, nombre_anim)

func poner_quieto() -> void:
	_moviendo = false
	set_physics_process(false)

	if anim == null or anim.sprite_frames == null:
		return

	anim.process_mode = Node.PROCESS_MODE_ALWAYS
	anim.flip_h = false

	if anim.sprite_frames.has_animation("quieto"):
		anim.animation = "quieto"
		anim.frame = 0
		anim.stop()
	elif anim.sprite_frames.has_animation("caminar_abajo"):
		anim.animation = "caminar_abajo"
		anim.frame = 0
		anim.stop()
	else:
		anim.frame = 0
		anim.stop()

func _reproducir_animacion(nombre_anim: String) -> void:
	if anim == null or anim.sprite_frames == null:
		return

	anim.process_mode = Node.PROCESS_MODE_ALWAYS
	if anim.sprite_frames.has_animation(nombre_anim):
		anim.animation = nombre_anim
		anim.frame = 0
		anim.play(nombre_anim)
	elif anim.sprite_frames.has_animation("caminar_abajo"):
		anim.animation = "caminar_abajo"
		anim.frame = 0
		anim.play("caminar_abajo")

func _physics_process(delta: float) -> void:
	if not _moviendo:
		set_physics_process(false)
		return

	var diff := _objetivo - global_position
	var paso := velocidad * delta

	if diff.length() <= maxf(3.0, paso):
		global_position = _objetivo
		poner_quieto()
		llego_a_destino.emit()
		return

	global_position += diff.normalized() * paso

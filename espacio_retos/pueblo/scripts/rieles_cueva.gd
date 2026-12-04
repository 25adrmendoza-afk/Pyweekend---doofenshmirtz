extends Node2D

@export var nombre_animacion: String = "entrar_cueva"
@export_file("*.tscn") var escena_nivel_uno: String = ""

@onready var carrito_sprite: AnimatedSprite2D = $CarritoYRieles
@onready var zona_activar: Area2D = $ZonaActivarCarrito

var _activado: bool = false

func _ready() -> void:
	if carrito_sprite and carrito_sprite.sprite_frames and carrito_sprite.sprite_frames.has_animation(nombre_animacion):
		carrito_sprite.animation = nombre_animacion
		carrito_sprite.frame = 0
		carrito_sprite.stop()

	if zona_activar:
		zona_activar.body_entered.connect(_on_zona_activar_body_entered)
	if carrito_sprite:
		carrito_sprite.animation_finished.connect(_on_animation_finished)

func _on_zona_activar_body_entered(body: Node2D) -> void:
	if _activado or not body.is_in_group("jugador"):
		return
	iniciar_viaje_cueva()

func iniciar_viaje_cueva() -> void:
	if _activado:
		return
	_activado = true
	if carrito_sprite:
		carrito_sprite.play(nombre_animacion)

func _on_animation_finished() -> void:
	if not carrito_sprite or carrito_sprite.animation != nombre_animacion:
		return
	if escena_nivel_uno != "":
		get_tree().change_scene_to_file(escena_nivel_uno)

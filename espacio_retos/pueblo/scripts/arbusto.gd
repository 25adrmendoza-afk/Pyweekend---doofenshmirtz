extends Area2D

@export var nombre_animacion: String = "movimiento_arbusto"

@onready var anim_sprite: AnimatedSprite2D = $AnimacionArbusto
@onready var sonido_hojas: AudioStreamPlayer2D = get_node_or_null("SonidoHojas")

func _ready() -> void:
	if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation(nombre_animacion):
		anim_sprite.animation = nombre_animacion
		anim_sprite.frame = 0
		anim_sprite.stop()

	body_entered.connect(_on_body_entered)
	if anim_sprite:
		anim_sprite.animation_finished.connect(_on_animation_finished)

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("jugador"):
		return
	if anim_sprite:
		anim_sprite.play(nombre_animacion)
	if sonido_hojas and sonido_hojas.stream:
		sonido_hojas.pitch_scale = randf_range(0.92, 1.08)
		sonido_hojas.play()

func _on_animation_finished() -> void:
	if anim_sprite and anim_sprite.animation == nombre_animacion:
		anim_sprite.frame = 0
		anim_sprite.stop()

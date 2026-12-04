extends StaticBody2D

@export var distancia_salida: float = 80.0
@export var duracion_caminata: float = 1.2
@export var frame_cerrada: int = 5 # Cambia a 0 si reordenas los frames para que 0 sea cerrada

@onready var puerta: AnimatedSprite2D = $Puerta
@onready var zona_puerta: Area2D = $ZonaPuerta
@onready var punto_salida: Marker2D = $Marker2D
@onready var padre: Node2D = get_node_or_null("PadreFranciscano")

var _activado: bool = false
var _jugador_dentro: bool = false

func _ready() -> void:
	if padre:
		padre.visible = false

	# Deja la puerta cerrada al iniciar
	if puerta.sprite_frames and puerta.sprite_frames.has_animation("abrir"):
		puerta.animation = "abrir"
		puerta.frame = frame_cerrada
		puerta.stop()

	zona_puerta.body_entered.connect(_on_zona_puerta_body_entered)
	zona_puerta.body_exited.connect(_on_zona_puerta_body_exited)
	puerta.animation_finished.connect(_on_puerta_animation_finished)

func _unhandled_input(event: InputEvent) -> void:
	if _activado or not _jugador_dentro:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E):
		abrir_puerta()

func _on_zona_puerta_body_entered(body: Node2D) -> void:
	if body.is_in_group("jugador"):
		_jugador_dentro = true

func _on_zona_puerta_body_exited(body: Node2D) -> void:
	if body.is_in_group("jugador"):
		_jugador_dentro = false

func abrir_puerta() -> void:
	if _activado:
		return
	_activado = true
	if frame_cerrada > 0:
		puerta.play_backwards("abrir")
	else:
		puerta.play("abrir")

func _on_puerta_animation_finished() -> void:
	if puerta.animation == "abrir":
		_sacar_padre()

func _sacar_padre() -> void:
	if not padre:
		return
	padre.global_position = punto_salida.global_position
	padre.visible = true

	if padre.has_node("AnimatedSprite2D"):
		padre.get_node("AnimatedSprite2D").play("caminar_abajo")

	var tween := create_tween()
	tween.tween_property(padre, "position:y", padre.position.y + distancia_salida, duracion_caminata)
	tween.finished.connect(func():
		if padre and padre.has_node("AnimatedSprite2D"):
			padre.get_node("AnimatedSprite2D").stop()
	)

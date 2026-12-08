extends CharacterBody2D

@export var velocidad: float = 180.0
@export var fuerza_salto: float = 175.0
@export var gravedad_salto: float = 950.0

@export var sprite_lado_mira_derecha: bool = false
@export var intensidad_respiracion: float = 0.015
@export var ciclo_respiracion: float = 2.5

@onready var visual: Node2D = $Visual
@onready var animacion: AnimatedSprite2D = $Visual/AnimatedSprite2D
@onready var area_interaccion: Area2D = $AreaInteraccion

var ultima_direccion: String = "down"
var escala_sprite_base: Vector2
var posicion_sprite_base: Vector2
var tiempo_respiracion: float = 0.0
var control_activo: bool = true

var altura_salto: float = 0.0
var velocidad_salto: float = 0.0
var esta_saltando: bool = false

var inventario: Array[String] = []
var objeto_cercano: Area2D = null

func _ready() -> void:
	add_to_group("jugador")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	escala_sprite_base = animacion.scale
	posicion_sprite_base = animacion.position

	animacion.flip_h = false
	animacion.play("idle_down")



func _physics_process(delta: float) -> void:

	if not control_activo:
		velocity = Vector2.ZERO
		move_and_slide()
		reposo(delta)
		return

	var direccion := Vector2.ZERO



	# Controles WASD y flechas
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		direccion.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		direccion.y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		direccion.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		direccion.x += 1.0

	# Iniciar salto con ui_accept o acción "saltar" si existe
	var presiono_salto := Input.is_action_just_pressed("ui_accept")
	if InputMap.has_action("saltar") and Input.is_action_just_pressed("saltar"):
		presiono_salto = true

	if presiono_salto and not esta_saltando:
		iniciar_salto(direccion)

	# Movimiento en 8 direcciones
	var mov_normalizado := direccion.normalized()
	velocity = mov_normalizado * velocidad
	move_and_slide()

	# Física del salto y paso por encima de piedras pequeñas (Layer 2)
	actualizar_salto(delta)

	if esta_saltando:
		animar_salto(mov_normalizado)
	elif mov_normalizado != Vector2.ZERO:
		caminar(mov_normalizado)
	else:
		reposo(delta)

	detectar_objetos()

	if InputMap.has_action("interactuar") and Input.is_action_just_pressed("interactuar"):
		if is_instance_valid(objeto_cercano):
			objeto_cercano.interactuar(self)


func iniciar_salto(direccion: Vector2) -> void:
	esta_saltando = true
	velocidad_salto = fuerza_salto
	altura_salto = 0.0
	tiempo_respiracion = 0.0
	animacion.scale = escala_sprite_base
	actualizar_orientacion(direccion)
	# Ignora piedras pequeñas (Layer 2) durante el salto, manteniendo Layer 3 (piedras grandes / casas)
	set_collision_mask_value(2, false)


func actualizar_salto(delta: float) -> void:
	if not esta_saltando:
		return

	altura_salto += velocidad_salto * delta
	velocidad_salto -= gravedad_salto * delta

	if altura_salto <= 0.0:
		altura_salto = 0.0
		velocidad_salto = 0.0
		esta_saltando = false
		animacion.position = posicion_sprite_base
		animacion.scale = escala_sprite_base
		set_collision_mask_value(2, true)


func actualizar_orientacion(direccion: Vector2) -> void:
	if direccion == Vector2.ZERO:
		return

	if abs(direccion.x) > abs(direccion.y):
		ultima_direccion = "side"
		if sprite_lado_mira_derecha:
			animacion.flip_h = direccion.x < 0.0
		else:
			animacion.flip_h = direccion.x > 0.0
	elif direccion.y > 0.0:
		ultima_direccion = "down"
		animacion.flip_h = false
	elif direccion.y < 0.0:
		ultima_direccion = "up"
		animacion.flip_h = false


func animar_salto(direccion: Vector2) -> void:
	actualizar_orientacion(direccion)

	animacion.scale = escala_sprite_base
	animacion.position.x = posicion_sprite_base.x
	animacion.position.y = posicion_sprite_base.y - altura_salto

	var nombre_anim := "jump_" + ultima_direccion
	if animacion.sprite_frames and animacion.sprite_frames.has_animation(nombre_anim):
		animacion.play(nombre_anim)
	elif animacion.sprite_frames and animacion.sprite_frames.has_animation("jump_down"):
		animacion.play("jump_down")
	elif animacion.sprite_frames and animacion.sprite_frames.has_animation("idle_" + ultima_direccion):
		animacion.play("idle_" + ultima_direccion)


func caminar(direccion: Vector2) -> void:
	animacion.scale = escala_sprite_base
	animacion.position = posicion_sprite_base
	tiempo_respiracion = 0.0

	actualizar_orientacion(direccion)
	var nombre_anim := "walk_" + ultima_direccion
	if animacion.sprite_frames and animacion.sprite_frames.has_animation(nombre_anim):
		animacion.play(nombre_anim)


func reposo(delta: float) -> void:
	var nombre_anim := "idle_" + ultima_direccion
	if animacion.sprite_frames and animacion.sprite_frames.has_animation(nombre_anim):
		animacion.play(nombre_anim)

	tiempo_respiracion += delta

	var respiracion := (
		1.0 - cos(
			tiempo_respiracion * TAU / ciclo_respiracion
		)
	) * 0.5 * intensidad_respiracion

	animacion.scale = Vector2(
		escala_sprite_base.x * (1.0 + respiracion * 0.4),
		escala_sprite_base.y * (1.0 + respiracion)
	)

	if animacion.sprite_frames:
		var textura := animacion.sprite_frames.get_frame_texture(
			animacion.animation, animacion.frame
		)
		if textura != null:
			var apoyo := textura.get_height() / 2.0 - 16.0
			animacion.position.y = posicion_sprite_base.y - apoyo * (
				animacion.scale.y - escala_sprite_base.y
			)


func detectar_objetos() -> void:
	var objeto_anterior := objeto_cercano
	objeto_cercano = null

	var distancia_minima: float = INF

	for objeto in area_interaccion.get_overlapping_areas():
		if objeto.is_queued_for_deletion():
			continue
		if not objeto.has_method("interactuar"):
			continue

		var distancia := global_position.distance_to(objeto.global_position)
		if distancia < distancia_minima:
			distancia_minima = distancia
			objeto_cercano = objeto

	if is_instance_valid(objeto_anterior) and objeto_anterior != objeto_cercano:
		objeto_anterior.ocultar_indicador()

	if is_instance_valid(objeto_cercano):
		objeto_cercano.mostrar_indicador()


func recoger_herramienta(id: String) -> bool:
	if inventario.has(id):
		return false

	inventario.append(id)
	print("Herramienta recogida: ", id)
	print("Inventario: ", inventario)
	print("Herramientas recogidas: ", inventario.size())
	return true


extends CharacterBody2D

@export var velocidad: float = 180.0
@export var intensidad_respiracion: float = 0.015
@export var ciclo_respiracion: float = 2.5

@onready var animacion: AnimatedSprite2D = $AnimatedSprite2D

var ultima_direccion: String = "down"
var escala_original: Vector2
var posicion_original: Vector2
var tiempo_respiracion: float = 0.0
var control_activo: bool = true

@onready var area_interaccion: Area2D = $AreaInteraccion

var inventario: Array[String] = []
var objeto_cercano: Area2D = null

func _ready():
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	escala_original = animacion.scale
	posicion_original = animacion.position

	animacion.flip_h = false
	animacion.play("idle_down")


func _physics_process(delta):

	if not control_activo:
		velocity = Vector2.ZERO
		move_and_slide()
		reposo(delta)
		return

	var direccion = Vector2.ZERO


	# Controles WASD y flechas

	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		direccion.y -= 1

	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		direccion.y += 1

	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		direccion.x -= 1

	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		direccion.x += 1

	# Movimiento en ocho direcciones

	velocity = direccion.normalized() * velocidad
	move_and_slide()

	if direccion != Vector2.ZERO:
		caminar(direccion)
	else:
		reposo(delta)
	
	detectar_objetos()

	if Input.is_action_just_pressed("interactuar"):
		if is_instance_valid(objeto_cercano):
			objeto_cercano.interactuar(self)



func caminar(direccion: Vector2):

	# Restaurar el tamaño original
	animacion.scale = escala_original
	animacion.position = posicion_original
	tiempo_respiracion = 0.0

	# Seleccionar orientación

	if direccion.y < 0:
		ultima_direccion = "up"
		animacion.flip_h = false

	elif direccion.y > 0:
		ultima_direccion = "down"
		animacion.flip_h = false

	elif direccion.x != 0:
		ultima_direccion = "side"

		# Invertir cuando camina a la derecha
		animacion.flip_h = direccion.x > 0

	animacion.play("walk_" + ultima_direccion)


func reposo(delta: float):

	# Mantener la última orientación
	animacion.play("idle_" + ultima_direccion)

	# Respiración suave y continua
	tiempo_respiracion += delta

	var respiracion = (
		1.0 - cos(
			tiempo_respiracion * TAU / ciclo_respiracion
		)
	) * 0.5 * intensidad_respiracion

	animacion.scale = Vector2(
		escala_original.x * (1.0 + respiracion * 0.4),
		escala_original.y * (1.0 + respiracion)
	)

	# Mantener los pies alineados
	var textura = animacion.sprite_frames.get_frame_texture(
		animacion.animation, animacion.frame
	)

	if textura != null:
		var apoyo = textura.get_height() / 2.0 - 16.0

		animacion.position.y = posicion_original.y - apoyo * (
			animacion.scale.y - escala_original.y
		)
		

func detectar_objetos():
	var objeto_anterior = objeto_cercano
	objeto_cercano = null

	var distancia_minima: float = INF

	for objeto in area_interaccion.get_overlapping_areas():

		if objeto.is_queued_for_deletion():
			continue

		if not objeto.has_method("interactuar"):
			continue

		var distancia = global_position.distance_to(
			objeto.global_position
		)

		if distancia < distancia_minima:
			distancia_minima = distancia
			objeto_cercano = objeto

	if is_instance_valid(objeto_anterior):
		if objeto_anterior != objeto_cercano:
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

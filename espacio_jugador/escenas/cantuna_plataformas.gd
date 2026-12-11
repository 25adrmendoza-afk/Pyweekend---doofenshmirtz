
extends CharacterBody2D

# CONFIGURACION DEL MOVIMIENTO

@export var velocidad: float = 180.0
@export var gravedad: float = 980.0
@export var fuerza_salto: float = 350.0

# CONFIGURACION DE ESCALERAS

@export var velocidad_escalada: float = 100.0
@export var velocidad_centrado: float = 200.0

# CONFIGURACION DE RESPIRACION

@export var intensidad_respiracion: float = 0.015
@export var ciclo_respiracion: float = 2.5

# REFERENCIAS A NODOS

@onready var animacion: AnimatedSprite2D = $AnimatedSprite2D
@onready var area_interaccion: Area2D = $AreaInteraccion
@onready var detector_escaleras: Area2D = $DetectorEscaleras
@onready var colision_cuerpo: CollisionShape2D = $CollisionShape2D

# VARIABLES DE ANIMACION

var escala_original: Vector2
var posicion_original: Vector2
var tiempo_respiracion: float = 0.0

# VARIABLES DE INVENTARIO

var inventario: Array[String] = []
var objeto_cercano: Area2D = null

# VARIABLES DE MOVIMIENTO

var salto_presionado: bool = false
var salto_en_movimiento: bool = false
var estaba_en_suelo: bool = false
var aterrizando: bool = false
var recogiendo: bool = false

# VARIABLES DE ESCALADA

var escalera_actual: Area2D = null
var escalando: bool = false
var direccion_bloqueada: float = 0.0
var limite_superior: float = 0.0
var limite_inferior: float = 0.0

# SISTEMA DE VIDA

signal vida_cambiada(vida_actual: int, vida_maxima: int)
signal derrotado

@export var vida_maxima: int = 3
@export var tiempo_invulnerabilidad: float = 1.5

var vida_actual: int
var tiempo_proteccion: float = 0.0
var muerto: bool = false
var punto_reaparicion: Vector2

# RETROCESO POR IMPACTO

@export var fuerza_retroceso: float = 120.0
@export var impulso_vertical_dano: float = 180.0
@export var duracion_retroceso: float = 0.40

var tiempo_retroceso: float = 0.0
var direccion_retroceso: float = 0.0
# SISTEMA DE MONEDAS

signal monedas_cambiadas(cantidad: int)

var monedas: int = 0
# CONTROL EXTERNO DEL PERSONAJE

var control_activo: bool = true
func _ready():
	punto_reaparicion = global_position

	vida_actual = vida_maxima
	vida_cambiada.emit(vida_actual, vida_maxima)
	motion_mode = CharacterBody2D.MOTION_MODE_GROUNDED

	escala_original = animacion.scale
	posicion_original = animacion.position

	set_collision_mask_value(4, true)

	animacion.flip_h = false
	animacion.play("idle_side")
	estaba_en_suelo = is_on_floor()

func _physics_process(delta: float):

	if muerto:

		velocity.x = 0.0

		if not is_on_floor():
			velocity.y += gravedad * delta
		else:
			velocity.y = 0.0

		move_and_slide()

		animacion.modulate.a = 1.0

		return

	tiempo_proteccion = maxf(
		tiempo_proteccion - delta,
		0.0
	)

	# Parpadeo durante la invulnerabilidad
	if tiempo_proteccion > 0.0:
		animacion.modulate.a = 0.35 if sin(tiempo_proteccion * 30.0) > 0.0 else 1.0
	else:
		animacion.modulate.a = 1.0
	
	# RETROCESO POR IMPACTO

	if tiempo_retroceso > 0.0:

		tiempo_retroceso = maxf(tiempo_retroceso - delta, 0.0)

		velocity.x = direccion_retroceso * fuerza_retroceso
		velocity.y += gravedad * delta

		move_and_slide()

		restaurar_sprite()
		reproducir_animacion("hurt", "fall_idle")

		salto_presionado = Input.is_physical_key_pressed(KEY_SPACE)
		estaba_en_suelo = is_on_floor()

		return
	
	var direccion: float = 0.0
	
	# Bloqueo durante dialogos y eventos

	if not control_activo:

		velocity.x = 0.0
		recogiendo = false
		aterrizando = false

		if escalando:
			velocity.y = 0.0
			animacion.pause()
		else:
			if not is_on_floor():
				velocity.y += gravedad * delta
			else:
				velocity.y = 0.0

			actualizar_animacion(0.0, delta)

		move_and_slide()

		salto_presionado = Input.is_physical_key_pressed(KEY_SPACE)
		estaba_en_suelo = is_on_floor()

		return

	var direccion_vertical: float = 0.0

	# MOVIMIENTO HORIZONTAL

	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		direccion -= 1.0

	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		direccion += 1.0

	# CONTROLES DE ESCALADA

	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		direccion_vertical -= 1.0

	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		direccion_vertical += 1.0

	# DETECCION DEL SALTO

	var espacio = Input.is_physical_key_pressed(KEY_SPACE)
	var iniciar_salto = espacio and not salto_presionado

	salto_presionado = espacio

	# DETECCION DE ESCALERAS

	detectar_escalera()

	if direccion_vertical != direccion_bloqueada:
		direccion_bloqueada = 0.0

	var salto_desde_escalera = escalando and iniciar_salto

	# SALIR DE LA ESCALERA

	if escalando:
		if not is_instance_valid(escalera_actual) or direccion != 0 or iniciar_salto:

			escalando = false
			velocity.y = 0.0
			direccion_bloqueada = direccion_vertical

	# ENTRAR EN LA ESCALERA

	if not escalando and is_instance_valid(escalera_actual):

		if direccion == 0 and not iniciar_salto:

			if direccion_vertical != 0 and direccion_bloqueada == 0:

				var pies = posicion_pies()

				if direccion_vertical < 0 and pies > limite_superior + 1.0:
					escalando = true

				elif direccion_vertical > 0 and pies < limite_inferior - 1.0:
					escalando = true

	# FISICA DE ESCALADA

	if escalando:

		var diferencia_x = escalera_actual.global_position.x - global_position.x

		velocity.x = clampf(
			diferencia_x / delta,
			-velocidad_centrado,
			velocidad_centrado
		)

		velocity.y = 0.0

		var pies = posicion_pies()

		if direccion_vertical < 0:

			var distancia_superior = maxf(
				pies - (limite_superior - 1.0),
				0.0
			)

			velocity.y = -minf(
				velocidad_escalada,
				distancia_superior / delta
			)

		elif direccion_vertical > 0:

			var distancia_inferior = maxf(
				limite_inferior - pies,
				0.0
			)

			velocity.y = minf(
				velocidad_escalada,
				distancia_inferior / delta
			)

	# FISICA DEL MOVIMIENTO NORMAL

	else:

		velocity.x = direccion * velocidad

		if is_on_floor():
			velocity.y = 0.0

		velocity.y += gravedad * delta

		if iniciar_salto and (is_on_floor() or salto_desde_escalera):
			salto_en_movimiento = abs(direccion) > 0.0
			velocity.y = -fuerza_salto

	# COLISIONES Y MOVIMIENTO

	set_collision_mask_value(4, not escalando)

	move_and_slide()
	var aterrizo = not estaba_en_suelo and is_on_floor()

	if aterrizo:
		salto_en_movimiento = false

		if direccion == 0 and not escalando:
			if animacion.sprite_frames.has_animation("land"):
				if animacion.sprite_frames.get_frame_count("land") > 0:
					aterrizando = true
					animacion.play("land")

	estaba_en_suelo = is_on_floor()

	# FINALIZAR LA ESCALADA

	if escalando:

		var pies = posicion_pies()

		if direccion_vertical < 0 and pies <= limite_superior - 0.95:

			escalando = false
			direccion_bloqueada = -1.0
			velocity = Vector2.ZERO

			set_collision_mask_value(4, true)

		elif direccion_vertical > 0:

			if pies >= limite_inferior - 0.5 or is_on_floor():

				escalando = false
				direccion_bloqueada = 1.0
				velocity = Vector2.ZERO

				set_collision_mask_value(4, true)

	# ANIMACIONES

	# ANIMACIONES

	if escalando:

		aterrizando = false
		restaurar_sprite()
		animacion.flip_h = false

		if animacion.sprite_frames.has_animation("climb"):

			if direccion_vertical < 0:
				animacion.play("climb", 1.0)

			elif direccion_vertical > 0:
				animacion.play("climb", -1.0)

			else:
				if animacion.animation != "climb":
					animacion.play("climb")

				animacion.pause()

		else:
			animacion.play("idle_up")

	else:

		actualizar_animacion(direccion, delta)

	# INTERACCION CON OBJETOS
	recoger_automaticamente()
	detectar_objetos()

	if Input.is_action_just_pressed("interactuar"):

		if is_instance_valid(objeto_cercano):
			objeto_cercano.call("interactuar", self)


# CALCULAR POSICION REAL DE LOS PIES

func posicion_pies() -> float:

	var capsula = colision_cuerpo.shape as CapsuleShape2D

	if capsula == null:
		return global_position.y + 34.0

	return colision_cuerpo.to_global(
		Vector2(0.0, capsula.height / 2.0)
	).y


# DETECTAR ESCALERAS CERCANAS

func detectar_escalera():

	escalera_actual = null

	var distancia_minima: float = INF

	for area in detector_escaleras.get_overlapping_areas():

		if not area.is_in_group("escaleras"):
			continue

		var forma = area.get_node_or_null("CollisionShape2D") as CollisionShape2D

		if forma == null:
			continue

		var rectangulo = forma.shape as RectangleShape2D

		if rectangulo == null:
			continue

		var distancia = absf(
			global_position.x - area.global_position.x
		)

		if distancia < distancia_minima:

			distancia_minima = distancia
			escalera_actual = area

			limite_superior = forma.to_global(
				Vector2(0.0, -rectangulo.size.y / 2.0)
			).y

			limite_inferior = forma.to_global(
				Vector2(0.0, rectangulo.size.y / 2.0)
			).y


# ANIMACIONES DEL PERSONAJE


func actualizar_animacion(direccion: float, delta: float):

	# Orientacion del personaje
	if direccion != 0:
		animacion.flip_h = direccion > 0

	# Animaciones en el aire
	if not is_on_floor():

		recogiendo = false
		aterrizando = false
		restaurar_sprite()

		if velocity.y < 0:

			if salto_en_movimiento:
				reproducir_animacion("jump_move", "idle_side")
			else:
				reproducir_animacion("jump_idle", "idle_side")

		else:

			if salto_en_movimiento:
				reproducir_animacion("fall_move", "idle_side")
			else:
				reproducir_animacion("fall_idle", "idle_side")

	# Caminata
	elif direccion != 0:

		recogiendo = false
		aterrizando = false
		restaurar_sprite()
		animacion.play("walk_side")

	# Recoleccion de herramientas
	elif recogiendo:

		restaurar_sprite()

		if animacion.animation == "pickup" and animacion.is_playing():
			return

		recogiendo = false
		animacion.play("idle_side")

	# Aterrizaje
	elif aterrizando:

		restaurar_sprite()

		if animacion.animation == "land" and animacion.is_playing():
			return

		aterrizando = false
		animacion.play("idle_side")

	# Reposo
	else:

		animacion.play("idle_side")
		respirar(delta)

func reproducir_animacion(nombre: String, alternativa: String):

	var destino: String = alternativa

	if animacion.sprite_frames.has_animation(nombre):
		if animacion.sprite_frames.get_frame_count(nombre) > 0:
			destino = nombre

	if animacion.animation != destino:
		animacion.play(destino)

func restaurar_sprite():

	animacion.scale = escala_original
	animacion.position = posicion_original
	tiempo_respiracion = 0.0


# RESPIRACION AUTOMATICA

func respirar(delta: float):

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

	var apoyo = 192.0

	animacion.position.y = posicion_original.y - apoyo * (
		animacion.scale.y - escala_original.y
	)


# DETECTAR OBJETOS INTERACTIVOS

func detectar_objetos():

	var objeto_anterior = objeto_cercano

	objeto_cercano = null

	var distancia_minima: float = INF

	for objeto in area_interaccion.get_overlapping_areas():
		if objeto.is_queued_for_deletion():
			continue
		if objeto.is_in_group("herramientas"):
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

			if objeto_anterior.has_method("ocultar_indicador"):
				objeto_anterior.call("ocultar_indicador")

	if is_instance_valid(objeto_cercano):

		if objeto_cercano.has_method("mostrar_indicador"):
			objeto_cercano.call("mostrar_indicador")


# INVENTARIO SIN LIMITE


func recoger_herramienta(id: String) -> bool:

	if inventario.has(id):
		return false

	inventario.append(id)

	# Animacion de recoleccion
	if is_on_floor() and not escalando:

		if animacion.sprite_frames.has_animation("pickup"):
			if animacion.sprite_frames.get_frame_count("pickup") > 0:

				recogiendo = true
				aterrizando = false
				restaurar_sprite()

				animacion.stop()
				animacion.play("pickup")

	print("Herramienta recogida: ", id)
	print("Inventario: ", inventario)
	print("Herramientas recogidas: ", inventario.size())

	return true


func recibir_dano(cantidad: int = 1, origen: Vector2 = Vector2.INF):

	if muerto or tiempo_proteccion > 0.0 or cantidad <= 0:
		return

	vida_actual = maxi(vida_actual - cantidad, 0)

	vida_cambiada.emit(vida_actual, vida_maxima)

	print("Vida de Cantuña: ", vida_actual, "/", vida_maxima)

	# Cancelar acciones actuales
	escalando = false
	recogiendo = false
	aterrizando = false

	set_collision_mask_value(4, true)

	
	if vida_actual == 0:

		muerto = true
		velocity = Vector2.ZERO
		tiempo_retroceso = 0.0
		tiempo_proteccion = 0.0

		restaurar_sprite()
		animacion.modulate.a = 1.0

		animacion.stop()
		reproducir_animacion("death", "idle_side")

		derrotado.emit()

		print("Cantuña ha sido derrotado")
		return

	# Activar invulnerabilidad
	tiempo_proteccion = tiempo_invulnerabilidad

	# Determinar direccion del impacto
	if origen == Vector2.INF:

		direccion_retroceso = -1.0 if animacion.flip_h else 1.0

	else:

		direccion_retroceso = signf(global_position.x - origen.x)

		if direccion_retroceso == 0.0:
			direccion_retroceso = -1.0 if animacion.flip_h else 1.0

	# Aplicar retroceso
	tiempo_retroceso = duracion_retroceso

	velocity.x = direccion_retroceso * fuerza_retroceso
	velocity.y = -impulso_vertical_dano

func curar(cantidad: int = 1):

	if muerto or cantidad <= 0:
		return

	vida_actual = mini(vida_actual + cantidad, vida_maxima)

	vida_cambiada.emit(vida_actual, vida_maxima)


func obtener_herramientas() -> Array[String]:
	return inventario.duplicate()


func cantidad_herramientas() -> int:
	return inventario.size()


func entregar_herramientas() -> Array[String]:

	var herramientas_entregadas: Array[String] = inventario.duplicate()

	inventario.clear()

	print("Herramientas entregadas: ", herramientas_entregadas)
	print("Inventario actual: ", inventario)

	return herramientas_entregadas


func recibir_moneda(cantidad: int = 1):

	if cantidad <= 0:
		return

	monedas += cantidad
	monedas_cambiadas.emit(monedas)

	print("Monedas actuales: ", monedas)


func gastar_moneda(cantidad: int = 1) -> bool:

	if cantidad <= 0 or monedas < cantidad:
		return false

	monedas -= cantidad
	monedas_cambiadas.emit(monedas)

	return true


func obtener_monedas() -> int:
	return monedas

func recoger_automaticamente():

	for objeto in area_interaccion.get_overlapping_areas():

		if objeto.is_queued_for_deletion():
			continue

		if not objeto.is_in_group("herramientas"):
			continue

		if objeto.has_method("interactuar"):
			objeto.call("interactuar", self)


# SISTEMA DE CAIDA AL VACIO

func caer_al_vacio() -> void:

	if muerto:
		return

	# Una caida siempre resta una vida
	tiempo_proteccion = 0.0

	# Regresar al punto seguro
	global_position = punto_reaparicion
	velocity = Vector2.ZERO

	# Restablecer el movimiento
	escalando = false
	escalera_actual = null
	direccion_bloqueada = 0.0

	recogiendo = false
	aterrizando = false
	salto_en_movimiento = false
	estaba_en_suelo = false

	set_collision_mask_value(4, true)

	# Utilizar el sistema de dano existente
	recibir_dano(1)

	# Evitar retroceso al reaparecer
	tiempo_retroceso = 0.0
	direccion_retroceso = 0.0
	velocity = Vector2.ZERO

	if not muerto:
		restaurar_sprite()
		animacion.play("idle_side")

	print("Cantuña cayó al vacío")

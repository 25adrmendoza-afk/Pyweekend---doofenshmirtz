extends Node2D

enum Estado { CORRER, VOLAR, ATERRIZAR }
enum Presion { NORMAL, AVISO, EMBESTIDA, RECUPERACION }
@export var distancia_ideal: float = 320.0
@export var distancia_ataque: float = 70.0
@export var distancia_reinicio: float = 350.0
@export var mostrar_diagnostico: bool = false
@export var altura_pies: float = 75.0
@export var altura_vuelo: float = 65.0
@export var dano: int = 1
@export var activar_embestidas: bool = true
@export var duracion_aviso: float = 0.7
@export var duracion_embestida: float = 1.05
@export var duracion_recuperacion: float = 1.30
# Espacio para esquivar un proyectil sin recibir una embestida simultanea.
@export var distancia_maniobra_aerea: float = 220.0
@export var respiro_tras_golpe: float = 2.8
# La embestida es visible, pero no obliga a perder vida al correr bien.
@export var margen_embestida_en_carrera: float = 125.0
@export var distancia_recuperar_camara: float = 410.0
@export var velocidad_vertical: float = 850.0
@export var demora_posarse: float = 0.18
var velocidades: Array[float] = [280,300,320,345,370]
var saltos: Array[float] = [540,550,560,570,580]
var velocidad_embestida: Array[float] = [105,115,125,135,145]
var intervalos_embestida: Array[float] = [5.8,5.4,5.0,4.6,4.2]
@onready var sprite: AnimatedSprite2D = $Giro/AnimatedSprite2D
@onready var nivel: Node2D = get_parent().get_parent()
@onready var jugador: CharacterBody2D = nivel.get_node("CantunaPlataformas")
@onready var terreno: Node2D = nivel.get_node("Terreno")
@onready var obstaculos: Node2D = nivel.get_node("Obstaculos")
var estado: Estado = Estado.CORRER
var presion: Presion = Presion.NORMAL
var tramo_actual: int = 0
var progreso_maximo: float = 0.0
var velocidad_diablo: float = 250.0
var tiempo_inicio: float = 0.8
var tiempo_proteccion: float = 0.0
var tiempo_aterrizaje: float = 0.0
var tiempo_fase: float = 5.0
var color_original: Color = Color.WHITE
var flip_derecha: bool = false
var finalizado: bool = false
var tiempo_respiro_golpe: float = 0.0
var velocidad_real: float = 0.0
var tiempo_quieto: float = 0.0
# Persecucion cercana: evita refugios involuntarios junto a obstaculos.
var tiempo_jugador_lento: float = 0.0
var acecho_cercano: bool = false
# Holgura lateral de los pies del perseguidor.
const MARGEN_PIES_OBSTACULO: float = 30.0
var altura_pendiente: float = INF

# =====================================
# INICIALIZACION
# =====================================

func _ready() -> void:
	add_to_group("enemigo")
	sprite.sprite_frames = sprite.sprite_frames.duplicate() as SpriteFrames
	for a in ["correr","volar"]:
		sprite.sprite_frames.set_animation_loop(a,true)
	sprite.sprite_frames.set_animation_loop("aterrizar",false)
	color_original = sprite.modulate
	flip_derecha = sprite.flip_h
	sprite.play("correr")
	actualizar_altura(0.0)

# =====================================
# CICLO DE PERSECUCION
# =====================================

func _physics_process(delta: float) -> void:
	if finalizado or not is_instance_valid(jugador):
		return
	if jugador.get("muerto") == true:
		finalizar_persecucion()
		return
	actualizar_progresion(delta)
	if tiempo_inicio > 0.0:
		tiempo_inicio -= delta
		return
	tiempo_proteccion = maxf(0.0,tiempo_proteccion-delta)
	tiempo_respiro_golpe = maxf(0.0, tiempo_respiro_golpe - delta)
	actualizar_presion(delta)
	actualizar_persecucion(delta)
	actualizar_altura(delta)
	actualizar_efectos()
	comprobar_ataque()

# =====================================
# DIFICULTAD PROGRESIVA
# =====================================

func actualizar_progresion(delta: float) -> void:
	progreso_maximo = maxf(progreso_maximo,jugador.global_position.x)
	var nuevo: int = clampi(int(terreno.call("obtener_etapa", progreso_maximo)), 0, velocidades.size() - 1)
	if nuevo != tramo_actual:
		tramo_actual = nuevo
		print("Etapa de persecucion: ",tramo_actual+1)
	jugador.set("velocidad",move_toward(float(jugador.get("velocidad")),velocidades[tramo_actual],35.0*delta))
	jugador.set("fuerza_salto",move_toward(float(jugador.get("fuerza_salto")),saltos[tramo_actual],25.0*delta))

# =====================================
# EMBESTIDAS Y AVISOS
# =====================================

func actualizar_presion(delta: float) -> void:
	if not activar_embestidas:
		presion = Presion.NORMAL
		return
	# No encadenar embestidas tras un golpe ni junto a fuego activo.
	if tiempo_respiro_golpe > 0.0 or fuego_en_zona():
		if presion != Presion.EMBESTIDA:
			presion = Presion.NORMAL
			tiempo_fase = maxf(tiempo_fase, 0.8)
			return
	# Si se ha anunciado una caida, reservar la ventana de maniobra.
	# El planificador aereo solo inicia en fase NORMAL.
	if maniobra_aerea_activa():
		if presion == Presion.NORMAL or presion == Presion.AVISO:
			presion = Presion.NORMAL
			tiempo_fase = maxf(tiempo_fase, 0.65)
			return
	tiempo_fase -= delta
	if tiempo_fase > 0.0:
		return
	match presion:
		Presion.NORMAL:
			if absf(jugador.global_position.x-global_position.x) < 190.0 or tiempo_proteccion > 0.0:
				tiempo_fase = 0.3
				return
			presion = Presion.AVISO
			tiempo_fase = duracion_aviso
			if mostrar_diagnostico:
				print("Diablo: PREPARANDO EMBESTIDA")
		Presion.AVISO:
			presion = Presion.EMBESTIDA
			tiempo_fase = duracion_embestida
			if mostrar_diagnostico:
				print("Diablo: EMBESTIDA")
		Presion.EMBESTIDA:
			presion = Presion.RECUPERACION
			tiempo_fase = duracion_recuperacion
		Presion.RECUPERACION:
			presion = Presion.NORMAL
			tiempo_fase = intervalos_embestida[tramo_actual]

# =====================================
# MOVIMIENTO EN AMBOS SENTIDOS
# =====================================

func maniobra_aerea_activa() -> bool:
	if not is_instance_valid(obstaculos):
		return false
	if not obstaculos.has_method("reservar_maniobra_aerea"):
		return false
	return bool(obstaculos.call("reservar_maniobra_aerea"))

func fuego_en_zona() -> bool:
	if not is_instance_valid(obstaculos) or not obstaculos.has_method("hay_fuego_cerca"):
		return false
	return bool(obstaculos.call("hay_fuego_cerca", jugador.global_position.x, 320.0))

func actualizar_persecucion(delta: float) -> void:
	var distancia: float = jugador.global_position.x - global_position.x
	var separacion: float = absf(distancia)
	var sentido: float = signf(distancia)
	if separacion > 5.0:
		sprite.flip_h = flip_derecha if sentido > 0.0 else not flip_derecha

	var base: float = velocidades[tramo_actual]
	var ideal: float = maxf(260.0, distancia_ideal - tramo_actual * 10.0)
	var ajuste: float = clampf((separacion - ideal) * 0.65, -80.0, 150.0)
	var objetivo: float = base - 6.0 + ajuste
	var aceleracion: float = 360.0
	var margen: float = 32.0

	# Medir desplazamiento real, incluso cuando una caja bloquea al jugador.
	# Solo cerrar la distancia tras una breve pausa en suelo firme.
	if jugador.is_on_floor() and absf(jugador.get_real_velocity().x) < base * 0.35 and jugador.get("control_activo") == true:
		tiempo_jugador_lento += delta
	else:
		tiempo_jugador_lento = 0.0
	acecho_cercano = false

	# Al ir hacia atras no se puede burlar al perseguidor.
	if sentido < 0.0:
		objetivo = maxf(objetivo, base + 85.0)

	match presion:
		Presion.AVISO:
			objetivo -= 15.0
		Presion.EMBESTIDA:
			# Aceleracion fuerte, sin atenuarla por la distancia como antes.
			objetivo = maxf(objetivo, base + velocidad_embestida[tramo_actual])
			aceleracion = 750.0
			# Si Cantuna mantiene el ritmo, conservar un margen de reaccion.
			# Si se detiene, tropieza o retrocede, el contacto sigue siendo posible.
			if sentido > 0.0 and jugador.velocity.x >= base * 0.75:
				margen = maxf(margen, margen_embestida_en_carrera)
		Presion.RECUPERACION:
			objetivo -= 55.0
			aceleracion = 600.0

	# Recuperar distancia cuando sale del encuadre, sin teleportarse.
	# No aumentar la presion cerca del jugador.
	if sentido > 0.0 and separacion > distancia_recuperar_camara:
		var extra: float = clampf((separacion - distancia_recuperar_camara) * 0.8 + 65.0, 65.0, 150.0)
		objetivo = maxf(objetivo, base + extra)
		aceleracion = maxf(aceleracion, 500.0)

	# Respetar el respiro despues de recibir dano.
	if sentido > 0.0 and tiempo_respiro_golpe > 0.0:
		margen = maxf(margen, 160.0)
		if separacion < distancia_recuperar_camara:
			objetivo = minf(objetivo, base * 0.70)
		else:
			objetivo = minf(objetivo, base + 55.0)
		aceleracion = maxf(aceleracion, 700.0)

	# Mantener la coordinacion con los proyectiles y el fuego.
	if sentido > 0.0 and (maniobra_aerea_activa() or fuego_en_zona()):
		margen = maxf(margen, distancia_maniobra_aerea)
		if separacion < distancia_recuperar_camara:
			objetivo = minf(objetivo, base - 20.0)
		else:
			objetivo = minf(objetivo, base + 65.0)
		aceleracion = maxf(aceleracion, 600.0)

	# Si Cantuna permanece junto a un obstaculo, avanzar hasta su lado
	# y bajar hacia una superficie real, en vez de esperar sobre el arco.
	# Las ventanas de seguridad tienen prioridad sobre este acercamiento.
	if tiempo_jugador_lento >= 0.25 and separacion <= 145.0 and tiempo_respiro_golpe <= 0.0 and tiempo_proteccion <= 0.0 and float(jugador.get("tiempo_proteccion")) <= 0.0 and not maniobra_aerea_activa() and not fuego_en_zona():
		acecho_cercano = true
		margen = 0.0
		objetivo = maxf(objetivo, 140.0)

	# Una distancia corta no obliga al diablo a retroceder.
	velocidad_diablo = move_toward(velocidad_diablo, maxf(0.0, objetivo), aceleracion * delta)
	var avance: float = minf(velocidad_diablo * delta, maxf(0.0, separacion - margen))
	var anterior_x: float = global_position.x
	var siguiente_x: float = maxf(0.0, global_position.x + sentido * avance)
	# No cruzar la cara de una caja hasta elevar los pies sobre ella.
	altura_pendiente = INF
	var techo: float = techo_en_recorrido(anterior_x, siguiente_x)
	if avance > 0.0 and techo < INF and global_position.y + altura_pies > techo + 0.001:
		altura_pendiente = techo
	else:
		global_position.x = siguiente_x
	velocidad_real = absf(global_position.x - anterior_x) / maxf(delta, 0.0001)
	if velocidad_real < 20.0:
		tiempo_quieto += delta
	else:
		tiempo_quieto = 0.0

# =====================================
# VUELO Y ATERRIZAJE
# =====================================

func actualizar_altura(delta: float) -> void:
	var datos: Vector2 = obtener_datos_vuelo(global_position.x)

	# Antes, quedarse quieto dentro del arco de una caja bloqueaba el
	# estado VOLAR indefinidamente. Posarse si hay una superficie debajo.
	if tiempo_quieto >= demora_posarse or acecho_cercano:
		var apoyo: Vector2 = superficie_de_descanso(global_position.x)
		if apoyo.y > 0.0:
			datos = Vector2(apoyo.x, 0.0)

	# El apoyo de descanso nunca puede anular la altura de una caja.
	var techo: float = techo_en_recorrido(global_position.x, global_position.x)
	if techo < INF:
		datos.x = minf(datos.x, techo)
	if altura_pendiente < INF:
		datos.x = minf(datos.x, altura_pendiente)
		datos.y = 1.0

	var destino_y: float = datos.x - altura_pies
	if delta <= 0.0:
		global_position.y = destino_y
	else:
		global_position.y = move_toward(global_position.y, destino_y, velocidad_vertical * delta)

	# Completar el descenso antes de reproducir el aterrizaje.
	if datos.y > 0.0 or ((estado == Estado.VOLAR or acecho_cercano) and absf(global_position.y - destino_y) > 6.0):
		if estado != Estado.VOLAR:
			cambiar_estado(Estado.VOLAR)
		return
	if estado == Estado.VOLAR:
		tiempo_aterrizaje = 0.35
		cambiar_estado(Estado.ATERRIZAR)
		return
	if estado == Estado.ATERRIZAR:
		tiempo_aterrizaje -= delta
		if tiempo_aterrizaje <= 0.0:
			cambiar_estado(Estado.CORRER)
		return
	if sprite.animation != "correr":
		cambiar_estado(Estado.CORRER)


func superficie_de_descanso(x: float) -> Vector2:
	# x = altura de apoyo; y = 1 si hay superficie solida.
	# Si esta realmente sobre un precipicio, debe seguir volando.
	var tramos: Array = terreno.get("tramos")
	for dato in tramos:
		var t: Vector3 = dato
		if x < t.x or x > t.x + t.z:
			continue
		var piso: float = t.y
		var objetos: Array = obstaculos.get("obstaculos")
		for d in objetos:
			if String(d["tipo"]) == "fuego":
				continue
			if absf(x - float(d["x"])) <= float(d["ancho"]) / 2.0 + MARGEN_PIES_OBSTACULO:
				piso = minf(piso, float(d["y"]) - float(d["alto"]))
		return Vector2(piso, 1.0)
	return Vector2.ZERO

# Altura de la cara superior de cualquier obstaculo solido en el
# recorrido horizontal de los pies. INF significa que no hay obstaculo.
func techo_en_recorrido(desde_x: float, hasta_x: float) -> float:
	var techo: float = INF
	var izquierda: float = minf(desde_x, hasta_x)
	var derecha: float = maxf(desde_x, hasta_x)
	var objetos: Array = obstaculos.get("obstaculos")
	for d in objetos:
		if String(d["tipo"]) == "fuego":
			continue
		var centro: float = float(d["x"])
		var radio: float = float(d["ancho"]) / 2.0 + MARGEN_PIES_OBSTACULO
		if derecha < centro - radio or izquierda > centro + radio:
			continue
		techo = minf(techo, float(d["y"]) - float(d["alto"]))
	return techo


# No permitir dano a traves de cajas, barriles ni paredes del terreno.
func ataque_sin_barrera(origen: Vector2) -> bool:
	var consulta := PhysicsRayQueryParameters2D.create(origen, jugador.global_position, 1)
	consulta.exclude = [jugador.get_rid()]
	consulta.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()

# =====================================
# TRAYECTORIA DE VUELO
# =====================================

func obtener_datos_vuelo(x: float) -> Vector2:
	var tramos: Array = terreno.get("tramos")
	for i in range(tramos.size()-1):
		var actual: Vector3 = tramos[i]
		var siguiente: Vector3 = tramos[i+1]
		var inicio: float = actual.x+actual.z-30.0
		var fin: float = siguiente.x+30.0
		if x >= inicio and x <= fin:
			var p: float = clampf(inverse_lerp(inicio,fin,x),0.0,1.0)
			return Vector2(lerpf(actual.y,siguiente.y,smoothstep(0.0,1.0,p))-sin(p*PI)*altura_vuelo,1.0)
	var extra: float = 0.0
	if obstaculos.has_method("altura_vuelo_obstaculo"):
		extra = float(obstaculos.call("altura_vuelo_obstaculo",x))
	return Vector2(obtener_altura_terreno(x)-extra,1.0 if extra > 0.0 else 0.0)

# =====================================
# GEOMETRIA DEL TERRENO
# =====================================

func obtener_altura_terreno(x: float) -> float:
	var tramos: Array = terreno.get("tramos")
	if tramos.is_empty():
		return 550.0
	for i in range(tramos.size()):
		var t: Vector3 = tramos[i]
		if x >= t.x and x <= t.x+t.z:
			return t.y
		if i < tramos.size()-1:
			var sig: Vector3 = tramos[i+1]
			if x > t.x+t.z and x < sig.x:
				return lerpf(t.y,sig.y,inverse_lerp(t.x+t.z,sig.x,x))
	var extremo: Vector3 = tramos.front() if x < 0.0 else tramos.back()
	return extremo.y

# =====================================
# ANIMACIONES
# =====================================

func cambiar_estado(nuevo: Estado) -> void:
	estado = nuevo
	sprite.stop()
	sprite.speed_scale = 1.0
	match estado:
		Estado.CORRER:
			sprite.play("correr")
		Estado.VOLAR:
			sprite.play("volar")
		Estado.ATERRIZAR:
			sprite.play("aterrizar")
	if mostrar_diagnostico:
		print("Diablo: ", ["CORRIENDO", "VOLANDO", "ATERRIZANDO"][int(estado)], " X: ", global_position.x)

# =====================================
# EFECTOS VISUALES
# =====================================

func actualizar_efectos() -> void:
	sprite.modulate = color_original
	if presion == Presion.AVISO:
		sprite.modulate = color_original.lerp(Color(2.0,1.5,0.4),0.5+sin(tiempo_fase*20.0)*0.5)
	elif presion == Presion.EMBESTIDA:
		sprite.modulate = Color(1.5,0.8,0.65)
	if estado == Estado.CORRER:
		# La animacion representa el movimiento real, no la velocidad deseada.
		# Si se posa y espera, no corre en el mismo sitio.
		if velocidad_real < 20.0:
			sprite.speed_scale = 0.6
		else:
			sprite.speed_scale = clampf(velocidad_real / 280.0, 0.7, 2.2)
	elif estado == Estado.VOLAR:
		sprite.speed_scale = 1.5 if presion == Presion.EMBESTIDA else 1.0
	else:
		sprite.speed_scale = 1.0

# =====================================
# DANO Y PROTECCION
# =====================================

func comprobar_ataque() -> void:
	if tiempo_proteccion > 0.0 or float(jugador.get("tiempo_proteccion")) > 0.0:
		return
	if not jugador.is_physics_processing() or jugador.get("control_activo") == false:
		return
	if jugador.global_position.y > 680.0:
		return
	if absf(jugador.global_position.x-global_position.x) > distancia_ataque:
		return
	# En un acercamiento lento puede atacar desde el borde superior,
	# pero solo si el trayecto hasta Cantuna esta libre de solidos.
	var origen_ataque: Vector2 = global_position
	if acecho_cercano:
		origen_ataque.y += altura_pies * 0.85
	if absf(jugador.global_position.y-origen_ataque.y) > 105.0:
		return
	if not ataque_sin_barrera(origen_ataque):
		return
	jugador.call("recibir_dano",dano,global_position)
	# No teletransportar al diablo tras un golpe normal.
	presion = Presion.RECUPERACION
	tiempo_fase = duracion_recuperacion
	tiempo_respiro_golpe = respiro_tras_golpe
	tiempo_proteccion = maxf(2.8, respiro_tras_golpe)
	print("El diablo alcanzo a Cantuna; respiro: ", tiempo_respiro_golpe, " s")

# =====================================
# REAPARICION LOCAL
# =====================================

func ajustar_tras_reaparicion() -> void:
	tiempo_jugador_lento = 0.0
	acecho_cercano = false
	altura_pendiente = INF
	tiempo_quieto = 0.0
	velocidad_real = 0.0
	var distancia: float = jugador.global_position.x-global_position.x
	if distancia < 220.0:
		global_position.x = maxf(0.0, jugador.global_position.x - clampf(distancia_reinicio, 220.0, 350.0))
		sprite.flip_h = flip_derecha
		cambiar_estado(Estado.CORRER)
		tiempo_aterrizaje = 0.0
		actualizar_altura(0.0)
	presion = Presion.NORMAL
	tiempo_fase = 4.0
	tiempo_inicio = 0.35
	tiempo_respiro_golpe = maxf(2.0, respiro_tras_golpe)
	tiempo_proteccion = tiempo_respiro_golpe
	velocidad_diablo = velocidades[tramo_actual]-25.0
	sprite.modulate = color_original

# =====================================
# REINICIO EXPLICITO
# =====================================

func reiniciar_persecucion() -> void:
	tiempo_jugador_lento = 0.0
	acecho_cercano = false
	altura_pendiente = INF
	tiempo_quieto = 0.0
	velocidad_real = 0.0
	# Reinicio explicito: distinto del ajuste local tras una caida.
	finalizado = false
	progreso_maximo = jugador.global_position.x
	actualizar_progresion(0.0)
	jugador.set("velocidad", velocidades[tramo_actual])
	jugador.set("fuerza_salto", saltos[tramo_actual])
	global_position.x = maxf(0.0, jugador.global_position.x - distancia_reinicio)
	sprite.flip_h = flip_derecha
	cambiar_estado(Estado.CORRER)
	tiempo_aterrizaje = 0.0
	actualizar_altura(0.0)
	ajustar_tras_reaparicion()
	set_physics_process(true)

# =====================================
# FINAL DE LA PERSECUCION
# =====================================

func finalizar_persecucion() -> void:
	finalizado = true
	presion = Presion.NORMAL
	sprite.modulate = color_original
	sprite.stop()
	set_physics_process(false)

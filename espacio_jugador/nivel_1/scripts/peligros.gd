
extends Node2D

@export var roca_escena: PackedScene = preload(
	"res://espacio_jugador/nivel_1/escenas/roca_plataformas.tscn"
)

# ZONAS PERMITIDAS

var zonas: Array[Vector3] = [
	Vector3(125, 460, 190),

	Vector3(230, 390, 320),
	Vector3(560, 680, 320),
	Vector3(930, 1060, 320),

	Vector3(120, 205, 448),
	Vector3(510, 680, 448),
	Vector3(910, 990, 448),

	Vector3(130, 510, 577),
	Vector3(890, 930, 577)
]

# DIFICULTAD PROGRESIVA

var intervalos: Array[float] = [
	0.0, 3.4, 2.6, 2.1, 1.7
]

var avisos: Array[float] = [
	0.0, 0.85, 0.75, 0.65, 0.60
]

var cantidad_rocas: Array[int] = [
	0, 1, 2, 2, 3
]

var dificultad: int = 0
var tiempo_restante: float = 0.0

var avisando: bool = false
var puntos_impacto: Array[Vector2] = []

var tiempo_parpadeo: float = 0.0


func _ready() -> void:

	get_parent().connect(
		"dificultad_actualizada",
		configurar_dificultad
	)


func configurar_dificultad(nivel: int) -> void:

	var anterior := dificultad

	dificultad = clampi(nivel, 0, 4)

	if dificultad == 0:

		avisando = false
		puntos_impacto.clear()
		queue_redraw()
		return

	if anterior == 0:
		tiempo_restante = 1.0

	print("Dificultad de peligros: ", dificultad)


func _process(delta: float) -> void:

	if dificultad == 0:
		return

	tiempo_restante -= delta

	if avisando:

		tiempo_parpadeo += delta

		queue_redraw()

		if tiempo_restante <= 0.0:
			lanzar_rocas()

	else:

		if tiempo_restante <= 0.0:
			preparar_ataque()


# DETECTAR Y ANTICIPAR AL JUGADOR

func preparar_ataque() -> void:

	var jugador := get_tree().get_first_node_in_group(
		"jugador"
	) as CharacterBody2D

	if not is_instance_valid(jugador):

		tiempo_restante = 0.25
		return

	if not jugador.is_on_floor():

		tiempo_restante = 0.20
		return

	var pies: Vector2 = (
		jugador.global_position + Vector2(0, 34)
	)

	if jugador.has_method("posicion_pies"):

		var resultado: Variant = jugador.call(
			"posicion_pies"
		)

		if resultado is Vector2:
			pies = resultado

		elif resultado is float or resultado is int:
			pies.y = float(resultado)

	pies = to_local(pies)

	puntos_impacto.clear()

	# Anticipar el desplazamiento horizontal.

	var velocidad_x: float = jugador.velocity.x

	if absf(velocidad_x) < 10.0:
		velocidad_x = 0.0

	var tiempo_prediccion: float = (
		avisos[dificultad] + 0.10
	)

	var desplazamiento: float = clampf(
		velocidad_x * tiempo_prediccion,
		-190.0,
		190.0
	)

	var objetivo_x: float = (
		pies.x + desplazamiento
	)

	var sentido: float = 1.0

	if velocidad_x < 0.0:
		sentido = -1.0

	# Buscar una superficie valida.

	for zona in zonas:

		if absf(pies.y - zona.z) > 22.0:
			continue

		if objetivo_x < zona.x:
			continue

		if objetivo_x > zona.y:
			continue

		# Primera roca:
		# posicion futura de Cantuna.

		puntos_impacto.append(
			Vector2(objetivo_x, zona.z)
		)

		# Rocas adicionales:
		# bloquean temporalmente parte del recorrido.

		var candidatos: Array[float] = [
			objetivo_x + sentido * 48.0,
			objetivo_x - sentido * 48.0
		]

		for candidato in candidatos:

			if puntos_impacto.size() >= cantidad_rocas[dificultad]:
				break

			if candidato < zona.x:
				continue

			if candidato > zona.y:
				continue

			puntos_impacto.append(
				Vector2(candidato, zona.z)
			)

		break

	if puntos_impacto.is_empty():

		tiempo_restante = 0.20
		return

	avisando = true
	tiempo_parpadeo = 0.0
	tiempo_restante = avisos[dificultad]

	queue_redraw()


# ADVERTENCIA VISUAL

func _draw() -> void:

	if not avisando:
		return

	var intensidad: float = (
		0.65 + sin(tiempo_parpadeo * 22.0) * 0.3
	)

	var color_aviso := Color(
		1.0, 0.12, 0.05, intensidad
	)

	for punto in puntos_impacto:

		# Columna de peligro.

		draw_rect(
			Rect2(
				punto - Vector2(22, 76),
				Vector2(44, 76)
			),
			Color(1.0, 0.1, 0.05, 0.12)
		)

		# Marca sobre el suelo.

		draw_rect(
			Rect2(
				punto - Vector2(24, 5),
				Vector2(48, 5)
			),
			color_aviso
		)

		# Trayectoria.

		draw_line(
			punto - Vector2(0, 76),
			punto - Vector2(0, 8),
			color_aviso,
			2.0
		)

		# Signo de advertencia.

		var centro := punto - Vector2(0, 65)

		draw_circle(
			centro,
			10.0,
			color_aviso
		)

		draw_line(
			centro - Vector2(0, 5),
			centro + Vector2(0, 1),
			Color.WHITE,
			2.5
		)

		draw_circle(
			centro + Vector2(0, 5),
			1.5,
			Color.WHITE
		)


# GENERAR ROCAS

func lanzar_rocas() -> void:

	avisando = false

	for punto in puntos_impacto:

		if roca_escena == null:
			continue

		var roca = roca_escena.instantiate()

		roca.caida_vertical = true
		roca.altura_impacto = punto.y

		roca.direccion = 0
		roca.velocidad = 0.0
		roca.gravedad = 950.0

		roca.scale = Vector2.ONE

		roca.collision_layer = 0
		roca.collision_mask = 33

		roca.monitoring = true
		roca.monitorable = false

		roca.position = (
			punto - Vector2(0, 76)
		)

		add_child(roca)

	puntos_impacto.clear()

	queue_redraw()

	tiempo_restante = maxf(
		0.3,
		intervalos[dificultad] - avisos[dificultad]
	)

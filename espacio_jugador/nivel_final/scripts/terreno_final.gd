
@tool
extends Node2D

const LONGITUD_TOTAL: int = 43920
const INICIOS: Array[int] = [0, 8890, 17600, 26050, 34610]
var tramos: Array[Vector3] = [
	# Etapa 1
	Vector3(0, 550, 1100),
	Vector3(1220, 550, 750),
	Vector3(2110, 500, 650),
	Vector3(2910, 550, 800),
	Vector3(3870, 510, 850),
	Vector3(4890, 460, 650),
	Vector3(5720, 520, 900),
	Vector3(6770, 550, 750),
	Vector3(7680, 500, 1050),
	# Etapa 2
	Vector3(8890, 550, 800),
	Vector3(9870, 500, 660),
	Vector3(10710, 450, 720),
	Vector3(11630, 490, 680),
	Vector3(12500, 550, 850),
	Vector3(13530, 500, 800),
	Vector3(14520, 440, 600),
	Vector3(15320, 490, 850),
	Vector3(16360, 540, 1050),
	# Etapa 3
	Vector3(17600, 500, 750),
	Vector3(18540, 550, 950),
	Vector3(19670, 500, 650),
	Vector3(20490, 450, 580),
	Vector3(21250, 480, 760),
	Vector3(22200, 425, 680),
	Vector3(23060, 490, 800),
	Vector3(24050, 450, 660),
	Vector3(24900, 510, 950),
	# Etapa 4
	Vector3(26050, 520, 800),
	Vector3(27060, 470, 640),
	Vector3(27890, 520, 920),
	Vector3(29010, 500, 610),
	Vector3(29820, 450, 570),
	Vector3(30600, 500, 660),
	Vector3(31460, 550, 750),
	Vector3(32420, 490, 700),
	Vector3(33340, 500, 1050),
	# Etapa 5
	Vector3(34610, 550, 750),
	Vector3(35580, 490, 720),
	Vector3(36500, 440, 650),
	Vector3(37360, 500, 780),
	Vector3(38350, 550, 850),
	Vector3(39420, 490, 650),
	Vector3(40300, 530, 900),
	Vector3(41420, 470, 720),
	Vector3(42370, 550, 1550),
]

@export var profundidad: float = 400.0

@export var color_superficie: Color = Color(
	0.55, 0.51, 0.44
)

@export var color_tierra: Color = Color(
	0.24, 0.23, 0.22
)


func _ready() -> void:

	if not Engine.is_editor_hint():
		generar_colisiones()

	queue_redraw()


func generar_colisiones() -> void:

	for i in range(tramos.size()):

		var tramo := tramos[i]

		var cuerpo := StaticBody2D.new()

		cuerpo.name = "Plataforma_" + str(i + 1)

		cuerpo.collision_layer = 1
		cuerpo.collision_mask = 0

		cuerpo.position = Vector2(
			tramo.x + tramo.z / 2.0,
			tramo.y + profundidad / 2.0
		)

		var colision := CollisionShape2D.new()

		var forma := RectangleShape2D.new()

		forma.size = Vector2(
			tramo.z,
			profundidad
		)

		colision.shape = forma

		cuerpo.add_child(colision)

		add_child(cuerpo)


func _draw() -> void:

	for tramo in tramos:

		draw_rect(
			Rect2(
				Vector2(tramo.x, tramo.y),
				Vector2(tramo.z, profundidad)
			),
			color_tierra
		)

		draw_rect(
			Rect2(
				Vector2(tramo.x, tramo.y),
				Vector2(tramo.z, 14)
			),
			color_superficie
		)

		draw_line(
			Vector2(tramo.x, tramo.y),
			Vector2(tramo.x + tramo.z, tramo.y),
			Color(0.75, 0.70, 0.60),
			3.0
		)

		for x in range(0, int(tramo.z), 55):

			var inicio := Vector2(
				tramo.x + x,
				tramo.y + 15
			)

			draw_line(
				inicio,
				inicio + Vector2(12, 30),
				Color(0.38, 0.36, 0.32),
				2.0
			)


func obtener_etapa(x: float) -> int:
	for i in range(INICIOS.size()-1,-1,-1):
		if x >= INICIOS[i]:
			return i
	return 0

func obtener_longitud() -> int:

	return LONGITUD_TOTAL

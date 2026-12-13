extends Node2D

# Solo presentacion. No interviene en la fisica ni en el HUD.
@export var parallax_montanas: float = 0.16
@export var parallax_escenario: float = 0.48
@export var ancho_transicion: float = 900.0

const RUTA := "res://espacio_jugador/nivel_final/recursos/arte_final/"
var cielos: Array[Texture2D] = []
var escenarios: Array[Texture2D] = []
var limites: Array[float] = [0.0]
var centro: Vector2 = Vector2.ZERO
var vista: Vector2 = Vector2(1152, 648)
var etapa: int = 0
var mezcla: float = 0.0

@onready var nivel: Node2D = get_parent()
@onready var camara: Camera2D = nivel.get_node("CamaraFinal")
@onready var terreno: Node2D = nivel.get_node("Terreno")

func _ready() -> void:
	z_index = -30
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for i in range(1, 6):
		cielos.append(load(RUTA + "cielo_%d.png" % i) as Texture2D)
		escenarios.append(load(RUTA + "escena_%d.png" % i) as Texture2D)
	# Leer los limites del terreno real, sin duplicar posiciones.
	var anterior: int = 0
	for dato in terreno.get("tramos"):
		var tramo: Vector3 = dato
		var actual: int = int(terreno.call("obtener_etapa", tramo.x))
		if actual > anterior:
			limites.append(tramo.x)
			anterior = actual
	actualizar_fondo()

func _process(_delta: float) -> void:
	actualizar_fondo()

func actualizar_fondo() -> void:
	centro = camara.get_screen_center_position()
	vista = get_viewport_rect().size / camara.zoom
	global_position = centro
	etapa = 0
	mezcla = 0.0
	for i in range(1, mini(limites.size(), 5)):
		var inicio: float = limites[i] - ancho_transicion * 0.5
		var fin: float = limites[i] + ancho_transicion * 0.5
		if centro.x >= fin:
			etapa = i
		elif centro.x >= inicio:
			etapa = i - 1
			mezcla = smoothstep(inicio, fin, centro.x)
			break
		else:
			break
	queue_redraw()

func _draw() -> void:
	if cielos.size() != 5 or escenarios.size() != 5:
		return
	var siguiente: int = mini(etapa + 1, 4)
	# Cielo opaco y transicion gradual entre ambientes.
	dibujar_capa(cielos[etapa], parallax_montanas, 1.0)
	if mezcla > 0.0:
		dibujar_capa(cielos[siguiente], parallax_montanas, mezcla)
	# Luna que se transforma en sol cerca del desenlace.
	var amanecer: float = 0.0
	if etapa == 4:
		amanecer = 1.0
	elif etapa == 3:
		amanecer = mezcla
	var posicion_astro := Vector2(vista.x * 0.30, -vista.y * 0.32)
	var radio: float = vista.y * 0.058
	var color_astro: Color = Color("#e3e6db").lerp(Color("#ffe1a0"), amanecer)
	for i in range(5, 0, -1):
		draw_circle(posicion_astro, radio + i * 9.0, Color(color_astro, 0.022), true, -1.0, true)
	draw_circle(posicion_astro, radio, color_astro, true, -1.0, true)
	# Edificios y rocas cercanos, con desplazamiento independiente.
	dibujar_capa(escenarios[etapa], parallax_escenario, 1.0 - mezcla)
	if mezcla > 0.0:
		dibujar_capa(escenarios[siguiente], parallax_escenario, mezcla)

func dibujar_capa(textura: Texture2D, factor: float, opacidad: float) -> void:
	if textura == null or opacidad <= 0.0:
		return
	var escala_capa: float = vista.y / float(textura.get_height())
	var ancho: float = textura.get_width() * escala_capa
	if ancho <= 0.0:
		return
	var origen: float = -vista.x * 0.5 - fposmod(centro.x * factor, ancho)
	var y: float = -vista.y * 0.5
	var cantidad: int = ceili(vista.x / ancho) + 2
	for i in range(cantidad):
		var rectangulo := Rect2(origen + i * ancho, y, ancho + 0.5, vista.y)
		draw_texture_rect(textura, rectangulo, false, Color(1, 1, 1, opacidad))

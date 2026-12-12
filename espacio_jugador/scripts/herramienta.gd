
extends Area2D

signal herramienta_recogida(id: String)

# CONFIGURACION DE LA HERRAMIENTA

@export var nombre_herramienta: String = "Martillo"
@export var id_herramienta: String = "martillo"
@export var textura_herramienta: Texture2D

# CONFIGURACION DE APARICION

@export var activa_al_inicio: bool = true

# CONFIGURACION DEL RESPLANDOR

@export var activar_resplandor: bool = true
@export var radio_resplandor: float = 35.0
@export var velocidad_parpadeo: float = 3.0
@export var intensidad_resplandor: float = 0.65
@export var altura_flotacion: float = 3.0
@export var velocidad_flotacion: float = 2.5

@export var color_resplandor: Color = Color(
	1.0, 0.82, 0.25, 1.0
)

# REFERENCIAS

@onready var sprite: Sprite2D = $Sprite2D
@onready var indicador: Label = $Indicador

# VARIABLES INTERNAS

var recogida: bool = false
var activa: bool = true
var tiempo: float = 0.0
var posicion_original_sprite: Vector2
var resplandor: Sprite2D


func _ready():

	indicador.hide()

	if textura_herramienta != null:
		sprite.texture = textura_herramienta

	posicion_original_sprite = sprite.position

	crear_resplandor()

	if activa_al_inicio:
		activar()
	else:
		desactivar()


# EFECTOS VISUALES

func _process(delta: float):

	if recogida or not activa:
		return

	tiempo += delta

	# Movimiento suave de flotacion

	sprite.position.y = posicion_original_sprite.y + (
		sin(tiempo * velocidad_flotacion)
		* altura_flotacion
	)

	# Resplandor intermitente

	if activar_resplandor and is_instance_valid(resplandor):

		var pulso: float = (
			sin(tiempo * velocidad_parpadeo) + 1.0
		) / 2.0

		resplandor.modulate.a = (
			0.20 + pulso * intensidad_resplandor
		)

		var escala_pulso: float = 0.90 + pulso * 0.20

		resplandor.scale = Vector2.ONE * escala_pulso

		resplandor.position = sprite.position


# CREAR RESPLANDOR DORADO

func crear_resplandor() -> void:

	var gradiente := Gradient.new()

	gradiente.offsets = PackedFloat32Array([
		0.0,
		0.35,
		0.70,
		1.0
	])

	gradiente.colors = PackedColorArray([
		Color(
			color_resplandor.r,
			color_resplandor.g,
			color_resplandor.b,
			0.85
		),
		Color(
			color_resplandor.r,
			color_resplandor.g,
			color_resplandor.b,
			0.45
		),
		Color(
			color_resplandor.r,
			color_resplandor.g,
			color_resplandor.b,
			0.15
		),
		Color(
			color_resplandor.r,
			color_resplandor.g,
			color_resplandor.b,
			0.0
		)
	])

	var textura_luz := GradientTexture2D.new()

	textura_luz.gradient = gradiente

	textura_luz.width = maxi(
		2, int(radio_resplandor * 2.0)
	)

	textura_luz.height = textura_luz.width

	textura_luz.fill = GradientTexture2D.FILL_RADIAL

	textura_luz.fill_from = Vector2(0.5, 0.5)
	textura_luz.fill_to = Vector2(1.0, 0.5)

	resplandor = Sprite2D.new()
	resplandor.name = "Resplandor"

	resplandor.texture = textura_luz
	resplandor.position = sprite.position

	var material_luz := CanvasItemMaterial.new()

	material_luz.blend_mode = (
		CanvasItemMaterial.BLEND_MODE_ADD
	)

	resplandor.material = material_luz

	add_child(resplandor)

	move_child(resplandor, 0)

	resplandor.visible = activar_resplandor


# ACTIVAR HERRAMIENTA

func activar() -> void:

	if recogida:
		return

	activa = true
	tiempo = 0.0

	show()

	set_deferred("monitorable", true)

	set_process(true)

	if is_instance_valid(resplandor):
		resplandor.visible = activar_resplandor


# DESACTIVAR HERRAMIENTA

func desactivar() -> void:

	activa = false

	hide()

	set_deferred("monitorable", false)

	set_process(false)

	if is_instance_valid(indicador):
		indicador.hide()


# INDICADORES DE INTERACCION

func mostrar_indicador():

	if not recogida and activa:
		indicador.show()


func ocultar_indicador():

	indicador.hide()


# RECOLECCION

func interactuar(jugador):

	if recogida or not activa:
		return

	if not jugador.has_method("recoger_herramienta"):
		return

	if jugador.recoger_herramienta(id_herramienta):

		recogida = true
		activa = false

		indicador.hide()

		hide()

		set_deferred("monitorable", false)

		# Avisar al controlador del nivel

		herramienta_recogida.emit(id_herramienta)

		queue_free()

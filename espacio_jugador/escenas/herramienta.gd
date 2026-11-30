
extends Area2D

@export var nombre_herramienta: String = "Martillo"
@export var id_herramienta: String = "martillo"
@export var textura_herramienta: Texture2D

@onready var sprite: Sprite2D = $Sprite2D
@onready var indicador: Label = $Indicador

var recogida: bool = false


func _ready():
	indicador.hide()

	if textura_herramienta != null:
		sprite.texture = textura_herramienta


func mostrar_indicador():
	if not recogida:
		indicador.show()


func ocultar_indicador():
	indicador.hide()


func interactuar(jugador):
	if recogida:
		return

	if jugador.recoger_herramienta(id_herramienta):
		recogida = true
		indicador.hide()
		queue_free()


extends Area2D

@export var herramientas_requeridas: int = 3

@onready var indicador: Label = $Label

var herramientas_depositadas: Array[String] = []
var recompensa_entregada: bool = false


func _ready():
	indicador.hide()


func mostrar_indicador():
	indicador.show()


func ocultar_indicador():
	indicador.hide()


func interactuar(jugador):

	if recompensa_entregada:
		print("La recompensa ya fue entregada")
		return

	if jugador.cantidad_herramientas() == 0:
		print("No tienes herramientas para entregar")
		return

	var entregadas = jugador.entregar_herramientas()

	for herramienta in entregadas:

		if not herramientas_depositadas.has(herramienta):
			herramientas_depositadas.append(herramienta)

	print("Herramientas depositadas: ",
		herramientas_depositadas.size(),
		"/", herramientas_requeridas)

	if herramientas_depositadas.size() >= herramientas_requeridas:

		recompensa_entregada = true

		jugador.recibir_moneda(1)

		print("Todas las herramientas entregadas")
		print("Moneda de recompensa obtenida")

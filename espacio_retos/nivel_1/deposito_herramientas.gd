
extends Area2D

signal deposito_actualizado(cantidad: int, total: int)
signal deposito_completado

@export var total_herramientas: int = 7
@export var recompensa_monedas: int = 1

var herramientas_depositadas: Array[String] = []
var completado: bool = false


func interactuar(jugador: Node) -> void:

	if not jugador.is_in_group("jugador"):
		return

	if completado:
		print("El deposito ya esta completo.")
		return

	if not jugador.has_method("entregar_herramientas"):
		return

	if not jugador.has_method("recibir_moneda"):
		return

	var entregadas: Array[String] = jugador.call(
		"entregar_herramientas"
	)

	if entregadas.is_empty():
		print("No tienes herramientas para depositar.")
		return

	for id in entregadas:

		if not herramientas_depositadas.has(id):
			herramientas_depositadas.append(id)

	print(
		"Herramientas depositadas: ",
		herramientas_depositadas.size(),
		"/",
		total_herramientas
	)

	deposito_actualizado.emit(
		herramientas_depositadas.size(),
		total_herramientas
	)

	if herramientas_depositadas.size() >= total_herramientas:

		completado = true

		jugador.call(
			"recibir_moneda",
			recompensa_monedas
		)

		print("¡Todas las herramientas depositadas!")
		print("¡Moneda conseguida!")

		deposito_completado.emit()

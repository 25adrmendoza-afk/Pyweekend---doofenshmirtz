
extends Node2D

signal progreso_actualizado(recogidas: int, total: int)
signal dificultad_actualizada(dificultad: int)
signal recoleccion_completada

@onready var contenedor_herramientas: Node2D = $Herramientas

var herramientas: Array[Area2D] = []

var indice_actual: int = 0
var total_herramientas: int = 0
var herramientas_recogidas: int = 0
var dificultad_actual: int = 0

var recoleccion_finalizada: bool = false


func _ready() -> void:

	preparar_herramientas()

	if total_herramientas > 0:
		mostrar_siguiente_herramienta()


# PREPARAR TODAS LAS HERRAMIENTAS

func preparar_herramientas() -> void:

	herramientas.clear()

	for nodo in contenedor_herramientas.get_children():

		if not nodo is Area2D:
			continue

		if not nodo.has_method("activar"):
			continue

		if not nodo.has_method("desactivar"):
			continue

		if not nodo.has_signal("herramienta_recogida"):
			continue

		herramientas.append(nodo)

		nodo.desactivar()

		nodo.herramienta_recogida.connect(
			_al_recoger_herramienta
		)

	total_herramientas = herramientas.size()

	print("Nivel 1 iniciado")
	print("Total de herramientas: ", total_herramientas)


# MOSTRAR UNA SOLA HERRAMIENTA

func mostrar_siguiente_herramienta() -> void:

	if indice_actual >= total_herramientas:
		return

	var herramienta_actual = herramientas[indice_actual]

	if not is_instance_valid(herramienta_actual):
		return

	herramienta_actual.activar()

	print(
		"Herramienta disponible: ",
		herramienta_actual.nombre_herramienta
	)

	actualizar_dificultad()


# CUANDO CANTUNA RECOGE UNA HERRAMIENTA

func _al_recoger_herramienta(id: String) -> void:

	if recoleccion_finalizada:
		return

	herramientas_recogidas += 1
	indice_actual += 1

	print("Herramienta obtenida: ", id)

	print(
		"Progreso del nivel: ",
		herramientas_recogidas,
		"/",
		total_herramientas
	)

	progreso_actualizado.emit(
		herramientas_recogidas,
		total_herramientas
	)

	if herramientas_recogidas >= total_herramientas:

		recoleccion_finalizada = true

		print("Todas las herramientas recogidas")
		print("Regresa al deposito")

		recoleccion_completada.emit()

		return

	# Activar la siguiente herramienta

	call_deferred("mostrar_siguiente_herramienta")


# DIFICULTAD PROGRESIVA

func actualizar_dificultad() -> void:

	var nueva_dificultad: int = mini(
		4,
		int(floor(herramientas_recogidas / 2.0))
	)

	if nueva_dificultad == dificultad_actual:
		return

	dificultad_actual = nueva_dificultad

	print("Dificultad actual: ", dificultad_actual)

	dificultad_actualizada.emit(dificultad_actual)

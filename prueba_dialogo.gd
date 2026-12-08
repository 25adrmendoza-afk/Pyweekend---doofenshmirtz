extends Node

func _ready() -> void:
	var r: int = await Dialogo.mostrar([
		{"quien": "Padre Franciscano", "texto": "Cantuña, la comunidad necesita una iglesia."},
		{"quien": "Cantuña", "texto": "Acepto el reto, padre."},
		{"quien": "Padre Franciscano", "texto": "No tienes mucho tiempo, hijo."},
	], ["Tomar el trabajo"])
	print("Elegiste: ", r)

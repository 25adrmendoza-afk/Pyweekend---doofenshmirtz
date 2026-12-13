extends Node2D

# Revestimiento visual independiente. El terreno conserva sus colisiones.
const RUTA := "res://espacio_jugador/nivel_final/recursos/arte_final/"
var materiales: Array[Texture2D] = []
var coronas: Array[Color] = [Color("#a3947e"), Color("#b0a28b"), Color("#a38a7b"), Color("#91a098"), Color("#d0ab81")]
@onready var terreno: Node2D = get_parent().get_node("Terreno")

func _ready() -> void:
	z_index = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for i in range(1, 6):
		materiales.append(load(RUTA + "suelo_%d.png" % i) as Texture2D)
	queue_redraw()

func _draw() -> void:
	if materiales.size() != 5:
		return
	var profundidad: float = float(terreno.get("profundidad"))
	for dato in terreno.get("tramos"):
		var tramo: Vector3 = dato
		var etapa: int = clampi(int(terreno.call("obtener_etapa", tramo.x)), 0, 4)
		var textura: Texture2D = materiales[etapa]
		if textura == null:
			continue
		var ancho_tile: float = float(textura.get_width())
		var alto_tile: float = float(textura.get_height())
		var x: float = 0.0
		while x < tramo.z:
			var ancho: float = minf(ancho_tile, tramo.z - x)
			var y: float = 0.0
			while y < profundidad:
				var alto: float = minf(alto_tile, profundidad - y)
				draw_texture_rect_region(textura, Rect2(tramo.x + x, tramo.y + y, ancho, alto), Rect2(0, 0, ancho, alto))
				y += alto
			x += ancho
		# Borde de contacto claramente visible para medir los saltos.
		var corona: Color = coronas[etapa]
		draw_rect(Rect2(tramo.x, tramo.y, tramo.z, 13), corona.darkened(0.24))
		draw_line(Vector2(tramo.x, tramo.y + 1), Vector2(tramo.x + tramo.z, tramo.y + 1), corona.lightened(0.2), 3.0)
		for j in range(0, int(tramo.z), 43):
			draw_line(Vector2(tramo.x + j, tramo.y + 4), Vector2(tramo.x + j, tramo.y + 13), corona.darkened(0.42), 2.0)
		# Los bordes de los precipicios tienen contraste adicional.
		draw_line(Vector2(tramo.x, tramo.y + 13), Vector2(tramo.x, tramo.y + profundidad), corona.darkened(0.47), 4.0)
		draw_line(Vector2(tramo.x + tramo.z - 2, tramo.y + 13), Vector2(tramo.x + tramo.z - 2, tramo.y + profundidad), corona.darkened(0.62), 4.0)

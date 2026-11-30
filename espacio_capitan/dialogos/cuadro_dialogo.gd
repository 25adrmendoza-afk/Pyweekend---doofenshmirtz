extends CanvasLayer

signal terminado(indice: int)

@onready var panel: PanelContainer = %Panel
@onready var nombre: Label = %Nombre
@onready var texto: RichTextLabel = %Texto
@onready var opciones_box: HBoxContainer = %Opciones

var activo := false
var lineas: Array = []
var opciones: Array = []
var indice := 0
var escribiendo := false
var esperando_opcion := false
var tween: Tween

func _ready() -> void:
	panel.hide()

func mostrar(lineas_nuevas: Array, opciones_nuevas: Array = []) -> int:
	lineas = lineas_nuevas
	opciones = opciones_nuevas
	indice = 0
	activo = true
	_congelar_jugador(true)
	panel.show()
	_mostrar_linea()
	var elegido: int = await terminado
	return elegido

func _mostrar_linea() -> void:
	var l: Dictionary = lineas[indice]
	nombre.text = l.get("quien", "")
	texto.text = l.get("texto", "")
	texto.visible_ratio = 0.0
	escribiendo = true
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(texto, "visible_ratio", 1.0, maxf(0.3, texto.text.length() * 0.03))
	tween.finished.connect(func(): escribiendo = false)

func _unhandled_input(event: InputEvent) -> void:
	if not activo or esperando_opcion:
		return
	if event.is_action_pressed("interactuar") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if escribiendo:
			tween.kill()
			texto.visible_ratio = 1.0
			escribiendo = false
		else:
			indice += 1
			if indice < lineas.size():
				_mostrar_linea()
			else:
				_fin_lineas()

func _fin_lineas() -> void:
	if opciones.is_empty():
		_cerrar(-1)
		return
	esperando_opcion = true
	for c in opciones_box.get_children():
		c.queue_free()
	for i in opciones.size():
		var b := Button.new()
		b.text = opciones[i]
		b.pressed.connect(func(): _cerrar(i))
		opciones_box.add_child(b)
	opciones_box.show()
	opciones_box.get_child(0).grab_focus()

func _cerrar(eleccion: int) -> void:
	opciones_box.hide()
	panel.hide()
	esperando_opcion = false
	terminado.emit(eleccion)
	await get_tree().create_timer(0.2).timeout
	activo = false
	_congelar_jugador(false)

func _congelar_jugador(congelar: bool) -> void:
	var j := get_tree().get_first_node_in_group("jugador")
	if j and "control_activo" in j:
		j.control_activo = not congelar

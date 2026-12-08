extends CanvasLayer

signal terminado(indice: int)

@export var flip_cantuna_derecha: bool = true
@export var flip_padre_izquierda: bool = false

@onready var panel: PanelContainer = %Panel
@onready var nombre: Label = %Nombre
@onready var texto: RichTextLabel = %Texto
@onready var opciones_box: HBoxContainer = %Opciones
@onready var retrato_izq: AnimatedSprite2D = _buscar_retrato_izq()
@onready var retrato_der: AnimatedSprite2D = _buscar_retrato_der()

var activo := false
var lineas: Array = []
var opciones: Array = []
var indice := 0
var escribiendo := false
var esperando_opcion := false
var tween: Tween
var _personaje_actual := ""
var _emocion_actual := "hablar"

func _buscar_retrato_izq() -> AnimatedSprite2D:
	for n in ["RetratoIzquierda", "RetratoIzq", "RetratoAnimado"]:
		var found := get_node_or_null(n) as AnimatedSprite2D
		if found != null:
			return found
	return null

func _buscar_retrato_der() -> AnimatedSprite2D:
	for n in ["RetratoDerecha", "RetratoDer", "RetratoAnimado2"]:
		var found := get_node_or_null(n) as AnimatedSprite2D
		if found != null:
			return found
	return null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.hide()
	if retrato_izq:
		retrato_izq.process_mode = Node.PROCESS_MODE_ALWAYS
		retrato_izq.hide()
	if retrato_der:
		retrato_der.process_mode = Node.PROCESS_MODE_ALWAYS
		retrato_der.hide()

func mostrar(lineas_nuevas: Array, opciones_nuevas: Array = []) -> int:
	lineas = lineas_nuevas
	opciones = opciones_nuevas
	indice = 0
	activo = true
	get_tree().paused = true
	_congelar_jugador(true)
	panel.show()
	_preparar_retratos_duelo()
	_mostrar_linea()
	var elegido: int = await terminado
	return elegido

func _preparar_retratos_duelo() -> void:
	if retrato_izq:
		retrato_izq.show()
		_aplicar_anim_base(retrato_izq, "padre", "reposo", flip_padre_izquierda)
		_marcar_hablante(retrato_izq, false)
	if retrato_der:
		retrato_der.show()
		_aplicar_anim_base(retrato_der, "cantuna", "reposo", flip_cantuna_derecha)
		_marcar_hablante(retrato_der, false)

func _mostrar_linea() -> void:
	var l: Dictionary = lineas[indice]
	_personaje_actual = str(l.get("quien", "")).strip_edges()
	_emocion_actual = str(l.get("emocion", "hablar")).strip_edges()
	if _emocion_actual.is_empty():
		_emocion_actual = "hablar"

	nombre.text = _personaje_actual
	texto.text = l.get("texto", "")
	texto.visible_ratio = 0.0
	escribiendo = true

	_actualizar_turno_habla(_personaje_actual, _emocion_actual, true)

	if tween:
		tween.kill()
	tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var duracion := maxf(0.5, texto.text.length() * 0.035)
	tween.tween_property(texto, "visible_ratio", 1.0, duracion)
	tween.finished.connect(func():
		escribiendo = false
		_actualizar_turno_habla(_personaje_actual, _emocion_actual, false)
	)

func _unhandled_input(event: InputEvent) -> void:
	if not activo or esperando_opcion:
		return
	if event.is_action_pressed("interactuar") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if escribiendo:
			if tween:
				tween.kill()
			texto.visible_ratio = 1.0
			escribiendo = false
			_actualizar_turno_habla(_personaje_actual, _emocion_actual, false)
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
	if retrato_izq:
		retrato_izq.stop()
		retrato_izq.hide()
	if retrato_der:
		retrato_der.stop()
		retrato_der.hide()
	esperando_opcion = false
	get_tree().paused = false
	_congelar_jugador(false)
	terminado.emit(eleccion)
	activo = false

func _congelar_jugador(congelar: bool) -> void:
	var j := get_tree().get_first_node_in_group("jugador")
	if j and "control_activo" in j:
		j.control_activo = not congelar

func _normalizar_clave(quien: String) -> String:
	var limpio := quien.to_lower().strip_edges()
	limpio = limpio.replace("ú", "u").replace("á", "a").replace("é", "e").replace("í", "i").replace("ó", "o")
	if limpio.contains("cantuna") or limpio.contains("cantu"):
		return "cantuna"
	if limpio.contains("padre") or limpio.contains("franciscano"):
		return "padre"
	if limpio.contains("diablo") or limpio.contains("demonio"):
		return "diablo"
	return limpio

func _actualizar_turno_habla(quien: String, emocion: String, esta_hablando: bool) -> void:
	var clave := _normalizar_clave(quien)
	var es_cantuna := (clave == "cantuna")
	var clave_otro := clave if not es_cantuna else "padre"
	if clave_otro.is_empty():
		clave_otro = "padre"

	# Izquierda: Padre (o el otro personaje si no es Cantuña)
	if retrato_izq:
		retrato_izq.show()
		if not es_cantuna:
			_marcar_hablante(retrato_izq, esta_hablando)
			if esta_hablando:
				_reproducir_anim_personaje(retrato_izq, clave_otro, emocion, flip_padre_izquierda)
			else:
				_aplicar_anim_base(retrato_izq, clave_otro, "reposo", flip_padre_izquierda)
		else:
			_marcar_hablante(retrato_izq, false)
			_aplicar_anim_base(retrato_izq, "padre", "reposo", flip_padre_izquierda)

	# Derecha: Cantuña
	if retrato_der:
		retrato_der.show()
		if es_cantuna:
			_marcar_hablante(retrato_der, esta_hablando)
			if esta_hablando:
				_reproducir_anim_personaje(retrato_der, "cantuna", emocion, flip_cantuna_derecha)
			else:
				_aplicar_anim_base(retrato_der, "cantuna", "reposo", flip_cantuna_derecha)
		else:
			_marcar_hablante(retrato_der, false)
			_aplicar_anim_base(retrato_der, "cantuna", "reposo", flip_cantuna_derecha)

func _reproducir_anim_personaje(nodo: AnimatedSprite2D, base: String, emocion: String, flip_base: bool) -> void:
	if nodo == null or nodo.sprite_frames == null:
		return
	var emp := emocion.to_lower().strip_edges()
	var candidatos: PackedStringArray = [
		"%s_%s" % [base, emp],
		"%s_hablar" % base,
		"%s_habla" % base,
		"%s_hablar_1" % base
	]
	for anim_nombre in candidatos:
		if nodo.sprite_frames.has_animation(anim_nombre):
			nodo.sprite_frames.set_animation_loop(anim_nombre, true)
			nodo.flip_h = flip_base
			nodo.play(anim_nombre)
			return

func _aplicar_anim_base(nodo: AnimatedSprite2D, base: String, estado: String, flip_base: bool = false) -> void:
	if nodo == null or nodo.sprite_frames == null:
		return
	var candidatos: PackedStringArray = [
		"%s_%s" % [base, estado],
		"%s_reposo" % base,
		"%s_hablar" % base,
		"%s_habla" % base
	]
	for anim_nombre in candidatos:
		if nodo.sprite_frames.has_animation(anim_nombre):
			nodo.flip_h = flip_base
			nodo.animation = anim_nombre
			nodo.frame = 0
			nodo.stop()
			return

func _marcar_hablante(nodo: AnimatedSprite2D, activo_hablando: bool) -> void:
	if nodo == null:
		return
	if activo_hablando:
		nodo.modulate = Color(1.0, 1.0, 1.0, 1.0)
		nodo.z_index = 2
	else:
		nodo.modulate = Color(0.55, 0.55, 0.55, 0.85)
		nodo.z_index = 1

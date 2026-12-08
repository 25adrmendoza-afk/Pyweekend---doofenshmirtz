extends StaticBody2D

@export var escena_padre: PackedScene
@export var escena_dialogo: PackedScene
@export var distancia_salida: float = 28.0
@export var duracion_caminar: float = 0.75
@export var frame_cerrada: int = 0

@export_group("Encuentro")
@export var acercar_cantuna: bool = true
@export var duracion_acercamiento_cantuna: float = 0.55
@export var separacion_x_cantuna: float = 18.0
@export var offset_y_cantuna: float = 6.0
@export var anim_frente_cantuna: String = "idle_down"
@export var lineas_encuentro: Array[Dictionary] = [
	{"quien": "Padre", "texto": "Cantuña, veo que ya estás aquí. ¿Cómo va esa obra?", "emocion": "hablar"},
	{"quien": "Cantuña", "texto": "Avanzando, padre... aunque el tiempo apremia.", "emocion": "hablar"}
]

@export_group("Regreso del Padre")
@export var regresar_padre_al_terminar: bool = true
@export var ocultar_padre_al_volver: bool = true
@export var cerrar_puerta_al_volver: bool = true

@onready var puerta: AnimatedSprite2D = $Puerta
@onready var zona_puerta: Area2D = $ZonaPuerta
@onready var punto_salida: Marker2D = $Marker2D

var _activado: bool = false
var _jugador_dentro: bool = false
var _padre_instancia: Node2D = null
var _posicion_inicial_padre: Vector2 = Vector2.ZERO
var _sprite_cantuna: AnimatedSprite2D = null
var _tween_regreso: Tween = null
var _regreso_iniciado: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("objetivo_padre")

	if puerta and puerta.sprite_frames and puerta.sprite_frames.has_animation("abrir"):
		puerta.process_mode = Node.PROCESS_MODE_ALWAYS
		puerta.animation = "abrir"
		puerta.frame = frame_cerrada
		puerta.stop()

	if zona_puerta:
		if not zona_puerta.body_entered.is_connected(_on_zona_puerta_body_entered):
			zona_puerta.body_entered.connect(_on_zona_puerta_body_entered)
		if not zona_puerta.body_exited.is_connected(_on_zona_puerta_body_exited):
			zona_puerta.body_exited.connect(_on_zona_puerta_body_exited)

func _unhandled_input(event: InputEvent) -> void:
	if _activado or not _jugador_dentro:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interactuar") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E):
		get_viewport().set_input_as_handled()
		abrir_puerta()

func _on_zona_puerta_body_entered(body: Node2D) -> void:
	if body.is_in_group("jugador"):
		_jugador_dentro = true

func _on_zona_puerta_body_exited(body: Node2D) -> void:
	if body.is_in_group("jugador"):
		_jugador_dentro = false

func abrir_puerta() -> void:
	if _activado:
		return
	_activado = true
	_regreso_iniciado = false
	_desactivar_flecha_guia()
	_set_control_jugador(false)
	_reproducir_anim_puerta(true)

	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_interval(0.25)
	await t.finished

	_iniciar_salida()

func _reproducir_anim_puerta(abriendo: bool) -> void:
	if puerta == null or puerta.sprite_frames == null:
		return
	if abriendo:
		if puerta.sprite_frames.has_animation("abrir"):
			puerta.animation = "abrir"
			if frame_cerrada == 0:
				puerta.play("abrir")
			else:
				puerta.play_backwards("abrir")
	else:
		if puerta.sprite_frames.has_animation("cerrar"):
			puerta.play("cerrar")
		elif puerta.sprite_frames.has_animation("abrir"):
			puerta.animation = "abrir"
			if frame_cerrada == 0:
				puerta.play_backwards("abrir")
			else:
				puerta.play("abrir")

func _desactivar_flecha_guia() -> void:
	var flecha := get_tree().get_first_node_in_group("flecha_guia")
	if flecha != null and flecha.has_method("desactivar_para_siempre"):
		flecha.desactivar_para_siempre()

func _set_control_jugador(activo: bool) -> void:
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador and "control_activo" in jugador:
		jugador.control_activo = activo

func _calcular_destino_cantuna(jugador: Node2D, pos_final_padre: Vector2) -> Vector2:
	var destino := Vector2(pos_final_padre.x + separacion_x_cantuna, pos_final_padre.y + offset_y_cantuna)
	if not (jugador is CharacterBody2D):
		return destino
	var cuerpo := jugador as CharacterBody2D
	if not cuerpo.test_move(cuerpo.global_transform, destino - cuerpo.global_position):
		return destino
	var candidatos: Array[Vector2] = [
		Vector2(pos_final_padre.x - separacion_x_cantuna, pos_final_padre.y + offset_y_cantuna),
		Vector2(pos_final_padre.x + separacion_x_cantuna, pos_final_padre.y + offset_y_cantuna + 10.0),
		Vector2(pos_final_padre.x, pos_final_padre.y + offset_y_cantuna + 14.0)
	]
	for cand in candidatos:
		if not cuerpo.test_move(cuerpo.global_transform, cand - cuerpo.global_position):
			return cand
	return destino

func _reproducir_anim_npc(anim_nombre: String) -> void:
	if _padre_instancia == null or not is_instance_valid(_padre_instancia):
		return
	var sp := _padre_instancia.find_child("*", true, false) as AnimatedSprite2D
	if sp and sp.sprite_frames:
		sp.process_mode = Node.PROCESS_MODE_ALWAYS
		sp.flip_h = false
		if sp.sprite_frames.has_animation(anim_nombre):
			sp.animation = anim_nombre
			sp.frame = 0
			sp.play(anim_nombre)
		elif anim_nombre == "regresa" and sp.sprite_frames.has_animation("caminar_arriba"):
			sp.animation = "caminar_arriba"
			sp.frame = 0
			sp.play("caminar_arriba")
		elif sp.sprite_frames.has_animation("caminar_abajo"):
			sp.animation = "caminar_abajo"
			sp.frame = 0
			sp.play("caminar_abajo")

func _aplicar_poses(jugador: Node2D) -> void:
	if _padre_instancia != null and is_instance_valid(_padre_instancia):
		if _padre_instancia.has_method("set_physics_process"):
			_padre_instancia.set_physics_process(false)
		var sp_padre := _padre_instancia.find_child("*", true, false) as AnimatedSprite2D
		if sp_padre and sp_padre.sprite_frames and sp_padre.sprite_frames.has_animation("quieto"):
			sp_padre.process_mode = Node.PROCESS_MODE_ALWAYS
			sp_padre.flip_h = false
			sp_padre.animation = "quieto"
			sp_padre.frame = 0
			sp_padre.stop()

	if jugador != null and is_instance_valid(jugador):
		if _sprite_cantuna == null:
			_sprite_cantuna = jugador.find_child("*", true, false) as AnimatedSprite2D
		if _sprite_cantuna and _sprite_cantuna.sprite_frames:
			_sprite_cantuna.process_mode = Node.PROCESS_MODE_ALWAYS
			_sprite_cantuna.flip_h = false
			var anim_obj := anim_frente_cantuna.strip_edges()
			if anim_obj.is_empty():
				anim_obj = "idle_down"
			if _sprite_cantuna.sprite_frames.has_animation(anim_obj):
				_sprite_cantuna.animation = anim_obj
				_sprite_cantuna.frame = 0
				_sprite_cantuna.stop()

func _iniciar_salida() -> void:
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D

	if escena_padre != null:
		_padre_instancia = escena_padre.instantiate() as Node2D
		if _padre_instancia != null:
			_padre_instancia.process_mode = Node.PROCESS_MODE_ALWAYS
			if _padre_instancia.has_method("set_physics_process"):
				_padre_instancia.set_physics_process(false)
			var contenedor := get_parent() if get_parent() != null else get_tree().current_scene
			contenedor.add_child(_padre_instancia)
			_padre_instancia.global_position = punto_salida.global_position if punto_salida != null else global_position
			_posicion_inicial_padre = _padre_instancia.global_position
			_padre_instancia.visible = true
			_padre_instancia.z_index = 100

	var pos_final_padre := Vector2(_posicion_inicial_padre.x, _posicion_inicial_padre.y + distancia_salida)

	var tween_cantuna: Tween = null
	var destino_cantuna := Vector2.ZERO
	_sprite_cantuna = null

	if acercar_cantuna and jugador != null:
		destino_cantuna = _calcular_destino_cantuna(jugador, pos_final_padre)
		_sprite_cantuna = jugador.find_child("*", true, false) as AnimatedSprite2D
		if _sprite_cantuna and _sprite_cantuna.sprite_frames:
			var anim_walk := "walk_side" if _sprite_cantuna.sprite_frames.has_animation("walk_side") else "walk_down"
			if _sprite_cantuna.sprite_frames.has_animation(anim_walk):
				_sprite_cantuna.flip_h = destino_cantuna.x < jugador.global_position.x
				_sprite_cantuna.play(anim_walk)
		tween_cantuna = create_tween()
		tween_cantuna.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween_cantuna.tween_property(jugador, "global_position", destino_cantuna, duracion_acercamiento_cantuna)

	if _padre_instancia != null and is_instance_valid(_padre_instancia):
		_reproducir_anim_npc("caminar_abajo")
		var tween_salida := create_tween()
		tween_salida.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween_salida.tween_property(_padre_instancia, "global_position", pos_final_padre, duracion_caminar)
		await tween_salida.finished

	if tween_cantuna != null and tween_cantuna.is_running():
		await tween_cantuna.finished

	if _padre_instancia != null and is_instance_valid(_padre_instancia):
		_padre_instancia.global_position = pos_final_padre
	if acercar_cantuna and jugador != null and destino_cantuna != Vector2.ZERO:
		jugador.global_position = destino_cantuna

	_aplicar_poses(jugador)
	await _abrir_dialogo(jugador)
	_iniciar_regreso()

func _abrir_dialogo(jugador: Node2D = null) -> void:
	if escena_dialogo == null:
		return

	var dialogo := escena_dialogo.instantiate()
	dialogo.process_mode = Node.PROCESS_MODE_ALWAYS
	var padre_ui := get_tree().current_scene if get_tree().current_scene != null else self
	padre_ui.add_child(dialogo)
	_aplicar_poses(jugador)

	get_tree().paused = true

	var cerrado := false
	var marcar_cerrado := func(_arg1 = null, _arg2 = null) -> void:
		cerrado = true

	for sig_name in ["cerrado", "dialogo_terminado", "opcion_elegida", "finalizado", "terminado"]:
		if dialogo.has_signal(sig_name):
			dialogo.connect(sig_name, marcar_cerrado, CONNECT_ONE_SHOT)
	dialogo.tree_exited.connect(marcar_cerrado, CONNECT_ONE_SHOT)

	if dialogo.has_method("mostrar"):
		dialogo.call("mostrar", lineas_encuentro)

	var vio_visible := dialogo is CanvasItem and (dialogo as CanvasItem).visible
	while not cerrado and is_instance_valid(dialogo) and dialogo.is_inside_tree():
		if dialogo is CanvasItem:
			var ci := dialogo as CanvasItem
			if ci.visible:
				vio_visible = true
			elif vio_visible:
				break
		var espera := create_tween()
		espera.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		espera.tween_interval(0.04)
		await espera.finished

	if is_instance_valid(dialogo):
		dialogo.queue_free()

	if is_inside_tree():
		get_tree().paused = false

func _iniciar_regreso() -> void:
	if _regreso_iniciado:
		return
	_regreso_iniciado = true

	if not regresar_padre_al_terminar or _padre_instancia == null or not is_instance_valid(_padre_instancia):
		_finalizar_regreso()
		return

	if _tween_regreso != null and _tween_regreso.is_running():
		_tween_regreso.kill()

	_padre_instancia.process_mode = Node.PROCESS_MODE_ALWAYS
	_padre_instancia.visible = true
	_padre_instancia.z_index = 100
	_reproducir_anim_npc("regresa")

	_tween_regreso = create_tween()
	_tween_regreso.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween_regreso.tween_property(_padre_instancia, "global_position", _posicion_inicial_padre, maxf(0.45, duracion_caminar))
	_tween_regreso.finished.connect(_finalizar_regreso, CONNECT_ONE_SHOT)

func _finalizar_regreso() -> void:
	if _padre_instancia != null and is_instance_valid(_padre_instancia):
		_padre_instancia.global_position = _posicion_inicial_padre
		_padre_instancia.visible = false
		_padre_instancia.queue_free()
		_padre_instancia = null

	if cerrar_puerta_al_volver:
		_reproducir_anim_puerta(false)

	_set_control_jugador(true)

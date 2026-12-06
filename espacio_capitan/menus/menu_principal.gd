extends Control

const RUTA_NIVEL_BASE := "res://espacio_capitan/niveles/nivel_base/escena/nivel_base.tscn"

@onready var btn_jugar: BaseButton = get_node_or_null("%BotonJugar")
@onready var btn_reiniciar: BaseButton = get_node_or_null("%BotonReiniciar")
@onready var btn_votar: BaseButton = get_node_or_null("%BotonVotar")
@onready var ventana_voto: Control = get_node_or_null("%VentanaVoto")
@onready var campo_codigo: LineEdit = get_node_or_null("%CampoCodigo")
@onready var aviso_voto: Label = get_node_or_null("%AvisoVoto")
@onready var aviso_general: Label = get_node_or_null("%Aviso")

func _ready() -> void:
	if ventana_voto:
		ventana_voto.visible = false
	_actualizar_estado_reiniciar()
	_actualizar_estado_voto()

func _on_boton_jugar_pressed() -> void:
	var game_state := get_node_or_null("/root/GameState")
	if game_state:
		game_state.nueva_partida()
		game_state.iniciar_nivel(RUTA_NIVEL_BASE)
	else:
		get_tree().change_scene_to_file(RUTA_NIVEL_BASE)

func _on_reiniciar_pressed() -> void:
	var game_state := get_node_or_null("/root/GameState")
	if game_state and game_state.hay_nivel_en_curso():
		game_state.nueva_partida()
		game_state.reiniciar_nivel()
	elif aviso_general:
		aviso_general.text = "Aún no hay un nivel en curso"

func _on_votar_pressed() -> void:
	if ventana_voto:
		ventana_voto.visible = true
		if aviso_voto:
			aviso_voto.text = ""
		if campo_codigo:
			campo_codigo.text = ""
			campo_codigo.grab_focus()

func _on_canjear_pressed() -> void:
	var game_state := get_node_or_null("/root/GameState")
	if game_state and campo_codigo and aviso_voto:
		aviso_voto.text = game_state.reclamar_voto(campo_codigo.text)
		_actualizar_estado_voto()

func _on_cerrar_voto_pressed() -> void:
	if ventana_voto:
		ventana_voto.visible = false

func _actualizar_estado_reiniciar() -> void:
	var game_state := get_node_or_null("/root/GameState")
	if btn_reiniciar and game_state:
		btn_reiniciar.disabled = not game_state.hay_nivel_en_curso()

func _actualizar_estado_voto() -> void:
	var game_state := get_node_or_null("/root/GameState")
	if btn_votar and game_state and game_state.voto_reclamado:
		btn_votar.disabled = true
		btn_votar.text = "VOTADO (+1 VIDA)"

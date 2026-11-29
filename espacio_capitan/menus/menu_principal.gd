extends Control

const URL_VOTO := "https://www.instagram.com/"  # cambiar por el enlace real
const ESCENA_JUEGO := "res://espacio_retos/pueblo/pueblo.tscn"

@onready var boton_jugar: Button = %BotonJugar
@onready var boton_reiniciar: Button = %BotonReiniciar
@onready var boton_votar: Button = %BotonVotar
@onready var aviso: Label = %Aviso
@onready var ventana_voto: PanelContainer = %VentanaVoto
@onready var campo_codigo: LineEdit = %CampoCodigo
@onready var boton_canjear: Button = %BotonCanjear
@onready var boton_cerrar_voto: Button = %BotonCerrarVoto
@onready var aviso_voto: Label = %AvisoVoto

func _ready() -> void:
	boton_jugar.pressed.connect(_on_jugar)
	boton_reiniciar.pressed.connect(_on_reiniciar)
	boton_votar.pressed.connect(_on_votar)
	boton_canjear.pressed.connect(_on_canjear)
	boton_cerrar_voto.pressed.connect(_on_cerrar_voto)
	campo_codigo.text_submitted.connect(func(_texto): _on_canjear())
	ventana_voto.hide()
	boton_reiniciar.disabled = not GameState.hay_nivel_en_curso()
	boton_jugar.grab_focus()

func _on_jugar() -> void:
	if not ResourceLoader.exists(ESCENA_JUEGO):
		aviso.text = "El juego todavía no está listo"
		return
	GameState.nueva_partida()
	GameState.iniciar_nivel(ESCENA_JUEGO)

func _on_reiniciar() -> void:
	GameState.reiniciar_nivel()

func _on_votar() -> void:
	OS.shell_open(URL_VOTO)
	aviso_voto.text = "Vota en la publicación y escribe aquí el código para ganar una vida extra"
	ventana_voto.show()
	campo_codigo.grab_focus()

func _on_canjear() -> void:
	aviso_voto.text = GameState.reclamar_voto(campo_codigo.text)
	campo_codigo.clear()

func _on_cerrar_voto() -> void:
	ventana_voto.hide()
	boton_votar.grab_focus()

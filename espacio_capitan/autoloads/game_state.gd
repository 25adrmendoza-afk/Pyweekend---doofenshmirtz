extends Node

const RUTA_GUARDADO := "user://progreso.cfg"
const VIDAS_INICIALES := 3
const CODIGO_VOTO := "CANTUNA"  # el mismo código que irá en la publicación

var vidas: int = VIDAS_INICIALES
var escena_nivel_actual: String = ""
var voto_reclamado: bool = false

func _ready() -> void:
	_cargar()
	nueva_partida()

func nueva_partida() -> void:
	vidas = VIDAS_INICIALES + (1 if voto_reclamado else 0)

func iniciar_nivel(ruta_escena: String) -> void:
	escena_nivel_actual = ruta_escena
	get_tree().change_scene_to_file(ruta_escena)

func reiniciar_nivel() -> void:
	if escena_nivel_actual != "":
		get_tree().change_scene_to_file(escena_nivel_actual)

func hay_nivel_en_curso() -> bool:
	return escena_nivel_actual != ""

func reclamar_voto(codigo: String) -> String:
	if voto_reclamado:
		return "Ya reclamaste tu vida extra"
	if codigo.strip_edges().to_upper() != CODIGO_VOTO:
		return "Código incorrecto"
	voto_reclamado = true
	vidas += 1
	_guardar()
	return "¡Vida extra conseguida!"

func _guardar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progreso", "voto_reclamado", voto_reclamado)
	cfg.save(RUTA_GUARDADO)

func _cargar() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_GUARDADO) == OK:
		voto_reclamado = cfg.get_value("progreso", "voto_reclamado", false)

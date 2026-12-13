
extends Node2D

signal escape_completado

@export var limite_caida: float = 735.0

@export var margen_seguridad: float = 65.0

@export var altura_reaparicion: float = 42.0

var posicion_meta: float = 0.0


@onready var nivel: Node2D = get_parent()

@onready var jugador: CharacterBody2D = (
	nivel.get_node("CantunaPlataformas")
)

@onready var terreno: Node2D = (
	nivel.get_node("Terreno")
)

@onready var diablo: Node2D = (
	nivel.get_node("Enemigos/DiabloFinal")
)

@onready var camara: Camera2D = (
	nivel.get_node("CamaraFinal")
)


var ultima_posicion_segura := Vector2(
	350.0, 508.0
)

var reapareciendo: bool = false

var completado: bool = false

var pantalla_negra: ColorRect
var tiempo: float = 0.0
var inicio_carrera: bool = false
var altura_meta: float = 550.0

@onready var obstaculos: Node2D = nivel.get_node("Obstaculos")


func _ready() -> void:
	z_index = 5
	ultima_posicion_segura = jugador.global_position
	posicion_meta = float(terreno.call("obtener_longitud"))-420.0
	var tramos: Array = terreno.get("tramos")
	var ultimo: Vector3 = tramos.back()
	altura_meta = ultimo.y
	crear_transicion()
	print("Meta final X: ",posicion_meta)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if completado or jugador.get("muerto") == true:
		return
	if absf(jugador.velocity.x) > 10.0 or jugador.global_position.x > 365.0:
		inicio_carrera = true
	if inicio_carrera:
		tiempo += delta
	if reapareciendo:
		return
	if jugador.global_position.y >= limite_caida:
		reapareciendo = true
		call_deferred("reaparecer")
		return
	guardar_posicion_segura()
	comprobar_meta()

# ===================================
# REGISTRAR TERRENO SEGURO
# ===================================

func guardar_posicion_segura() -> void:
	if not jugador.is_on_floor():
		return
	var x: float = jugador.global_position.x
	if not bool(obstaculos.call("es_posicion_segura",x)):
		return
	var pies: float = float(jugador.call("posicion_pies"))
	var tramos: Array = terreno.get("tramos")
	for dato in tramos:
		var t: Vector3 = dato
		if x < t.x+margen_seguridad or x > t.x+t.z-margen_seguridad:
			continue
		if absf(pies-t.y) > 9.0:
			continue
		var offset: float = pies - jugador.global_position.y
		var altura: float = maxf(altura_reaparicion, offset + 7.0)
		ultima_posicion_segura = Vector2(x, t.y - altura)
		return

# ===================================
# CREAR FUNDIDO A NEGRO
# ===================================

func crear_transicion() -> void:

	var capa := CanvasLayer.new()

	capa.layer = 100

	add_child(capa)

	pantalla_negra = ColorRect.new()

	pantalla_negra.color = Color.BLACK

	pantalla_negra.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	capa.add_child(pantalla_negra)

	pantalla_negra.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	pantalla_negra.modulate.a = 0.0


# ===================================
# REAPARICION
# ===================================

func reaparecer() -> void:
	if jugador.get("muerto") == true:
		reapareciendo = false
		return
	jugador.set_physics_process(false)
	diablo.set_physics_process(false)
	var entrada := create_tween()
	entrada.tween_property(pantalla_negra,"modulate:a",1.0,0.15)
	await entrada.finished
	jugador.set("punto_reaparicion",ultima_posicion_segura)
	jugador.call("caer_al_vacio")
	obstaculos.call("limpiar_ataques")
	if jugador.get("muerto") != true:
		diablo.call("ajustar_tras_reaparicion")
	else:
		diablo.call("finalizar_persecucion")
		obstaculos.call("finalizar_peligros")
	camara.global_position = Vector2(jugador.global_position.x+float(camara.get("anticipacion")),324.0)
	camara.reset_smoothing()
	camara.force_update_scroll()
	var salida := create_tween()
	salida.tween_property(pantalla_negra,"modulate:a",0.0,0.22)
	await salida.finished
	jugador.set_physics_process(true)
	if jugador.get("muerto") != true:
		diablo.set_physics_process(true)
	reapareciendo = false
	print("Reaparicion local X: ",jugador.global_position.x)

# ===================================
# DETECTAR FINAL DEL RECORRIDO
# ===================================

func comprobar_meta() -> void:
	if jugador.global_position.x < posicion_meta or not jugador.is_on_floor():
		return
	completado = true
	jugador.set("control_activo",false)
	jugador.set("tiempo_retroceso",0.0)
	jugador.velocity = Vector2.ZERO
	diablo.call("finalizar_persecucion")
	obstaculos.call("finalizar_peligros")
	print("ESCAPE COMPLETADO. Duracion real: ",snappedf(tiempo,0.1)," segundos")
	escape_completado.emit()



func _draw() -> void:
	if posicion_meta <= 0.0:
		return
	var x: float = posicion_meta
	var y: float = altura_meta
	# Portal provisional; se sustituira por arte sin alterar la meta.
	draw_rect(Rect2(x-48,y-160,96,160),Color(1.0,0.72,0.28,0.12))
	draw_rect(Rect2(x-66,y-130,18,130),Color("ae9570"))
	draw_rect(Rect2(x+48,y-130,18,130),Color("ae9570"))
	draw_arc(Vector2(x,y-130),57,PI,TAU,40,Color("d2ba8e"),18,true)
	draw_arc(Vector2(x,y-130),48,PI,TAU,40,Color("f7d88e"),3,true)
	draw_string(ThemeDB.fallback_font,Vector2(x-31,y-194),"META",HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("ffe4a3"))


extends Node2D

# Arte original de obstaculos. Solo modifica su dibujo.
@export var usar_arte_obstaculos: bool = true
const TEX_CAJA: Texture2D = preload("res://espacio_jugador/nivel_final/recursos/arte_obstaculos/caja.png")
const TEX_BARRIL: Texture2D = preload("res://espacio_jugador/nivel_final/recursos/arte_obstaculos/barril.png")
const TEX_ROCA: Texture2D = preload("res://espacio_jugador/nivel_final/recursos/arte_obstaculos/roca.png")
const TEX_BOLA: Texture2D = preload("res://espacio_jugador/nivel_final/recursos/arte_obstaculos/bola_fuego.png")
const TEX_LLAMAS: Array[Texture2D] = [
	preload("res://espacio_jugador/nivel_final/recursos/arte_obstaculos/llama_0.png"),
	preload("res://espacio_jugador/nivel_final/recursos/arte_obstaculos/llama_1.png"),
	preload("res://espacio_jugador/nivel_final/recursos/arte_obstaculos/llama_2.png"),
	preload("res://espacio_jugador/nivel_final/recursos/arte_obstaculos/llama_3.png"),
]

@onready var nivel: Node2D = get_parent()

@onready var terreno: Node2D = (
	nivel.get_node("Terreno")
)

@onready var jugador: CharacterBody2D = (
	nivel.get_node("CantunaPlataformas")
)

@export var activar_fuego: bool = true

@export var dano_fuego: int = 1

# Ataques aereos: se generan sin escenas nuevas.
@export var activar_ataques_aereos: bool = true
@export var dano_proyectil: int = 1
@export var intensidad_aerea: float = 1.0

# Coordinacion de peligros: reservar espacio para esquivar.
@export var distancia_minima_ataque_aereo: float = 190.0
@export var margen_escape_aereo: float = 92.0
@export var separacion_ataques_dobles: float = 230.0
@export var pausa_entre_peligros: float = 0.65

@onready var diablo: Node2D = nivel.get_node("Enemigos/DiabloFinal")
var tiempo_respiro: float = 0.0

@onready var sprite_diablo: AnimatedSprite2D = (
	nivel.get_node("Enemigos/DiabloFinal/Giro/AnimatedSprite2D")
)

var obstaculos: Array[Dictionary] = []
var ataques: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var proximo_ataque: float = 2.8
var terminado: bool = false
var progreso: float = 0.0

var tiempo: float = 0.0


func _ready() -> void:

	z_index = 2
	rng.randomize()

	generar_obstaculos()
	print("Ataques aereos activados: ", activar_ataques_aereos)

	queue_redraw()


# =====================================
# DISTRIBUCION DE OBSTACULOS
# =====================================

func generar_obstaculos() -> void:
	var tramos: Array = terreno.get("tramos")
	var meta: float = float(terreno.call("obtener_longitud"))-420.0
	for i in range(tramos.size()):
		var t: Vector3 = tramos[i]
		var etapa: int = int(terreno.call("obtener_etapa",t.x))
		var posiciones: Array[float] = [0.5]
		if t.z >= 850.0:
			posiciones = [0.30,0.70]
		if t.z >= 1250.0 and etapa >= 3:
			posiciones = [0.25,0.50,0.75]
		for j in range(posiciones.size()):
			var x: float = t.x+t.z*posiciones[j]
			if x < 650.0 or x > meta-250.0:
				continue
			var tipo: String = "caja"
			var cantidad: int = 1
			if (i+j)%4 == 1:
				tipo = "barril"
			elif (i+j)%4 == 2 or (etapa >= 2 and (i+j)%4 == 0):
				tipo = "pila"
				cantidad = 3 if etapa >= 2 and (i+j)%4 == 0 else 2
			elif activar_fuego and etapa >= 1 and (i+j)%4 == 3:
				tipo = "fuego"
			crear_obstaculo(x, t.y, tipo, etapa, cantidad)
	print("Obstaculos de persecucion: ",obstaculos.size())

func crear_obstaculo(x: float, y: float, tipo: String, etapa: int, cantidad: int = 1) -> void:
	var ancho: float = 62.0
	var alto: float = 82.0 if etapa >= 2 else 62.0
	if tipo == "barril":
		ancho = 54.0
		alto = 70.0
	elif tipo == "fuego":
		ancho = 100.0
		alto = 52.0
	elif tipo == "pila":
		ancho = 62.0
		alto = 104.0 if cantidad == 2 else 120.0
	obstaculos.append({"x":x,"y":y,"tipo":tipo,"ancho":ancho,"alto":alto,"cantidad":cantidad,"fase":0,"timer":0.0,"golpeado":false})
	if tipo == "fuego":
		return
	var cuerpo := StaticBody2D.new()
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	cuerpo.position = Vector2(x,y-alto/2.0)
	var colision := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(ancho,alto)
	colision.shape = forma
	cuerpo.add_child(colision)
	add_child(cuerpo)

# =====================================
# FUNCIONAMIENTO DEL FUEGO
# =====================================

func _physics_process(delta: float) -> void:
	if terminado or not is_instance_valid(jugador):
		return
	if jugador.get("muerto") == true:
		finalizar_peligros()
		return
	if not jugador.is_physics_processing() or jugador.get("control_activo") == false:
		return
	tiempo += delta
	tiempo_respiro = maxf(0.0, tiempo_respiro - delta)
	progreso = maxf(progreso,jugador.global_position.x)
	for datos in obstaculos:
		if datos["tipo"] == "fuego":
			actualizar_fuego(datos,delta)
	if activar_ataques_aereos:
		proximo_ataque -= delta
		if proximo_ataque <= 0.0:
			var etapa: int = int(terreno.call("obtener_etapa",progreso))
			if iniciar_ataque(etapa):
				var intervalos: Array[float] = [4.6,4.3,3.9,3.5,3.2]
				proximo_ataque = intervalos[etapa]*rng.randf_range(0.85,1.15)/maxf(0.2,intensidad_aerea)
			else:
				proximo_ataque = 0.25
	for i in range(ataques.size()-1,-1,-1):
		if actualizar_ataque(ataques[i],delta):
			var minion: AnimatedSprite2D = ataques[i]["minion"]
			if is_instance_valid(minion):
				minion.queue_free()
			ataques.remove_at(i)
	queue_redraw()

func actualizar_fuego(
	datos: Dictionary,
	delta: float
) -> void:

	var x: float = float(datos["x"])
	var y: float = float(datos["y"])

	var distancia: float = (
		x - jugador.global_position.x
	)

	if absf(distancia) > 1400.0 and int(datos["fase"]) == 0:
		return

	datos["timer"] = (
		float(datos["timer"]) - delta
	)

	match int(datos["fase"]):

		# Inactivo.

		0:

			if absf(distancia) <= maxf(235.0, absf(jugador.velocity.x) * 0.8):

				# No encender fuego cerca de una caida ya anunciada.
				if hay_ataque_cerca(x, 360.0) or int(diablo.get("presion")) in [1, 2]:
					return
				if float(diablo.get("tiempo_respiro_golpe")) > 0.0:
					return

				datos["fase"] = 1
				datos["timer"] = 0.70

				datos["golpeado"] = false

		# Advertencia.

		1:

			if float(datos["timer"]) <= 0.0:

				datos["fase"] = 2
				datos["timer"] = 1.20

		# Fuego activo.

		2:

			comprobar_dano_fuego(datos, x, y)

			if float(datos["timer"]) <= 0.0:

				datos["fase"] = 3
				datos["timer"] = 2.5

		# Recuperacion.

		3:

			if float(datos["timer"]) <= 0.0:

				datos["fase"] = 0


func comprobar_dano_fuego(
	datos: Dictionary,
	x: float,
	y: float
) -> void:

	if bool(datos["golpeado"]):
		return

	if float(jugador.get("tiempo_proteccion")) > 0.0:
		return

	var distancia_x: float = absf(
		jugador.global_position.x - x
	)

	var pies: float = (
		float(jugador.call("posicion_pies"))
	)

	if distancia_x > float(datos["ancho"]) / 2.0 + 12.0:
		return

	if pies < y - float(datos["alto"]) or pies > y + 12.0:
		return

	datos["golpeado"] = true

	jugador.call(
		"recibir_dano",
		dano_fuego,
		Vector2(x, y - 25.0)
	)

	print("Cantuna alcanzo las llamas")


# =====================================
# POSICIONES SEGURAS PARA REAPARECER
# =====================================

func es_posicion_segura(x: float,margen: float = 48.0) -> bool:
	for d in obstaculos:
		if absf(x-float(d["x"])) < float(d["ancho"])/2.0+margen:
			return false
	return true

# =====================================
# ALTURA DE VUELO PARA EL DIABLO
# =====================================

func altura_vuelo_obstaculo(x: float) -> float:
	var altura: float = 0.0
	for d in obstaculos:
		if d["tipo"] == "fuego":
			continue
		var distancia: float = absf(x-float(d["x"]))
		var radio: float = float(d["ancho"])/2.0+100.0
		if distancia < radio:
			altura = maxf(altura,cos(distancia/radio*PI/2.0)*(float(d["alto"])+38.0))
	return altura

# =====================================
# REPRESENTACION VISUAL
# =====================================

func _draw() -> void:
	for d in obstaculos:
		var x: float = float(d["x"])
		if absf(x-jugador.global_position.x) > 1700.0:
			continue
		var y: float = float(d["y"])
		var ancho: float = float(d["ancho"])
		var alto: float = float(d["alto"])
		match String(d["tipo"]):
			"caja":
				dibujar_caja(x,y,ancho,alto)
			"pila":
				var n: int = int(d["cantidad"])
				for i in range(n):
					dibujar_caja(x,y-i*alto/n,ancho,alto/n)
			"barril":
				dibujar_barril(x,y,ancho,alto)
			"fuego":
				dibujar_fuego(d,x,y)
	for d in ataques:
		dibujar_ataque(d)

func dibujar_caja(
	x: float,
	y: float,
	ancho: float,
	alto: float
) -> void:
	if usar_arte_obstaculos:
		draw_texture_rect(TEX_CAJA, Rect2(x - ancho / 2.0, y - alto, ancho, alto), false)
		return


	var esquina := Vector2(
		x - ancho / 2.0,
		y - alto
	)

	var rectangulo := Rect2(
		esquina,
		Vector2(ancho, alto)
	)

	draw_rect(
		rectangulo,
		Color("#8c6038")
	)

	for i in range(1, 4):

		var h: float = alto * i / 4.0

		draw_line(
			esquina + Vector2(0, h),
			esquina + Vector2(ancho, h),
			Color("#664529"),
			2.0
		)

	draw_rect(
		rectangulo,
		Color("#c49862"),
		false,
		5.0
	)

	draw_line(
		esquina,
		esquina + Vector2(ancho, alto),
		Color("#bd925e"),
		6.0
	)

	draw_line(
		esquina + Vector2(ancho, 0),
		esquina + Vector2(0, alto),
		Color("#bd925e"),
		6.0
	)


func dibujar_barril(
	x: float,
	y: float,
	ancho: float,
	alto: float
) -> void:
	if usar_arte_obstaculos:
		draw_texture_rect(TEX_BARRIL, Rect2(x - ancho / 2.0, y - alto, ancho, alto), false)
		return


	var mitad: float = ancho / 2.0

	var forma := PackedVector2Array([

		Vector2(x - mitad * 0.75, y - alto),
		Vector2(x + mitad * 0.75, y - alto),
		Vector2(x + mitad, y - alto * 0.65),
		Vector2(x + mitad, y - alto * 0.35),
		Vector2(x + mitad * 0.75, y),
		Vector2(x - mitad * 0.75, y),
		Vector2(x - mitad, y - alto * 0.35),
		Vector2(x - mitad, y - alto * 0.65)
	])

	draw_colored_polygon(
		forma,
		Color("#92603c")
	)

	for i in range(-2, 3):

		var linea_x: float = x + i * 8.0

		draw_line(
			Vector2(linea_x, y - alto + 4.0),
			Vector2(linea_x, y - 4.0),
			Color("#69472f"),
			2.0
		)

	for h in [0.2, 0.8]:

		var altura: float = y - alto * float(h)

		draw_line(
			Vector2(x - mitad + 3.0, altura),
			Vector2(x + mitad - 3.0, altura),
			Color("#444b50"),
			7.0
		)


func dibujar_fuego(
	datos: Dictionary,
	x: float,
	y: float
) -> void:

	var fase: int = int(datos["fase"])

	var ancho: float = float(datos["ancho"])

	var base := Rect2(
		x - ancho / 2.0,
		y - 5.0,
		ancho,
		5.0
	)

	# Marca oscura cuando esta inactivo.

	if fase == 0 or fase == 3:

		draw_rect(
			base,
			Color("#624334")
		)

		return

	# Advertencia amarilla.

	if fase == 1:

		draw_rect(
			Rect2(
				x - ancho / 2.0,
				y - 12.0,
				ancho,
				12.0
			),
			Color(1.0, 0.7, 0.1, 0.8)
		)

		var centro := Vector2(x, y - 55.0)

		draw_circle(
			centro,
			14.0,
			Color("#ffd34e")
		)

		draw_line(
			centro + Vector2(0, -7),
			centro + Vector2(0, 2),
			Color("#513019"),
			4.0
		)

		draw_circle(
			centro + Vector2(0, 7),
			2.0,
			Color("#513019")
		)

		return

	# Conservar altura y anchura del peligro original. Los destellos son decorativos.
	if usar_arte_obstaculos:
		var alto_fuego: float = float(datos["alto"])
		var frame: int = posmod(int(tiempo * 12.0 + x * 0.01), TEX_LLAMAS.size())
		draw_texture_rect(TEX_LLAMAS[frame], Rect2(x - ancho / 2.0, y - alto_fuego, ancho, alto_fuego), false)
		for i in range(5):
			var progreso_chispa: float = fposmod(tiempo * 1.8 + i * 0.21, 1.0)
			var px: float = x + sin(i * 2.7 + tiempo * 2.0) * ancho * 0.4
			var py: float = y - alto_fuego * (0.65 + progreso_chispa * 0.65)
			draw_circle(Vector2(px, py), 1.5 + (1.0 - progreso_chispa), Color(1.0, 0.66, 0.27, 1.0 - progreso_chispa))
		return

	# Llamas activas animadas.

	for i in range(7):

		var px: float = (
			x - 45.0 + i * 15.0
		)

		var alto: float = (
			float(datos["alto"]) + sin(tiempo * 17.0 + i) * 9.0
		)

		var llama := PackedVector2Array([

			Vector2(px - 10.0, y),
			Vector2(px - 13.0, y - 18.0),
			Vector2(px + 3.0, y - alto),
			Vector2(px + 6.0, y - 23.0),
			Vector2(px + 13.0, y - 12.0),
			Vector2(px + 10.0, y)
		])

		draw_colored_polygon(
			llama,
			Color("#ed672b")
		)

		var interior := PackedVector2Array([

			Vector2(px - 5.0, y),
			Vector2(px, y - alto * 0.6),
			Vector2(px + 7.0, y)
		])

		draw_colored_polygon(
			interior,
			Color("#ffd45c")
		)


# =====================================
# COORDINACION ENTRE PELIGROS
# =====================================

func hay_ataque_aereo_activo() -> bool:
	for ataque in ataques:
		if int(ataque["fase"]) <= 1:
			return true
	return false

func reservar_maniobra_aerea() -> bool:
	# Incluye un breve margen tras el ultimo impacto.
	return hay_ataque_aereo_activo() or tiempo_respiro > 0.0

func hay_ataque_cerca(x: float, radio: float) -> bool:
	for ataque in ataques:
		if int(ataque["fase"]) <= 1 and absf(x - float(ataque["x"])) < radio:
			return true
	return false

func hay_fuego_cerca(x: float, radio: float) -> bool:
	for datos in obstaculos:
		if datos["tipo"] == "fuego" and int(datos["fase"]) in [1, 2]:
			if absf(x - float(datos["x"])) < radio:
				return true
	return false

func suelo_seguro(x: float) -> float:
	# El impacto debe dejar suelo libre a ambos lados.
	# No apuntar a un borde ni a un paso estrecho entre cajas.
	var margen: float = maxf(80.0, margen_escape_aereo)
	var tramos: Array = terreno.get("tramos")
	for dato in tramos:
		var t: Vector3 = dato
		if x < t.x + margen or x > t.x + t.z - margen:
			continue
		if not es_posicion_segura(x, margen):
			continue
		if hay_fuego_cerca(x, 360.0):
			continue
		return t.y
	return -1.0

func iniciar_ataque(etapa: int) -> bool:
	if jugador.global_position.x < 900.0 or jugador.global_position.x > float(terreno.call("obtener_longitud"))-1050.0:
		return false
	if jugador.global_position.y > 650.0 or not ataques.is_empty():
		return false
	if tiempo_respiro > 0.0 or not jugador.is_on_floor():
		return false
	if float(jugador.get("tiempo_proteccion")) > 0.0:
		return false
	# El diablo debe estar detras, en persecucion normal, y lejos.
	if int(diablo.get("presion")) != 0 or float(diablo.get("tiempo_respiro_golpe")) > 0.0:
		return false
	if jugador.global_position.x - diablo.global_position.x < distancia_minima_ataque_aereo:
		return false
	if hay_fuego_cerca(jugador.global_position.x, 360.0):
		return false
	if not is_instance_valid(sprite_diablo) or sprite_diablo.sprite_frames == null or not sprite_diablo.sprite_frames.has_animation("volar") or sprite_diablo.sprite_frames.get_frame_count("volar") == 0:
		return false
	var aviso: float = 1.05 if etapa < 2 else 0.95
	var rapidez: float = clampf(absf(jugador.velocity.x),120.0,400.0)
	var direccion: float = -1.0 if jugador.velocity.x < -20.0 else 1.0
	var anticipado: float = jugador.global_position.x+direccion*rapidez*(aviso+0.43)
	var objetivo: float = anticipado
	var piso: float = -1.0
	for ajuste in [0.0,45.0,-45.0,90.0,-90.0,135.0,-135.0,180.0,-180.0,225.0,-225.0]:
		var candidato: float = anticipado+float(ajuste)
		var distancia_frontal: float = (candidato - jugador.global_position.x) * direccion
		if distancia_frontal < 150.0 or distancia_frontal > 560.0:
			continue
		piso = suelo_seguro(candidato)
		if piso >= 0.0:
			objetivo = candidato
			break
	if piso < 0.0:
		return false
	crear_ataque(objetivo,piso,etapa,aviso)
	# En el ultimo tramo puede haber dos ataques escalonados, nunca sin aviso.
	if etapa >= 3 and ataques.size() < 2 and rng.randf() < 0.35:
		var otro: float = objetivo + direccion * maxf(220.0, separacion_ataques_dobles)
		var otro_piso: float = suelo_seguro(otro)
		if otro_piso >= 0.0 and absf(otro - jugador.global_position.x) <= 750.0:
			crear_ataque(otro, otro_piso, etapa, aviso + 0.85)
	return true

func crear_ataque(x: float,piso: float,etapa: int,aviso: float) -> void:
	var minion := AnimatedSprite2D.new()
	minion.sprite_frames = sprite_diablo.sprite_frames
	# Tamaño relativo al fotograma, sin depender de la escala del diablo principal.
	var textura: Texture2D = minion.sprite_frames.get_frame_texture("volar", 0)
	var escala: float = 0.30
	if textura != null:
		escala = 84.0 / maxf(1.0, maxf(textura.get_width(), textura.get_height()))
	minion.scale = Vector2.ONE * escala
	minion.modulate = Color(0.82,0.72,0.95)
	minion.z_index = 3
	minion.position = Vector2(x-80.0,95.0)
	add_child(minion)
	minion.play("volar")
	var tipo: String = "roca"
	if etapa >= 1 and rng.randf() < 0.33:
		tipo = "caja"
	if etapa >= 3 and rng.randf() < 0.25:
		tipo = "fuego"
	ataques.append({"x":x,"piso":piso,"y":125.0,"fase":0,"timer":aviso,"aviso":aviso,"tipo":tipo,"minion":minion,"golpeado":false,"velocidad":820.0+etapa*30.0})
	print("Ataque aereo anunciado: ", tipo, " | etapa ", etapa + 1, " | X: ", int(x))

func actualizar_ataque(d: Dictionary,delta: float) -> bool:
	var x: float = float(d["x"])
	var piso: float = float(d["piso"])
	var minion: AnimatedSprite2D = d["minion"]
	d["timer"] = float(d["timer"])-delta
	match int(d["fase"]):
		0:
			minion.position.x = move_toward(minion.position.x,x,320.0*delta)
			minion.position.y = 95.0+sin(tiempo*8.0+x*0.01)*12.0
			if float(d["timer"]) <= 0.0:
				d["fase"] = 1
				d["y"] = minion.position.y+30.0
		1:
			minion.position += Vector2(150.0,-95.0)*delta
			var anterior: float = float(d["y"])
			var siguiente: float = minf(piso-19.0,anterior+float(d["velocidad"])*delta)
			d["y"] = siguiente
			if not bool(d["golpeado"]) and absf(jugador.global_position.x-x) <= 33.0:
				var pies: float = float(jugador.call("posicion_pies"))
				if siguiente+20.0 >= pies-65.0 and anterior-20.0 <= pies and float(jugador.get("tiempo_proteccion")) <= 0.0:
					d["golpeado"] = true
					jugador.call("recibir_dano",dano_proyectil,Vector2(x,siguiente))
					print("Impacto aereo: ",d["tipo"])
			if siguiente >= piso-19.0:
				d["fase"] = 2
				d["timer"] = 0.38
				tiempo_respiro = maxf(tiempo_respiro, pausa_entre_peligros)
		2:
			minion.position += Vector2(150.0,-95.0)*delta
			if float(d["timer"]) <= 0.0:
				return true
	return false

func limpiar_ataques() -> void:
	for d in ataques:
		var minion: AnimatedSprite2D = d["minion"]
		if is_instance_valid(minion):
			minion.queue_free()
	ataques.clear()
	tiempo_respiro = 0.0
	for d in obstaculos:
		if d["tipo"] == "fuego":
			d["fase"] = 0
			d["timer"] = 0.0
	proximo_ataque = 2.3
	queue_redraw()

func finalizar_peligros() -> void:
	terminado = true
	limpiar_ataques()

func dibujar_exclamacion(p: Vector2,c: Color) -> void:
	draw_circle(p,18,Color("30232a"))
	draw_circle(p,15,c)
	draw_line(p+Vector2(0,-8),p+Vector2(0,3),Color("392d29"),4,true)
	draw_circle(p+Vector2(0,9),2.2,Color("392d29"))

func dibujar_ataque(d: Dictionary) -> void:
	var x: float = float(d["x"])
	var piso: float = float(d["piso"])
	var fase: int = int(d["fase"])
	var y: float = float(d["y"])
	if fase <= 1:
		var a: float = 0.45+sin(tiempo*12.0)*0.15
		draw_rect(Rect2(x-33,125,66,piso-125),Color(1.0,0.28,0.10,0.065))
		draw_rect(Rect2(x-34,piso-9,68,9),Color(1.0,0.27,0.10,a+0.25))
		for i in range(3):
			var yy: float = piso-32.0-i*23.0
			draw_polyline(PackedVector2Array([Vector2(x-10,yy-8),Vector2(x,yy),Vector2(x+10,yy-8)]),Color(1,0.65,0.2,a+0.2),3,true)
		if fase == 0:
			dibujar_exclamacion(Vector2(x,piso-105),Color("ffb64e"))
			var p: float = clampf(1.0-float(d["timer"])/float(d["aviso"]),0.0,1.0)
			if p > 0.0:
				draw_arc(Vector2(x,piso-105),23,-PI/2,-PI/2+TAU*p,40,Color.WHITE,3,true)
	if fase == 1:
		for i in range(3):
			draw_line(Vector2(x-10+i*10,y-25),Vector2(x-10+i*10,y-60-i*7),Color(1,0.68,0.4,0.55),3,true)
		match String(d["tipo"]):
			"caja":
				dibujar_caja(x,y+18,36,36)
			"fuego":
				if usar_arte_obstaculos:
					draw_circle(Vector2(x,y),27,Color(1,0.3,0.08,0.2))
					draw_texture_rect(TEX_BOLA,Rect2(x-20,y-20,40,40),false)
					return
				draw_circle(Vector2(x,y),27,Color(1,0.3,0.08,0.2))
				draw_circle(Vector2(x,y),19,Color("ef6c2f"))
				draw_circle(Vector2(x,y),10,Color("ffdf78"))
			_:
				if usar_arte_obstaculos:
					draw_texture_rect(TEX_ROCA,Rect2(x-21,y-21,42,42),false)
					return
				var p := Vector2(x,y)
				var forma := PackedVector2Array([p+Vector2(-21,-6),p+Vector2(-11,-19),p+Vector2(7,-21),p+Vector2(20,-9),p+Vector2(18,13),p+Vector2(2,20),p+Vector2(-18,12)])
				draw_colored_polygon(forma,Color("8f9198"))
				draw_line(p+Vector2(-11,-15),p+Vector2(0,-3),Color("d3d0c7"),3,true)
				draw_line(p+Vector2(0,-3),p+Vector2(15,6),Color("555962"),3,true)
	elif fase == 2:
		var avance: float = clampf(1.0-float(d["timer"])/0.38,0.0,1.0)
		for i in range(9):
			var angulo: float = PI+i*PI/8.0
			var p := Vector2(x,piso)+Vector2.from_angle(angulo)*(12.0+avance*70.0)
			draw_circle(p,5.0*(1.0-avance)+1.0,Color(1.0,0.62,0.32,1.0-avance))

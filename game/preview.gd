extends Node2D
var sound := AudioStreamPlayer.new()
var stage := 2
var items: Array[Node2D] = []
func sprite(path: String, x: float,y: float,h: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/"+path+".png")
	s.position = Vector2(x,y)
	s.offset.y = -s.texture.get_height()/2.0
	s.scale = Vector2.ONE*h/s.texture.get_height()
	add_child(s)
	return s

func label_at(t: String,y: int,size_px: int):
	var l := Label.new()
	l.text = t
	l.position = Vector2(0,y)
	l.size.x = 540
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",size_px)
	add_child(l)

func _ready():
	RenderingServer.set_default_clear_color(Color("140c20"))
	label_at("VICE EMPIRE",38,32)
	label_at("Склад Palmer Fishing   /   ПРОСМОТР АССЕТОВ",95,16)
	sprite("warehouse/empty",270,550,360)
	for row in [["boxes",146,426,35],["hero",249,466,76],["bench",203,438,65],["toolbox",188,399,19],["jason",216,404,76],["rack",275,350,95],["lucia",303,390,73],["packer",345,442,68],["cal",391,412,74],["conveyor",290,492,56],["kenton",357,469,69],["brian",151,454,73]]:
		var human: bool = row[0] in ["hero","jason","lucia","cal","kenton","brian"]
		var s := sprite(("staff/" if human else "props/")+row[0],row[1],row[2],row[3])
		s.z_index = row[2] if row[0]!="toolbox" else 439
		items.append(s)
		if human:
			var tween := create_tween().set_loops()
			var duration := 0.75 + items.size()*0.03
			tween.tween_property(s,"scale:y",s.scale.y*0.982,duration)
			tween.tween_property(s,"scale:y",s.scale.y,duration)
	var i := 0
	for person in ["jason","lucia","cal","kenton","brian"]:
		sprite("portraits/"+person,82+i*94,690,82)
		i+=1
	add_child(sound)
	sound.stream = load("res://assets/audio/tap.wav")
	sound.max_polyphony = 3
	for j in 3:
		var b := Button.new()
		b.text = ["Старт","Первый стол","Команда"][j]
		b.position = Vector2(22+j*168,770)
		b.size = Vector2(158,64)
		b.pressed.connect(show_stage.bind(j))
		add_child(b)
	label_at("Выбери этап, чтобы проверить звук и спрайты",864,17)
func show_stage(n: int):
	stage = n
	for i in items.size():
		items[i].visible = i < [1,5,12][n]
	sound.play()

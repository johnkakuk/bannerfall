extends RefCounted

const TITLE = preload("res://art/battle/victory.png")
const DURATION := 5.4
var emblem: Texture2D

func _init() -> void:
	var image := TITLE.get_image()
	image.resize(306,102,Image.INTERPOLATE_LANCZOS)
	emblem = ImageTexture.create_from_image(image)

func draw(w: Node2D, t: float) -> void:
	w.draw_set_transform(Vector2.ZERO)
	var opacity := 1.0-smoothstep(3.65,4.22,t)
	var brush := smoothstep(0.22,0.8,t)
	var edge := floorf(306*brush)
	var top := 21-roundf(14*smoothstep(0.86,1.25,t))
	if edge > 0 and opacity > 0:
		var source := Rect2(0,0,edge,102)
		var destination := Rect2(167,top,edge,102)
		w.draw_texture_rect_region(emblem,Rect2(destination.position+Vector2(0,3),source.size),source,Color("27172e",0.6*opacity))
		w.draw_texture_rect_region(emblem,destination,source,Color(Color.WHITE,opacity))
		for i in 7:
			var age := t-0.62-i*0.1
			if age <= 0 or age >= 0.38:
				continue
			var spark := Vector2(203+38*i,top+43+20*sin(i*4.1)).round()
			var len := roundf(8*sin(PI*age/0.38))
			w.draw_line(spark-Vector2(0,len),spark+Vector2(0,len),Color.WHITE)
			w.draw_line(spark-Vector2(len,0),spark+Vector2(len,0),Color.WHITE)
			w.draw_rect(Rect2(spark-Vector2.ONE,Vector2(3,3)),Color("fff6b3"))
	for i in 64:
		var age := t-0.024*i
		if age < 0 or age >= 3.5:
			continue
		var spin := age*6+i
		var p := Vector2((i*137)%640+20*sin(2.4*age+i),age*(110+i%5*13)-10)
		w.draw_set_transform(p.round(),age*3+i)
		var foil := Color("ffce57") if i%3 else Color("ffe9ac")
		w.draw_rect(Rect2(-3,-1,6,1+roundf(absf(sin(spin))*2)),foil.darkened(0.38*maxf(0,cos(spin))))
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(0,0,640,360),Color(0,0,0,smoothstep(DURATION-0.62,DURATION,t)))

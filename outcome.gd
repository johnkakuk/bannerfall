extends RefCounted

const VICTORY = preload("res://art/battle/victory.png")
const DEFEAT = preload("res://art/battle/defeat.png")
const DURATION := 5.4
var victory := prepare(VICTORY)
var defeat := prepare(DEFEAT)

static func prepare(title: Texture2D) -> Texture2D:
	var image := title.get_image()
	image.resize(306,102,Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)

func emblem_rect(viewport: Rect2, won: bool) -> Rect2:
	var size := victory.get_size() if won else defeat.get_size()
	return Rect2((viewport.get_center()-size*0.5).round(),size)

func draw(w: Node2D, t: float, won: bool) -> void:
	var emblem := victory if won else defeat
	w.draw_set_transform(Vector2.ZERO)
	var opacity := 1.0-smoothstep(3.65,4.22,t)
	var brush := smoothstep(0.22,0.8,t)
	# Anchor the full title before cropping the brush reveal.
	var bounds := emblem_rect(w.get_viewport_rect(),won)
	var center := bounds.get_center()
	var edge := floorf(bounds.size.x*brush)
	if not won:
		w.draw_rect(Rect2(0,0,640,360),Color("10162a",0.42*smoothstep(0,0.8,t)))
		ashes(w,t)
	if edge > 0 and opacity > 0:
		var source := Rect2(0,0,edge,bounds.size.y)
		var destination := Rect2(bounds.position,source.size)
		w.draw_texture_rect_region(emblem,Rect2(destination.position+Vector2(0,3),source.size),source,Color("27172e",0.6*opacity))
		w.draw_texture_rect_region(emblem,destination,source,Color(Color.WHITE,opacity))
		if not won:
			spatter(w,center+Vector2(-116,20),t-0.51,opacity,0.8,2.7)
			spatter(w,center+Vector2(118,-23),t-0.86,opacity,1.0,-0.56)
	if won:
		confetti(w,t,center)
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(0,0,640,360),Color(0,0,0,smoothstep(DURATION-0.62,DURATION,t)))

func confetti(w: Node2D, t: float, center: Vector2) -> void:
	if t < 1.7:
		for i in 7:
			var age := t-0.62-i*0.1
			if age <= 0 or age >= 0.38:
				continue
			var spark := center+Vector2(-117+38*i,-8+20*sin(i*4.1)).round()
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

func ashes(w: Node2D, t: float) -> void:
	for i in 52:
		var age := t-i*0.024
		if age < 0:
			continue
		var p := Vector2((i*137)%640+19*sin(2*age+i),age*(65+i%6*11)-5)
		w.draw_set_transform(p.round(),age*2+i)
		w.draw_rect(Rect2(-2,-1,4,2),Color("c8c6c48a") if i%4 else Color("311d32ab"))
	w.draw_set_transform(Vector2.ZERO)

# Fixed droplet positions keep the stain still after its initial splash.
func spatter(w: Node2D, center: Vector2, age: float, opacity: float, size: float, angle: float) -> void:
	if age <= 0:
		return
	var spread := smoothstep(0,0.11,age)
	var red := Color("941426",opacity)
	w.draw_set_transform(center,angle,Vector2.ONE*size*spread)
	var blot := PackedVector2Array()
	for i in 36:
		var radius := 7+2*sin(i*5.3)+pow(maxf(0,cos(i*2.4)),6)*10
		blot.append(Vector2.from_angle(i*TAU/36)*radius*Vector2(1.25,0.87))
	w.draw_colored_polygon(blot,red)
	for i in 19:
		var ray := Vector2.from_angle(i*2.4)
		var drop := ray*(12+(i*13)%24)
		drop.x += 0.64*absf(drop.x)
		var r := 0.8+(i%4)*0.6
		w.draw_line(drop-ray*r,drop,red,r)
		w.draw_circle(drop,r,red)
	w.draw_set_transform(Vector2.ZERO)

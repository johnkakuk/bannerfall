extends RefCounted

enum Style { OTHER, SWORD, BOW }
const RELEASE := 0.60
const SHOT := 0.88
const CUT := 0.57
const INK := Color("261827")
const GOLD := Color("ffce69")
const STEEL := Color("a6d8e8")
const SKIN := Color("edac6e")

static func style(job: String, skill: String) -> Style:
	if skill in ["Long shot","Sure shot","Far sight","Pierce"]:
		return Style.BOW
	if skill == "Attack" and job in ["Archer","Sniper"]:
		return Style.BOW
	if skill in ["Heavy blow","Cleave","Twin strike","Moonfall","Sunrise"]:
		return Style.SWORD
	if skill == "Attack" and job in ["Ashigaru","Scout","Samurai","Shinobi","Kensei","Spymaster"]:
		return Style.SWORD
	return Style.OTHER

static func contact(kind: Style) -> float:
	match kind:
		Style.BOW: return SHOT
		Style.SWORD: return CUT
		_: return 0.4

static func arm(w: Node2D, shoulder: Vector2, hand: Vector2, enemy: bool) -> void:
	var sleeve := Color("a63c31") if enemy else Color("344974")
	w.draw_line(shoulder,hand,INK,7)
	w.draw_line(shoulder,hand,sleeve,5)
	w.draw_line(shoulder.lerp(hand,0.65),shoulder.lerp(hand,0.78),GOLD,5)
	w.draw_circle(hand,3.6,INK)
	w.draw_circle(hand,2.5,SKIN)
	w.draw_circle(hand-Vector2(0,1),1,Color("ffe1aa"))

static func arrow(w: Node2D, tip: Vector2, axis: Vector2) -> void:
	var tail := tip-axis*23
	var cross := axis.orthogonal()
	w.draw_line(tail,tip,INK,3)
	w.draw_line(tail,tip,GOLD,1)
	w.draw_colored_polygon([tip,tip-axis*6+cross*3,tip-axis*6-cross*3],Color.WHITE)
	w.draw_line(tail+cross*2,tail+axis*5,Color.WHITE,2)
	w.draw_line(tail-cross*2,tail+axis*5,Color.WHITE,2)

static func bow(w: Node2D, chest: Vector2, target: Vector2, time: float, enemy: bool) -> void:
	var aim := chest.direction_to(target)
	var raise := smoothstep(0,0.22,time)
	var pull := smoothstep(0.18,0.50,time)
	var relax := smoothstep(RELEASE,RELEASE+0.06,time)
	var lower := smoothstep(SHOT,SHOT+0.18,time)
	var axis := aim.rotated(signf(aim.x)*0.68*(1-raise+lower))
	var cross := axis.orthogonal()
	var grip := chest+axis*(13+6*raise-6*lower)
	var nock := grip-axis*(8+13*pull*(1-relax))
	var curve := PackedVector2Array()
	for i in 17:
		var t := (i-8)/8.0
		curve.append(grip+cross*t*21-axis*(8*t*t+2*sin(PI*t*t)))
	w.draw_polyline([curve[0],nock,curve[16]],Color("ffeccc"),1)
	w.draw_polyline(curve,INK,4)
	w.draw_polyline(curve,Color("c37c38"),2)
	for i in [0,4,12,16]:
		w.draw_circle(curve[i],1.6,GOLD)
	arm(w,chest+axis*5,grip,enemy)
	arm(w,chest-axis*6,nock-axis*relax*15,enemy)
	if time < RELEASE:
		arrow(w,nock+axis*23,axis)

static func flight_arrow(w: Node2D, chest: Vector2, target: Vector2, time: float) -> void:
	if time >= RELEASE and time < SHOT:
		var aim := chest.direction_to(target)
		var flight := (time-RELEASE)/(SHOT-RELEASE)
		var start := chest+aim*21
		var height := minf(18.0,start.distance_to(target)*0.14)
		var tip := start.lerp(target,flight)+Vector2.UP*height*sin(PI*flight)
		var tangent := target-start+Vector2.UP*height*PI*cos(PI*flight)
		arrow(w,tip,tangent.normalized())

static func sword(w: Node2D, chest: Vector2, target: Vector2, time: float, enemy: bool, double: bool) -> void:
	var aim := chest.direction_to(target)
	var side := -1.0 if aim.x < 0 else 1.0
	var raise := smoothstep(0,0.22,time)
	var swing := smoothstep(0.32,CUT+0.08,time)
	var recover := smoothstep(CUT+0.10,CUT+0.28,time)
	var overhead := -2.15 if aim.y >= 0 else -1.38
	var angle := lerpf(-0.18,overhead,raise)
	angle = lerpf(angle,0.38,swing)-0.56*recover
	if double:
		angle = lerpf(lerpf(-0.18,overhead,raise),0.95,smoothstep(0.20,0.41,time))-1.48*smoothstep(0.42,0.66,time)
	var blade := aim.rotated(side*angle)
	var hand := chest+aim*(8+3*swing-3*recover)+Vector2(7*side,-7)*raise*(1-swing)
	var guard := hand+blade*5
	var tip := guard+blade*27
	var cross := blade.orthogonal()*side
	if time > 0.32 and time < CUT+0.1:
		var arc := PackedVector2Array()
		var fade := sin(PI*(time-0.32)/(CUT+0.1-0.32))
		for i in 13:
			arc.append(hand+blade.rotated(-side*i*0.115)*31)
		w.draw_polyline(arc,Color(GOLD,0.55*fade),6)
		w.draw_polyline(arc,Color(Color.WHITE,fade),2)
	w.draw_line(hand-blade*7,guard,INK,5)
	w.draw_line(hand-blade*7,guard,Color("a84933"),2)
	w.draw_colored_polygon([guard-cross*3,guard+cross*3,tip+cross*2,tip+blade*3-cross,tip-cross],INK)
	w.draw_colored_polygon([guard-cross*2,guard+cross*2,tip+cross,tip+blade*2-cross],STEEL)
	w.draw_line(guard-cross,tip-cross,Color.WHITE,1.5)
	w.draw_line(guard-cross*6,guard+cross*6,INK,4)
	w.draw_line(guard-cross*5,guard+cross*5,GOLD,2)
	arm(w,chest-aim*4,hand,enemy)

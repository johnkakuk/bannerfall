extends RefCounted

const Travel = preload("res://travel.gd")
const KYOTO = preload("res://art/battle/kyoto.png")
const CEDARS = preload("res://art/battle/cedars.png")
const LAKE = preload("res://art/battle/lake.png")
var scene: Texture2D
var panorama: Texture2D
var light := Color.WHITE

static func for_site(site: int) -> Texture2D:
	if Travel.NAMES[site] == "Ōtsu" or Travel.TYPES[site] == "river":
		return LAKE
	if Travel.TYPES[site] in ["forest","mountain"] or Travel.NAMES[site] == "Iga":
		return CEDARS
	return KYOTO

func _init(site: int) -> void:
	scene = for_site(site)
	if scene == CEDARS:
		light = Color("c3e8e6")
	elif scene == LAKE:
		light = Color("def1ff")
	else:
		light = Color("ffead5")
	var image := scene.get_image()
	image.resize(672,378,Image.INTERPOLATE_LANCZOS)
	panorama = ImageTexture.create_from_image(image)

func draw(w: Node2D, focus: Vector2, time: float) -> void:
	# Overscan keeps the panorama inside the frame even at the board corners.
	var pan := Vector2(clampf(focus.x*0.045,-16,16),clampf((focus.y-135)*0.05,-9,9)).round()
	var origin := Vector2(-16,-9)-pan
	w.draw_set_transform(origin)
	w.draw_texture(panorama,Vector2.ZERO)
	w.draw_rect(Rect2(0,0,672,378),Color("17293630"))
	if scene == LAKE:
		for i in 28:
			var p := Vector2(438+(i*73)%106,114+(i*27)%62)
			var glint := maxf(0,sin(time*2+i*8.1))
			w.draw_line(p,p+Vector2.RIGHT*(2+6*glint),Color(Color.WHITE,glint*0.63),1)
	else:
		for i in 22:
			var t := time*(0.65+(i%5)*0.1)+i*63.0
			var p := Vector2(fposmod(25*t+11*sin(t*2),700)-14,fposmod(18*t+i*17,400)-11)
			w.draw_set_transform((origin+p).round(),t*1.4)
			var leaf := Color("ec8a49ba") if scene == KYOTO else Color("e4e69a9a")
			w.draw_colored_polygon([Vector2(-3,0),Vector2(0,absf(sin(t*3))),Vector2(3,0),Vector2(0,-1.5)],leaf)
	w.draw_set_transform(Vector2.ZERO)

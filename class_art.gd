extends RefCounted

# Four columns per row: blue front, blue rear, red front, red rear.
const SHEETS = [
	[[preload("res://art/battle/levies.png"), preload("res://art/battle/levies_left.png"), preload("res://art/battle/levies_right.png"),
		preload("res://art/battle/levies_half_left.png"), preload("res://art/battle/levies_half_right.png")], ["Ashigaru","Archer","Herbalist"]],
	[[preload("res://art/battle/vanguard.png"), preload("res://art/battle/vanguard_left.png"), preload("res://art/battle/vanguard_right.png"),
		preload("res://art/battle/vanguard_half_left.png"), preload("res://art/battle/vanguard_half_right.png")], ["Monk","Scout","Samurai"]],
	[[preload("res://art/battle/specialists.png"), preload("res://art/battle/specialists_left.png"), preload("res://art/battle/specialists_right.png"),
		preload("res://art/battle/specialists_half_left.png"), preload("res://art/battle/specialists_half_right.png")], ["Sniper","Physician","Warrior Monk"]],
	[[preload("res://art/battle/elite.png"), preload("res://art/battle/elite_left.png"), preload("res://art/battle/elite_right.png"),
		preload("res://art/battle/elite_half_left.png"), preload("res://art/battle/elite_half_right.png")], ["Shinobi","Kensei","Spymaster","Gunner"]]
]
const Retainer = preload("res://retainer.gd")
var frames := {}
var cheers := {}

func _init() -> void:
	load_fallen()
	var sheet_cheers := preload("res://art/battle/cheer.png").get_image()
	var cell := sheet_cheers.get_size()/4
	for i in ORDER.size():
		var region := Rect2i(Vector2i(i%4,i/4)*cell,cell)
		cheers[ORDER[i]] = prepare(sheet_cheers.get_region(region))
	for sheet in SHEETS:
		var jobs: Array = sheet[1]
		for job in jobs:
			frames[job] = []
		for texture in sheet[0]:
			var source: Image = texture.get_image()
			var size := Vector2i(source.get_width()/4,source.get_height()/jobs.size())
			for row in jobs.size():
				for col in 4:
					var frame := source.get_region(Rect2i(Vector2i(col,row)*size,size))
					frames[jobs[row]].append(prepare(frame))

func prepare(frame: Image) -> Texture2D:
	# Keep each contact registered to the same ground line as the idle pose.
	frame.resize(96,96,Image.INTERPOLATE_LANCZOS)
	for y in 96:
		for x in 96:
			var pixel := frame.get_pixel(x,y)
			frame.set_pixel(x,y,Color.TRANSPARENT if pixel.a < 0.53 else Color(pixel,1.0))
	frame = frame.get_region(frame.get_used_rect())
	frame.fix_alpha_edges()
	frame.resize(roundi(46.0*frame.get_width()/frame.get_height()),46,Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(frame)

func pose(job: String, enemy := false, rear := false, step := 0) -> Texture2D:
	return frames[job][4*step+int(enemy)*2+int(rear)]

func draw(w: Node2D, job: String, enemy: bool, feet: Vector2, dir: Vector2i, distance: float, lift := 0.0, planted := false, attacking := false) -> void:
	var step := Retainer.pose_index(distance)
	var rear := dir.x+dir.y < 0
	var walking := distance > 0 and not attacking
	if walking and step in [1,2]:
		step += 2
	var frame := pose(job,enemy,rear,step)
	var flip := dir.x-dir.y < 0
	w.draw_set_transform(feet,0,Vector2(1,0.34))
	w.draw_circle(Vector2.ZERO,14,Color("211c2a77"))
	var stride := 0.0 if planted else absf(sin(PI*distance/22.0))
	w.draw_set_transform(feet,0,Vector2(-1 if flip else 1,1))
	var x := -floorf(frame.get_width()/2.0)
	if walking:
		w.draw_set_transform(feet-Vector2(0,roundf(lift)),0,Vector2(-1 if flip else 1,1))
		Retainer.Gait.draw(w,3 if rear else 1,Retainer.Gait.beat(distance),Color("722b27") if enemy else Color("303354"))
		var region := Rect2(0,0,frame.get_width(),39)
		w.draw_texture_rect_region(frame,Rect2(Vector2(x,-44-roundi(stride)),region.size),region)
	else:
		w.draw_texture(frame,Vector2(x,2-frame.get_height()-roundi(stride+lift)))

const FALLEN := [preload("res://art/battle/fallen_a.png"),preload("res://art/battle/fallen_b.png")]
const ORDER := ["Ashigaru","Archer","Herbalist","Monk","Scout","Samurai","Sniper","Physician",
	"Warrior Monk","Shinobi","Kensei","Spymaster","Gunner","Hero"]
var down: Dictionary = {}

func load_fallen() -> void:
	for atlas in 2:
		var image: Image = FALLEN[atlas].get_image()
		var size := image.get_size()/4
		for i in 16:
			var index := atlas*8+i/2
			if index >= ORDER.size():
				break
			var frame := image.get_region(Rect2i(Vector2i(i%4,i/4)*size,size))
			frame = frame.get_region(frame.get_used_rect())
			frame.fix_alpha_edges()
			frame.resize(43,roundi(43.0*frame.get_height()/frame.get_width()),Image.INTERPOLATE_LANCZOS)
			if i%2 == 0:
				down[ORDER[index]] = []
			down[ORDER[index]].append(ImageTexture.create_from_image(frame))

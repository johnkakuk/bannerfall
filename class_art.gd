extends RefCounted

# Four columns per row: blue front, blue rear, red front, red rear.
const SHEETS = [
	[preload("res://art/battle/levies.png"), ["Ashigaru","Archer","Herbalist"]],
	[preload("res://art/battle/vanguard.png"), ["Monk","Scout","Samurai"]],
	[preload("res://art/battle/specialists.png"), ["Sniper","Physician","Warrior Monk"]],
	[preload("res://art/battle/elite.png"), ["Shinobi","Kensei","Spymaster","Gunner"]]
]
var frames := {}

func _init() -> void:
	for sheet in SHEETS:
		var source: Image = sheet[0].get_image()
		var jobs: Array = sheet[1]
		var size := Vector2i(source.get_width()/4,source.get_height()/jobs.size())
		for row in jobs.size():
			var variants: Array[Texture2D] = []
			for col in 4:
				var frame := source.get_region(Rect2i(Vector2i(col,row)*size,size))
				# Sample at twice play resolution before discarding faint edge haze.
				frame.resize(96,96,Image.INTERPOLATE_LANCZOS)
				for y in 96:
					for x in 96:
						var pixel := frame.get_pixel(x,y)
						if pixel.a < 0.53:
							frame.set_pixel(x,y,Color.TRANSPARENT)
						else:
							frame.set_pixel(x,y,Color(pixel,1.0))
				frame = frame.get_region(frame.get_used_rect())
				frame.fix_alpha_edges()
				frame.resize(roundi(46.0*frame.get_width()/frame.get_height()),46,Image.INTERPOLATE_LANCZOS)
				variants.append(ImageTexture.create_from_image(frame))
			frames[jobs[row]] = variants

func pose(job: String, enemy := false, rear := false) -> Texture2D:
	return frames[job][int(enemy)*2+int(rear)]

func draw(w: Node2D, job: String, enemy: bool, feet: Vector2, dir: Vector2i, distance: float) -> void:
	var frame := pose(job,enemy,dir.x+dir.y < 0)
	var flip := dir.x-dir.y < 0
	w.draw_set_transform(feet,0,Vector2(1,0.34))
	w.draw_circle(Vector2.ZERO,14,Color("211c2a77"))
	var stride := absf(sin(PI*distance/22.0))
	w.draw_set_transform(feet,0,Vector2(-1 if flip else 1,1))
	w.draw_texture(frame,Vector2(-floorf(frame.get_width()/2.0),2-frame.get_height()-roundi(2*stride)))

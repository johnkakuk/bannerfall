extends RefCounted

# Original seven-row display alphabet for floating results only. Each source
# pixel occupies two screen pixels, including the ink around the silhouette.
const Battle = preload("res://battle.gd")
const GLYPHS := {
	"0": ".####./##..##/##..##/##..##/##..##/##..##/.####.",
	"1": "..##./.###./####./..##./..##./..##./#####",
	"2": ".####./##..##/....##/...##./.###../##..../######",
	"3": "#####./....##/....##/..###./....##/....##/#####.",
	"4": "...##./..###./.####./##.##./######/...##./...##.",
	"5": "######/##..../#####./....##/....##/##..##/.####.",
	"6": ".####./##..../##..../#####./##..##/##..##/.####.",
	"7": "######/##..##/....##/...##./..##../..##../..##..",
	"8": ".####./##..##/##..##/.####./##..##/##..##/.####.",
	"9": ".####./##..##/##..##/.#####/....##/...##./.###..",
	"+": "....../..##../..##../######/..##../..##../......",
	"B": "#####./##..##/##..##/#####./##..##/##..##/#####.",
	"e": "...../...../.###./##.##/#####/##.../.####",
	"C": ".####./##..##/##..../##..../##..../##..##/.####.",
	"M": "##...##/###.###/#######/##.#.##/##...##/##...##/##...##",
	"a": "...../...../####./...##/.####/##.##/.####",
	"c": "...../...../.####/##.../##.../##.../.####",
	"i": "##/../##/##/##/##/##",
	"l": "##./##./##./##./##./##./.##",
	"n": "...../...../####./##.##/##.##/##.##/##.##",
	"o": "...../...../.###./##.##/##.##/##.##/.###.",
	"r": "..../..../#.##/###./##../##../##..",
	"s": "...../...../.####/##.../.###./...##/####.",
	"t": ".##./.##./####/.##./.##./.##./..##",
	"!": "##/##/##/##/##/../##",
	" ": ".../.../.../.../.../.../..."
}
const DAMAGE := Color("ff6665")
const RESTORE := Color("58e99e")
const GOLD := Color("ffb316")
const MISS := Color("9bcfee")
const INK := Color("1c1225")
var glyphs := {}

func glyph(letter: String, ink: Color) -> Texture2D:
	var key := letter+ink.to_html()
	if glyphs.has(key):
		return glyphs[key]
	var rows: PackedStringArray = GLYPHS[letter].split("/")
	var image := Image.create(rows[0].length()+2,10,false,Image.FORMAT_RGBA8)
	# Outline first so the counters and diagonal corners remain legible.
	for y in 7:
		for x in rows[y].length():
			if rows[y][x] == "#":
				image.fill_rect(Rect2i(x,y,3,4),INK)
	for y in 7:
		for x in rows[y].length():
			if rows[y][x] == "#":
				var shade := Color.WHITE.lerp(ink,smoothstep(1,4,y+0.32*x))
				image.set_pixel(x+1,y+1,shade.darkened(0.22 if y == 6 else 0.0))
	var texture := ImageTexture.create_from_image(image)
	glyphs[key] = texture
	return texture

func line(w: Node2D, label: String, center: Vector2, ink: Color, age: float, word := false) -> void:
	if age < 0 or label.is_empty():
		return
	var width := 2
	for letter in label:
		width += 2*(glyph(letter,ink).get_width()-1)
	var left := clampf(center.x-width/2.0,4,636-width)
	var delay := minf(0.047 if word else 0.075,0.32/label.length())
	for i in label.length():
		var texture := glyph(label[i],ink)
		# Numbers tumble in from the units digit. Words read left to right.
		var tick := age-delay*(i if word else label.length()-1-i)
		if tick >= 0:
			var t := clampf(tick/(0.19 if word else 0.36),0,1)
			var lift := (6 if word else (13 if ink == DAMAGE else 18))*4*t*(1-t)
			var drift := 0.0 if word else (1-t)*(-11 if i%2 == 0 else 11)
			var pos := Vector2(left+drift,center.y-10-lift)
			w.draw_texture_rect(texture,Rect2(pos.round(),texture.get_size()*2),false)
		left += 2*(texture.get_width()-1)

func draw(w: Node2D, target: Vector2, age: float, game: Battle) -> void:
	result(w,target,age,game.impact_amount,game.missed,game.critical,game.impact_loot)

func result(w: Node2D, target: Vector2, age: float, amount: int, missed: bool, critical: bool, loot := 0, lane := 0) -> void:
	var spacing := maxi(22,8*str(absi(amount)).length()+5)
	if missed:
		spacing = 34
	var height := 29 if amount < 0 else 36
	var center := Vector2(target.x+lane*spacing,clampf(target.y-height,74,284))
	if missed:
		line(w,"Miss!",center,MISS,age-0.06,true)
		return
	var healing := amount > 0
	var value := ("+" if healing else "")+str(absi(amount))
	line(w,value,center,RESTORE if healing else DAMAGE,age-0.04)
	if critical:
		line(w,"Critical",Vector2(target.x+lane*48,clampf(target.y+11,101,313)),GOLD,age-0.31,true)
	if loot > 0:
		line(w,"+%d coins" % loot,Vector2(target.x,clampf(target.y+35,126,341)),GOLD,age-0.22,true)

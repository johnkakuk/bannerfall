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
# Dedicated sheets use five pose rows and the same four faction/view columns.
const RECON := {
	"Scout": preload("res://art/battle/scout.png"),
	"Shinobi": preload("res://art/battle/shinobi.png"),
	"Spymaster": preload("res://art/battle/spymaster.png")
}
const RECON_FACES = preload("res://art/battle/recon_faces.png")
const RECON_POSES = preload("res://art/battle/recon_poses.png")
const SPY_FACES = preload("res://art/battle/spymaster_faces.png")
const SPY_POSES = preload("res://art/battle/spymaster_poses.png")
const Retainer = preload("res://retainer.gd")
var frames := {}
var march := {}
var cheers := {}

func _init() -> void:
	load_faces()
	load_fallen()
	load_kneeling()
	var sheet_cheers := preload("res://art/battle/cheer.png").get_image()
	var cell := sheet_cheers.get_size()/4
	for i in ORDER.size():
		var region := Rect2i(Vector2i(i%4,i/4)*cell,cell)
		if ORDER[i] not in RECON:
			cheers[ORDER[i]] = prepare(sheet_cheers.get_region(region))
	load_recon()
	for sheet in SHEETS:
		var jobs: Array = sheet[1]
		for job in jobs:
			if job not in RECON:
				frames[job] = []
		for texture in sheet[0]:
			var source: Image = texture.get_image()
			var size := Vector2i(source.get_width()/4,source.get_height()/jobs.size())
			for row in jobs.size():
				if jobs[row] in RECON:
					continue
				for col in 4:
					var frame := source.get_region(Rect2i(Vector2i(col,row)*size,size))
					frames[jobs[row]].append(prepare(frame))

	for job in frames:
		march[job] = []
		for i in 4:
			march[job].append(Retainer.Gait.contacts(frames[job][i].get_image(),
				frames[job][4+i].get_image(),frames[job][12+i].get_image(),i%2 == 1))

func load_recon() -> void:
	var poses := RECON_POSES.get_image()
	var portraits := RECON_FACES.get_image()
	for job in RECON:
		var sheet: Image = RECON[job].get_image()
		var spy: bool = job == "Spymaster"
		var row := 1 if job == "Shinobi" else 0
		var face_sheet := SPY_FACES.get_image() if spy else portraits
		var pose_sheet := SPY_POSES.get_image() if spy else poses
		var pitch := face_sheet.get_height() if spy else face_sheet.get_height()/2
		var cell := 512 if spy else 362
		# The compact hood leaves extra space above each walking pose.
		var tops := [12,292,572,852,1122] if spy else [0,280,560,840,1120]
		frames[job] = []
		faces[job] = []
		down[job] = []
		kneeling[job] = []
		for step in 5:
			for col in 4:
				frames[job].append(prepare(sheet.get_region(Rect2i(col*280,tops[step],280,280))))
		for faction in 2:
			var x := (row*2+faction)*cell
			var face := face_sheet.get_region(Rect2i(faction*pitch,row*pitch,pitch,pitch).grow(-5))
			faces[job].append(face_sizes(face,faction == 1))
			if faction == 0:
				cheers[job] = prepare(pose_sheet.get_region(Rect2i(x,46,cell,cell)))
			kneeling[job].append(prepare(pose_sheet.get_region(Rect2i(x,600 if spy else 420,cell,cell)),33))
			down[job].append(fallen_texture(pose_sheet.get_region(Rect2i(x,1240 if spy else 815,cell,270 if spy else 250))))

func prepare(frame: Image, height := 46) -> Texture2D:
	# Keep each contact registered to the same ground line as the idle pose.
	frame.resize(96,96,Image.INTERPOLATE_LANCZOS)
	for y in 96:
		for x in 96:
			var pixel := frame.get_pixel(x,y)
			frame.set_pixel(x,y,Color.TRANSPARENT if pixel.a < 0.53 else Color(pixel,1.0))
	frame = frame.get_region(frame.get_used_rect())
	frame.fix_alpha_edges()
	frame.resize(roundi(float(height)*frame.get_width()/frame.get_height()),height,Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(frame)

func pose(job: String, enemy := false, rear := false, step := 0) -> Texture2D:
	return frames[job][4*step+int(enemy)*2+int(rear)]

func draw(w: Node2D, job: String, enemy: bool, feet: Vector2, dir: Vector2i, distance: float, lift := 0.0, attacking := false, pinned_facing := -1) -> void:
	var step := Retainer.Gait.pose(distance,attacking)
	var rear := dir.x+dir.y < 0
	var frame: Texture2D
	if step >= 3:
		frame = march[job][int(enemy)*2+int(rear)][step-3]
	else:
		frame = pose(job,enemy,rear,step)
	var flip := dir.x-dir.y < 0
	w.draw_set_transform(feet,0,Vector2(1,0.34))
	w.draw_circle(Vector2.ZERO,14,Color("211c2a77"))
	w.draw_set_transform(feet,0,Vector2(-1 if flip else 1,1))
	var origin := Vector2(-floorf(frame.get_width()/2.0),-44-roundi(lift))
	var waist_y := -16-roundi(lift)-Retainer.Gait.torso_lift(distance,attacking)
	Retainer.Hip.body_frame(w,frame,origin,Color.WHITE,pinned_facing,flip,waist_y)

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
			if ORDER[index] in RECON:
				continue
			var frame := image.get_region(Rect2i(Vector2i(i%4,i/4)*size,size))
			if i%2 == 0:
				down[ORDER[index]] = []
			down[ORDER[index]].append(fallen_texture(frame))

func fallen_texture(frame: Image) -> Texture2D:
	frame = frame.get_region(frame.get_used_rect())
	frame.fix_alpha_edges()
	frame.resize(43,roundi(43.0*frame.get_height()/frame.get_width()),Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(frame)

const PORTRAITS = [preload("res://art/battle/house_faces.png"),preload("res://art/battle/pine_faces.png")]
var faces := {}

func load_faces() -> void:
	for enemy in [false,true]:
		var atlas: Image = PORTRAITS[int(enemy)].get_image()
		var pitch := atlas.get_width()/4.0
		for i in ORDER.size():
			var job: String = ORDER[i]
			if job in RECON:
				continue
			if not faces.has(job):
				faces[job] = []
			var top := Vector2i(roundi((i%4)*pitch),roundi((i/4)*pitch))
			var face := atlas.get_region(Rect2i(top,Vector2i(int(pitch),int(pitch))).grow(-5))
			faces[job].append(face_sizes(face,enemy))

func face_sizes(face: Image, enemy: bool) -> Dictionary:
	if enemy:
		face.flip_x()
	var sizes := {}
	for side in [56,80,128]:
		var image := face.duplicate() as Image
		image.resize(side,side,Image.INTERPOLATE_LANCZOS)
		sizes[side] = ImageTexture.create_from_image(image)
	return sizes

func draw_face(w: Node2D, member: RefCounted, origin: Vector2, side: int, enemy := false, dim := false) -> void:
	var job: String = "Hero" if member == w.house.roster[0] else member.job
	var portrait: Texture2D = faces[job][int(enemy)][side]
	var box := Rect2(origin,Vector2(side,side))
	w.draw_rect(box.grow(2),Color("4c2524") if enemy else Color("162e32"))
	w.draw_rect(box.grow(1),Color("d66d4d") if enemy else Color("d6ae68"))
	w.draw_texture(portrait,origin,Color("878383") if dim else Color.WHITE)

const KNEEL := [preload("res://art/battle/house_kneel.png"),preload("res://art/battle/pine_kneel.png")]
var kneeling := {}

func load_kneeling() -> void:
	for source in KNEEL:
		var atlas: Image = source.get_image()
		var size := atlas.get_size()/4
		for i in ORDER.size():
			var job: String = ORDER[i]
			if job in RECON:
				continue
			if not kneeling.has(job):
				kneeling[job] = []
			var frame := atlas.get_region(Rect2i(Vector2i(i%4,i/4)*size,size))
			kneeling[job].append(prepare(frame,33))

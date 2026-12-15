extends RefCounted

const Hip = preload("res://hip_art.gd")
const Gait = preload("res://gait.gd")
const SHEET = preload("res://art/retainer.png")
const HALF_SHEET = preload("res://art/battle/retainer_half.png")
# The 25° sheet faces S, SE, E, NE, N. Columns are rest and two strides.
const COLUMN_X = [183, 511, 840, 511, 840]
const ROW_Y = [0, 306, 610, 910, 1214]
const CELL_SIZE := Vector2i(228, 304)
# Lowest sandal pixel of each pose, measured from the top of the sheet.
const BASELINES = [
	[294, 302, 299, 295, 295],
	[598, 605, 605, 597, 598],
	[900, 900, 900, 898, 899],
	[1195, 1196, 1200, 1191, 1193],
	[1510, 1512, 1511, 1502, 1502],
]
# Clockwise from east in screen coordinates.
const ROWS = [2, 1, 0, 1, 2, 3, 4, 3]
const FRAME_SIZE := Vector2i(36, 48)
const STRIDE_SECONDS := 0.52
const MARCH_SECONDS := 0.80

static func cycle(time: float, moving: bool) -> float:
	return fposmod(time / (STRIDE_SECONDS if moving else MARCH_SECONDS),1.0) * 44.0 + 0.001

var march := {}
var frames: Array[Texture2D] = []
var facing := 2 # E, SE, S, SW, W, NW, N, NE
var distance := 0.0

func _init() -> void:
	# Sample once at map resolution. Downsampling the complete atlas at draw
	# time with nearest filtering would lose the facial and clothing details.
	var original := SHEET.get_image()
	var half_steps := HALF_SHEET.get_image()
	for y in ROW_Y:
		for i in COLUMN_X.size():
			var source := original if i < 3 else half_steps
			var x: int = COLUMN_X[i]
			var origin := Vector2i(x - CELL_SIZE.x / 2, y)
			var frame := source.get_region(Rect2i(origin, CELL_SIZE))
			frame.resize(FRAME_SIZE.x, FRAME_SIZE.y, Image.INTERPOLATE_LANCZOS)
			frames.append(ImageTexture.create_from_image(frame))

	for row in [1,2,3]:
		var layers: Array[Image] = []
		for i in [0,2,3,1]:
			var image := frames[row*COLUMN_X.size()+i].get_image()
			var line := baseline(row,i)
			layers.append(image.get_region(Rect2i(0,line-46,36,46)))
		if row == 2:
			# In profile both contacts show separated feet.
			# Both source strides lead with the same sleeve. Reverse the
			# second torso and legs while keeping the face pointed ahead.
			layers[3].flip_x()
			march[row] = []
			for stride in [layers[1],layers[3]]:
				var cel := Image.create(48,48,false,Image.FORMAT_RGBA8)
				Gait.layer(cel,stride,18,46,Vector2i(0,-2))
				Gait.layer(cel,layers[0],0,20,Vector2i(0,2))
				march[row].append(ImageTexture.create_from_image(cel))
		else:
			march[row] = Gait.contacts(layers[0],layers[1],layers[2],row == 3,layers[3])

static func baseline(row: int, pose: int) -> int:
	return roundi((BASELINES[row][pose]-ROW_Y[row])*float(FRAME_SIZE.y)/CELL_SIZE.y)

func walk(tangent: Vector2, pixels: float) -> void:
	# A small angular dead band keeps a nearly diagonal road from flickering.
	if distance == 0.0 or absf(angle_difference(facing * PI / 4, tangent.angle())) > deg_to_rad(27):
		facing = posmod(roundi(tangent.angle() / (PI / 4)), 8)
	distance += pixels

const Member = preload("res://character.gd")

func draw(canvas: Node2D, feet: Vector2, elapsed: float, tint := Color.WHITE, jump := 0.0, combat := false, attacking := false, member: Member = null, pinned := false) -> void:
	var job := member.job if member and not combat else ""
	var dual := member != null and member.dual()
	var travel := distance if combat else cycle(elapsed,distance>0)
	var row: int = ROWS[facing]
	var pose := Gait.pose(travel,attacking)
	var lift := Gait.torso_lift(travel,attacking)
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.32))
	canvas.draw_circle(Vector2.ZERO, 13, Color("211c2a66"))
	# The straight-on views can alternate the lead without shifting the silhouette.
	var flip := facing in [3, 4, 5] or (facing == 6 and pose == 2)
	if facing in [2,6] and pose == 4:
		pose = 3
		flip = true
	var stride := 0.0 if attacking else travel
	var waist := feet-Vector2.DOWN*(jump+lift)
	var belt := Hip.mount(waist,facing,stride,distance > 0)
	var held := pinned or (Hip.carries(job) and not dual and not attacking)
	var pinned_facing := Hip.BOTH_ARMS if dual else (facing if held else -1)
	var waist_y := -16.0-jump-lift
	if not dual and Hip.carries(job) and Hip.behind(facing):
		Hip.draw(canvas,belt,member.sword_art(),false,facing)
		if held:
			Hip.resting_hand(canvas,belt,facing,false,true)
	canvas.draw_set_transform(feet, 0, Vector2(-1 if flip else 1, 1))
	if pose >= 3 and march.has(row):
		Hip.body_frame(canvas,march[row][pose-3],Vector2(-24,-44-jump),tint,pinned_facing,flip,waist_y)
	else:
		var foot_y := baseline(row,pose)
		var frame := frames[row * COLUMN_X.size() + pose]
		var origin := Vector2(-18,(3 if combat else 4)-foot_y-lift-jump)
		Hip.body_frame(canvas,frame,origin,tint,pinned_facing,flip,waist_y,pose == 0)
	if Hip.carries(job):
		Hip.sash(canvas,waist,facing,"Hero",-1 if dual else pose)
	if dual and not combat:
		preload("res://dual_motion.gd").rest(canvas,waist,facing,stride,false,member)
	elif Hip.carries(job) and not Hip.behind(facing):
		Hip.draw(canvas,belt,member.sword_art(),false,facing)
		if held:
			Hip.resting_hand(canvas,belt,facing,false,true)

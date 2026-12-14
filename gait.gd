extends RefCounted

# One complete step per leg. The second leg always runs half a cycle later.
const REACH := [1.0,0.5,0.0,-0.5,-1.0,-0.65,0.0,0.65]
const LIFT := [0,0,0,0,0,2,4,2]
const INK := Color("241925")
const WRAP := Color("936248")
const STRAW := Color("edb765")

static func beat(travel: float) -> int:
	return int(travel * 8 / 44.0) % 8

# Local coordinates before horizontal mirroring. Depth separates the two tracks.
static func foot(row: int, step: int, near: bool) -> Vector2:
	var forward := Vector2.from_angle((2-row)*PI/4)
	var side := Vector2(-forward.y,forward.x)
	var phase := (step + (0 if near else 4)) % 8
	var point: Vector2 = side*(5 if near else -5) + forward*REACH[phase]*(6 if row == 2 else 3.5)
	return Vector2(point.x,point.y*0.42-LIFT[phase]).round()

static func draw(w: Node2D, row: int, step: int, cloth: Color) -> void:
	var forward := Vector2.from_angle((2-row)*PI/4)
	for near in [false,true]:
		var ankle := foot(row,step,near)
		var hip := Vector2(-forward.y*(4 if near else -4),-10).round()
		var knee := hip.lerp(ankle,0.48).round()
		if LIFT[(step + (0 if near else 4)) % 8] > 0:
			knee += Vector2(2,-1)
		var shade := 0.0 if near else 0.32
		w.draw_line(hip,knee,INK,7)
		w.draw_line(knee,ankle,INK,6)
		w.draw_line(hip,knee,cloth.darkened(shade),5)
		w.draw_line(knee,ankle,WRAP.darkened(shade),3)
		var toe := ankle+Vector2(1 if row in [1,2,3] else 0,0)
		w.draw_rect(Rect2(toe-Vector2(3,2),Vector2(6,4)),INK)
		w.draw_rect(Rect2(toe-Vector2(2,1),Vector2(4,2)),WRAP.darkened(shade))
		w.draw_rect(Rect2(toe+Vector2(-1,0),Vector2(3,1)),STRAW.darkened(shade))

extends RefCounted
const D=preload("res://scripts/data.gd")
const CANNONS=[0,2,4,5,15,16,17]
const AXIS=Vector3(0,.37,-1)/sqrt(1.1369)
const BASE_HEIGHT=.025

static func scale_for(k:int) -> float:
	return 1.29 if D.footprint(k)>1 else .84

static func barrel_count(k:int,branch:int) -> int:
	if k==17: return 3
	return 2 if k in [2,5,15] or branch==1 else 1

static func breech(index:int,count:int) -> Vector3:
	return Vector3((index-(count-1)*.5)*.18,.73,-.16)

static func length_for(k:int,tier:int,branch:int) -> float:
	return .55+.035*(k%5)+.07*tier+(.22 if branch==2 else 0.0)

static func opening(length:float) -> float:
	return length*.84+.13

static func launch(t:Dictionary) -> Vector3:
	var k=t.type
	var port=Vector3.UP*1.45
	if k in CANNONS:
		var count=barrel_count(k,t.branch)
		var index=t.get("barrel",0)%count
		t.barrel=(index+1)%count
		port=breech(index,count)+AXIS*opening(length_for(k,t.tier,t.branch))
	elif k==1:
		port=Vector3(.16,1.39,0)
	var base=Vector3(t.p.x,BASE_HEIGHT,t.p.y)
	return base+Basis(Vector3.UP,t.aim)*port*scale_for(k)

static func path(shot:Dictionary,dest:Vector3,t:float) -> Vector3:
	var start=shot.get("launch",Vector3(shot.from.x,.93,shot.from.y))
	var heading=shot.get("axis",Vector3.UP)
	var delta=dest-start
	var dist=delta.length()
	var arc=.15+minf(1.8,dist*.31) if shot.k in [4,15,23] else .05
	# Keep the exit tangent along the barrel, including targets directly above the tower.
	var control=start+heading*clampf(dist*.32,.2,1.3)
	if delta.dot(heading)<.15: arc+=.64
	return start.bezier_interpolate(control,start.lerp(dest,.67)+Vector3.UP*arc,dest,t)

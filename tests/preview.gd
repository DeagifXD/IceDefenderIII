extends SceneTree
# Deterministic visual showcase. Does not open or write player profiles.
const Main=preload("res://scripts/main.gd")
const D=preload("res://scripts/data.gd")
var a
func _initialize(): run.call_deferred()
func run():
	a=Main.new()
	a.test=true
	root.add_child(a)
	a.sound.quiet=false
	a.sound.loop_track(2,"wind")
	a.profile.unlocked=3
	a.brief(3)
	a.army=[0,D.MINT,1,2,3]
	a.skills=[0,1,2]
	a.start()
	a.intro=0
	a.fade=0
	a.mouse=Vector2(-100,-100)
	var b=a.sim
	var s=b.s
	s.money=460
	s.time=110.0
	s.hp=74
	s.cleared=2
	s.wave=3
	s.queue=s.queue.filter(func(q):return q[3]>=3)
	s.energy=100
	b.place(Vector2i(4,4),0)
	for j in 7: b.spawn(j%4,-.43+.14*j,2,-2.25-.48*(j%3))
	for frame in 960:
		var t=frame/60.0
		a.world.zoom=.69+.31*smoothstep(.3,3.5,t)
		if frame in [44,81,116,150]:
			var i=[44,81,116,150].find(frame)
			var k=[25,2,1,3][i]
			var cell=[Vector2i(2,4),Vector2i(8,4),Vector2i(6,5),Vector2i(9,5)][i]
			for offset in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT]:
				if b.place(cell+offset,k):
					a.sound.play("build")
					break
		if frame%56==6:
			for j in 2:
				b.spawn((frame+j)%4,sin(frame*.023+j*3.14)*.63,2,-4.0)
		if frame==435:
			s.skills=[2,3,4]
			a.skills=s.skills
		for k in 5:
			if frame==[175,318,454,588,770][k]:
				s.energy=100
				a.ability=k
				a.cast(Vector2(0,-1.55))
		if frame==944: a.sound.silence()
		await process_frame
	quit()

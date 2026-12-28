extends SceneTree
const Main=preload("res://scripts/main.gd")
func _initialize(): run.call_deferred()

func run():
	var app=Main.new()
	app.test=true
	root.add_child(app)
	app.set_process(false)
	app.brief(0)
	app.start()
	app.intro=0
	var b=app.sim
	var w=app.world
	b.spawn(0,-.14,0,-2.8)
	var aircraft=b.s.e[0]
	app._process(.05)
	var last=w.actors[aircraft.id].position
	var steps=0
	var logic_steps=0
	var logic_z=aircraft.p.y
	for frame in 60:
		app._process(1.0/60)
		if logic_z!=aircraft.p.y: logic_steps+=1
		logic_z=aircraft.p.y
		var p=w.actors[aircraft.id].position
		if not is_equal_approx(p.z,last.z): steps+=1
		last=p
	print("Logic steps: ",logic_steps)
	print("Flight: ",steps," forward position changes in 60 rendered updates")
	var failures=int(steps<58)
	b.s.money=1000
	if not b.place(Vector2i(6,3),0):
		printerr("Invalid fixture")
		quit(1)
		return
	var tower=b.s.t[0]
	aircraft.p=tower.p+Vector2(-1.95,-.6)
	aircraft.origin=aircraft.p.x
	aircraft.freeze=1.0
	for i in 45:
		app._process(1.0/60)
		if b.s.shots.is_empty(): continue
		var shot=b.s.shots[0]
		var gun=w.actors[tower.id]
		# Physical end of the basic cannon, measured in model coordinates.
		var expected=gun.to_global(Vector3(0,.73,-.16)+Vector3(0,.37,-1).normalized()*(.62*.84+.13))
		var origin=shot.get("launch",Vector3(shot.from.x,.93,shot.from.y))
		print("Aim gap (degrees) ", snappedf(rad_to_deg(angle_difference(gun.rotation.y,tower.aim)),.1))
		var miss=expected.distance_to(origin)
		print("Cannon: launch error ",snappedf(miss,.001)," world units")
		if miss>.025 or not gun.global_basis.z.normalized().dot(Vector3(tower.p.x-aircraft.p.x,0,tower.p.y-aircraft.p.y).normalized())>.96: failures+=1
		print("Motion failures ",failures)
		quit(failures)
		return
	printerr("No shot fired")
	quit(1)

extends SceneTree
const Main=preload("res://scripts/main.gd")
var app
var failures=0
func check(expr,msg):
	if not expr:
		failures+=1
		printerr("Failed: ",msg)
func _initialize(): run.call_deferred()
func click(point:Vector2):
	var ev=InputEventMouseButton.new()
	ev.position=point
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.pressed=true
	root.push_input(ev,true)
	ev.pressed=false
	root.push_input(ev,true)
	await process_frame
	await RenderingServer.frame_post_draw

func run():
	app=Main.new()
	app.test=true
	app.storage=ProjectSettings.globalize_path("res://../.tools/save_check_%d/" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(app.storage)
	root.add_child(app)
	await process_frame
	await RenderingServer.frame_post_draw
	await click(Vector2(319,340))
	check(app.page=="map","Map click")
	var marker=app.world.camera.unproject_position(app.world.places[0])
	await click(marker+Vector2(0,65))
	check(app.page=="brief","Briefing click")
	await click(Vector2(1069,726))
	check(app.page=="battle","Battle click")
	await click(Vector2(1316,742))
	await click(Vector2(140,740))
	check(app.pick==0,"Pick cannon")
	var pos=Vector2i(3,4)
	if pos in app.sim.blocked: pos=Vector2i(3,5)
	await click(app.world.xy(app.sim.pos(pos,0)))
	check(app.sim.s.t.size()==1 and app.sim.s.money==120,"Tower built")
	await click(app.world.xy(app.sim.pos(pos,0)))
	check(app.selected!=null,"Tower inspect")
	await click(Vector2(1250,432))
	check(app.sim.s.t[0].tier==1 and app.sim.s.money==120,"No in-match upgrade")
	await click(Vector2(1258,40))
	check(app.speed==2,"Speed")
	await click(Vector2(1371,39))
	check(app.page=="pause","Pause")
	var saved=app.sim.s.duplicate(true)
	await click(Vector2(688,581))
	check(app.page=="home","Home click")
	app.load_slot(1)
	check(app.profile.battle.is_empty(),"Profiles isolated")
	app.load_slot(0)
	check(app.profile.battle==saved,"Save data")
	app.action("resume")
	check(app.sim.s==saved and app.page=="battle","Resume")
	app.sim.s.outcome=3
	app.finish()
	check(app.profile.gems==3 and app.profile.unlocked==1 and app.profile.battle.is_empty(),"Completion")
	app.finish()
	check(app.profile.gems==3 and app.profile.alloy==150,"Do not duplicate settlement")
	app.action("buy/0")
	check(app.profile.gems==2 and app.profile.tech[0]==1,"Research")
	app.action("reset")
	check(app.profile.gems==3 and app.profile.tech[0]==0,"Refund")
	for i in 5:
		app.brief(10*i)
		app.start()
		app.intro=0
		app.world.move_cam(0,0)
		for x in app.sim.sz.x:
			for y in app.sim.sz.y:
				var cell=Vector2i(x,y)
				var p=app.world.xy(app.sim.pos(cell,0))
				check(app.world.cell(p)==cell and Rect2(0,85,1440,610).has_point(p),"Offscreen cell %d %s %s" % [i,cell,p])
		app.sim.s.outcome=3
		app.finish()
	print("Input and save failures ",failures)
	quit(failures)

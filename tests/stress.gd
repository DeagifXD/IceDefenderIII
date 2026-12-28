extends SceneTree
const Main=preload("res://scripts/main.gd")
var app
func _initialize(): run.call_deferred()
func snap(n):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/"+n+".png"))
func run():
	app=Main.new()
	app.test=true
	root.add_child(app)
	app.profile.unlocked=49
	for i in 5:
		app.brief(i*10+9)
		app.army=[0,1,2,3,4,8,11,17]
		app.start()
		app.fade=0
		app.intro=0
		var sim=app.sim
		sim.s.money=9000
		sim.s.time=204
		sim.s.wave=5
		sim.s.cleared=4
		sim.s.queue=sim.s.queue.filter(func(item):return item[3]==5)
		sim.s.energy=92
		for j in 18:
			var cell=Vector2i(1+(j%6)*int(sim.sz.x/6.0),sim.sz.y-2-int(j/6.0)*2)
			sim.place(cell,app.army[j%8])
			sim.s.cooldowns.clear() # Populate the stress fixture before timing.
		for j in 12:
			sim.spawn((i*5+j%4),j*.15-.84,4,-sim.radius+.7+j%4*.73)
		sim.s.money=245
		app.speed=1
		for j in 8: await process_frame
		await snap("chapter"+str(i))
		if i==4:
			sim.spawn(24,0,4,-sim.radius+.1)
			for j in 5: await process_frame
			app.cinematic=1.44
			await snap("boss")
			app.cinematic=0
			for j in 34: sim.spawn(j%4+10,(j%10)*.18-.84,4,-sim.radius+int(j/10.0))
			var start=Time.get_ticks_msec()
			for j in 230: await process_frame
			print("Burst: 18 placement attempts, 47 aircraft, 230 frames, avg FPS = ",230000.0/(Time.get_ticks_msec()-start))
			sim.s.outcome=3
			app.win_delay=2.0
			await snap("ending")
	quit()

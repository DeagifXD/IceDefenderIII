extends SceneTree
# Runs outside the game against either the project or the exported Windows pack.
const Main=preload("res://scripts/main.gd")
const D=preload("res://scripts/data.gd")
var app
var failures=0

func _initialize(): run.call_deferred()

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		failures+=1

func check_screen(label:String):
	app.fade=0
	app.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var before=app.ui.hits.duplicate(true)
	var page=app.page
	var ev=InputEventKey.new()
	ev.keycode=KEY_F2
	ev.pressed=true
	root.push_input(ev,true)
	ev.pressed=false
	root.push_input(ev,true)
	await process_frame
	await RenderingServer.frame_post_draw
	check(app.page==page and app.ui.hits==before,label+" F2 changed controls")
	for item in app.ui.hits:
		check(item[1]!="cheats" and not item[1].begins_with("assist/"),label+" retired control")
	if OS.get_cmdline_user_args().size()==1:
		var path=OS.get_cmdline_user_args()[0].path_join("ui_"+label+".png")
		check(root.get_texture().get_image().save_png(path)==OK,"capture "+label)

func run():
	app=Main.new()
	app.test=true
	root.add_child(app)
	app.set_process(false)
	app.mouse=Vector2(-40,-40)
	check(not app.has_method("cheat_command") and not app.has_method("smoke"),"development commands")
	check(not app.sim.has_method("jump_wave") and not app.sim.has_method("clear_airspace"),"wave shortcuts")
	await check_screen("home")
	check(app.ui.hit(Vector2(1278,68))=="","old home hitbox")
	app.action("map")
	await check_screen("map")
	app.action("level/1")
	check(app.page=="map" and app.profile.unlocked==0,"locked map")
	app.action("level/0")
	await check_screen("brief")
	app.action("confirm")
	app.intro=0
	app._process(.05)
	await check_screen("battle")
	check(app.ui.hit(Vector2(1350,115))=="","old battle hitbox")
	var b=app.sim
	var s=b.s
	var original=app.profile.duplicate(true)
	var before=s.duplicate(true)
	for id in ["cheats","assist/unlock","assist/alloy","assist/gold","assist/energy","assist/guard","assist/rapid","assist/clear","assist/wave","assist/win"]:
		app.action(id)
	check(app.profile==original and before==s and app.page=="battle","retired actions modified game")
	app._process(.1)
	check(s.time>before.time,"clock after F2")
	check(b.place(Vector2i(3,3),0) and s.money==120,"gold consumption")
	check(not b.skill(0,Vector2.ZERO),"insufficient energy")
	s.energy=D.PRICE[0]
	check(b.skill(0,Vector2.ZERO) and s.energy==0,"energy consumption")
	b.hit_tower(s.t[0],10)
	b.guard(9)
	check(s.t[0].hp==90 and s.hp==91,"damage to tower and wall")
	b.spawn(0,0.0,0,-2.0)
	var plane=s.e[0]
	var pos=plane.p
	b.hurt(plane,0,2.0)
	b.tick(.05)
	check(plane.hp==plane.max-2 and plane.hp>0 and plane.p.y>pos.y,"normal hit and movement")
	app.open_pause()
	await check_screen("pause")
	app.back()
	app.action("home")
	app.action("resume")
	check(app.sim.s==s,"resume checkpoint")
	app.sim.s.outcome=2
	app.finish()
	await check_screen("result")
	check(app.profile.unlocked==1 and app.profile.gems==2,"campaign settlement")
	app.go("home")
	app.action("workshop")
	await check_screen("workshop")
	for page in ["tech","settings","medals","book"]:
		app.go("home")
		app.action(page)
		await check_screen(page)
	app.profile.unlocked=D.LAST
	app.brief(23)
	app.army=[0,25,11,26,10,8,7,28]
	app.start()
	app.intro=0
	for x in [3,8,12]:
		b.s.cooldowns.clear()
		check(b.place(Vector2i(x,4),11),"radar fixture")
	var first=b.s.queue.filter(func(q):return q.size()>4)[0]
	b.s.time=first[0]-3.2
	b.s.queue=b.s.queue.filter(func(q):return q[0]>=first[0])
	b.s.wave=2
	b.s.cleared=1
	app._process(.05)
	await check_screen("forest")
	app.brief(D.LAST)
	app.start()
	app.intro=0
	app._process(.05)
	await check_screen("late")
	print("Release interface failures ",failures)
	quit(failures)

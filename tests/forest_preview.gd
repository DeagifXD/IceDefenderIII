extends SceneTree
# Staged timeline. Actual waves and hangar cells are read from the level.
const Main=preload("res://scripts/main.gd")
const D=preload("res://scripts/data.gd")
var a
var b
var failures=0
var stills=false

func _initialize(): run.call_deferred()

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		failures+=1

func snap(name):
	if not stills: return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/"+name+".png"))

func visit(w):
	var q=b.s.queue.filter(func(x):return x[3]==w and x.size()>4)[0]
	b.s.queue=b.s.queue.filter(func(x):return x[3]>=w and x[0]>=q[0])
	b.s.time=q[0]-4.4
	b.s.wave=w+1
	b.s.cleared=w
	b.s.e.clear()
	b.s.pending.clear()
	b.s.shots.clear()
	b.pulses.clear()
	return q[4]

func place(k,c):
	a.action("pick/"+str(k))
	a.mouse=a.world.xy(b.pos(c,0))
	a.interact()
	check(a.pick<0,"mouse placement "+str(k))
	a.mouse=Vector2(-20,-20)

func run():
	stills="--stills" in OS.get_cmdline_user_args()
	a=Main.new()
	a.test=true
	root.add_child(a)
	b=a.sim
	a.profile.unlocked=23
	a.mouse=Vector2(-20,-20)
	a.sound.quiet=stills
	if not stills:
		a.sound.loop_track(2,"wind")
		a.sound.loop_track(0,"title")
	a.brief(23)
	a.fade=0
	a.army=[0,25,11,26,10,8,12,7,28]
	var upcoming
	var first
	for i in 1320:
		match i:
			46: await snap("forest_cards")
			75: a.action("map_detail")
			137: await snap("forest_map")
			183:
				a.back()
				a.action("confirm")
				check(a.page=="battle","battle")
				a.intro=0
				a.world.zoom=.89
				a.world.move_cam(0)
				b.s.money=1100
				for x in [3,8,12]:
					var c=Vector2i(x,4)
					if not b.free_cell(c,11): c.y+=1
					if not b.free_cell(c,11): c.x-=1
					b.s.cooldowns.clear()
					check(b.place(c,11),"radar cell")
				first=visit(1)
			318: await snap("forest_scan")
			419: await snap("forest_countdown")
			472: await snap("forest_lift")
			490:
				check(b.s.e.any(func(e):return e.has("from_hangar")),"actual sortie")
				place(0,first+Vector2i(1,1))
			588: await snap("forest_flight")
			634:
				upcoming=visit(3)
				a.ttl=0
			709: await snap("forest_warning")
			748:
				a.action("pick/26")
				a.mouse=a.world.xy(b.pos(upcoming,0))
			776: await snap("forest_target")
			813:
				a.interact()
				check(upcoming not in b.s.thickets and b.free_cell(upcoming,0),"destroy hangar via mouse")
			826: await snap("forest_destroy")
			886: place(0,upcoming)
			941:
				check(b.at_cell(upcoming)!=null and not a.world.hangars.has(upcoming),"rebuild via mouse")
				await snap("forest_newtower")
			965:
				for j in 16:
					b.spawn(35 if j%2==0 else 0,-.8+.105*j,3,-4.5+.69*(j%4))
			1110: await snap("forest_radar")
			1300: a.sound.silence()
		await process_frame
	print("Forest interface failures ",failures)
	quit(failures)

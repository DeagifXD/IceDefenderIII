extends SceneTree
# Deterministic showcase with scripted waves, without changing the player's profile.
const Main=preload("res://scripts/main.gd")
const D=preload("res://scripts/data.gd")
var a
var b

func _initialize(): run.call_deferred()

func snap(name):
	if "--stills" not in OS.get_cmdline_user_args(): return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/"+name+".png"))

func scene(n,deck,zoom):
	a.brief(n)
	a.army=deck
	a.start()
	a.intro=0
	a.fade=0
	a.world.zoom=zoom
	a.world.move_cam(0)
	b.s.time=110
	b.s.money=1100
	b.s.cleared=3
	b.s.wave=3
	b.s.queue=b.s.queue.filter(func(q):return q[3]>=3)

func build(k,c):
	b.s.cooldowns.erase(k)
	if not b.place(c,k):
		printerr("FAIL place ",k," ",c)
		quit(1)
		return
	return b.s.t.back()

func run():
	a=Main.new()
	a.test=true
	root.add_child(a)
	b=a.sim
	a.mouse=Vector2(-10,-10)
	a.profile.unlocked=49
	a.profile.alloy=650
	a.sound.quiet="--stills" in OS.get_cmdline_user_args()
	if not a.sound.quiet:
		a.sound.loop_track(2,"wind")
		a.sound.loop_track(0,"title")
	a.action("workshop")
	a.action("focus/11")
	a.fade=0
	var victim
	for i in 1080:
		match i:
			45: await snap("radar_tower")
			70: a.action("focus/10")
			85: await snap("arcane_tower")
			90:
				scene(22,[11,10,0,25,8,7,28],.82)
				for signum in [-1,1]:
					var c=Vector2i(8+signum*3,5)
					if c in b.blocked: c.y-=1
					build(11,c)
					var wing=Vector2i(8+signum*2,6)
					if wing in b.blocked: wing.y+=1
					build(10,wing)
				for j in 13:
					b.spawn(35 if j%2 else 17,-.8+.13*j,2,-4.2+.54*(j%4))
			231: await snap("radar_sweep")
			335: await snap("arcane_marks")
			408:
				a.world.map_view(1)
				a.brief(14)
			434: await snap("raid_brief")
			442: a.action("map_detail")
			479: await snap("raid_map")
			527:
				scene(14,[25,0,7,28,5,6,26,27],.94)
				a.ttl=0
				for x in [4,7,10]:
					var t=build(25,Vector2i(x,6))
					if x==7: victim=t
				b.spawn(D.RAIDER,-1,2,0)
			603: await snap("raid_warning")
			654:
				a.action("pick/28")
				a.mouse=a.world.xy(victim.p)
				a.interact()
				a.mouse=Vector2(-10,-10)
			817: await snap("raid_bomb")
			940: await snap("raid_damage")
			957:
				a.go("home")
				a.action("book")
				a.action("list/1")
				a.action("collection/1")
				a.action("entry/50")
			1005: await snap("raid_book")
			1068: a.sound.silence()
		await process_frame
	quit()

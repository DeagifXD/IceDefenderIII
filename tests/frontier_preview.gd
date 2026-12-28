extends SceneTree
# Scripted demonstration of the actual battle and selection controls. No disk profiles.
const Main=preload("res://scripts/main.gd")
const D=preload("res://scripts/data.gd")
const FULL=[0,2,7,8,13,29,37,34,25,27,11,28]
var a
var b
var gap
var mint
func _initialize(): run.call_deferred()

func scene(n,deck,zoom):
	a.brief(n)
	a.army=deck.duplicate()
	a.start()
	a.fade=0
	a.intro=0
	a.world.zoom=zoom
	a.world.move_cam(0)
	b.s.time=110
	b.s.money=1100
	b.s.cleared=2
	b.s.wave=3
	b.s.queue=b.s.queue.filter(func(q):return q[3]>=3)

func place(k,cell):
	a.action("pick/"+str(k))
	a.mouse=a.world.xy(b.pos(cell,0))
	a.interact()
	a.mouse=Vector2(-100,-100)
	if a.pick!=-1:
		printerr("FAIL card ",k," at ",cell)
		a.cancel()

func snap(name):
	if "--stills" not in OS.get_cmdline_user_args(): return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/"+name+".png"))

func run():
	a=Main.new()
	a.test=true
	root.add_child(a)
	b=a.sim
	a.sound.quiet="--stills" in OS.get_cmdline_user_args()
	if not a.sound.quiet:
		a.sound.loop_track(2,"wind")
		a.sound.loop_track(0,"title")
	a.profile.unlocked=49
	a.chapter=2
	a.go("map")
	a.fade=0
	a.mouse=Vector2(-100,-100)
	for i in 1080:
		match i:
			78:
				a.action("level/25")
				a.army=FULL.duplicate()
			180: a.action("map_detail")
			252:
				a.back()
				for k in [11,25,27]: a.action("bring/"+str(k))
				a.action("confirm")
			342:
				scene(25,FULL,.86)
				gap=b.gaps.filter(func(c):return c.x==8)[0]
				for j in 7: b.spawn(35 if j%2 else 12,-.42+.135*j,2,-2.85+.54*(j%3))
			398: place(27,gap)
			452: place(11,gap)
			490: place(28,gap)
			536: place(13,Vector2i(6,6))
			559: place(8,Vector2i(10,7))
			582: place(37,Vector2i(8,8))
			703:
				scene(14,[0,25,29,2,26,27,11,6,28,5,3,4],.73)
				mint=Vector2i(5,5)
				while not b.free_cell(mint,25): mint.y+=1
				place(25,mint)
				place(28,mint)
				b.spawn(30,-.28,2,-2.72)
				b.s.e.back().special=.45
				for j in 3: b.spawn(25,.25+j*.113,2,-2.89+j*.43)
			770: await snap("dive_warning")
			812:
				var cell=Vector2i(9,4)
				while not b.free_cell(cell,29): cell.y+=1
				place(29,cell)
			868: await snap("bounty")
			924:
				b.spawn(30,-.27,2,-2.28)
				b.s.e.back().special=.1
				b.spawn(25,.31,2,-2.1)
			1050: a.sound.silence()
		await process_frame
	quit()

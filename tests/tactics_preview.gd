extends SceneTree
# Focused recordings and interface checks with isolated test profiles.
const Main=preload("res://scripts/main.gd")
const D=preload("res://scripts/data.gd")
var a
var b
var s
var failures=0
var capture=false

func _initialize(): run.call_deferred()

func check(ok,reason):
	if not ok:
		printerr("FAIL ",reason)
		failures+=1

func snap(label):
	if not capture: return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/"+label+".png"))

func stage(n,army,zoom):
	a.brief(n)
	a.army=army
	a.start()
	a.fade=0
	a.intro=0
	a.world.zoom=zoom
	s=b.s
	s.money=1800
	s.time=115.0
	s.wave=3
	s.cleared=2
	s.energy=96
	s.queue=s.queue.filter(func(q):return q[3]>=3)
	a.world.move_cam(0)
	a.mouse=Vector2(-100,-100)

func build_at(k,cell):
	for d in [Vector2i.ZERO,Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i(1,1),Vector2i(-1,1),Vector2i(0,2)]:
		if b.place(cell+d,k):
			a.sound.play("build")
			return s.t.back()
	check(false,"Cannot build "+str(k))
	return null

func tool(k,cell):
	a.action("pick/"+str(k))
	a.mouse=a.world.xy(b.pos(cell,0))
	a.interact()
	check(a.pick<0,"tool input "+str(k))
	a.mouse=Vector2(-100,-100)

func run():
	capture="--stills" in OS.get_cmdline_user_args()
	a=Main.new()
	a.test=true
	root.add_child(a)
	b=a.sim
	a.sound.quiet=capture
	if not capture: a.sound.loop_track(2,"wind")
	a.profile.unlocked=49
	a.brief(25)
	a.fade=0
	if capture:
		await process_frame
		await snap("tactics_brief")
		a.action("map_detail")
		a.fade=0
		await process_frame
		await snap("map_detail")
		a.back()
		a.army=[0]
		a.action("confirm")
		a.fade=0
		check(a.missing==[25,11,27],"combined warning")
		check(a.page=="loadout_warning","fog warning")
		await process_frame
		await snap("tactics_warning")
	stage(44,[19,22,7,11,16,20,18,8,25,28,26,42],.64)
	var nest=build_at(19,Vector2i(5,6))
	var lair=build_at(22,Vector2i(11,6))
	tool(D.COVER,nest.cell)
	for i in 7: b.spawn([17,23,18,16][i%4],-.42+.13*i,2,-2.6+.68*(i%3))
	var field
	var gap
	for i in 960:
		if i==75: await snap("tactics_wings")
		if i==165: await snap("tactics_wings2")
		if i<330:
			a.world.zoom=.64+.14*smoothstep(45,311,i)
			a.world.yaw=.17*sin(i*.012)
			if i%66==52:
				for j in 3: b.spawn([16,17,18][j],-.33+.31*j,2,-3.1)
		if i==330:
			stage(25,[11,13,8,7,9,12,3,6,25,27,28,26],.85)
			gap=b.gaps[0]
			for c in b.gaps:
				if c.x==8: gap=c
			for j in 8: b.spawn(11 if j%2 else 12,-.68+.17*j,2,-2.6+.4*(j%3))
			a.action("pick/27")
			a.mouse=a.world.xy(b.pos(gap,0))
		if i==346: await snap("tactics_gap")
		if i==365:
			a.interact()
			check(gap in s.rafts,"raft via mouse")
			a.mouse=Vector2(-100,-100)
		if i==389: await snap("fog_full")
		if i==394: build_at(11,gap)
		if i==420: tool(D.COVER,gap)
		if i==437:
			build_at(13,Vector2i(6,6))
			build_at(8,Vector2i(10,7))
		if i==470: await snap("tactics_fog")
		if i==561: await snap("tactics_lightning")
		if i==615:
			stage(17,[7,8,3,6,4,2,1,25,28,27,26,34],.77)
			field=build_at(7,Vector2i(6,5))
			tool(D.COVER,field.cell)
			for j in 4:
				b.spawn(5,field.p.x/7-.21+.12*j,2,field.p.y-.89-j*.64)
			for j in 7: b.spawn(6 if j%2==0 else 5,.33+.044*j,2,-2.31+.63*(j%3))
		if i==682: await snap("tactics_barrier")
		if i==782:
			a.action("pick/26")
			a.mouse=a.world.xy(b.pos(Vector2i(10,4),0))
		if i==806:
			a.interact()
			check(b.cooldown(D.BOMB)>0,"bomb via mouse")
			a.mouse=Vector2(-100,-100)
		if i==820: await snap("tactics_bomb")
		if i==944: a.sound.silence()
		await process_frame
	print("Tactical interface failures ",failures)
	quit(failures)

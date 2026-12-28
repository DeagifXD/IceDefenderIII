extends SceneTree
const Main=preload("res://scripts/main.gd")
const D=preload("res://scripts/data.gd")
var a
var failures=0

func _initialize(): run.call_deferred()

func check(value,reason):
	if not value:
		printerr("FAIL ",reason)
		failures+=1

func snap(label):
	a.fade=0
	a.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/fx_"+label+".png"))

func advance(n):
	for i in n: a._process(1.0/60)

func run():
	a=Main.new()
	a.test=true
	root.add_child(a)
	a.set_process(false)
	a.profile.unlocked=1
	a.brief(1)
	check(a.army==[0,D.MINT,1],"Mint second card")
	await snap("brief")
	a.start()
	a.intro=0
	a.mouse=Vector2(900,376)
	var b=a.sim
	var s=b.s
	s.money=1000
	a.action("pick/25")
	a.mouse=a.world.xy(b.pos(Vector2i(3,4),D.MINT))
	a.interact()
	check(s.t.size()==1 and s.t[0].type==D.MINT,"Mint via input")
	b.place(Vector2i(7,3),0)
	advance(31)
	await snap("cards")
	advance(580)
	a.selected=s.t[0]
	await snap("mint")
	a.cancel()
	a.profile.unlocked=24
	for k in 5:
		a.brief(3)
		a.skills=[k]
		a.army=[0,25,1,2,3]
		a.start()
		a.intro=0
		s=b.s
		s.money=480
		s.energy=100
		s.time=108
		s.wave=3
		s.cleared=2
		s.queue=s.queue.filter(func(q):return q[3]>=3)
		b.place(Vector2i(4,5),0)
		b.place(Vector2i(8,4),2)
		b.place(Vector2i(2,4),25)
		for i in 6: b.spawn(i%4,-.48+i*.189,2,-1.85+.67*(i%3))
		a.ability=k
		a.cast(Vector2(0,-.6))
		advance([47,29,48,53,37][k])
		check(a.world.visuals.mesh.get_surface_count()==1,"No visible spell "+str(k))
		await snap(str(k))
		advance(44)
		await snap(str(k)+"b")
	a.brief(0)
	a.army=[0]
	a.start()
	a.intro=0
	s=b.s
	s.money=450
	b.place(Vector2i(6,3),0)
	b.spawn(0,-.3,0,-1.26)
	a.world.zoom=.59
	advance(10)
	check(not s.shots.is_empty(),"No tracer")
	await snap("shot")
	print("Effects failures ",failures)
	quit(failures)

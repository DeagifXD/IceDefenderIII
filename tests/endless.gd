extends SceneTree
const Main=preload("res://scripts/main.gd")
const D=preload("res://scripts/data.gd")
const B=preload("res://scripts/battle.gd")
var failures=0
var a

func _initialize(): run.call_deferred()

func check(ok,msg):
	if not ok:
		print("FAIL ",msg)
		failures+=1

func snap(name):
	a.fade=0
	a.mouse=Vector2(-100,-100)
	a.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var dir=OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else ProjectSettings.globalize_path("res://../.tools")
	check(root.get_texture().get_image().save_png(dir.path_join("endless_"+name+".png"))==OK,"screenshot")

func copy(s):
	var b=B.new()
	b.restore(bytes_to_var(var_to_bytes(s)))
	return b

func terrain_and_waves():
	for n in range(50):
		a.profile.unlocked=n
		a.brief(n,true)
		var preview=a.preview_map
		var b=B.new()
		b.setup(n,a.army,[],[0,0,0,0],true)
		check(D.RAFT in a.army and a.army.size()<=D.DECK_SIZE and a.ui.has_raid(),"deck "+D.label(n))
		check(not b.foggy and not b.s.fog and not preview.fog,"no endless fog "+D.label(n))
		check(preview.gaps==b.gaps and preview.vents==b.vents and preview.rocks==b.blocked and preview.thickets==b.s.thickets,"preview "+D.label(n))
		check(b.gaps.size()>=b.sz.x and b.gaps.all(func(c):return c not in b.vents and c not in b.blocked),"ravine "+D.label(n))
		check(b.s.thickets.size()==D.FORESTS.get(n,0),"hangars "+D.label(n))
		b.spawn(0,0,0,-b.radius)
		check(not b.s.e[0].hidden,"ordinary plane visible")
		b.spawn(35,0,0,-b.radius)
		check(b.s.e[1].hidden,"stealth retained")
		for w in range(6,18): b.plan(w)
		var raids=b.s.queue.filter(func(q):return q[1]==D.RAIDER)
		check(raids.map(func(q):return q[3]+1)==[2,5,8,11,14,17],"raids "+D.label(n))
		check(raids.map(func(q):return q[2])==[-1.,1.,-1.,1.,-1.,1.],"alternate sides")
		check(copy(b.s).s==b.s,"restore "+D.label(n))
		a.brief(n)
		check(a.preview_map.fog==D.foggy(n) and a.preview_map.gaps==D.gaps(n),"campaign unaffected")

func old_checkpoint():
	var b=B.new()
	b.setup(49,[0,11,4],[],[0,0,0,0],false)
	var base
	for c in D.gaps(49,true):
		if b.place(c,4):
			base=c
			break
	check(base!=null,"legacy double base")
	b.spawn(0,0,0,-b.radius)
	check(b.s.e[0].hidden,"campaign fog")
	b.s.endless=true
	var old_money=b.s.money
	var old_times=b.s.queue.map(func(q):return q[0])
	b=copy(b.s)
	check(not b.s.fog and not b.s.e[0].hidden and b.s.money==old_money,"remove old fog without changing cash")
	check(b.s.rafts.has(base) and b.at_cell(base)!=null and D.RAFT in b.s.army,"support existing tower")
	check(b.s.queue.map(func(q):return q[0])==old_times,"old times preserved")
	check(b.s.queue.filter(func(q):return q[1]==D.RAIDER).map(func(q):return q[3])==[1,4],"reschedule future raids")
	check(copy(b.s).s==b.s,"migration once")

func run():
	a=Main.new()
	a.test=true
	root.add_child(a)
	a.set_process(false)
	await process_frame
	await RenderingServer.frame_post_draw
	terrain_and_waves()
	old_checkpoint()
	a.profile.unlocked=0
	a.action("endless")
	check(a.army==[0,D.RAFT],"raft for new profiles")
	await snap("starter")
	check(a.ui.hits.any(func(r):return r[1]=="bring/27"),"raft card enabled")
	a.action("bring/27")
	a.action("confirm")
	check(a.page=="loadout_warning" and a.missing==[D.RAFT],"missing raft warning")
	a.action("back")
	a.action("bring/27")
	a.action("confirm")
	a.intro=0
	var b=a.sim
	var c=b.gaps[4]
	check(not b.free_cell(c,0) and b.place(c,D.RAFT) and b.place(c,0),"build on raft")
	a.action("home")
	a.action("resume")
	check(a.endless and c in b.gaps and c in b.s.rafts and b.at_cell(c)!=null,"resume deck")
	a.brief(0)
	check(D.RAFT not in a.army and not a.card_available(D.RAFT),"no campaign unlock")
	a.profile.unlocked=49
	a.profile.towers=[0,25,11,28,7,8,18,19,22,44,45,46]
	a.action("endless")
	check(a.army.size()==12 and D.RAFT in a.army,"full loadout")
	await snap("cards")
	a.action("map_detail")
	await snap("map")
	a.back()
	a.start()
	a.intro=0
	check(a.world.fog_bank==null and not a.world.env.fog_enabled,"no fog layer")
	var center=b.gaps.filter(func(p):return p.x==9)[0]
	b.place(center,D.RAFT)
	b.place(center,11)
	for x in [4,9,15]:
		b.s.cooldowns.clear()
		var p=Vector2i(x,8)
		if not b.free_cell(p,D.MINT): p.x-=1
		check(b.place(p,D.MINT),"raid targets")
	for p in [Vector2i(6,6),Vector2i(13,7)]:
		if p in b.gaps:
			b.s.cooldowns.clear()
			b.place(p,D.RAFT)
		b.s.cooldowns.clear()
		b.place(p,0)
	var order=b.s.queue.filter(func(q):return q[1]==D.RAIDER)[0]
	b.s.queue=b.s.queue.filter(func(q):return q[0]>=order[0])
	b.s.time=order[0]-.04
	b.s.wave=2
	b.s.cleared=1
	a._process(.1)
	check(b.s.e[0].warning>2.2 and b.s.e[0].payload.size()==3,"first warning")
	await snap("warning")
	for i in 20: a._process(.1)
	a.ttl=0
	for i in 17: a._process(.1)
	await snap("raid")
	for i in 94: a._process(.1)
	check(b.s.t.any(func(t):return t.hp<100) and b.s.hp==b.s.maxhp,"hit towers, not wall")
	a.action("retry")
	check(not b.foggy and b.gaps==a.preview_map.gaps,"retry")
	a.brief(49)
	a.start()
	check(a.world.fog_bank!=null and a.world.env.fog_enabled and b.foggy,"campaign fog restored")
	print("Endless rules failures ",failures)
	quit(failures)

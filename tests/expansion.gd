extends SceneTree
const D=preload("res://scripts/data.gd")
const B=preload("res://scripts/battle.gd")
const Main=preload("res://scripts/main.gd")
var a
var failures=0

func _initialize(): run.call_deferred()
func check(value,msg):
	if not value:
		failures+=1
		printerr("FAIL ",msg)

func snap(label):
	a.fade=0
	a.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/"+label+".png"))

func click(id):
	for region in a.ui.hits:
		if region[1]!=id: continue
		var ev=InputEventMouseButton.new()
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.pressed=true
		ev.position=region[0].get_center()
		root.push_input(ev,true)
		ev.pressed=false
		root.push_input(ev,true)
		a.ui.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		return
	check(false,"missing hit "+id)

func key(code):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.pressed=true
	a._input(ev)

func enemies():
	var b=B.new()
	b.setup(44,[25,11],[0],[0,0,0,0],false)
	check(not b.place(Vector2i(0,0),D.BOMB),"bomb without card")
	check(not b.place(Vector2i(0,0),D.COVER),"cover without card")
	var c=Vector2i(10,6)
	while not b.free_cell(c,25): c.x+=1
	b.place(c,25)
	var mint=b.s.t[0]
	var x=mint.p.x*2/b.sz.x
	b.spawn(30,x,0,mint.p.y-3)
	var diver=b.s.e[0]
	diver.special=.01
	b.tick(.05)
	check(diver.victim==mint.id and mint.hp==100,"dive telegraph")
	var copy=B.new()
	copy.restore(bytes_to_var(var_to_bytes(b.s)))
	check(copy.s.e[0].victim==copy.s.t[0].id,"dive save")
	for i in 75: b.tick(.05)
	check(b.s.e.is_empty() and mint.hp==38 and b.s.kills==0,"suicide on real tower")
	b.spawn(25,x,0,0)
	var money=b.s.money
	b.s.e[0].hp=0
	b.tick(.05)
	check(b.s.money==money+35+15,"gold carrier bonus")
	b.spawn(35,x,0,0)
	var ghost=b.s.e[0]
	ghost.flight=4.0
	b.tick(.05)
	check(ghost.hidden and b.target(mint,mint.p,4)==null,"permanent cloak")
	var lamp=c+Vector2i.LEFT
	while not b.free_cell(lamp,11): lamp.y-=1
	b.place(lamp,11)
	b.tick(.05)
	check(not ghost.hidden and b.target(mint,mint.p,4)==ghost,"lamp lock")
	b.s.t[1].disabled=1.0
	b.tick(.05)
	check(ghost.hidden,"cloak restored")
	b.spawn(32,x,0,mint.p.y-1)
	var thief=b.s.e.back()
	money=b.s.money
	b.ability(thief)
	check(b.s.money==money-24,"gold stolen")
	thief.hp=0
	b.tick(.05)
	check(b.s.money==money+15,"gold recovered")
	b.spawn(40,x,0,ghost.p.y)
	b.ability(b.s.e.back())
	check(ghost.shield>0,"shield escort")
	b.spawn(48,x,0,0)
	var relay=b.s.e.back()
	var count=b.s.e.size()
	b.ability(relay)
	check(b.s.e.size()==count+1,"reinforcements")
	relay.sealed=true
	b.ability(relay)
	check(b.s.e.size()==count+1,"sealed")
	b.setup(25,[0],[],[0,0,0,0],false)
	check(not b.place(b.gaps[0],D.RAFT),"no illegal raft")
	var legacy={"unlocked":24,"seen":[0,13,24],"stars":[1,2,3,2,1],"battle":b.s.duplicate(true)}
	legacy.battle.n=13
	var migrated=D.migrate(legacy)
	var moved=migrated.duplicate(true)
	check(D.migrate(migrated)==moved and migrated.unlocked==49 and migrated.stars[9]==1 and migrated.seen==[0,25,49],"idempotent migration")
	copy.restore(migrated.battle)
	check(copy.level==25 and copy.s.army==[0,26,27,28] and copy.gaps==b.gaps,"legacy checkpoint")

func run():
	enemies()
	a=Main.new()
	a.test=true
	root.add_child(a)
	a.set_process(false)
	a.profile.unlocked=49
	for n in 50:
		a.brief(n)
		var b=B.new()
		b.setup(n,a.army,[],[0,0,0,0],false)
		var map=a.preview_map
		check(map.rocks==b.blocked and map.thickets==b.s.thickets and map.vents==b.vents and map.gaps==b.gaps and map.fog==b.foggy and map.size==b.sz,"preview "+str(n))
		check(D.unlock_level(D.COUNTER[D.ENCOUNTER[n]])<=n,"locked counter "+str(n))
		check(b.s.queue.any(func(q):return q[1]==D.ENCOUNTER[n]),"missing encounter")
		check(b.s.queue.all(func(q):return D.aircraft_level(q[1])<=n),"early enemy")
		var sorties=b.s.queue.filter(func(q):return q[1]==D.RAIDER)
		check(sorties.map(func(q):return q[3])==D.RAIDS.get(n,[]),"horizontal raids "+str(n))
		check(a.army.size()<=12 and D.new_towers(n)[0] in a.army,"new unlock")
		check(D.unlock_level(D.new_towers(n)[0])==n,"wrong unlock")
	a.chapter=2
	a.go("map")
	await snap("map_ten")
	await click("level/25")
	check(a.page=="brief","select 3-6")
	a.army=[0,2,3,4,5,6,7,8,9]
	await snap("preparation")
	for k in [25,11,27]: await click("bring/"+str(k))
	await click("bring/10")
	check(a.army.size()==12 and 10 not in a.army,"12 card limit")
	a.ttl=0
	a.mouse=Vector2(-500,-500)
	await snap("cards_twelve")
	await click("map_detail")
	check(a.page=="map_detail","map zoom")
	await click("back")
	for k in [25,11,27]:
		await click("bring/"+str(k))
		await click("confirm")
		check(a.page=="loadout_warning" and a.missing==[k],"missing card "+str(k))
		await click("back")
		await click("bring/"+str(k))
	await click("confirm")
	check(a.page=="battle","confirm valid loadout")
	a.intro=0
	a.mouse=Vector2(-500,-500)
	a._process(.05)
	await snap("battle_twelve")
	for code in [KEY_Z,KEY_X,KEY_C]: key(code)
	check(a.pick==-1 and a.ui.hits.all(func(region):return not region[1].begins_with("tool/")),"side controls removed")
	for i in 12:
		a.cancel()
		key(D.HOTKEYS[i])
		check(a.pick==a.army[i],"hotkey "+str(i))
	a.cancel()
	await click("pick/27")
	a.mouse=a.world.xy(a.sim.pos(a.sim.gaps[5],0))
	a.interact()
	check(a.sim.s.rafts.size()==1,"last card click")
	a.brief(25)
	a.army=[0,7]
	a.action("confirm")
	check(a.page=="loadout_warning" and 11 in a.missing,"wall can't skip warnings")
	a.action("anyway")
	check(a.page=="confirm","preserve overwrite confirmation")
	a.action("back")
	a.action("book")
	a.action("list/1")
	a.action("collection/1")
	a.action("entry/49")
	await snap("book_new")
	a.sound.silence()
	print("Expansion failures ",failures)
	quit(failures)

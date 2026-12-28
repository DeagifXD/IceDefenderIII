extends SceneTree
const Main=preload("res://scripts/main.gd")
const W=preload("res://scripts/workshop.gd")
const B=preload("res://scripts/battle.gd")
const D=preload("res://scripts/data.gd")
var failures=0
var a

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		failures+=1

func _initialize(): run.call_deferred()

func refresh():
	a.fade=0
	a.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

func snap(label):
	a.ttl=0
	a.mouse=Vector2(-40,-40)
	await refresh()
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/"+label+".png"))

func click(id):
	for region in a.ui.hits:
		if region[1]!=id: continue
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=region[0].get_center()
		e.pressed=true
		root.push_input(e,true)
		e.pressed=false
		root.push_input(e,true)
		await refresh()
		return
	check(false,"missing control "+id)

func mechanics():
	var p=D.default_profile()
	check(not W.improve(p,0),"insufficient balance")
	p.alloy=180
	check(not W.improve(p,D.MINT),"locked")
	check(not W.specialize(p,0,1),"not maxed")
	p.unlocked=D.LAST
	check(W.catalog().size()==48,"catalog")
	for tool in D.TOOLS: check(not W.improve(p,tool),"utility card")
	for k in W.catalog():
		check(W.improve(p,k) and p.alloy==120,"upgrade 2 "+str(k))
		check(W.improve(p,k) and p.alloy==0 and p.blueprints[k].branch==1,"upgrade 3 "+str(k))
		check(not W.improve(p,k) and not W.specialize(p,k,3),"invalid purchase")
		check(W.specialize(p,k,2) and p.alloy==0,"switch")
		var b=B.new()
		b.setup(0,[k],[],[0,0,0,0],false,p.blueprints)
		b.s.money=1000
		for i in 2:
			for x in b.sz.x:
				if b.place(Vector2i(x,3),k): break
			b.s.cooldowns.clear()
		check(b.s.t.size()==2 and b.s.t.all(func(t):return t.tier==3 and t.branch==2),"all placements "+str(k))
		check(b.s.money==1000-2*D.COST[k],"same price")
		var t=b.s.t[0]
		if k==D.MINT:
			for i in 200: b.tick(.05)
			check(b.s.money==1000-140+36,"refined mint")
		elif k==7: check(W.wear(t.tier,t.branch,false)<34,"wall")
		elif k==18: check(W.repair(t.tier,t.branch)>W.repair(1,0),"repair")
		elif k==14: check(W.moon_bonus(t.tier,t.branch)>W.moon_bonus(1,0),"moon")
		elif k==11: check(b.reach(t)>D.RANGE[11],"range")
		else: check(b.power(t)>D.DAMAGE[k],"power "+str(k))
		check(W.specialize(p,k,1) and b.s.blueprints[k].branch==2,"frozen plan")
		check(W.refund(p,k) and p.alloy==180 and not W.refund(p,k),"refund once")
		var copy=B.new()
		copy.restore(bytes_to_var(var_to_bytes(b.s)))
		check(copy.s.blueprints[k].branch==2 and copy.s.t[0].tier==3,"restore")
		var old=b.s.duplicate(true)
		old.erase("blueprints")
		copy.restore(old)
		check(copy.s.t[0].tier==3 and copy.s.blueprints.is_empty(),"legacy match")
	var legacy={"version":2,"stars":[3,1,0],"gems":7,"unlocked":2}
	D.migrate(legacy)
	check(D.migrate(legacy).alloy==260 and legacy.gems==7 and legacy.blueprints.is_empty(),"migration once")
	check(D.alloy_reward(3,1,6,false)==70 and D.alloy_reward(3,3,6,false)==30,"repeat")
	check(D.alloy_reward(-1,0,4,false)==20 and D.alloy_reward(-1,0,12,true)==60,"wave income")

func run():
	mechanics()
	a=Main.new()
	a.test=true
	a.storage=ProjectSettings.globalize_path("res://../.tools/workshop_%d/" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(a.storage)
	root.add_child(a)
	a.set_process(false)
	await snap("forge_home")
	await click("workshop")
	check(a.page=="workshop","main menu")
	await snap("forge_empty")
	await click("back")
	a.brief(0)
	a.start()
	a.sim.s.outcome=3
	a.finish()
	a.finish()
	check(a.profile.alloy==150 and a.profile.gems==3 and a.alloy_earned==150,"first three-star settlement only once")
	await snap("forge_result")
	await click("workshop")
	await click("focus/25")
	await click("invest")
	check(a.profile.alloy==90 and a.profile.blueprints[25].tier==2,"first purchase")
	check(W.description(25,a.profile.blueprints)=="每 10 秒产出 11 金币","mint comparison")
	await click("back")
	await click("next")
	check(a.page=="brief" and a.level==1,"return to result")
	var lineup=a.army.duplicate()
	await click("workshop")
	await click("focus/0")
	await click("invest")
	await click("back")
	check(a.army==lineup and a.page=="brief","lineup")
	a.load_slot(1)
	check(a.profile.blueprints.is_empty() and a.profile.alloy==0,"slot isolation")
	a.load_slot(0)
	check(a.profile.blueprints[0].tier==2 and a.profile.alloy==30,"persist")
	a.brief(1)
	a.start()
	a.intro=0
	a.sim.place(Vector2i(3,4),0)
	a.selected=a.sim.s.t[0]
	a._process(.05)
	await snap("forge_tower")
	check(a.selected.tier==2 and a.ui.hits.all(func(r):return r[1] not in ["fast","heavy","upgrade","invest"]),"battle controls")
	a.action("invest")
	check(a.profile.alloy==30,"battle can't spend alloy")
	a.save_progress()
	a.go("home")
	await refresh()
	await click("workshop")
	await click("focus/0")
	await click("refund")
	await click("keep")
	check(a.profile.alloy==30,"cancel refund")
	await click("refund")
	await click("refund")
	check(a.profile.alloy==90 and 0 not in a.profile.blueprints,"actual refund")
	await click("back")
	await click("resume")
	check(a.sim.s.t[0].tier==2 and a.sim.s.blueprints[0].tier==2,"checkpoint preserved")
	a.go("home")
	await refresh()
	# Use a separate late-game slot for the max-tier and branch checks.
	a.load_slot(2)
	a.profile.unlocked=D.LAST
	a.profile.alloy=1090
	a.profile.blueprints[25]={"tier":2,"branch":0}
	a.save()
	await refresh()
	await click("workshop")
	await click("focus/22")
	await click("invest")
	await snap("forge_upgrade")
	await click("invest")
	await click("specialize/2")
	await snap("forge_full")
	check(a.profile.blueprints[22].branch==2 and a.profile.alloy==910,"specialization")
	await click("focus/25")
	await click("invest")
	await snap("forge_mint")
	check(a.ui.card_description(25,a.profile.blueprints).contains("3 级  快铸   ·   每 8 秒产出 14 金币"),"specialization label")
	await click("specialize/2")
	check(W.description(25,a.profile.blueprints)=="每 10 秒产出 18 金币","refined mint after switch")
	await click("back")
	a.load_slot(0)
	check(a.profile.alloy==90 and 22 not in a.profile.blueprints and a.profile.blueprints[25].tier==2,"workshop slot isolation")
	a.brief(0)
	a.start()
	a.sim.s.outcome=3
	a.finish()
	check(a.profile.alloy==120 and a.profile.gems==3,"repeat win credits only repeat reward")
	a.brief(1)
	a.start()
	a.sim.s.outcome=-1
	a.sim.s.cleared=3
	a.finish()
	check(a.profile.alloy==135 and a.profile.stars[1]==0,"partial defense reward")
	a.brief(1,true)
	a.start()
	a.sim.s.outcome=-1
	a.sim.s.cleared=7
	a.finish()
	check(a.profile.alloy==170 and a.profile.best[0]==7 and a.profile.unlocked==1,"endless settlement")
	print("Workshop failures ",failures)
	quit(failures)

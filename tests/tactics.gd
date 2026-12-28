extends SceneTree
const B=preload("res://scripts/battle.gd")
const D=preload("res://scripts/data.gd")
var failures=0

func check(ok,reason):
	if not ok:
		printerr("FAIL ",reason)
		failures+=1

func start(n:=44):
	var b=B.new()
	b.setup(n,D.ORDER,[],[0,0,0,0],false)
	b.s.money=5000
	return b

func build(b,k:int):
	for y in [0,-1,1,-2,2]:
		for x in [0,-1,1,-2,2]:
			var p=b.sz/2+Vector2i(x,y)
			if b.place(p,k): return b.s.t.back()
	check(false,"no space")
	return null

func plane(b,k:int,p:Vector2):
	b.spawn(k,p.x*2/b.sz.x,0,p.y)
	return b.s.e.back()

func step(b,n:int):
	for i in n: b.tick(.05)

func resume(b):
	var copy=B.new()
	copy.restore(bytes_to_var(var_to_bytes(b.s)))
	check(copy.s==b.s,"save roundtrip")
	return copy

func flying_units():
	for k in [19,22]:
		var b=start()
		var base=build(b,k)
		var victim=plane(b,17,base.p-Vector2(0,4.65))
		var rear=plane(b,17,base.p-Vector2(.4,5.1))
		victim.speed=0.0
		rear.speed=0.0
		step(b,5)
		check(base.wing.p.distance_to(base.p)>.15 and is_equal_approx(victim.hp,victim.max),"took off before damage")
		var copy=resume(b)
		var returning=false
		var breath=false
		for j in 100:
			b.tick(.05)
			copy.tick(.05)
			check(b.s.shots.is_empty(),"air unit fired a shot")
			if base.wing.state==2: returning=true
			if base.wing.breath: breath=true
		check(copy.s==b.s,"sortie resume")
		check(victim.hp<victim.max and returning,"contact then return")
		if k==22: check(breath and rear.hp<rear.max and b.s.frozen>0,"cone and frost")
		else: check(rear.hp==rear.max,"drone single target")
		base.hp=0
		step(b,2)
		check(base.wing.state==0 and base.wing.p==base.p,"lost base")
		b.change(base,"sell")
		check(b.s.t.is_empty(),"sold base")

func tools():
	var b=start(25)
	var c=b.gaps[0]
	check(not b.free_cell(c,0) and not b.place(c,0),"gap placement")
	check(not b.use_tool(D.RAFT,b.blocked[0]) and b.cooldown(D.RAFT)==0,"invalid raft")
	check(b.use_tool(D.RAFT,c) and b.place(c,11),"build light on raft")
	var t=b.s.t[0]
	check(b.use_tool(D.COVER,c) and t.cover==80,"apply cover")
	check(not b.tool_valid(D.COVER,c),"stacked cover")
	b.hit_tower(t,35,true)
	check(t.cover==45 and t.disabled<=0 and t.hp==100,"blocked EMP")
	b.hit_tower(t,60,true)
	check(t.hp==85 and t.cover==0,"overflow")
	b.hit_tower(t,35,true)
	check(t.disabled>0 and t.hp==50,"uncovered EMP")
	var e=plane(b,11,t.p)
	check(e.hidden,"disabled lamp")
	t.disabled=0
	step(b,1)
	check(not e.hidden,"lamp reveals stealth")
	b.change(t,"sell")
	step(b,1)
	check(e.hidden and b.free_cell(c,0),"fog returns, raft remains")
	b=resume(b)
	check(c in b.s.rafts and b.cooldown(D.COVER)>0,"save tools")
	var target_cell=Vector2i(7,4)
	var center=b.pos(target_cell,0)
	var boss=plane(b,14,center)
	var target=plane(b,16,center)
	var far=plane(b,0,center+Vector2.RIGHT*2.4)
	check(b.use_tool(D.BOMB,target_cell),"instant bomb")
	check(target not in b.s.e and far in b.s.e and boss.hp==boss.max-280 and boss.hp>0,"bomb falloff")
	check(not b.use_tool(D.BOMB,target_cell) and b.s.t.is_empty(),"bomb consumed")
	b=start(10)
	for cell in b.gaps:
		var area=Rect2i(cell,Vector2i(2,2))
		if not Rect2i(Vector2i.ZERO,b.sz).encloses(area) or b.blocked.any(func(p):return area.has_point(p)): continue
		var cells=b.gaps.filter(func(p):return area.has_point(p))
		if cells.size()<2: continue
		for p in cells:
			check(not b.free_cell(cell,4),"large tower partial raft")
			check(b.use_tool(D.RAFT,p),"add raft")
			step(b,20)
		check(b.place(cell,4),"large tower on complete deck")
		var legacy=b.s.duplicate(true)
		legacy.erase("rafts")
		legacy.erase("rocks")
		legacy.erase("zones")
		legacy.t[0].erase("cover")
		var old=B.new()
		old.restore(legacy)
		check(old.s.rafts.size()==cells.size() and old.s.t[0].cover==0,"legacy tower spans gap")
		return
	check(false,"missing large raft test")

func defense():
	var b=start()
	var wall=build(b,7)
	var e=plane(b,20,wall.p-Vector2(0,.65))
	e.special=.01
	step(b,1)
	check(e not in b.s.e and wall.hp==66,"swept wall collision")
	plane(b,17,wall.p-Vector2(0,.01))
	step(b,1)
	check(wall.hp==4,"heavy impact")
	plane(b,0,wall.p-Vector2(0,.01))
	step(b,1)
	check(wall.hp==0,"field wears out")
	e=plane(b,0,wall.p-Vector2(0,.01))
	step(b,1)
	check(e in b.s.e,"broken wall")
	b.change(wall,"repair")
	e=plane(b,19,wall.p-Vector2(0,.001))
	step(b,1)
	check(e.hp<e.max and e.hp>0 and wall.hp==0,"boss breaks field")
	b=start()
	var hot=b.vents[0]
	check(b.place(hot,2),"thermal turret")
	var t=b.s.t[0]
	step(b,201)
	check(t.hp==88 and is_equal_approx(b.factor(t),1.5),"thermal tradeoff")
	var repair=build(b,18)
	repair.p=t.p+Vector2.RIGHT
	step(b,4)
	check(t.hp>88,"repair turret")

func interactions():
	for k in [13,20]:
		var b=start()
		var t=build(b,k)
		var e=plane(b,20,t.p-Vector2(0,.8))
		e.special=.26
		step(b,7)
		check(e.p.y<t.p.y-(1.5 if k==20 else .2),"jump counter "+str(k))
	var b=start()
	var t=build(b,21)
	var e=plane(b,21,t.p-Vector2(0,1))
	e.special=.01
	step(b,1)
	check(b.s.e.size()==3,"mirror launched")
	step(b,2)
	check(b.s.e.size()==1,"mirror shattered")
	b=start()
	t=build(b,17)
	e=plane(b,17,t.p-Vector2(0,1))
	step(b,4)
	check(e.special>4 and e.broken>0,"EMP")
	b=start()
	t=build(b,23)
	e=plane(b,0,t.p-Vector2(0,1))
	step(b,5)
	check(e.hp==e.max and not b.s.zones.is_empty(),"sky strike warning")
	b=resume(b)
	step(b,19)
	check(b.s.e.is_empty(),"delayed strike after load")
	b=start()
	t=build(b,24)
	e=plane(b,0,t.p-Vector2(0,2))
	e.freeze=8.0
	step(b,120)
	check(e.hp==e.max,"core charged too early")
	step(b,28)
	check(e.hp<=0,"core shockwave")

func migration():
	var b=start(25)
	var t=build(b,19)
	var old=b.s.duplicate(true)
	old.army=[19]
	for key in ["fog","rafts","rocks","zones"]: old.erase(key)
	for key in ["wing","cover","hot","thermal_time"]: old.t[0].erase(key)
	var copy=B.new()
	copy.restore(old)
	check(not copy.foggy and copy.s.t[0].has("wing"),"legacy fog and wing")
	var victim=plane(copy,0,t.p-Vector2(0,2.4))
	step(copy,12)
	check(victim.hp<=0,"legacy drone now intercepts")
	copy=resume(copy)
	check(not copy.foggy,"legacy visibility retained")
	b=start(25)
	check(b.foggy,"new match uses fog")

func _initialize():
	migration()
	flying_units()
	tools()
	defense()
	interactions()
	for k in D.ORDER:
		if k in D.TOOLS: continue
		var b=start()
		var t=build(b,k)
		var victim=plane(b,17,t.p-Vector2(0,1.5))
		victim.speed=0.0
		if k==9: b.salvage(victim)
		var has_shot=false
		for i in 55:
			b.tick(.05)
			if not b.s.shots.is_empty(): has_shot=true
		check(has_shot==(k in [0,1,2,4,15]),"projectile path "+str(k))
		if k not in [7,11,14,18,24,25]: check(victim.hp<victim.max,"no damage "+str(k))
	print("Tactical mechanics failures ",failures)
	quit(failures)

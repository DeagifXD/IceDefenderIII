extends "res://scripts/tactics.gd"
const STEP=0.05
const START = [30,67,100,160,204,255]
var spells:Array=[]
var boss_present=false

func setup(n:int, towers:Array, skills:Array, tech:Array, endless:bool, blueprints:Dictionary={}):
	s = {"n":n,"time":0.0,"money":170+(120 if D.foggy(n,endless) else 0)+D.chapter(n)*68+D.chapter(n)*D.chapter(n)*12+tech[3]*20,"energy":25.0,
		"maxhp":100+tech[2]*5,"hp":100+tech[2]*5,"shield":0.0,"slow":0.0,"damage":0,
		"wave":0,"cleared":0,"id":0,"kills":0,"frozen":0,"army":towers.duplicate(),"skills":skills.duplicate(),
		"tech":tech.duplicate(),"blueprints":blueprints.duplicate(true),"t":[],"e":[],"queue":[],"pending":{},"outcome":0,"endless":endless,
		"thickets":D.thickets(n,endless),"rafts":[],"shots":[],"alert":false,"rifles":0,"last":0.0}
	if endless: s.endless_gaps=D.gaps(n,true)
	restore(s)
	for i in 6: plan(i)

func restore(state:Dictionary):
	spells.clear()
	s=state
	if not s.has("blueprints"): s.blueprints={}
	if not s.has("cooldowns"): s.cooldowns={}
	if not s.has("bombs"): s.bombs=[]
	if not s.has("thickets"): s.thickets=[]
	level=s.n
	sz=D.size_at(level)
	radius=sz.y*.5
	blocked=D.blocks(level,s.endless)
	var old_endless=s.endless and not s.has("endless_gaps")
	if old_endless: migrate_endless()
	prepare_map()
	boss_present=false
	for e in s.e:
		if e.boss: boss_present=true
		if old_endless: reveal(e)

func migrate_endless():
	# Keep existing hangars, obstacles and occupied plots intact across updates.
	var rocks=s.get("rocks",blocked)
	s.endless_gaps=D.gaps(level,true).filter(func(c):return c not in rocks)
	if not D.ravine(level) and D.RAFT not in s.army and s.army.size()<D.DECK_SIZE:
		s.army.append(D.RAFT)
	if s.has("rafts"):
		for c in s.endless_gaps:
			if at_cell(c)!=null and c not in s.rafts: s.rafts.append(c)
	# Don't interrupt a wave, change its timing or replay a released payload.
	var index=0
	var wave=-1
	for q in s.queue:
		var w=q[3]
		if w<s.wave or q.size()>4: continue
		if w!=wave:
			wave=w
			index=0
		if index==1 and D.raid_wave(level,w,true):
			q[1]=D.RAIDER
			q[2]=D.raid_entry(level,w,true)
		elif q[1]==D.RAIDER:
			q[1]=D.wave_pool(level)[0]
			q[2]=0.0
		index+=1

func plan(w:int):
	var stage=D.rank_at(level)
	var pool=D.wave_pool(level)
	if s.endless and w>5: pool=D.ENCOUNTER.slice(0,level+1).filter(func(k):return k not in D.BOSS)
	var at=START[w] if w<6 else 300+(w-6)*39
	var count=[3,5,9,8,12,18][mini(5,w)]+int(stage*(.06+.07*w))+maxi(0,w-5)
	var interval=[11,5.4,3.2,4.5,2.8,1.4][mini(5,w)]*minf(1.0,12.0/(count*.93))
	# Finish scheduling each wave before the next one so a pending departure
	# cannot hide the next hangar's warning behind a later queue entry.
	var next_start=START[w+1] if w<5 else 300+(w-5)*39
	interval=minf(interval,(next_start-at-1.0)/(count-1))
	var seed_rng=RandomNumberGenerator.new()
	seed_rng.seed=275*level+w+201
	for k in count:
		var featured=D.ENCOUNTER[level]
		var kind=pool[seed_rng.randi_range(0,pool.size()-1)]
		if k==1 and D.raid_wave(level,w,s.endless): kind=D.RAIDER
		if k==0 and (featured not in D.BOSS or w==5): kind=featured
		if w>5 and s.endless and w%5==0 and k==0: kind=D.BOSS[(int(w/5.0)-1)%5]
		var x=seed_rng.randf_range(-.87,.87)
		if kind in [1,5]: x=.61*sin(w*3+k*.25)
		if kind==D.RAIDER: x=D.raid_entry(level,w,s.endless)
		if w==0 and k==0: x=0.0
		s.queue.append([at+k*interval,kind,x,w])
		# The hangars share their wave's accounting. Each flight gets its own countdown.
		if k==2 and not s.thickets.is_empty() and (w%2==1 or (w==4 and D.chapter(level)>=2)):
			var cell=s.thickets[(w/2 if w!=4 else 0)%s.thickets.size()]
			var squadrons=[[1],[5,1],[1,2,27],[2,8,1],[27,2,3]][D.chapter(level)]
			var squad_size=2 if w>=3 and level>=8 else 1
			for i in squad_size:
				var aircraft=squadrons[(w+i+level)%squadrons.size()]
				s.queue.append([at+(k+.25+.5*i)*interval,aircraft,0.0,w,cell,false])
	s.last=s.queue.back()[0]

func scramble_time(cell:Vector2i) -> float:
	for q in s.queue:
		if q[0]>s.time+D.SCRAMBLE: break
		if q.size()>4 and q[4]==cell: return maxf(0,q[0]-s.time)
	return -1.0

func destroy_hangars(p:Vector2):
	for cell in s.thickets.duplicate():
		if pos(cell,0).distance_to(p)>2.2: continue
		s.thickets.erase(cell)
		s.rocks.erase(cell)
		blocked.erase(cell)
		s.queue=s.queue.filter(func(q):return q.size()<=4 or q[4]!=cell)
		fx.append(["alert","林巢已摧毁    空地可建塔"])

func pos(cell:Vector2i,t:int) -> Vector2:
	return Vector2(cell)-Vector2(sz)*.5+Vector2.ONE*D.footprint(t)*.5

func at_cell(cell:Vector2i):
	for tower in s.t:
		if Rect2i(tower.cell,Vector2i.ONE*D.footprint(tower.type)).has_point(cell): return tower
	return null

func free_cell(cell:Vector2i,t:int) -> bool:
	for i in D.footprint(t):
		for j in D.footprint(t):
			var c=cell+Vector2i(i,j)
			if not Rect2i(Vector2i.ZERO,sz).has_point(c) or c in blocked or (c in gaps and c not in s.rafts) or at_cell(c)!=null: return false
	return true

func tool_valid(k:int,cell:Vector2i) -> bool:
	if k not in D.TOOLS or k not in s.army or not Rect2i(Vector2i.ZERO,sz).has_point(cell): return false
	match k:
		D.COVER:
			var t=at_cell(cell)
			return t!=null and t.hp>0 and t.cover<=0
		D.RAFT: return cell in gaps and cell not in s.rafts
		D.BOMB: return true
	return false

func use_tool(k:int,cell:Vector2i) -> bool:
	if not tool_valid(k,cell) or cooldown(k)>0 or not can_afford(D.COST[k]): return false
	s.money-=D.COST[k]
	s.cooldowns[k]=D.BUILD_CD[k]
	var p=pos(cell,0)
	match k:
		D.RAFT:
			s.rafts.append(cell)
			fx.append(["sound","build"])
		D.COVER:
			var t=at_cell(cell)
			t.cover=80
			flash(k,point(t.p),point(t.p),D.footprint(t.type)*.5+.4)
			fx.append(["sound","barrier"])
		D.BOMB:
			destroy_hangars(p)
			flash(k,point(p,.1),point(p),2.2,.92)
			fx.append(["sound","burst"])
			for e in s.e:
				if e.p.distance_to(p)<=2.2:
					if e.boss: hurt(e,k,280)
					else: e.hp=0
			resolve_enemies()
	return true

func can_afford(amount:int) -> bool:
	return s.money>=amount

func can_cast(k:int) -> bool:
	return s.energy>=D.PRICE[k]

func cooldown(k:int) -> float:
	return s.cooldowns.get(k,0.0)

func place(cell:Vector2i,t:int) -> bool:
	if t in D.TOOLS: return use_tool(t,cell)
	if t not in s.army or cooldown(t)>0 or not free_cell(cell,t) or not can_afford(D.COST[t]): return false
	s.cooldowns[t]=D.BUILD_CD[t]
	s.money-=D.COST[t]
	s.id+=1
	var plan_data=W.at(s.blueprints,t)
	s.t.append({"cell":cell,"type":t,"p":pos(cell,t),"id":s.id,"tier":plan_data.tier,"branch":plan_data.branch,"hp":100,
		"paid":D.COST[t],"target":0,"cd":0.0 if t==D.MINT else .1,"aim":0.0,"disabled":0.0})
	prepare_tower(s.t.back())
	if t==2:
		var c=0
		for tower in s.t:
			if tower.type==2 and tower.hp>0: c+=1
		s.rifles=maxi(s.rifles,c)
	return true

func repair_price(t:Dictionary) -> int:
	if t.hp<=0: return ceili(D.COST[t.type]*.4)
	return ceili((100-t.hp)*.3)

func change(t:Dictionary,action:String) -> bool:
	if t not in s.t: return false
	match action:
		"sell":
			if t.hp>0: s.money+=floori(t.paid*.7)
			s.t.erase(t)
		"priority":
			if t.hp<=0: return false
			t.target=(t.target+1)%4
		"repair":
			var cost=repair_price(t)
			if t.hp>=100 or not can_afford(cost): return false
			s.money-=cost
			t.hp=100
		_: return false
	return true

func income(t:Dictionary) -> int:
	return W.income(t.tier,t.branch)

func mint_period(t:Dictionary) -> float:
	return W.mint_period(t.branch)

func spawn(kind:int,x:float,w:int,z:float):
	s.id+=1
	var boss=kind in D.BOSS
	var vitality=(24.0+D.rank_at(level)*2.75+w*2.2)*pow(1.095,maxi(0,w-5))
	if kind in [1,2,7,10,11,13,21,25,30,31,35,38,48,49]: vitality*=.68
	if kind in [6,15,16,17,18,22,23]: vitality*=1.95
	if boss:
		vitality*=14.0+D.rank_at(level)*.15
		boss_present=true
		fx.append(["boss",kind])
		x=0.0
	var speed=(sz.y+2.2)/(20.0 if w==0 else 15.5)
	if kind in [2,3,7,13,20]: speed*=1.5
	if kind in [6,15,17,22,23,29,33,40,44,48]: speed*=.71
	if boss: speed*=.34
	var p=Vector2(x*sz.x*.5,z)
	s.e.append({"type":kind,"id":s.id,"boss":boss,"p":p,"origin":p.x,"flight":0.0,"hp":vitality,"max":vitality,
		"speed":speed,"height":1.2 if boss else .72+.15*(s.id%4),"wave":w,"freeze":0.0,"slow":0.0,"fire":0.0,
		"jam":0.0,"dot":0.0,"broken":0.0,"hidden":false,"special":4.0,"phase":0,"shield":vitality*.4 if kind==16 else 0.0})
	if kind==D.RAIDER: prepare_raid(s.e.back(),x)
	if kind in [30,49]: s.e.back().special=1.6
	if kind in [29,31,33,37,40,43,46,48]: s.e.back().special=1.1
	reveal(s.e.back())
	s.pending[w]=s.pending.get(w,0)+1

func guard(dmg:int):
	if s.shield>0 and dmg<s.maxhp: return
	s.hp=maxi(0,s.hp-dmg)
	s.damage+=dmg
	fx.append(["wall",dmg])

func fly(e:Dictionary,dt:float):
	var k=e.type
	e.flight+=dt
	e.freeze-=dt
	e.slow-=dt
	e.fire-=dt
	e.broken-=dt
	if e.fire>0: e.hp-=e.dot*dt
	elif k==12 and e.hp>0: e.hp=minf(e.max,e.hp+dt*.055*e.max)
	e.jam-=dt
	e.bound=e.get("bound",0.0)-dt
	if e.fire<=0: e.dot=0.0
	if e.has("echo") and s.time>=e.echo[0]:
		hurt(e,36,e.echo[1])
		e.erase("echo")
		flash(10,point(e.p),point(e.p))
	var anchored=time_field(e,dt)
	e.anchored=anchored
	if e.freeze>0 or e.hp<=0: return
	if e.has("rise"):
		e.rise=maxf(0,e.rise-dt)
		e.height=lerpf(.13,e.cruise,smoothstep(0,.95,.95-e.rise))
		if e.rise<=0: e.erase("rise")
		return
	var mult=.38 if e.slow>0 or s.slow>0 else 1.0
	if k==D.RAIDER:
		fly_raid(e,dt,mult)
		return
	if k==3 and e.p.y>0: mult*=1.8
	if k>=25:
		mult*=flight_modifier(e,dt)
		if dive(e,dt,mult): return
	var ratio=e.hp/e.max
	if e.boss:
		var phase=int(ratio<=.7)+int(ratio<=.4)+int(ratio<=.1)
		if phase>e.phase:
			e.phase=phase
			e.special=.01
			if phase==1: e.shield=e.max*.13
			fx.append(["alert","首领进入第 %d 阶段" % (phase+1)])
		if phase==3: mult*=4
	e.p.y+=e.speed*mult*dt
	if k==27: e.origin=clampf(e.origin+e.get("evade",0.0)*dt,-sz.x*.45,sz.x*.45)
	var sway=1.35 if k in [10,13,14,21] else .43
	if e.has("from_hangar"): sway*=smoothstep(.95,1.8,e.flight)
	e.p.x=clampf(e.origin+sin(e.flight*(1.8 if k==13 else .63)+e.id)*sway,-sz.x*.48,sz.x*.48)
	intercept(e)
	if e.hp<=0: return
	e.special-=dt
	if e.special<=0 and e.p.y<radius:
		e.special=6.8 if not e.boss else 6.0-e.phase
		if k>=25: ability(e)
		if k==20:
			if anchored:
				e.p.y=maxf(-radius-1,e.p.y-1.2)
				flash(20,point(e.previous),point(e.p))
			elif e.bound<=0:
				var previous=e.previous
				e.previous=e.p
				e.p.y+=1.2
				intercept(e)
				e.previous=previous
		if (not e.get("sealed",false) and k in [6,21,23] and e.p.y<radius*.65) or (e.boss and e.phase<3):
			for signum in [-1,1]:
				spawn(10 if k in [14,21] else 1,clampf((e.p.x+signum*.7)*2/sz.x,-.93,.93),e.wave,e.p.y-.5)
				if k==21: s.e.back().mirror=e.id
		if (k in [15,22] and e.p.y>=-.5) or (e.boss and e.phase>=2):
			guard(3 if k!=24 else 7)
			fx.append(["strike",e.p,Vector2(e.p.x,radius+.2)])
		if k in [7,18,19,24]:
			var near=null
			for t in s.t:
				if t.hp>0 and (near==null or e.p.distance_to(t.p)<e.p.distance_to(near.p)): near=t
			if near!=null and (k!=7 or e.p.distance_to(near.p)<2):
				fx.append(["strike",e.p,near.p])
				hit_tower(near,35,k==24)
				if k==7: e.hp=0.0

func attack(t:Dictionary,dt:float):
	t.disabled-=dt
	var k=t.type
	if k==D.MINT:
		if t.hp<=0 or t.disabled>0: return
		t.cd+=dt/mint_period(t)
		if t.cd>=.999999:
			t.cd=maxf(0,t.cd-1.0)
			var amount=income(t)
			s.money+=amount
			fx.append(["income",t.p,amount])
		return
	weapon_tick(t,dt)

func skill(k:int,p:Vector2) -> bool:
	if k not in s.skills or not can_cast(k): return false
	s.energy-=D.PRICE[k]
	if k in [0,1,4]:
		if spells.size()>=6: spells.pop_front()
		spells.append([k,p,s.time])
	if k==2: s.shield=10.0
	if k==3: s.slow=12.0
	if k==4: s.hp=mini(s.maxhp,s.hp+25)
	for e in s.e:
		if e.p.distance_to(p)>2.9: continue
		if k==0:
			e.freeze=6.0 if not e.boss else 2.0
			s.frozen+=1
		if k==1: e.hp-=190+D.rank_at(level)*10
	return true

func tick(dt:float):
	if s.outcome!=0: return
	s.time+=dt
	while not spells.is_empty() and s.time-spells[0][2]>2.5: spells.pop_front()
	for k in s.cooldowns.keys():
		s.cooldowns[k]-=dt
		if s.cooldowns[k]<.00001: s.cooldowns.erase(k)
	s.shield-=dt
	s.slow-=dt
	s.energy=minf(100,s.energy+dt*.23)
	if not s.alert and s.time>=240:
		s.alert=true
		fx.append(["alert","大规模攻势即将到达" if s.endless else "最后一波即将到达"])
	if s.endless and s.queue.is_empty(): plan(s.wave)
	if not s.thickets.is_empty():
		for order in s.queue:
			if order[0]>s.time+D.SCRAMBLE: break
			if order.size()>4 and not order[5]:
				order[5]=true
				if scramble_time(order[4])>=D.SCRAMBLE-.06:
					fx.append(["alert","林巢即将起飞    震爆弹可摧毁机库"])
	while not s.queue.is_empty() and s.queue[0][0]<=s.time:
		var q=s.queue.pop_front()
		s.wave=q[3]+1
		if q.size()>4:
			var p=pos(q[4],0)
			spawn(q[1],p.x*2/sz.x,q[3],p.y)
			var aircraft=s.e.back()
			aircraft.cruise=aircraft.height
			aircraft.height=.13
			aircraft.rise=.95
			aircraft.from_hangar=true
			flash(4,point(p,.22),point(p,.65),.58,.42)
			fx.append(["sound","launch"])
		else: spawn(q[1],q[2],q[3],-radius-1)
	update_bombs()
	update_zones(dt)
	for e in s.e.duplicate():
		e.previous=e.p
		fly(e,dt)
		reveal(e)
	for t in s.t: attack(t,dt)
	for j in range(s.shots.size()-1,-1,-1):
		var shot=s.shots[j]
		shot.life-=dt
		if shot.life<=0:
			impact(shot)
			s.shots.remove_at(j)
	resolve_enemies()

func resolve_enemies():
	for j in range(s.e.size()-1,-1,-1):
		var e=s.e[j]
		if e.hp>0 and e.p.y<radius+.12 and not e.get("departed",false): continue
		s.pending[e.wave]-=1
		if e.boss: boss_present=false
		if e.hp<=0:
			if not e.get("detonated",false):
				salvage(e)
				wreck_effect(e)
				s.kills+=1
				s.money+=85 if e.boss else 7+2*D.chapter(level)
				s.energy=minf(100,s.energy+1.8)
			fx.append(["kill",e.p,e.type,e.height])
			if e.type==8 and not e.get("sealed",false):
				for side in [-.09,.09]: spawn(1,e.p.x*2/sz.x+side,e.wave,e.p.y-.6)
		elif e.type!=D.RAIDER:
			guard(s.maxhp if e.boss else (16 if e.type in [7,22,23,47] else 9))
		s.e.remove_at(j)
	while s.cleared<s.wave and s.pending.get(s.cleared,0)==0 and (s.queue.is_empty() or s.queue[0][3]>s.cleared):
		s.pending.erase(s.cleared)
		s.cleared+=1
		var reward=35+13*D.chapter(level)
		s.money+=reward
		fx.append(["reward",reward])
	if s.hp<=0: s.outcome=-1
	elif not s.endless and s.queue.is_empty() and s.e.is_empty() and s.bombs.is_empty():
		s.outcome=1+int(s.hp*10>=s.maxhp*6)+int(s.hp*10>=s.maxhp*9)

func flight_modifier(e,dt:float) -> float:
	var k=e.type
	e.evade_left=maxf(0,e.get("evade_left",0.0)-dt)
	if e.evade_left==0: e.evade=0.0
	if k==45 and e.hp<e.max*.45 and not e.get("rewound",false):
		e.rewound=true
		if not e.get("anchored",false) and e.bound<=0:
			e.p.y=maxf(e.p.y-2.25,-radius-1)
			e.hp=minf(e.max,e.hp+e.max*.27)
			flash(20,point(e.previous),point(e.p))
	if s.time<e.get("purge",0.0): return 1.0
	match k:
		26: return 2.35 if fmod(e.flight,4.0)>2.9 else .91
		28:
			var count=0
			for peer in s.e:
				if peer!=e and peer.hp>0 and peer.p.distance_to(e.p)<2.35: count+=1
			return 1+.32*mini(count,3)
		39: return 1.0 if e.get("lit",false) else 1.65
		41:
			for c in vents:
				if e.p.distance_to(pos(c,0))<.96:
					e.hp=minf(e.max,e.hp+dt*e.max*.28)
					return 2.2
	return 1.0

func choose_installation(e):
	var best=null
	var cost=INF
	for t in s.t:
		if t.hp<=0: continue
		var score=e.p.distance_to(t.p)
		if e.type==42: score-=t.paid*.1
		if e.type==32 and t.type==D.MINT: score-=10
		if e.type==49 and t.type==11: score-=20
		if score<cost:
			best=t
			cost=score
	return best

func dive(e,dt:float,mult:float) -> bool:
	if e.type not in [30,49] or not e.has("victim"): return false
	var t=null
	for base in s.t:
		if base.id==e.victim and base.hp>0: t=base
	if t==null or e.jam>0 or e.bound>0:
		e.erase("victim")
		e.origin=e.p.x
		e.special=2.7
		return false
	e.warning-=dt
	if e.warning>0: return true
	e.p=e.p.move_toward(t.p,dt*mult*2.25)
	e.height=maxf(.41,minf(1.17,.43+e.p.distance_to(t.p)*.3))
	intercept(e)
	if e.hp>0 and e.p.distance_to(t.p)<.1:
		hit_tower(t,62 if e.type==30 else 76,e.type==49)
		if e.type==49:
			for other in s.t:
				if other!=t and other.hp>0 and t.p.distance_to(other.p)<2.3: hit_tower(other,18,true)
		e.hp=0
		e.detonated=true
		flash(4,point(t.p),point(t.p),1.42,.6)
	return true

func ability(e):
	var k=e.type
	if k in [29,37,40,43,46]:
		e.special=3.35
		for peer in s.e:
			if peer==e or peer.hp<=0 or e.p.distance_to(peer.p)>2.75: continue
			match k:
				29:
					if peer.fire>0 or peer.hp>=peer.max or s.time<peer.get("purge",0.0): continue
					peer.hp=minf(peer.max,peer.hp+22)
				37: peer.cloak=s.time+2.55
				40: peer.shield=minf(peer.max*.5,peer.shield+26)
				43:
					peer.fire=0.0
					peer.dot=0.0
				46:
					peer.freeze=0
					peer.slow=0
			if not e.hidden and not peer.hidden: flash(18 if k==29 else 21,point(e.p,e.height),point(peer.p,peer.height))
	elif k==38:
		var amount=minf(9,s.energy)
		s.energy-=amount
		e.energy_loot=e.get("energy_loot",0.0)+amount
		fx.append(["alert","摄能机正在抽取指挥能量"])
	elif k==48 and not e.get("sealed",false):
		spawn(2,e.p.x*2/sz.x,e.wave,e.p.y-.65)
	elif k in [30,31,32,36,42,49]:
		var t=choose_installation(e)
		if t==null:
			e.special=1.5
			return
		if k in [30,49]:
			if t.p.distance_to(e.p)>4.6:
				e.special=.38
				return
			e.victim=t.id
			e.warning=1.35
			fx.append(["sound","alarm"])
			return
		if e.p.distance_to(t.p)>5.3:
			e.special=.8
			return
		fx.append(["strike",e.p,t.p])
		match k:
			31: hit_tower(t,8,true)
			32:
				if t.type==D.MINT:
					var gold=mini(s.money,24)
					s.money-=gold
					e.loot=e.get("loot",0)+gold
					fx.append(["theft",t.p,gold])
			36:
				for base in s.t:
					if base.hp>0 and base.p.distance_to(t.p)<1.8 and base.cover<=0:
						base.iced=s.time+4.0
			42: hit_tower(t,33)

func wreck_effect(e):
	var drop=e.get("loot",0)+e.get("bounty",0)+(35 if e.type==25 else 0)
	if drop>0:
		s.money+=drop
		fx.append(["income",e.p,drop])
		flash(D.MINT,point(e.p,.31),point(e.p),1.1,.94)
	if e.has("energy_loot"): s.energy=minf(100,s.energy+e.energy_loot)
	if e.type==34:
		for t in s.t:
			if t.hp>0 and t.p.distance_to(e.p)<1.65: hit_tower(t,20)
		flash(17,point(e.p),point(e.p),1.65,.53)
	if e.type==44:
		for other in s.e:
			if other.hp>0 and e.p.distance_to(other.p)<2.1: hurt(other,4,88)
		flash(4,point(e.p),point(e.p),2.1,.58)


# A side attack commits to coordinates once. Selling a target does not redirect the bombs.
func prepare_raid(e,entry:float):
	e.side=1 if entry<0 else -1
	e.warning=2.4
	e.height=2.26
	e.speed=2.85
	e.max*=1.75
	e.hp=e.max
	e.payload=[]
	var row=[]
	var score=0
	for center in s.t:
		if center.hp<=0: continue
		var group=[]
		var value=0
		for t in s.t:
			if t.hp>0 and absf(t.p.y-center.p.y)<=.51:
				group.append(t)
				value+=1000+t.paid
		if value>score:
			score=value
			row=group
			e.p.y=center.p.y
	if row.is_empty(): e.p.y=0
	e.p.x=-e.side*(sz.x*.5+1.35)
	row.sort_custom(func(a,b):return a.paid>b.paid)
	for i in mini(3,row.size()): e.payload.append(row[i].p)
	if not row.is_empty():
		var hint="错开塔列，优先击落" if s.endless and D.COVER not in s.army else "分散部署或加装能量罩"
		fx.append(["alert",("左翼" if e.side>0 else "右翼")+"横掠轰炸    "+hint])

func fly_raid(e,dt:float,mult:float):
	if e.warning>0:
		e.warning=maxf(0,e.warning-dt)
		return
	e.p.x+=e.side*dt*e.speed*mult
	for i in range(e.payload.size()-1,-1,-1):
		var p=e.payload[i]
		if (p.x-e.p.x)*e.side>1.1: continue
		e.payload.remove_at(i)
		if e.jam>0: continue
		s.bombs.append({"from":point(e.p,e.height),"p":p,"at":s.time,"life":.62,"wave":e.wave})
		s.pending[e.wave]+=1
		fx.append(["sound","launch"])
	if e.p.x*e.side>sz.x*.5+1.35: e.departed=true

func update_bombs():
	for i in range(s.bombs.size()-1,-1,-1):
		var bomb=s.bombs[i]
		if s.time-bomb.at<bomb.life: continue
		for t in s.t:
			var d=t.p.distance_to(bomb.p)
			if t.hp>0 and d<=1.15: hit_tower(t,55 if d<.55 else 15)
		flash(4,point(bomb.p,.15),point(bomb.p,.15),1.15,.58)
		fx.append(["sound","boom"])
		s.pending[bomb.wave]-=1
		s.bombs.remove_at(i)

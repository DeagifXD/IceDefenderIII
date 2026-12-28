extends RefCounted
const W=preload("res://scripts/workshop.gd")
const Weapon=preload("res://scripts/weapon.gd")
const D=preload("res://scripts/data.gd")
var s:Dictionary
var fx:Array=[]
var level:int
var sz:Vector2i
var radius:float
var blocked:Array
var gaps:Array
var vents:Array
var foggy:bool
var pulses:Array=[]
const HEX_TIME=3.0
const EXECUTE_THRESHOLD=.15

func sigils(e) -> int:
	return e.get("sigils",0) if s.time<e.get("hex_until",0.0) else 0

func arcane_hit(e,dmg:float):
	var layers=sigils(e)
	hurt(e,10,dmg*(1+.5*layers))
	e.sigils=mini(2,layers+1)
	e.hex_until=s.time+HEX_TIME
	if layers==2 and not e.boss and e.shield<=0 and e.hp<=e.max*EXECUTE_THRESHOLD:
		e.hp=0.0
		flash(10,point(e.p),point(e.p,e.height),.85,.5)

func velocity(e) -> Vector2:
	if e.type==D.RAIDER:
		if e.warning>0 or e.freeze>0: return Vector2.ZERO
		return Vector2.RIGHT*e.side*e.speed*(.38 if e.slow>0 or s.slow>0 else 1.0)
	return Vector2.DOWN*e.speed

func reach(t:Dictionary) -> float:
	return W.reach(t.type,t.tier,t.branch)

func active(t):
	return t.hp>0 and t.disabled<=0

func cell_in(t,tiles:Array) -> bool:
	var area=Rect2i(t.cell,Vector2i.ONE*D.footprint(t.type))
	for cell in tiles:
		if area.has_point(cell): return true
	return false

func prepare_tower(t):
	if t.type==11 and not t.has("radar_offset"): t.radar_offset=W.new_offset(s.t)
	if not t.has("cover"): t.cover=0
	if not t.has("thermal_time"): t.thermal_time=0.0
	t.hot=cell_in(t,vents) and t.type not in [7,11,14,20,D.MINT]
	if t.type in [19,22] and not t.has("wing"):
		t.wing={"p":t.p,"prev":t.p,"yaw":0.0,"last":0.0,"state":0,"time":0.0,"mark":0,"breath":false,"h":1.85,"prev_h":1.85}
	if t.type==24 and not t.has("charged"):
		t.charged=true
		t.cd=D.CD[24]

func prepare_map():
	gaps=s.endless_gaps if s.endless else D.gaps(level)
	vents=D.vents(level,s.endless)
	var legacy=not s.has("rafts")
	if s.endless:
		s.fog=false
	elif not s.has("fog"):
		# Existing checkpoints without a detector keep the visibility rules they started with.
		s.fog=D.foggy(level) and (not legacy or 11 in s.army)
	foggy=s.fog
	pulses.clear()
	if legacy: s.rafts=[]
	if not s.has("zones"): s.zones=[]
	for t in s.t:
		prepare_tower(t)
		if legacy:
			# Towers in earlier saves retain their plots, including every corner of a large base.
			for c in gaps:
				if cell_in(t,[c]) and c not in s.rafts: s.rafts.append(c)
			blocked=blocked.filter(func(c):return not cell_in(t,[c]))
	if not s.has("rocks"): s.rocks=blocked.duplicate()
	else: blocked=s.rocks.duplicate()
	for e in s.e:
		if not e.has("jam"): e.jam=0.0

func power(t) -> float:
	var dmg=D.DAMAGE[t.type]*W.damage_factor(t.tier,t.branch)
	for a in s.t:
		if a.type==14 and active(a) and a.p.distance_to(t.p)<=reach(a):
			return dmg*(1+W.moon_bonus(a.tier,a.branch)*.01)
	return dmg

func factor(t) -> float:
	return (.52 if s.time<t.get("iced",0.0) else 1.0)*(1.5 if t.hot else 1.0)/((W.FAST_PERIOD if t.branch==1 else 1.0)*(1.0-.04*s.tech[0]))

func target(t,center:Vector2,r:float,exclude:=[],locked:=0):
	var best=null
	var score=-INF
	for e in s.e:
		if e.hp<=0 or e.hidden or e.id in exclude: continue
		var dist=center.distance_to(e.p)
		if dist>r: continue
		if e.id==locked: return e
		var val=[-dist,e.hp,e.speed,e.p.y][t.target]
		if e.type==33: val+=1e6
		match t.type:
			29: val+=1e5 if e.type in [25,32] else 0
			30: val+=e.p.y*1000
			32: val+=e.speed*1000
			35: val+=1e5 if e.type in [6,8,21,23,48] else 0
			37: val+=1e5 if e.type in [11,14,35,37,39] else 0
			38,45: val+=e.shield*1000
			39: val+=1e5 if e.freeze>0 else 0
			42: val+=e.max*25
			44: val+=1e5 if e.has("victim") or (e.type==D.RAIDER and not e.payload.is_empty()) else -e.special*1000
			48: val-=e.p.y*1000
			50: val+=1e5 if e.boss else 0
		if val>score:
			score=val
			best=e
	return best

func point(p:Vector2,h:=.9) -> Vector3:
	return Vector3(p.x,h,p.y)

func flash(k:int,p:Vector3,q:Vector3,r:=1.0,life:=.32):
	pulses.append([k,p,q,r,s.time,life])

func hit_tower(t,amount:int,jam:=false):
	if t.cover>0:
		var paid=mini(amount,t.cover)
		t.cover-=paid
		amount-=paid
		flash(D.COVER,point(t.p),point(t.p),D.footprint(t.type)*.5+.4)
	elif jam: t.disabled=3.0
	t.hp=maxi(0,t.hp-amount)

func hurt(e,k:int,dmg:float):
	if e.hp<=0: return
	if e.type==27 and e.get("evade_left",0)<=0:
		e.evade_left=.6
		e.evade=2.6 if e.p.x<0 else -2.6
	if e.type in [6,17,22] and e.broken<=0 and k not in [6,10,12,17,7,23,42,D.BOMB]: dmg*=.56
	if e.shield>0:
		var scale=3.0 if k==16 else 1.0
		var absorbed=minf(e.shield,dmg*scale)
		e.shield-=absorbed
		dmg-=absorbed/scale
	e.hp-=maxf(0,dmg)

func chill(e,seconds:float):
	if e.freeze<=0: s.frozen+=1
	e.freeze=maxf(e.freeze,seconds*(.28 if e.boss else 1.0)*(1+.1*s.tech[1]))

func reveal(e):
	e.lit=false
	if e.has("rise"):
		e.hidden=false
		return
	if e.type==D.RAIDER:
		e.hidden=e.warning>0
		return
	e.hidden=e.type==35 or e.get("cloak",0)>s.time or (foggy and e.p.y<radius*.45) or (e.type in [11,14] and fmod(e.flight,5.0)<2.75)
	if not e.hidden and e.type!=39 and not foggy: return
	e.tracked_until=0.0
	for t in s.t:
		if t.type!=11 or not active(t): continue
		var offset=e.p-t.p
		var dist=offset.length()
		var near=dist<=W.core(t.tier)
		var swept=dist<=reach(t) and fposmod(W.bearing(t,s.time)-offset.angle(),TAU)<=W.BEAM
		# Each antenna owns its contact. A stopped dish cannot supply a lock.
		if swept:
			if not e.has("contacts"): e.contacts={}
			e.contacts[t.id]=s.time+W.TRACK_TIME
			if t.branch==1: e.slow=maxf(e.slow,.48)
		var until=e.contacts.get(t.id,0.0) if e.has("contacts") else 0.0
		if near or until>s.time:
			e.lit=true
			e.hidden=false
			e.tracked_until=maxf(e.get("tracked_until",0.0),until)
			if near: e.tracked_until=s.time+W.TRACK_TIME

# Segment sweep also catches fast aircraft and jumps that would cross a thin field in a tick.
func intercept(e):
	if e.hp<=0 or e.type==47: return
	for t in s.t:
		if t.type!=7 or not active(t): continue
		var a=e.previous
		var b=e.p
		if a.y>t.p.y or b.y<t.p.y or b.y==a.y: continue
		var contact=a.lerp(b,(t.p.y-a.y)/(b.y-a.y))
		if absf(contact.x-t.p.x)>reach(t): continue
		if e.boss:
			hurt(e,7,power(t)*6)
			hit_tower(t,180)
		else:
			var armor=e.type in [6,17,22] and e.broken<=0
			hit_tower(t,W.wear(t.tier,t.branch,armor))
			e.hp=0
			e.p=contact
		flash(7,point(contact,e.height),point(t.p),.95,.45)
		fx.append(["sound","crack"])
		return

func time_field(e,dt:float) -> bool:
	var anchored=false
	for t in s.t:
		if t.type==20 and active(t) and e.p.distance_to(t.p)<=reach(t):
			e.slow=maxf(e.slow,.18)
			hurt(e,20,power(t)*dt*factor(t))
			anchored=true
			break
	return anchored

func zone(t,k:int,p:Vector2,r:float,duration:float):
	s.zones.append({"k":k,"p":p,"r":r,"left":duration,"total":duration,"power":power(t),"hits":[]})

func update_zones(dt:float):
	while not pulses.is_empty() and s.time-pulses[0][4]>1.1: pulses.pop_front()
	for i in range(s.zones.size()-1,-1,-1):
		var z=s.zones[i]
		z.left-=dt
		if z.k==23 and z.left>0: continue
		if z.k==23:
			flash(23,point(z.p,0),point(z.p,7.0),z.r,.53)
			fx.append(["sound","boom"])
		for e in s.e:
			if e.hp<=0: continue
			var d=z.p.distance_to(e.p)
			if d>z.r: continue
			match z.k:
				12:
					e.fire=maxf(e.fire,.22)
					e.dot=maxf(e.dot,z.power*.45*(1+.1*s.tech[1]))
					hurt(e,12,z.power*.68*dt)
				13:
					e.bound=.15
					e.slow=maxf(e.slow,.3)
					if not e.boss and e.type!=D.RAIDER:
						e.origin=move_toward(e.origin,z.p.x,2.4*dt)
						e.p.x=move_toward(e.p.x,z.p.x,2.4*dt)
					hurt(e,13,z.power*dt)
				23: hurt(e,23,z.power)
				24:
					if e.id not in z.hits and d<=z.r*(1-z.left/z.total):
						z.hits.append(e.id)
						hurt(e,24,z.power)
		if z.left<=0: s.zones.remove_at(i)

func in_cone(p:Vector2,dir:Vector2,e,r:float,cosine:float) -> bool:
	var v=e.p-p
	return v.length()<=r and (v.length()<.25 or dir.dot(v.normalized())>=cosine)

func sortie(t,dt:float):
	var w=t.wing
	var dragon=t.type==22
	w.prev=w.p
	w.prev_h=w.h
	w.last=w.yaw
	w.breath=false
	if t.hp<=0:
		w.p=t.p
		w.state=0
		return
	if t.disabled>0: w.state=2
	if w.state==2:
		w.p=w.p.move_toward(t.p,dt*(4.5 if dragon else 7.2))
		w.h=move_toward(w.h,1.85,dt*1.8)
		if w.p.distance_to(t.p)<.01:
			w.state=0
			w.mark=0
			t.cd=D.CD[t.type]
		else: w.yaw=atan2(w.p.x-t.p.x,w.p.y-t.p.y)
		return
	if w.state==0:
		w.h=move_toward(w.h,1.85,dt*1.8)
		if t.cd>0: return
	var victim=target(t,t.p,reach(t),[],w.mark)
	if victim==null:
		if w.state==1: w.state=2
		return
	if w.state==0:
		w.state=1
		w.voiced=false
		w.time=0.0
		fx.append(["sound","wing" if dragon else "launch"])
	w.time+=dt
	w.mark=victim.id
	var dir=w.p.direction_to(victim.p)
	if dir.length_squared()<.01: dir=Vector2.UP
	w.yaw=atan2(-dir.x,-dir.y)
	var dist=w.p.distance_to(victim.p)
	if dragon:
		w.h=move_toward(w.h,2.18,dt*2.9)
		if dist>1.75: w.p=w.p.move_toward(victim.p,dt*4.2)
		elif dist<1.15: w.p-=dir*dt*2.1
		if w.p.distance_to(victim.p)<=3.3:
			if not w.get("voiced",false): fx.append(["sound","frost"])
			w.voiced=true
			w.breath=true
			for e in s.e:
				if e.hp>0 and in_cone(w.p,dir,e,3.3,.84):
					e.slow=2.1
					e.frost=e.get("frost",0.0)+dt
					if e.frost>=.55:
						chill(e,.43)
						e.frost=0.0
					hurt(e,22,power(t)*dt*factor(t)*1.48)
		if w.time>=3.1:
			w.state=2
			w.voiced=false
	else:
		w.h=move_toward(w.h,victim.height,dt*4.2)
		w.p=w.p.move_toward(victim.p,dt*7.7)
		if w.p.distance_to(victim.p)<.18 and absf(w.h-victim.height)<.23:
			hurt(victim,19,power(t))
			flash(19,point(w.p,w.h),point(t.p),.89,.34)
			fx.append(["sound","hit"])
			w.state=2

func arc_chain(first,damage:float,count:int,k:int):
	var q=first
	var seen=[q.id]
	for j in count:
		var pick=null
		var distance=3.1 if k==8 and q.broken>0 else 2.35
		for e in s.e:
			if e.hp<=0 or e.id in seen or e.hidden: continue
			var d=q.p.distance_to(e.p)
			if d<distance:
				distance=d
				pick=e
		if pick==null: return
		flash(k,point(q.p,q.height),point(pick.p,pick.height))
		seen.append(pick.id)
		q=pick
		if k==1: q.slow=1.6
		hurt(q,k,damage*(1.6 if q.broken>0 and k==8 else 1.0))

func projectile(t,e,dmg:float,rack_aim:=INF):
	var k=t.type
	var duration=clampf(e.p.distance_to(t.p)/12,.06,.46)
	if k==4: duration=.68
	if k==15: duration=.46
	var lead=e.p+velocity(e)*duration
	t.tracking=e.id
	t.fired=s.time
	t.aim=atan2(t.p.x-lead.x,t.p.y-lead.y) if rack_aim==INF else rack_aim
	var axis=Basis(Vector3.UP,t.aim)*Weapon.AXIS if k in Weapon.CANNONS else Vector3.UP
	s.shots.append({"launch":Weapon.launch(t),"axis":axis,"from":t.p,"p":lead,"aim":-1 if k==4 else e.id,"h":e.height,"k":k,"power":dmg,"life":duration,"total":duration})
	fx.append(["fire",k])

func impact(shot:Dictionary):
	var k=shot.k
	var center=shot.p
	var victim=null
	for e in s.e:
		if e.id==shot.aim:
			center=e.p
			victim=e
			break
	if k in [4,15]:
		var r=1.45 if k==4 else .82
		flash(k,point(center),point(center),r,.47)
		for e in s.e:
			if center.distance_to(e.p)<=r: hurt(e,k,shot.power)
	elif victim!=null and victim.hp>0:
		hurt(victim,k,shot.power)
		if k==1:
			victim.slow=1.6
			arc_chain(victim,shot.power,2,1)

func salvage(e):
	for t in s.t:
		if t.type!=9 or not active(t) or t.p.distance_to(e.p)>reach(t): continue
		t.charge=mini(3,t.get("charge",0)+1)
		s.energy=minf(100,s.energy+1.2*t.tier)
		flash(9,point(e.p,e.height),point(t.p,1.2))
		break

func weapon_tick(t,dt:float):
	var k=t.type
	if t.hot and active(t):
		t.thermal_time+=dt
		if t.thermal_time>=9.99999:
			t.thermal_time=0.0
			hit_tower(t,12)
	if k in [7,11,14,20]: return
	t.cd-=dt*factor(t)
	if k in [19,22]:
		sortie(t,dt)
		return
	if not active(t) or t.cd>0: return
	var r=reach(t)
	if k==18:
		t.cd=1.2
		for a in s.t:
			if a.hp>0 and a.hp<100 and t.p.distance_to(a.p)<=r:
				a.hp=mini(100,a.hp+W.repair(t.tier,t.branch))
				flash(18,point(t.p),point(a.p))
		return
	if k==9 and t.get("charge",0)<1: return
	if k==34:
		for a in s.t:
			if a.hp>0 and a.p.distance_to(t.p)<=r and (a.disabled>0 or a.get("iced",0)>s.time):
				a.disabled=0
				a.iced=0
				flash(18,point(t.p),point(a.p))
	if k==40:
		for e in s.e:
			if e.hp>0 and Vector2i((e.p+Vector2(sz)*.5).floor()) in gaps:
				flash(k,point(t.p),point(e.p,e.height))
				hurt(e,k,power(t))
	var best=target(t,t.p,r,[],t.get("lock",0) if k==16 else 0)
	if best==null:
		t.cd=.1
		t.lock=0
		return
	var dmg=power(t)
	t.cd=D.CD[k]
	t.aim=atan2(t.p.x-best.p.x,t.p.y-best.p.y)
	var origin=point(t.p,1.2*Weapon.scale_for(k))
	var aim=point(best.p,best.height)
	var dir=t.p.direction_to(best.p)
	if dir.length_squared()<.01: dir=Vector2.UP
	match k:
		0,1,2,4:
			if k==2:
				t.burst=(t.get("burst",0)+1)%3
				t.cd=.46 if t.burst==0 else .085
			projectile(t,best,dmg)
		3:
			flash(k,point(t.p,.12),aim,r,.67)
			for e in s.e:
				if t.p.distance_to(e.p)<=r:
					chill(e,.51)
					e.slow=2.1
					hurt(e,k,dmg)
		5:
			var end=t.p+dir*(r+.5)
			flash(k,Weapon.launch(t),point(end,best.height),1.0,.19)
			for e in s.e:
				if Geometry2D.get_closest_point_to_segment(e.p,t.p,end).distance_to(e.p)<.42: hurt(e,k,dmg)
		6:
			t.cd=.15
			flash(k,origin,point(t.p+dir*r),r,.19)
			for e in s.e:
				if in_cone(t.p,dir,e,r,.87):
					e.fire=2.8
					e.dot=minf(dmg*.8,e.dot+dmg*.18)*(1+.04*s.tech[1])
					hurt(e,k,dmg*.15)
		8:
			flash(k,origin,aim)
			hurt(best,k,dmg*(1.6 if best.broken>0 else 1.0))
			arc_chain(best,dmg,4,k)
		9:
			flash(k,point(t.p,.2),aim,r,.65)
			for e in s.e:
				if t.p.distance_to(e.p)<=r: hurt(e,k,dmg*(1+t.charge))
			t.charge=0
		10:
			flash(k,origin,aim,.55,.56)
			arcane_hit(best,dmg)
		12: zone(t,k,best.p,1.74,2.35)
		13: zone(t,k,best.p,2.3,1.5)
		15:
			var second=target(t,t.p,r,[best.id])
			var rack=t.aim
			projectile(t,second if second!=null else best,dmg*.64,rack)
			projectile(t,best,dmg*.64,rack)
		16:
			t.heat=minf(2.3,t.get("heat",1.0)+.19) if t.get("lock",0)==best.id else 1.0
			t.lock=best.id
			flash(k,Weapon.launch(t),aim,t.heat,t.cd/factor(t)+.06)
			hurt(best,k,dmg*t.heat)
		17:
			flash(k,Weapon.launch(t),aim,1.12,.33)
			for e in s.e:
				if e.p.distance_to(best.p)<=1.12:
					e.broken=5.0
					if e.jam<=0:
						e.special+=.6 if e.boss else 2.5
						e.jam=6.0
					hurt(e,k,dmg if e==best else dmg*.35)
		21:
			flash(k,origin,aim)
			hurt(best,k,dmg)
			var used=[best.id]
			var links=0
			for a in s.t:
				if a.id==t.id or not active(a) or a.p.distance_to(t.p)>r: continue
				var bounce=target(t,a.p,r,used)
				if bounce==null: continue
				flash(k,origin,point(a.p))
				flash(k,point(a.p),point(bounce.p,bounce.height))
				hurt(bounce,k,dmg)
				used.append(bounce.id)
				links+=1
				if links>=3: break
			for e in s.e:
				if e.get("mirror",0) in used:
					flash(k,aim,point(e.p,e.height))
					e.hp=0
		23: zone(t,k,best.p+velocity(best)*.7,1.62,.83)
		24: zone(t,k,t.p,Vector2(sz).length()+2,1.45)
		_: specialist(t,best,dmg,r,origin,aim)
	if k not in [0,1,2,4,15] and s.time-t.get("sounded",-1)>.5:
		fx.append(["sound","zap" if k in [8,16,17,21] else ("frost" if k==6 else "ice")])
		t.sounded=s.time


func specialist(t,e,dmg:float,r:float,origin:Vector3,aim:Vector3):
	var k=t.type
	var secondary=0.0
	match k:
		29: e.bounty=4+t.tier*2
		30:
			if e.type==D.RAIDER: e.p.x-=e.side*.78
			else: e.p.y=maxf(-radius-1,e.p.y-(.14 if e.boss else .78))
			flash(20,aim,point(e.p,e.height))
		31:
			var group=0
			for a in s.e:
				if a.hp>0 and a.p.distance_to(e.p)<1.55: group+=1
			if group<2 and t.get("wait",0)<5:
				t.wait=t.get("wait",0)+1
				t.cd=.32
				return
			t.wait=0
			secondary=1.55
			flash(3,aim,aim,secondary,.58)
		32: dmg*=1.0+e.speed
		33:
			var peer=target(t,e.p,2.8,[e.id])
			if peer!=null:
				flash(k,aim,point(peer.p,peer.height))
				peer.slow=1.3
				e.slow=1.3
				hurt(peer,k,dmg*1.5)
				dmg*=1.5
		34: e.jam=maxf(e.jam,1.6)
		35:
			e.sealed=true
			e.special+=.75 if not e.boss else .15
		36: e.echo=[s.time+.55,dmg*.87]
		37:
			if e.get("lit",false): dmg*=2.65
		38: s.energy=minf(100,s.energy+minf(e.shield,dmg)*.24)
		39:
			if e.freeze>0:
				dmg*=2.2
				secondary=1.7
				flash(3,aim,aim,secondary,.5)
			else: e.slow=1.0
		40: e.slow=1.15
		41,43,49:
			flash(9 if k==41 else 3,point(t.p,.2),aim,r,.49)
			for a in s.e:
				var d=a.p.distance_to(t.p)
				if d>r: continue
				if k==41:
					a.purge=s.time+2.6
					a.fire=maxf(a.fire,2.6)
				if k==49 and d<r*.6: a.slow=1.4
				hurt(a,k,dmg*(2.1 if k==49 and d>=r*.6 else 1.0))
			if k==43: hit_tower(t,7)
			return
		42: dmg+=minf(dmg*.55,e.max*.09)
		44:
			if e.type==D.RAIDER and not e.payload.is_empty():
				e.payload.clear()
				chill(e,.55)
				fx.append(["alert","截击成功    横掠轰炸机已失去弹药"])
			elif e.has("victim"):
				e.erase("victim")
				e.origin=e.p.x
				e.special=3.0
				chill(e,.55)
			elif e.special<1.8 and e.jam<=0:
				e.jam=4.0
				e.special+=1.7
		45:
			if e.shield>0:
				dmg+=minf(e.shield,80.0)
				e.shield=0.0
				secondary=1.6
				flash(17,origin,aim,secondary)
		46:
			var missing=0
			for a in s.t:
				if a.p.distance_to(t.p)<=r: missing+=100-a.hp
			dmg*=1.0+minf(2,missing*.009)
		47:
			if e.has("bookmark") and not e.boss:
				e.p=e.bookmark
				e.erase("bookmark")
				flash(20,aim,point(e.p))
			else: e.bookmark=e.p
		48:
			var left=aim-Vector3.RIGHT*r
			var right=aim+Vector3.RIGHT*r
			flash(k,left,right)
			for a in s.e:
				if a!=e and absf(a.p.y-e.p.y)<.62 and absf(a.p.x-e.p.x)<=r: hurt(a,k,dmg)
		50:
			dmg+=minf(s.kills*.65,90)
			if e.boss: dmg*=1.65
	if secondary>0:
		for a in s.e:
			if a!=e and a.p.distance_to(e.p)<secondary: hurt(a,k,dmg*.82)
	flash(k,origin,aim)
	hurt(e,k,dmg)

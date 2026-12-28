extends SceneTree
const B=preload("res://scripts/battle.gd")
const D=preload("res://scripts/data.gd")

const W=preload("res://scripts/workshop.gd")

func _initialize():
	var failures=0
	var profile=D.default_profile()
	for n in 50:
		var grade=D.chapter(n)*5+[0,0,1,2,2,3,3,3,3,4][n%10]
		var b=B.new()
		var dim=D.size_at(n)
		var army=[0,1,2,3,8,15,17,23].filter(func(t): return D.unlock_level(t)<=n)
		if grade>=15: army[1]=10
		if D.detector_needed(n):
			if 3 in army: army.erase(3)
			army.append(11)
		if D.ravine(n): army.append(D.RAFT)
		if D.MINT not in army and n>0: army.append(D.MINT)
		assert(army.size()<=D.DECK_SIZE and army.all(func(k): return D.unlock_level(k)<=n))
		# Use only the alloy and gems actually earned on preceding maps.
		for priority in [2,25,11,8,17,15,10,23,0]:
			if priority not in army: continue
			W.improve(profile,priority)
		for i in [0,2,3]:
			if profile.tech[i]<D.chapter(n) and profile.gems>profile.tech[i]:
				profile.gems-=profile.tech[i]+1
				profile.tech[i]+=1
		b.setup(n,army,[0,1,4],profile.tech,false,profile.blueprints)
		var orders=[]
		for row in [.4,.62,.28,.78]:
			var columns=3+D.chapter(n)
			for j in columns:
				var col=floori((j+.5)*dim.x/columns)
				var p=Vector2i(col,floori(dim.y*row))
				var type=0
				if grade>=2: type=2
				if grade>=8 and row==.62: type=8
				if grade>=10 and row==.28 and 10 in army: type=10
				if grade>=15 and row==.62: type=15
				if grade>=23 and row==.62: type=23
				if grade>=17 and row==.4 and j%2==1: type=17
				if grade==22:
					if row==.62: type=10
					if row==.28: type=2
				orders.append([p,type if type in army else 0])
		if D.detector_needed(n):
			for x in [dim.x-3,2,dim.x/2]:
				orders.push_front([Vector2i(x,dim.y/2),11])
		if n>=10:
			orders.push_front([Vector2i(dim.x/2+1,dim.y-2),D.MINT])
		var boss=false
		for i in 7500:
			if i%40==0:
				for base in b.s.t:
					if base.hp<55: b.change(base,"repair")
				while not orders.is_empty() and b.s.money>=D.COST[orders[0][1]] and b.cooldown(orders[0][1])<=0:
					var cmd=orders[0]
					if cmd[0] in b.gaps and cmd[0] not in b.s.rafts:
						if not b.place(cmd[0],D.RAFT): break
						continue
					orders.pop_front()
					for delta in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
						if b.place(cmd[0]+delta,cmd[1]): break
				if b.s.hp<=b.s.maxhp-22: b.skill(4,Vector2.ZERO)
				if b.s.e.size()>4: b.skill(1,b.s.e[0].p)
				if b.boss_present and grade!=19: b.skill(1,b.s.e[0].p)
				if b.boss_present and grade==19:
					for t in b.s.t: t.target=1
					for e in b.s.e:
						if e.boss: b.skill(1,e.p)
			b.tick(.05)
			boss=boss or b.boss_present
			b.fx.clear()
			if b.s.outcome: break
		var passed=b.s.outcome>0 and b.s.cleared==6 and (boss or n%10!=9)
		print(D.label(n),"  ",passed,"  stars ",b.s.outcome,"  hp ",b.s.hp,"  kills ",b.s.kills,"  time ",int(b.s.time))
		if not passed: failures+=1
		else:
			profile.unlocked=mini(n+1,D.LAST)
			profile.alloy+=D.alloy_reward(b.s.outcome,0,6,false)
			profile.gems+=b.s.outcome
	print("Campaign failures ",failures)
	quit(failures)

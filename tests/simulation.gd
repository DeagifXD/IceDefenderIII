extends SceneTree
const B=preload("res://scripts/battle.gd")
const D=preload("res://scripts/data.gd")
var failures=0
func check(value,message):
	if not value:
		printerr(message)
		failures+=1

func _initialize():
	var prev=0
	var largest=0
	for n in 50:
		if n%10==0: prev=largest
		var dim=D.size_at(n)
		var spaces=dim.x*dim.y-D.blocks(n).size()
		check(spaces>prev,"Insufficient new space %d" % n)
		largest=maxi(largest,spaces)
		var b=B.new()
		b.setup(n,[0],[1,2,4],[0,0,0,0],false)
		check(not b.free_cell(dim-Vector2i.ONE,4),"Large tower outside")
		check(not b.free_cell(D.blocks(n)[0],0),"Obstacle")
		check(not b.free_cell(Vector2i(-1,0),0),"Negative cell")
		var first=b.s.money
		var tries=[]
		for row in [.43,.73,.21,.85]:
			var columns=3+D.chapter(n)
			for j in columns:
				var col=floori((j+.5)*dim.x/columns)
				var p=Vector2i(col,floori(dim.y*row))
				if not b.free_cell(p,0): p.x-=1
				tries.append(p)
		var saw_boss=false
		for i in 7800:
			if i%40==0:
				while not tries.is_empty() and b.s.money>=50 and b.cooldown(0)<=0:
					var p=tries.pop_front()
					b.place(p,0)
					check(not b.place(p,0),"Overlap")
			b.tick(.05)
			if b.boss_present: saw_boss=true
			b.fx.clear()
			if b.s.outcome: break
		print("Level %2d | cells %d | HP %3d | result %2d | waves %d | kills %d | t %.1f | boss %s" % [n+1,spaces,b.s.hp,b.s.outcome,b.s.cleared,b.s.kills,b.s.time,saw_boss])
		check(b.s.outcome!=0,"Round hung")
		if n==0: check(b.s.outcome>0 and b.s.cleared==6,"Opening level")
		if n%10==9 and b.s.outcome>0: check(saw_boss,"Missing boss")
		if b.s.outcome>0: check(b.s.cleared==6,"Missing wave rewards")
	var b=B.new()
	b.setup(0,[0],[0,1,2],[0,0,0,0],false)
	for i in 6000: b.tick(.05)
	check(b.s.outcome==-1,"Must lose with no towers")
	var plans={}
	for k in D.ORDER:
		if k not in D.TOOLS: plans[k]={"tier":3,"branch":2}
	b.setup(49,D.ORDER,range(5),[5,5,5,5],true,plans)
	b.s.money=100000
	for k in D.T.size():
		if k in D.TOOLS: continue
		for j in 200:
			var p=Vector2i((j*7)%20,(j*3+floori(j/20.))%12)
			if b.place(p,k): break
		check(b.s.t.size()==k+1-(3 if k>28 else 0),"Bad placement")
		var t=b.s.t[-1]
		check(t.tier==3 and t.branch==2 and not b.change(t,"fast"),"Battle changed saved loadout")
	for k in 50:
		b.spawn(k,.19*sin(k),0,-3)
	for i in 900:
		if i==150:
			var other=B.new()
			other.restore(bytes_to_var(var_to_bytes(b.s)))
			check(other.s==b.s,"Save roundtrip")
			b=other
		b.tick(.05)
		b.fx.clear()
	for k in 5:
		b.s.energy=100
		check(b.skill(k,Vector2.ZERO),"Ability")
	for i in 9000:
		b.tick(.05)
		b.fx.clear()
		if b.s.outcome!=0: break
	check(b.s.wave>6,"Endless didn't advance")
	print("Endless wave %d. Failures %d" % [b.s.wave,failures])
	quit(failures)

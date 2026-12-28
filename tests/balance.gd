extends SceneTree
const B=preload("res://scripts/battle.gd")
const D=preload("res://scripts/data.gd")

func opening(tier:int):
	var shots=0
	var destroyed=0
	for n in range(20,50):
		var b=B.new()
		b.setup(n,[10],[],[0,0,0,0],false,{10:{"tier":tier,"branch":2 if tier==3 else 0}})
		b.blocked.clear()
		b.gaps.clear()
		b.place(Vector2i(5,5),10)
		var t=b.s.t[0]
		for q in b.s.queue:
			if q[1] in D.BOSS: continue
			b.spawn(q[1],0,q[3],0)
			var e=b.s.e[0]
			e.p=t.p+Vector2.RIGHT
			e.hidden=false
			t.cd=0
			b.weapon_tick(t,.05)
			destroyed+=int(e.hp<=0)
			shots+=1
			b.s.e.clear()
	assert(shots>2000 and destroyed==0)
	print("Arcane rank ",tier,": ",destroyed," first-shot kills / ",shots," non-boss targets")

func sight(n:int,num:int,tier:int):
	var b=B.new()
	b.setup(n,[11],[],[0,0,0,0],false,{11:{"tier":tier,"branch":2 if tier==3 else 0}})
	b.s.money=1000
	b.blocked.clear()
	b.gaps.clear()
	for i in num:
		b.s.cooldowns.clear()
		b.place(Vector2i(floori((i+.5)*b.sz.x/num),b.sz.y/2),11)
	for lane in b.sz.x:
		b.spawn(35,0,0,0)
		b.s.e.back().p.x=lane+.5-b.sz.x*.5
	var visible=0
	var frames=0
	var missed=0
	for phase in 8:
		var ticks=[]
		ticks.resize(b.sz.x)
		ticks.fill(0)
		var from_save=b.s.duplicate(true)
		b.s.time=phase*.5
		for j in 240:
			b.s.time+=.05
			for lane in b.sz.x:
				var e=b.s.e[lane]
				e.p.y=(j/240.0-.5)*b.sz.y
				b.reveal(e)
				frames+=1
				if not e.hidden:
					visible+=1
					ticks[lane]+=1
		missed+=ticks.count(0)
		b.restore(from_save)
	if tier==3 and num==2:
		assert(missed==0 and 0.4<visible/float(frames) and visible/float(frames)<.75)
	print(D.label(n)," x",num," rank ",tier," observed %.1f%%" % (100.0*visible/frames)," missed ",missed," / ",b.sz.x*8)

func _initialize():
	for rank in [1,3]:
		opening(rank)
		for n in [22,49]:
			for count in [2,3]: sight(n,count,rank)
	quit()

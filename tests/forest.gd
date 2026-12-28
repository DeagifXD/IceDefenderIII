extends SceneTree
const D=preload("res://scripts/data.gd")
const B=preload("res://scripts/battle.gd")
var failures=0

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		failures+=1

func setup(n):
	var b=B.new()
	b.setup(n,[0,11,D.BOMB],[],[0,0,0,0],false)
	return b

func copy(b):
	var saved=B.new()
	saved.restore(bytes_to_var(var_to_bytes(b.s)))
	return saved

func _initialize():
	for n in 50:
		var b=setup(n)
		check(b.s.thickets.size()==D.FORESTS.get(n,0),"hangar count "+D.label(n))
		var prev=0
		for q in b.s.queue:
			check(q[0]>=prev,"schedule order "+str([n,q,prev]))
			if q.size()>4: check(q[4] in b.s.thickets and D.aircraft_level(q[1])<=n,"hangar spawn")
			prev=q[0]
		for c in b.s.thickets:
			check(c in b.blocked and c not in b.gaps and c not in b.vents and not b.free_cell(c,0),"reserved plot")
			var launches=b.s.queue.filter(func(q):return q.size()>4 and q[4]==c)
			check(not launches.is_empty(),"idle hangar "+D.label(n))
			if launches.is_empty(): continue
			var q=launches[0]
			var probe=copy(b)
			probe.s.queue=launches.duplicate(true)
			probe.s.time=q[0]-4.03
			probe.tick(.05)
			check(probe.scramble_time(c)>3.9 and probe.fx.any(func(event):return event[0]=="alert"),"countdown")
			probe=copy(probe)
			check(probe.scramble_time(c)>3.9,"save countdown")
			for i in 80: probe.tick(.05)
			var e=probe.s.e[0]
			check(e.p.is_equal_approx(probe.pos(c,0)) and e.height<.3 and e.has("rise"),"takeoff from grid")
			check(probe.s.pending[q[3]]==1 and not e.hidden,"vulnerable during climb")
			probe=copy(probe)
			for i in 23: probe.tick(.05)
			check(not probe.s.e[0].has("rise") and probe.s.e[0].p.y>probe.pos(c,0).y,"normal approach")
			probe=copy(b)
			var count=probe.s.queue.size()
			check(probe.place(c,D.BOMB) and probe.s.queue.size()<count,"bomb clears schedule")
			probe=copy(probe)
			check(c not in probe.s.thickets and c not in probe.blocked and c not in probe.s.rocks,"cleared terrain saved")
			check(probe.place(c,0),"rebuild cleared plot")
			check(probe.s.queue.all(func(order):return order.size()<=4 or order[4]!=c),"future spawns canceled")
	var old=setup(6)
	old.s.erase("thickets")
	old.s.queue=old.s.queue.filter(func(q):return q.size()==4)
	var restored=copy(old)
	check(restored.s.thickets.is_empty() and restored.s.rocks==old.s.rocks,"existing match unaffected")
	print("Forest failures ",failures)
	quit(failures)

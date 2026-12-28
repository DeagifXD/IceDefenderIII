extends SceneTree
const B=preload("res://scripts/battle.gd")
const D=preload("res://scripts/data.gd")
const W=preload("res://scripts/workshop.gd")
var failures=0

func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg)
		failures+=1

func scene(n:=22):
	var b=B.new()
	b.setup(n,D.ORDER,[],[0,0,0,0],false)
	b.blocked.clear()
	b.gaps.clear()
	b.s.money=5000
	return b

func save_copy(b):
	var copy=B.new()
	copy.restore(bytes_to_var(var_to_bytes(b.s)))
	return copy

func advance(b,n):
	for j in n: b.tick(B.STEP)

func arcane():
	var b=scene(20)
	b.spawn(17,0,0,0)
	var e=b.s.e[0]
	e.hp=100.0
	e.max=100.0
	b.arcane_hit(e,14)
	check(e.hp==86 and b.sigils(e)==1,"first hit pierces armor")
	b.arcane_hit(e,14)
	check(e.hp==65 and b.sigils(e)==2,"second hit and second sigil")
	b=save_copy(b)
	e=b.s.e[0]
	b.arcane_hit(e,14)
	check(e.hp==37,"third hit double damage")
	b.arcane_hit(e,14)
	check(e.hp==0,"finish below 15 percent")
	b.spawn(0,0,0,0)
	e=b.s.e.back()
	e.max=100
	e.hp=22
	b.arcane_hit(e,14)
	check(e.hp==8,"no first-hit execution")
	b.s.time+=3
	check(b.sigils(e)==0,"marks expire")
	b.spawn(4,0,0,0)
	e=b.s.e.back()
	e.hp=60
	for i in 3: b.arcane_hit(e,10)
	check(e.hp==15,"no boss execution")
	b.spawn(16,0,0,0)
	e=b.s.e.back()
	e.hp=6
	e.shield=100
	for i in 3: b.arcane_hit(e,10)
	check(e.hp==6 and e.shield==55,"no shield bypass")

func radar():
	var b=scene()
	var c=Vector2i(7,5)
	b.place(c,11)
	var t=b.s.t[0]
	b.spawn(35,0,0,0)
	var e=b.s.e[0]
	e.erase("contacts")
	e.p=t.p+Vector2.UP*3
	b.reveal(e)
	check(e.hidden,"not swept yet")
	b.s.time=3.25
	b.reveal(e)
	check(not e.hidden and e.lit,"sweep")
	b.s.time=4.25
	b.reveal(e)
	check(not e.hidden,"hold")
	b=save_copy(b)
	t=b.s.t[0]
	e=b.s.e[0]
	b.reveal(e)
	check(not e.hidden,"restore lock")
	t.disabled=2
	b.reveal(e)
	check(e.hidden,"no offline lock")
	t.disabled=0
	b.s.time=5.1
	b.reveal(e)
	check(e.hidden,"track expired")
	e.p=t.p+Vector2.LEFT*1.5
	b.reveal(e)
	check(e.lit and not e.hidden,"close perimeter")
	b.s.cooldowns.clear()
	b.place(c+Vector2i.RIGHT*4,11)
	check(b.s.t.size()==2,"second radar")
	b.s.cooldowns.clear()
	b.place(c+Vector2i.LEFT*4,11)
	for j in 3:
		var dish=b.s.t[j]
		check(is_equal_approx(dish.radar_offset,TAU*j/3),"three distinct initial headings")
		for time in [0.0,1.35,8.0,93.25]:
			check(is_equal_approx(W.bearing(dish,time),fposmod(time*TAU/4+TAU*j/3,TAU)),"equal radar speed")
	var saved=save_copy(b)
	check(saved.s.t==b.s.t,"restore offsets")
	b.change(b.s.t[1],"sell")
	b.s.cooldowns.clear()
	b.place(c+Vector2i.RIGHT*4,11)
	check(is_equal_approx(b.s.t[1].radar_offset,2*TAU/3) and is_equal_approx(b.s.t[2].radar_offset,TAU/3),"replace without realignment")
	var legacy=b.s.duplicate(true)
	for dish in legacy.t: dish.erase("radar_offset")
	for aircraft in legacy.e: aircraft.erase("contacts")
	legacy.erase("bombs")
	b.restore(legacy)
	check(b.s.bombs.is_empty() and b.s.t.size()==3 and b.s.t[2].radar_offset!=b.s.t[0].radar_offset,"legacy dishes")

func raid(entry):
	var b=scene(14)
	for c in [Vector2i(7,1),Vector2i(4,6),Vector2i(7,6),Vector2i(10,6)]:
		b.s.cooldowns.clear()
		b.place(c,D.MINT)
	b.s.t[2].cover=80
	b.spawn(D.RAIDER,entry,0,0)
	var e=b.s.e[0]
	check(e.hidden and e.payload.size()==3 and e.p.y==b.s.t[2].p.y,"dense row")
	advance(b,30)
	check(e.warning>0 and e.hidden and b.s.bombs.is_empty(),"warning first")
	advance(b,22)
	check(not e.hidden and b.velocity(e).x*entry<0,"lateral motion")
	var copy=save_copy(b)
	copy.s.e[0].hp=0
	advance(copy,130)
	check(copy.s.kills==1 and copy.s.t.all(func(t):return t.hp==100),"intercept cancels payload")
	copy=save_copy(b)
	copy.s.e[0].jam=10.0
	advance(copy,140)
	check(copy.s.t.all(func(t):return t.hp==100),"jam blocks drops")
	copy=save_copy(b)
	copy.specialist({"type":44},copy.s.e[0],10,3,Vector3.ZERO,Vector3.ONE)
	check(copy.s.e[0].payload.is_empty(),"interceptor disarms")
	for i in 160:
		b.tick(.05)
		if b.s.bombs.size()>0: break
	check(b.s.bombs.size()==1,"falling bomb")
	copy=save_copy(b)
	copy.s.queue.clear()
	copy.s.wave=1
	copy.s.e[0].hp=0
	copy.tick(.05)
	check(copy.s.cleared==0 and copy.s.outcome==0,"wait for released bomb")
	advance(copy,20)
	check(copy.s.cleared==1 and copy.s.outcome==3 and copy.s.t.filter(func(t):return t.hp==45).size()==1,"released bomb lands after kill")
	b=save_copy(b)
	advance(b,152)
	check(b.s.hp==100 and b.s.e.is_empty() and b.s.pending[0]==0 and b.s.kills==0,"safe egress")
	check(b.s.t[0].hp==100 and b.s.t[1].hp==45 and b.s.t[2].hp==100 and b.s.t[2].cover==25 and b.s.t[3].hp==45,"damage and cover")

func _initialize():
	arcane()
	radar()
	raid(-1.0)
	raid(1.0)
	var b=scene()
	b.spawn(D.RAIDER,1,0,0)
	advance(b,240)
	check(b.s.e.is_empty() and b.s.hp==100,"empty field")
	print("Airspace failures ",failures)
	quit(failures)

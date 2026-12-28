extends SceneTree
const D=preload("res://scripts/data.gd")
const B=preload("res://scripts/battle.gd")
var failures=0

func check(ok,msg):
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func advance(b,seconds:float):
	for i in roundi(seconds/B.STEP): b.tick(B.STEP)

func _initialize():
	var b=B.new()
	b.setup(1,[0,D.MINT,1],[0,1,2],[0,0,0,0],false)
	var p=Vector2i(3,4)
	var q=Vector2i(7,3)
	check(not b.place(b.blocked[0],D.MINT) and b.cooldown(D.MINT)==0,"Obstacle starts cooldown")
	check(b.place(p,D.MINT) and b.s.money==100,"Purchase")
	check(not b.place(q,D.MINT) and b.s.money==100,"Same card must wait")
	check(b.place(q,0) and b.s.money==50,"Separate tower")
	check(not b.place(Vector2i(4,3),1) and b.cooldown(1)==0,"Unaffordable")
	advance(b,1.5)
	check(b.cooldown(0)==0 and is_equal_approx(b.cooldown(D.MINT),10.5),"Individual clocks")
	advance(b,3.5)
	var copy=B.new()
	copy.restore(bytes_to_var(var_to_bytes(b.s)))
	check(copy.s==b.s,"In-progress save")
	advance(copy,4.95)
	check(copy.s.money==50 and copy.s.shots.is_empty(),"Mint paid early or fired")
	advance(copy,.05)
	check(copy.s.money==58 and is_equal_approx(copy.cooldown(D.MINT),2.0),"First payout")
	advance(copy,2)
	check(copy.cooldown(D.MINT)==0,"Cooldown elapsed")
	copy.s.queue=copy.s.queue.filter(func(order): return order[3]>0) # Isolate passive income through second 43.
	var t=copy.s.t[0]
	t.hp=0
	advance(copy,10)
	check(copy.s.money==58 and is_equal_approx(t.cd,.2),"Destroyed mint")
	t.hp=100
	t.disabled=1.01
	advance(copy,1)
	check(is_equal_approx(t.cd,.2),"Disabled mint")
	advance(copy,8)
	check(copy.s.money==66,"Resumed mint")
	copy.s.money=400
	for op in ["upgrade","fast","heavy","invest","arbitrary"]:
		check(not copy.change(t,op),"Refuse battle upgrade "+op)
	check(t.tier==1 and t.branch==0 and copy.s.money==400,"Battle upgrade mutation")
	copy.change(t,"sell")
	var old_money=copy.s.money
	advance(copy,6)
	check(copy.s.money==old_money,"Sold mint")
	var old=b.s.duplicate(true)
	old.cooldowns.clear()
	old.erase("cooldowns")
	copy.restore(old)
	check(copy.cooldown(0)==0 and copy.cooldown(D.MINT)==0,"Backward compatibility")
	for k in D.ORDER:
		if k in D.TOOLS: continue
		var test=B.new()
		test.setup(49,[k],[],[0,0,0,0],false)
		test.s.money=10000
		var cell=Vector2i(6,2)
		while not test.free_cell(cell,k): cell.x+=1
		check(test.place(cell,k) and test.cooldown(k)==D.BUILD_CD[k],"Card %d cooldown" % k)
		test.change(test.s.t[0],"sell")
		check(not test.place(cell,k),"Sell bypass")
		advance(test,D.BUILD_CD[k])
		check(test.place(cell,k),"Card %d cooldown recovery" % k)
	print("Card and economy failures ",failures)
	quit(failures)

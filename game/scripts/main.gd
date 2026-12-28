extends Node
const D=preload("res://scripts/data.gd")
const W=preload("res://scripts/workshop.gd")
const Battle=preload("res://scripts/battle.gd")
const World=preload("res://scripts/world.gd")
const Sound=preload("res://scripts/audio.gd")
const UI=preload("res://scripts/ui.gd")
const SIZES=[Vector2i(1152,648),Vector2i(1280,720),Vector2i(1440,810),Vector2i(1600,900),Vector2i(1920,1080)]
var world=World.new()
var sound=Sound.new()
var ui=UI.new()
var sim=Battle.new()
var test=false
var storage="user://"
var page="home"
var previous="home"
var slot=0
var cfg={"slot":0,"vol":[.68,.8,.52],"quality":1,"full":false,"res":1}
var profile:Dictionary
var level=0
var chapter=0
var book=0
var enemy=false
var army=[]
var missing=[]
var preview_map={}
var collection_page=0
var skills=[]
var endless=false
var speed=1
var pick=-1
var ability=-1
var selected=null
var notice=""
var ttl=0.0
var fade=0.0
var intro=0.0
var cinematic=0.0
var boss_name=""
var accumulator=0.0
var auto_timer=0.0
var effects=[]
var earned=0
var alloy_earned=0
var workshop_from="home"
var focus_tower=0
var refund_pending=false
var lost=false
var elapsed=0.0
var cached_hit=""
var drag=false
var moved=false
var mouse=Vector2.ZERO
var win_delay=0.0

func _ready():
	sound.quiet=test
	add_child(world)
	add_child(sound)
	var layer=CanvasLayer.new()
	add_child(layer)
	ui.app=self
	layer.add_child(ui)
	cfg.merge(read_data("settings"),true)
	load_slot(cfg.slot)
	apply_config()
	sound.music("title")
	get_tree().auto_accept_quit=false

func read_data(key:String) -> Dictionary:
	if test and storage=="user://": return {}
	for suffix in ["",".bak"]:
		var path=storage+key+".sav"+suffix
		if FileAccess.file_exists(path):
			var file=FileAccess.open(path,FileAccess.READ)
			if file and file.get_length()>=8:
				var data=file.get_var(false)
				if data is Dictionary: return data
	return {}

func write_data(key:String,d:Dictionary):
	if test and storage=="user://": return
	var path=storage+key+".sav"
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		toast("无法写入存档")
		return
	file.store_var(d)
	file.close()
	var dir=DirAccess.open(storage)
	if dir.file_exists(key+".sav"):
		dir.rename(key+".sav",key+".sav.bak")
	if dir.rename(key+".sav.tmp",key+".sav")!=OK: toast("保存失败，请检查磁盘空间")

func load_slot(n:int):
	slot=n
	cfg.slot=n
	profile=D.default_profile()
	profile.merge(D.migrate(read_data("profile"+str(slot))),true)
	while profile.stars.size()<=D.LAST: profile.stars.append(0)
	chapter=D.chapter(profile.unlocked)

func save():
	write_data("settings",cfg)
	write_data("profile"+str(slot),profile)

func apply_config():
	sound.volumes=cfg.vol
	world.detail(cfg.quality)
	if test: return
	if cfg.full:
		get_window().mode=Window.MODE_FULLSCREEN
	else:
		get_window().mode=Window.MODE_WINDOWED
		var desktop=DisplayServer.screen_get_usable_rect()
		var dims=SIZES[cfg.res]
		if dims.y+48>desktop.size.y or dims.x>desktop.size.x:
			dims=Vector2i(mini(dims.x,int((desktop.size.y-52)*16/9.0)),mini(dims.y,desktop.size.y-52))
			dims.x=mini(dims.x,desktop.size.x)
		get_window().size=dims
		get_window().position=desktop.position+(desktop.size-dims)/2

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		quit_game()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and page=="battle" and not test:
		open_pause()

func quit_game():
	save_progress()
	set_process(false)
	set_process_input(false)
	sound.silence()
	await get_tree().create_timer(.19).timeout
	get_tree().quit()

func save_progress():
	if page in ["battle","pause"] or (page=="settings" and previous=="pause"):
		if not sim.s.is_empty() and sim.s.outcome==0:
			profile.battle=sim.s.duplicate(true)
	save()

func toast(msg:String):
	notice=msg
	ttl=2.25

func go(dest:String):
	page=dest
	fade=.28
	ui.hits.clear()
	cached_hit=""
	ttl=0
	match dest:
		"home":
			if world.view!="city": world.city()
			sound.music("title")
		"map":
			world.map_view(chapter)
			sound.music("title")
		"book": world.exhibit(book,enemy)
		"workshop": show_plan(focus_tower)

func show_plan(k:int):
	refund_pending=false
	focus_tower=k if W.can_edit(profile,k) else 0
	var plan=W.at(profile.blueprints,focus_tower)
	world.workshop(focus_tower,plan.tier,plan.branch)

func edit_plan(operation:String,n:int):
	if page!="workshop": return
	var k=focus_tower
	match operation:
		"focus":
			if W.can_edit(profile,n): show_plan(n)
			return
		"invest":
			if not W.improve(profile,k):
				toast("已达最高等级" if W.at(profile.blueprints,k).tier==W.MAX_TIER else "合金不足，完成战斗可获得合金")
				return
		"specialize":
			if not W.specialize(profile,k,n): return
		"refund":
			if not refund_pending:
				refund_pending=true
				return
			if not W.refund(profile,k): return
		"keep":
			refund_pending=false
			return
		_: return
	show_plan(k)
	sound.play("upgrade")
	save()

func required_cards(n:int) -> Array:
	var result=[]
	if D.unlock_level(D.MINT)<=maxi(profile.unlocked,n): result.append(D.MINT)
	if D.detector_needed(n,endless): result.append(11)
	if D.ravine(n,endless): result.append(D.RAFT)
	return result

func card_available(k:int) -> bool:
	return (endless and k==D.RAFT) or D.unlock_level(k)<=maxi(profile.unlocked,level)

func brief(n:int,inf:=false):
	level=n
	endless=inf
	chapter=D.chapter(n)
	army=profile.towers.filter(func(t):return t in D.ORDER and card_available(t))
	if army.is_empty():
		for j in D.ORDER:
			if D.unlock_level(j)<=n and army.size()<8 and (j!=D.RAFT or D.ravine(n,endless)): army.append(j)
	var recommended=[] if endless else D.new_towers(n)
	for k in required_cards(n):
		if k not in recommended: recommended.append(k)
	for tower in recommended:
		if tower in army: continue
		if army.size()>=D.DECK_SIZE:
			for i in range(army.size()-1,-1,-1):
				if army[i] not in recommended and army[i]!=0:
					army.remove_at(i)
					break
		army.append(tower)
	if n==1 and D.MINT in army:
		army.erase(D.MINT)
		army.insert(mini(1,army.size()),D.MINT)
	preview_map={"size":D.size_at(n),"rocks":D.blocks(n,endless),"thickets":D.thickets(n,endless),
		"gaps":D.gaps(n,endless),"vents":D.vents(n,endless),"fog":D.foggy(n,endless)}
	skills=profile.skills.duplicate()
	go("brief")

func start(resume:=false):
	if resume:
		sim.restore(profile.battle.duplicate(true))
		level=sim.level
		endless=sim.s.endless
		army=sim.s.army.duplicate()
		skills=sim.s.skills.duplicate()
		chapter=D.chapter(level)
	else:
		profile.towers=army.duplicate()
		profile.skills=skills.duplicate()
		sim.setup(level,army,skills,profile.tech,endless,profile.blueprints)
	speed=1
	pick=-1
	selected=null
	ability=-1
	drag=false
	cinematic=0
	effects.clear()
	accumulator=0
	auto_timer=0
	win_delay=0
	sim.fx.clear()
	world.field(sim)
	go("battle")
	intro=0.0 if resume else (1.7 if level in profile.seen else 4.3)
	if level not in profile.seen: profile.seen.append(level)
	sound.music("snow"+str(chapter))
	world.move_cam(0,minf(1,intro/4.3))
	world.sync(sim,mouse,-1,false)
	save_progress()

func achievement(idx:int):
	if idx not in profile.ach: profile.ach.append(idx)

func finish():
	var s=sim.s
	if s.outcome==0 or s.get("settled",false): return
	s.settled=true
	alloy_earned=D.alloy_reward(s.outcome,profile.stars[level],s.cleared,endless)
	profile.alloy+=alloy_earned
	lost=s.outcome<0
	profile.battle={}
	profile.frozen+=s.frozen
	earned=0
	if profile.frozen>=1000: achievement(2)
	if s.rifles>=20: achievement(3)
	if endless:
		profile.best.append(s.cleared)
		profile.best.sort()
		profile.best.reverse()
		if profile.best.size()>10: profile.best.resize(10)
		if s.cleared>=100: achievement(5)
	elif not lost:
		achievement(0)
		if s.damage==0: achievement(1)
		if level==D.LAST: achievement(4)
		earned=maxi(0,s.outcome-profile.stars[level])
		profile.gems+=earned
		profile.stars[level]=maxi(s.outcome,profile.stars[level])
		profile.unlocked=maxi(profile.unlocked,mini(level+1,D.LAST))
	save()
	go("result")
	sound.music("loss" if lost else "victory")

func cancel():
	pick=-1
	ability=-1
	selected=null

func open_pause():
	if sim.s.outcome!=0: return
	cancel()
	go("pause")
	save_progress()

func back():
	match page:
		"battle":
			if intro>0 or cinematic>0: intro=0; cinematic=0
			elif pick!=-1 or ability!=-1 or selected!=null: cancel()
			else: open_pause()
		"pause": go("battle")
		"settings": save(); go(previous)
		"workshop":
			if refund_pending:
				refund_pending=false
				return
			if workshop_from=="brief": world.map_view(chapter)
			elif workshop_from=="result": world.city()
			go(workshop_from)
		"brief": go("home" if endless else "map")
		"confirm","loadout_warning","map_detail": go("brief")
		"result": go("home" if endless else "map")
		"home": go("exit")
		_: go("home")

func terrain_ok():
	return mouse.y>83 and mouse.y<699 and ui.hit(mouse)==""

func tool_cell(k:int) -> Vector2i:
	var cell=world.cell(mouse)
	if k==D.COVER and sim.at_cell(cell)==null:
		var nearest=30.0/world.zoom
		for tower in sim.s.t:
			var dist=world.xy(tower.p,.68).distance_to(mouse)
			if dist<nearest:
				cell=tower.cell
				nearest=dist
	return cell

func interact():
	if intro>0 or cinematic>0:
		intro=0
		cinematic=0
		return
	if not terrain_ok() or sim.s.outcome!=0: return
	var cell=world.cell(mouse)
	if (cell in sim.s.thickets and ability<0 and pick!=D.BOMB):
		toast("林巢藏有敌机，使用震爆弹可摧毁并腾出空地")
		return
	if ability!=-1:
		cast(world.ground(mouse))
	elif pick in D.TOOLS:
		cell=tool_cell(pick)
		var name_of_card=D.T[pick]
		if sim.cooldown(pick)>0: toast("%s 冷却中，剩余 %.1f 秒" % [name_of_card,sim.cooldown(pick)])
		elif not sim.can_afford(D.COST[pick]): toast("金币不足")
		elif sim.place(cell,pick):
			events()
			if not Input.is_key_pressed(KEY_SHIFT): cancel()
		elif pick==D.RAFT: toast("浮台只能铺在未填补的蓝色裂谷格")
		elif pick==D.COVER: toast("请选择未装能量罩、仍在运作的塔")
		else: toast("请选择战场内的格子")
	elif pick!=-1:
		if sim.cooldown(pick)>0:
			toast("%s 冷却中，剩余 %.1f 秒" % [D.T[pick],sim.cooldown(pick)])
		elif sim.place(cell,pick):
			sound.play("build")
			effects.append(["ring",sim.pos(cell,pick),Color("9ae7ff"),.5,.5])
			if not Input.is_key_pressed(KEY_SHIFT): pick=-1
		elif not sim.can_afford(D.COST[pick]): toast("金币不足")
		elif sim.gaps.any(func(c): return c not in sim.s.rafts and Rect2i(cell,Vector2i.ONE*D.footprint(pick)).has_point(c)):
			toast("先用浮台铺满塔底覆盖的裂谷格")
		else: toast("请选择空闲的建造格")
	else:
		selected=sim.at_cell(cell)
		if selected==null:
			for tower in sim.s.t:
				var middle=world.xy(tower.p,.54)
				if middle.distance_to(mouse)<30.0/world.zoom: selected=tower
		if selected!=null: sound.play("pick")
		else: toast("点击下方防御塔，再选择建造格")

func cast(point:Vector2):
	if sim.skill(ability,point):
		sound.play(["blizzard","barrage","barrier","timewarp","repair"][ability])
		cancel()
	else: toast("能量不足")

func action(id:String):
	var parts=id.split("/")
	var key=parts[0]
	var n=int(parts[1]) if parts.size()>1 else 0
	if key=="block": return
	sound.play("tap")
	match key:
		"back": back()
		"home": save_progress(); go("home")
		"exit": go("exit")
		"quit": quit_game()
		"resume": start(true)
		"map": chapter=D.chapter(profile.unlocked); go("map")
		"chapter": chapter=n; go("map")
		"level":
			if n<=profile.unlocked: brief(n)
			else: toast("请先守住 "+D.label(n-1))
		"endless": brief(profile.unlocked,true)
		"workshop":
			if page not in ["home","brief","result"]: return
			workshop_from=page
			if page in ["brief","result"]:
				var fresh=D.new_towers(level)[0]
				focus_tower=fresh if fresh not in D.TOOLS else 0
			go("workshop")
		"focus","invest","specialize","refund","keep": edit_plan(key,n)
		"book":
			book=0
			collection_page=0
			go(key)
		"slots","tech","medals": go(key)
		"settings": previous=page; go("settings")
		"slot": load_slot(n); save(); go("home")
		"map_detail": go("map_detail")
		"confirm":
			missing=required_cards(level).filter(func(k):return k not in army)
			if army.is_empty() or not army.any(func(k):return D.DAMAGE[k]>0 and k!=9):
				toast("至少携带一座可攻击的防御塔")
			elif not missing.is_empty():
				go("loadout_warning")
			elif not profile.battle.is_empty(): go("confirm")
			else: start()
		"anyway":
			if not profile.battle.is_empty(): go("confirm")
			else: start()
		"start": start()
		"bring":
			if n in army: army.erase(n)
			elif army.size()<D.DECK_SIZE and n in D.ORDER and card_available(n): army.append(n)
			else: toast("已选满十二种，点击已选塔可移除")
		"equip":
			if n in skills: skills.erase(n)
			elif skills.size()<3: skills.append(n)
			else: toast("最多携带三种技能")
		"list": enemy=n==1; collection_page=0; book=0; world.exhibit(book,enemy)
		"collection": collection_page=n
		"entry": book=n; world.exhibit(book,enemy)
		"buy":
			if profile.tech[n]<5 and profile.gems>=profile.tech[n]+1:
				profile.gems-=profile.tech[n]+1
				profile.tech[n]+=1
				sound.play("upgrade")
				save()
			else: toast("冰晶不足或已满级")
		"reset":
			for i in 4:
				profile.gems+=int(profile.tech[i]*(profile.tech[i]+1)*.5)
				profile.tech[i]=0
			save()
		"full": cfg.full=not cfg.full; apply_config()
		"res": cfg.res=(cfg.res+1)%SIZES.size(); apply_config()
		"quality": cfg.quality=(cfg.quality+1)%3; apply_config()
		"vol": cfg.vol[n]=clampf(cfg.vol[n]+float(parts[2]),0,1)
		"pause": open_pause()
		"skip": intro=0; cinematic=0
		"speed": speed=speed%3+1
		"center": world.shift=Vector2.ZERO; world.yaw=0; world.zoom=1
		"retry": start()
		"next": brief(level+1)
		"close": cancel()
		"pick":
			if n not in sim.s.army: return
			if sim.cooldown(n)>0 and pick!=n:
				toast("%s 冷却中，剩余 %.1f 秒" % [D.T[n],sim.cooldown(n)])
				return
			var same=pick==n
			cancel()
			if not same: pick=n
		"cast":
			var same=ability==n
			cancel()
			if same: return
			if not sim.can_cast(n): toast("能量不足"); return
			ability=n
			if n>=2: cast(Vector2.ZERO)
		"repair","sell","priority":
			if selected!=null and sim.change(selected,key):
				if key=="sell": cancel()
				elif key=="repair": sound.play("repair")
			else: toast("金币不足")

func _input(e):
	if not is_node_ready(): return
	if page=="battle" and win_delay>0:
		if (e is InputEventMouseButton or e is InputEventKey) and e.pressed: win_delay=6.0
		return
	if e is InputEventMouse:
		mouse=e.position
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
			drag=e.pressed
			if drag: moved=false
			elif not moved and page=="battle": cancel()
		if not e.pressed: return
		if e.button_index==MOUSE_BUTTON_LEFT:
			var id=ui.hit(mouse)
			if id!="": action(id)
			elif page=="battle": interact()
		if page=="battle" and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			world.zoom=clampf(world.zoom+(-.08 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .08),.57,1.35)

	if e is InputEventMouseMotion and drag:
		moved=true
		if page=="battle":
			world.shift=(world.shift-e.relative*.014*world.zoom).limit_length(5.5)
		elif page in ["book","workshop"]: world.angle+=e.relative.x*.01
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE: back(); return
		if e.keycode==KEY_F11: action("full")
		if page=="battle":
			match e.keycode:
				KEY_SPACE:
					if intro>0 or cinematic>0: action("skip")
					else: open_pause()
				KEY_TAB: action("speed")
				KEY_R: action("center")
			var idx=D.HOTKEYS.find(e.keycode)
			if idx>=0 and idx<sim.s.army.size(): action("pick/"+str(sim.s.army[idx]))
		elif page=="pause" and e.keycode==KEY_SPACE: back()
		elif page=="home" and e.keycode==KEY_ENTER: action("map" if profile.battle.is_empty() else "resume")

func events():
	for e in sim.fx:
		match e[0]:
			"alert": sound.play("alarm"); toast(e[1])
			"boss": sound.play("jet"); cinematic=2.85; boss_name=D.E[e[1]]
			"income","theft":
				sound.play("coin" if e[0]=="income" else "alarm")
				effects.append([e[0],e[1],e[2],1.35,1.35])
			"sound": sound.play(e[1])
			"fire": sound.play("ice" if e[1] in [3,8,10,12,20] else "shot")
			"reward": toast("第 %d 波守卫成功     +%d 金币" % [sim.s.cleared,e[1]]); sound.play("pick")
			"wall": sound.play("crack"); effects.append(["hurt",.38,.38])
			"kill":
				sound.play("boom")
				world.crash(e[2],e[1],e[3])
				effects.append(["burst",e[1],e[3],.74,.74])
			"arc","strike":
				effects.append(["trace",e[1],e[2],Color("ff6134") if e[0]=="strike" else Color(D.TINT[e[3]]),e[4] if e.size()>4 else null,.22,.22])
	sim.fx.clear()

func _process(dt):
	dt=minf(.1,dt)
	elapsed+=dt
	ttl-=dt
	fade=maxf(0,fade-dt)
	var danger=0.0

	var hovered=ui.hit(mouse)
	if hovered!=cached_hit:
		if hovered not in ["","block"] and page!="battle": sound.play("pick")
		cached_hit=hovered
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hovered not in ["","block"] else Input.CURSOR_ARROW)
	var cut=0.0
	if page=="battle":
		var s=sim.s
		world.yaw=clampf(world.yaw+(int(Input.is_key_pressed(KEY_Q))-int(Input.is_key_pressed(KEY_E)))*dt*.6,-.41,.41)
		if intro>0:
			intro=maxf(0,intro-dt)
			cut=smoothstep(0,4.3,intro)

		elif cinematic>0:
			cinematic=maxf(0,cinematic-dt)
			cut=sin(cinematic/2.85*PI)*.92
		elif s.outcome==0:
			accumulator+=dt*speed
			while accumulator>=Battle.STEP:
				accumulator-=Battle.STEP
				sim.tick(Battle.STEP)
				events()
				if cinematic>0 or s.outcome!=0: break
			auto_timer+=dt

			if auto_timer>15:
				auto_timer=0
				save_progress()
		else:
			win_delay+=dt
			if win_delay>1.15 and level==D.LAST and s.outcome>0 and not endless:
				if world.view=="field":
					world.city()
					sound.music("victory")
				world.sun.light_color=Color("80b5fc").lerp(Color("ffddae"),clampf((win_delay-1.15)*.32,0,1))
				if win_delay>=6: finish()
			elif win_delay>1.15: finish()
		for i in range(effects.size()-1,-1,-1):
			effects[i][-2]-=dt
			if effects[i][-2]<=0: effects.remove_at(i)
		danger=clampf(s.e.size()*.12+.3*int(s.time>=240),0,1)
		if page=="battle" and world.view=="field": sound.music("boss" if sim.boss_present else "snow"+str(chapter))
	world.move_cam(dt,cut)
	if page=="battle" and world.view=="field":
		if cinematic>0: world.boss_camera(sim.s,cinematic)
		world.falling(dt)
		world.sync(sim,mouse,pick,terrain_ok(),clampf(accumulator/Battle.STEP,0,1))
	sound.adjust(dt,danger)
	ui.queue_redraw()

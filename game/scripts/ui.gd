extends Control
const W=preload("res://scripts/workshop.gd")
const D=preload("res://scripts/data.gd")
const ATLAS=preload("res://art/units.png")
const CREST=preload("res://art/crest.svg")
const GOLD=Color("ffd593")
const LIGHT=Color("e5f6ff")
const MUTED=Color("97b9d6")
const AQUA=Color("7ceaf5")
const RED=Color("ff9379")
const LINE=Color("477493")
const PANEL=Color("081c32ed")
const INK=Color("071629")
var app
var font=SystemFont.new()
var bold=SystemFont.new()
var serif=SystemFont.new()
var hits=[]
var m:Vector2
var clock=0.0
var pf
var a
var info=""
var glow:GradientTexture2D


func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans SC"])
	bold.font_names=font.font_names
	bold.font_weight=700
	serif.font_names=PackedStringArray(["Georgia","Times New Roman","SimSun"])
	serif.font_weight=700
	glow=GradientTexture2D.new()
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(.5,0)
	glow.width=192
	glow.height=192
	glow.gradient=Gradient.new()
	glow.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.25),Color(1,1,1,0)])
	glow.gradient.offsets=PackedFloat32Array([0,.32,1])

func hit(p:Vector2):
	for j in range(hits.size()-1,-1,-1):
		if hits[j][0].has_point(p): return hits[j][1]
	return ""

func txt(t,x,y,sz:=20,col:=LIGHT,align:=0,style:=0):
	var f=[font,bold,serif][style]
	var string=str(t)
	var w=f.get_string_size(string,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var p=Vector2(roundf(x-w*align*.5),roundf(y+(f.get_ascent(sz)-f.get_descent(sz))*.5))
	draw_string(f,p+Vector2(0,2),string,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(0,0,0,.34))
	draw_string(f,p,string,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func line(x,y,x2,y2,c:=LINE,w:=1.0):
	draw_line(Vector2(x,y),Vector2(x2,y2),c,w,true)

func grad(x,y,w,h,c,d,vertical:=false):
	var pts=PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)])
	draw_polygon(pts,PackedColorArray([c,c if vertical else d,d,d if vertical else c]))

func light(p:Vector2,r:float,c:Color):
	draw_texture_rect(glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,c)

func diamond(x,y,r,c):
	draw_colored_polygon(PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y)]),c)

func frame(x,y,w,h,bg:=PANEL,c:=LINE,d:=8):
	var ps=PackedVector2Array([Vector2(x+d,y),Vector2(x+w,y),Vector2(x+w,y+h-d),Vector2(x+w-d,y+h),Vector2(x,y+h),Vector2(x,y+d),Vector2(x+d,y)])
	draw_colored_polygon(ps,bg)
	draw_polyline(ps,c,1.25,true)
	line(x+d,y,x+minf(40,w*.32),y,Color(c.lightened(.34),.9),2)
	line(x+w-d,y+h,x+w-minf(40,w*.32),y+h,Color(c.lightened(.34),.9),2)

func on(x,y,w,h,id):
	var r=Rect2(x,y,w,h)
	hits.append([r,id])
	return r.has_point(m)

func button(id,label,x,y,w,h,mode:=0,sz:=19):
	var over=on(x,y,w,h,id)
	var fill=[Color("0c2841ed"),Color("204962fa"),Color("243651f8"),Color("401e32ef")][mode]
	var edge=[LINE,GOLD,AQUA,RED][mode]
	var c=[LIGHT,GOLD,AQUA,RED][mode]
	frame(x,y,w,h,fill.lightened(.13) if over else fill,edge.lightened(.33) if over else edge)
	if mode==1 or over:
		grad(x+1,y+3,w-2,h-8,Color(edge,.15),Color(edge,0))
		diamond(x+14,y+h*.5,3.5,edge)
		diamond(x+w-14,y+h*.5,3.5,edge)
	txt(label,x+w*.5,y+h*.5,sz,Color.WHITE if over else c,1,1 if mode else 0)
	return over

func badge(k,x,y,side,enemy:=false):
	var j=k+(51 if enemy else 0)
	draw_texture_rect_region(ATLAS,Rect2(x-side*.5,y-side*.5,side,side),Rect2((j%10)*192,floori(j/10.0)*192,192,192))

func divider(cx,y,w):
	line(cx-w/2,y,cx-10,y,Color(GOLD,.55))
	line(cx+10,y,cx+w/2,y,Color(GOLD,.55))
	diamond(cx,y,5,GOLD)

func snow():
	var n=[42,125,210][a.cfg.quality]
	var wind=1.0
	if a.world.backdrop==1: wind=3.4
	for j in n:
		var z=.42+fmod(1.618*j,1.04)
		var x=fposmod(121.634*j+clock*11*z*wind+14*sin(j+clock*.3),1450)-5
		var y=fposmod(83.17*j+clock*39*z,816)-3
		var c=Color("ffb269") if a.world.backdrop==3 else Color.WHITE
		draw_circle(Vector2(x,y),z*1.43,Color(c,.41+sin(j+clock)*.23),true,-1,true)
		if j%11==0: light(Vector2(x,y),6,Color(c,.38))

func _draw():
	if app==null or not app.is_node_ready(): return
	a=app
	hits.clear()
	pf=a.profile
	m=a.mouse
	clock=a.elapsed
	info=""
	snow()
	match a.page:
		"home": home()
		"map": campaign()
		"brief": brief()
		"map_detail": map_detail()
		"battle": battle()
		"book": book()
		"tech": tech()
		"workshop": workshop()
		"slots","medals","settings": utility()
		"pause","exit","confirm","result","loadout_warning": modal()
	if info!="" and a.ttl<=0:
		var w=maxf(240,font.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+42)
		var x=clampf(m.x-w/2,20,1420-w)
		var y=clampf(m.y-69,90,638)
		frame(x,y,w,43,INK,AQUA)
		txt(info,x+w*.5,y+21,17,LIGHT,1)
	if a.ttl>0:
		frame(477,100,486,47,Color("0b2136f9"),GOLD)
		txt(a.notice,720,123,19,GOLD,1,1)
	if a.fade>0: rect(0,0,1440,810,Color(INK,a.fade*3.15))

func home():
	for pole in a.world.banners:
		var p=a.world.camera.unproject_position(pole)
		for i in 32:
			var dy=sin(i*.19-clock*3)*i*.117
			line(p.x+i,p.y+dy,p.x+i,p.y+dy+16-maxf(0,i-21)*.68,Color("ce4556") if i<27 else GOLD,1.8)
	grad(0,0,840,810,Color("041329fc"),Color("06173000"))
	grad(0,0,710,810,Color("06142cd9"),Color("07193500"))
	grad(0,607,1440,203,Color("05142700"),Color("061428ef"),true)
	var core=a.world.camera.unproject_position(Vector3(4.5,12.8,-1))
	light(core,91+sin(clock*1.5)*10,Color("4af6ffb5"))
	light(core,39,Color("cfffffbb"))
	for j in 9:
		var x=core.x+cos(clock*.4+j)*35
		var y=core.y+sin(j*.7+clock*.53)*28
		diamond(x,y,1.8,AQUA)
	draw_texture_rect(CREST,Rect2(85,77,59,59),false)
	txt("I C E    D E F E N D E R",162,109,18,GOLD,0,2)
	line(426,108,512,108,Color(GOLD,.67))
	diamond(513,108,4,GOLD)
	txt("冰城守卫者",80,196,69,LIGHT,0,1)
	txt("III",451,195,75,GOLD,0,2)
	divider(307,260,435)
	var ongoing=not pf.battle.is_empty()
	var top=311
	var first="继续守城     "+D.label(pf.battle.n) if ongoing else "战 役 模 式"
	button("resume" if ongoing else "map",first,88,top,410,66,1,25)
	var labels=["战役地图","无尽模式","科技研究","战争图鉴","守卫成就","游戏设置"] if ongoing else ["无尽模式","科技研究","战争图鉴","守卫成就","游戏设置","退出游戏"]
	var ids=["map","endless","tech","book","medals","settings"] if ongoing else ["endless","tech","book","medals","settings","exit"]
	button("workshop","防御塔工坊",88,392,410,55,2,20)
	for i in 6:
		button(ids[i],labels[i],88+i%2*211,460+floori(i/2.0)*59,199,48,0,19)
	if ongoing: button("exit","退出游戏",88,638,410,41,0,17)
	alloy_icon(1077,732)
	txt("合金  %d" % pf.alloy,1100,732,18,GOLD,0,1)
	line(89,695,500,695,Color(LINE,.77))
	if on(88,708,415,50,"slots"): rect(88,708,415,50,Color(AQUA,.09))
	diamond(99,732,6,AQUA)
	txt("档案 0%d     /     %s" % [a.slot+1,D.CHAPTERS[D.chapter(pf.unlocked)]],119,732,18,LIGHT)
	txt("切换  ›",495,732,17,GOLD,2)
	txt("冰晶  %d" % pf.gems,1350,732,18,AQUA,2,1)

func header(title,sub):
	grad(0,0,1440,178,Color("051429ef"),Color("071a3100"),true)
	button("back","‹  返回",46,35,122,47)
	txt(title,195,56,31,LIGHT,0,1)
	txt(sub,196,96,17,MUTED)
	txt("冰晶    %d   ◆" % pf.gems,1375,57,21,AQUA,2,1)

func campaign():
	grad(0,0,1440,260,Color("041632eb"),Color("081b3400"),true)
	header("战役地图","每章十道防线    /    第十关迎战首领")
	for i in 5:
		button("chapter/"+str(i),D.ROMAN[i]+"   "+D.CHAPTERS[i],64+i*264,138,248,50,1 if i==a.chapter else 0)
	var last=null
	for marker in a.world.places:
		var p=a.world.camera.unproject_position(marker)
		if last!=null: draw_dashed_line(last,p,Color(GOLD,.78),2.4,10)
		last=p
	var focus=-1
	for i in 10:
		var n=a.chapter*10+i
		var p=a.world.camera.unproject_position(a.world.places[i])
		var locked=n>pf.unlocked
		if locked: light(p,110,Color("1c3956e8"))
		else:
			grad(p.x-18,p.y-72,36,72,Color(GOLD,0),Color(GOLD,.37),true)
			light(p,88,Color(GOLD,.5))
		var y=p.y+27
		if on(p.x-82,p.y-67,164,170,"level/"+str(n)): focus=n
		button("level/"+str(n),D.label(n)+("  首领" if i==9 else ""),p.x-73,y,146,42,0 if locked else 1,18)
		frame(p.x-71,y+45,142,29,Color("091f34ed"),Color(LINE,.24),3)
		txt("尚未解锁" if locked else ("★".repeat(pf.stars[n])+"☆".repeat(3-pf.stars[n])),p.x,y+60,16,MUTED if locked else GOLD,1)
		if D.terrain(n)!="":
			frame(p.x-76,p.y-74,152,28,INK,LINE,4)
			txt(D.terrain(n),p.x,p.y-60,12 if D.terrain(n).length()>10 else 14,AQUA,1)
	grad(0,655,1440,155,Color("071c3100"),Color("04142afd"),true)
	var dim=D.size_at(a.chapter*10)
	txt(D.CHAPTERS[a.chapter],68,711,32,LIGHT,0,1)
	txt(D.INTRO[a.chapter] if focus<0 else D.label(focus)+"    /    "+D.E[D.ENCOUNTER[focus]]+"    ·    "+D.THREAT[D.ENCOUNTER[focus]],70,761,19,MUTED)
	txt("战场  %d × %d     /     %d 格" % [dim.x,dim.y,dim.x*dim.y],1364,746,21,AQUA,2,1)

func has_raid():
	return a.endless or a.level in D.RAIDS

func terrain_preview(cx,cy,maximum:float,enlarged:bool):
	var map=a.preview_map
	var dim=map.size
	var cell=floorf(maximum/dim.y)
	var w=dim.x*cell
	var h=dim.y*cell
	var x0=cx-w*.5
	var y0=cy-h*.5
	frame(x0-6,y0-6,w+12,h+12,Color("051529"),LINE,4)
	for y in dim.y:
		for x in dim.x:
			var pos=Vector2i(x,y)
			var sx=x0+x*cell
			var sy=y0+y*cell
			var c=Color("467999").lightened(.035*((x+y)%2))
			if pos in map.gaps: c=Color("0abbd7")
			elif pos in map.rocks: c=Color("172e50")
			elif pos in map.vents: c=Color("eb803a")
			rect(sx,sy,cell-1,cell-1,c)
			if pos in map.rocks: diamond(sx+cell*.5,sy+cell*.5,cell*.31,Color("77add3"))
			elif pos in map.vents: diamond(sx+cell*.5,sy+cell*.5,cell*.22,GOLD)
			elif pos in map.gaps: line(sx+cell*.21,sy+cell*.5,sx+cell*.79,sy+cell*.5,Color("b9feff"),1.3)
	if map.fog:
		grad(x0,y0,w,h*.725,Color("bfb8ff5c"),Color("9987ec44"),true)
		for j in 3:
			var pts=PackedVector2Array()
			for i in 61: pts.append(Vector2(x0+w*i/60,y0+h*(.19+j*.172)+sin(i*.32+j)*cell*.35))
			draw_polyline(pts,Color("e1daff94"),1.8,true)
		draw_dashed_line(Vector2(x0,y0+h*.725),Vector2(x0+w,y0+h*.725),Color("d6d6ff"),1.5,5)
	for cell_pos in map.thickets:
		var x=x0+(cell_pos.x+.5)*cell
		var y=y0+(cell_pos.y+.5)*cell
		var r=cell*.46
		rect(x-r,y-r,2*r,2*r,Color("15504c"))
		for j in 2:
			var center=Vector2(x,y+(.28-j*.48)*r)
			draw_colored_polygon(PackedVector2Array([center+Vector2(-r*.76,r*.28),center+Vector2(0,-r*.63),center+Vector2(r*.76,r*.28)]),Color("7af4ad"))
		diamond(x,y+r*.6,r*.33,Color("ffaf49"))
	for i in [-1,0,1]:
		var x=cx+i*w*.37
		var y=y0-9
		draw_colored_polygon(PackedVector2Array([Vector2(x-6,y-6),Vector2(x+6,y-6),Vector2(x,y+3)]),RED)
	line(x0,y0+h+4,x0+w,y0+h+4,GOLD,4)
	for j in dim.x: rect(x0+cell*j,y0+h+2,cell*.48,5,GOLD)
	if has_raid():
		for side in [-1,1]:
			var x=cx+side*(w*.5+13)
			for j in 2:
				var tip=Vector2(x+j*side*9,cy)
				draw_polyline(PackedVector2Array([tip+Vector2(side*6,-7),tip,tip+Vector2(side*6,7)]),RED,3,true)
		if enlarged:
			frame(987,228,255,294,Color("0d263e"),RED)
			badge(D.RAIDER,1110,309,121,true)
			txt(D.E[D.RAIDER],1110,383,21,RED,1,1)
			txt("优先轰炸密集塔列",1110,425,18,LIGHT,1)
			txt("第 2 波起，每 3 波来袭" if a.endless else "错开部署或加装能量罩",1110,456,17,AQUA,1)
			txt("截击塔可打断投弹" if pf.unlocked>=D.unlock_level(44) else "投弹前击落可保护塔列",1110,488,16,MUTED,1)
		else:
			txt("横向轰炸",1180,155,15,RED,1,1)
	if enlarged:
		txt("敌军来向",cx,y0-40,19,RED,1)
		txt("冰城城墙",cx,y0+h+25,19,GOLD,1)
	var keys=[["冰岩",Color("79afd6")],["陆地",Color("467999")]]
	if map.gaps: keys.append(["裂谷",Color("0abbd7")])
	if map.vents: keys.append(["地热",Color("eb803a")])
	if map.fog: keys.append(["雾区",Color("bfaeff")])
	if map.thickets: keys.append(["林巢",Color("7af4ad")])
	if map.thickets and not has_raid():
		if enlarged:
			frame(987,228,255,294,Color("0d263e"),Color("67e8b3"))
			badge(D.BOMB,1114,302,105)
			txt("林巢    × %d" % map.thickets.size(),1114,373,22,Color("7af4ad"),1,1)
			txt("提前 4 秒预警，原地起飞",1114,418,17,LIGHT,1)
			txt("用震爆弹摧毁机库",1114,452,17,GOLD,1)
			txt("清空后可建造防御塔",1114,483,16,MUTED,1)
		else: txt("林巢 ×%d" % map.thickets.size(),1180,155,15,Color("7af4ad"),1,1)
	var spacing=106 if enlarged else 72
	for j in keys.size():
		var x=cx+(j-(keys.size()-1)*.5)*spacing
		var y=cy+maximum*.5+(65 if enlarged else 24)
		diamond(x-21,y,5.7,keys[j][1])
		txt(keys[j][0],x-9,y,17 if enlarged else 14,LIGHT)

func map_detail():
	rect(0,0,1440,810,Color("031329ee"))
	frame(155,30,1130,750,PANEL,LINE)
	txt("战场预览    /    "+("无尽模式" if a.endless else D.label(a.level))+"   "+D.CHAPTERS[a.chapter],195,76,25,LIGHT,0,1)
	button("back","返回选塔",1090,52,151,48,2)
	var inset=has_raid() or not a.preview_map.thickets.is_empty()
	terrain_preview(606 if inset else 720,388,414 if inset else 458,true)
	var note=D.advice(a.level,a.endless)
	txt(note if note!="" else "在浅蓝色陆地上建塔，避开冰岩",720,733,19,GOLD,1)

func brief():
	rect(0,0,1440,810,Color("03152be6"))
	var dim=a.preview_map.size
	var subtitle="每种卡独立冷却    /    点击选择或移除    /    最多携带十二种"
	header(("无尽模式" if a.endless else D.label(a.level))+"    "+D.CHAPTERS[a.chapter],subtitle)
	button("workshop","防御塔工坊",787,35,197,46,2,18)
	frame(48,125,829,538)
	txt("出战阵容",72,155,23,LIGHT,0,1)
	txt("已选   %d / 12" % a.army.size(),848,155,19,GOLD,2,1)
	var fresh=[] if a.endless else D.new_towers(a.level)
	var needed=a.required_cards(a.level)
	if a.preview_map.thickets: needed.append(D.BOMB)
	for slot in D.ORDER.size():
		var k=D.ORDER[slot]
		var x=66+(slot%9)*88
		var y=184+floori(slot/9.0)*78
		var available=a.card_available(k)
		var chosen=k in a.army
		var over=on(x,y,83,73,"bring/"+str(k)) if available else false
		frame(x,y,83,73,Color("184466") if chosen else Color("0b2037"),GOLD if chosen else (AQUA if over else Color("214361")),5)
		if available:
			badge(k,x+42,y+26,50)
			level_marks(x+68,y+38,k,pf.blueprints)
			txt(D.T[k],x+42,y+58,14,LIGHT,1)
			if chosen:
				draw_circle(Vector2(x+12,y+13),9,Color("0a223d"))
				txt(a.army.find(k)+1,x+12,y+13,12,GOLD,1,1)
			if k in fresh: diamond(x+72,y+12,4.8,Color("ff9352"))
			elif k in needed: diamond(x+72,y+12,4.8,AQUA)
			if over: info=card_description(k,pf.blueprints)+"    ·    %d 金币    ·    冷却 %.1f 秒" % [D.COST[k],D.BUILD_CD[k]]
		else:
			diamond(x+42,y+25,5,LINE)
			txt(D.label(D.unlock_level(k)),x+42,y+49,14,LINE,1)
	diamond(653,620,5.2,AQUA)
	txt("推荐",666,619,15,MUTED)
	if a.endless:
		txt("浮台可用",754,619,15,AQUA)
	else:
		diamond(742,620,5.2,Color("ff9352"))
		txt("本关解锁",754,619,15,MUTED)
	frame(897,125,494,538)
	txt("战场预览",920,155,22,LIGHT,0,1)
	txt("%d × %d" % [dim.x,dim.y],1115,155,17,MUTED,2)
	button("map_detail","放大查看",1245,139,119,34,2,15)
	if on(912,181,460,265,"map_detail"):
		info="点击放大战场    /    上方来袭，下方守城"
		if a.endless: info="第 2 波起，横掠轰炸机每 3 波从左右两翼交替来袭"
		elif has_raid(): info="横掠轰炸机会从侧面袭击密集塔列，留好能量罩"
		elif a.preview_map.thickets: info="林巢会在场内放飞敌机，震爆弹可永久摧毁机库"
	terrain_preview(1144,305,204,false)
	line(922,448,1364,448,LINE)
	var foe=D.RAIDER if a.endless else D.ENCOUNTER[a.level]
	badge(foe,959,501,79,true)
	txt("新敌机    "+D.E[foe] if not a.endless else "历史最高    %d 波" % (pf.best[0] if not pf.best.is_empty() else 0),1015,477,18,RED,0,1)
	txt(D.THREAT[foe] if not a.endless else "第 2 波起，每 3 波从左右两翼交替来袭",1015,510,16,LIGHT)
	if a.endless: txt(D.E[foe],1365,477,16,RED,2,1)
	if not a.endless: txt("推荐 "+D.T[D.COUNTER[foe]],1365,477,15,AQUA,2)
	line(922,544,1364,544,LINE)
	var k=D.RAFT if a.endless else fresh[0]
	badge(k,959,599,78)
	txt("冰裂谷    /    浮台" if a.endless else "解锁    "+"、".join(fresh.map(func(t):return D.T[t])),1015,575,18,GOLD,0,1)
	txt(W.description(k,pf.blueprints) if k!=D.BOMB else "立即炸毁普通机，首领受 280 伤害",1015,605,15,LIGHT)
	txt("%d 金币    /    建造冷却 %.1f 秒" % [D.COST[k],D.BUILD_CD[k]],1015,633,14,MUTED)
	txt("指挥官技能    %d / 3" % a.skills.size(),53,692,18,LIGHT)
	txt(D.advice(a.level,a.endless),873,692,16,AQUA,2)
	for i in 5:
		if button("equip/"+str(i),D.SKILL[i],49+i*167,720,158,53,2 if i in a.skills else 0,18): info=D.EXPLAIN[i]
	button("confirm","开 始 守 城    ›",898,691,491,80,1,26)

func book():
	grad(0,0,865,810,Color("03152bfe"),Color("051a3400"))
	header("战争图鉴","右键拖动可旋转模型")
	button("list/0","防御塔",62,140,236,49,0 if a.enemy else 1)
	button("list/1","敌机",316,140,236,49,1 if a.enemy else 0)
	var catalog=(D.ENCOUNTER+[D.RAIDER]) if a.enemy else D.ORDER
	var start=a.collection_page*30
	for slot in mini(30,catalog.size()-start):
		var i=catalog[start+slot]
		var x=63+slot%6*83
		var y=199+floori(slot/6.0)*78
		var req=D.aircraft_level(i) if a.enemy else D.unlock_level(i)
		var open=req<=pf.unlocked
		if on(x,y,77,71,"entry/"+str(i) if open else "block") and open: info=D.E[i] if a.enemy else D.T[i]
		frame(x,y,77,71,PANEL,GOLD if i==a.book else LINE)
		if open: badge(i,x+38,y+36,66,a.enemy)
		else: txt(D.label(req),x+38,y+36,17,MUTED,1)
	for idx in 2: button("collection/"+str(idx),"第 %d 页" % (idx+1),63+idx*251,597,236,41,2 if idx==a.collection_page else 0,16)
	var k=a.book
	frame(63,655,488,108)
	txt(D.E[k] if a.enemy else D.T[k],87,686,24,GOLD,0,1)
	txt(D.THREAT[k] if a.enemy else W.description(k,pf.blueprints),87,732,14 if not a.enemy and k==D.BOMB else 17,LIGHT)
	frame(836,679,422,65,PANEL,AQUA)
	var stats="造价 %d    冷却 %.1f 秒    占地 %d 格" % [D.COST[k],D.BUILD_CD[k],D.footprint(k)**2]
	txt(("推荐部署   "+D.T[D.COUNTER[k]]) if a.enemy else (stats.split("    占地")[0] if k in D.TOOLS else stats),1047,711,19,LIGHT,1)

func tech():
	rect(0,0,1440,810,Color("04142bdc"))
	header("科技研究","通关获得冰晶，首次取得每一颗星都能获得奖励")
	for i in 4:
		var x=69+i*330
		frame(x,174,309,456)
		badge([2,8,7,24][i],x+155,280,156)
		txt(D.TECH[i]+"科技",x+155,385,27,GOLD,1,1)
		txt(D.BONUS[i],x+155,430,17,MUTED,1)
		for k in 5: diamond(x+86+34*k,487,9,AQUA if k<pf.tech[i] else LINE)
		button("buy/"+str(i),"研究    %d 冰晶" % (pf.tech[i]+1) if pf.tech[i]<5 else "已满级",x+33,542,243,57,2)
	button("reset","重置科技并返还冰晶",544,690,352,59)

func utility():
	rect(0,0,1440,810,Color("031329d9"))
	if a.page=="slots":
		header("选择档案","各档案分别保存战役、科技和守城进度")
		for i in 3:
			var p=a.read_data("profile"+str(i))
			if not p.is_empty(): p=D.migrate(p)
			frame(133+i*403,207,366,394)
			txt("档案   0%d" % (i+1),316+i*403,271,26,GOLD,1,1)
			txt("新档案" if p.is_empty() else D.label(p.unlocked)+"  "+D.CHAPTERS[D.chapter(p.unlocked)],316+i*403,373,24,LIGHT,1)
			if p.has("gems"): txt("冰晶  %d" % p.gems,316+i*403,424,18,AQUA,1)
			button("slot/"+str(i),"当前档案" if i==a.slot else "使用此档案",175+i*403,490,282,64,1 if i==a.slot else 0)
	elif a.page=="medals":
		header("守卫成就","已获得   %d  /  6" % pf.ach.size())
		for i in 6:
			var x=104+(i%2)*627
			var y=183+floori(i/2.0)*161
			var c=GOLD if i in pf.ach else LINE
			frame(x,y,600,142,PANEL,c)
			diamond(x+65,y+71,27,c)
			diamond(x+65,y+71,18,INK)
			txt("★",x+65,y+71,19,c,1)
			txt(D.ACH[i],x+124,y+49,26,LIGHT,0,1)
			txt(D.ACH_DESC[i],x+124,y+96,19,MUTED)
	else:
		header("游戏设置","显示与音频偏好会自动保存")
		frame(294,156,852,564)
		for i in 6:
			var y=224+i*80
			txt(["显示模式","窗口分辨率","画面质量","音乐音量","效果音量","环境音量"][i],354,y,21,LIGHT)
			if i<3:
				var size_at=a.SIZES[a.cfg.res]
				var value=["全屏" if a.cfg.full else "窗口","%d × %d" % [size_at.x,size_at.y],["流畅","均衡","精细"][a.cfg.quality]][i]
				button(["full","res","quality"][i],value,682,y-25,391,50)
			else:
				var vol=a.cfg.vol[i-3]
				button("vol/%d/-0.1" % (i-3),"−",682,y-25,57,50)
				button("vol/%d/0.1" % (i-3),"+",1016,y-25,57,50)
				rect(761,y-3,165,6,LINE)
				rect(761,y-3,165*vol,6,AQUA)
				txt("%d%%" % roundi(vol*100),996,y,17,GOLD,2)
			line(350,y+40,1072,y+40,Color(LINE,.32))

func modal():
	rect(0,0,1440,810,Color("021328cc"))
	frame(419,123,602,564,Color("081e35f6"),Color("9da685"),19)
	divider(720,172,450)
	var kind=a.page
	if kind=="pause":
		txt("战斗暂停",720,234,36,LIGHT,1,1)
		txt("守城进度已保存",720,281,18,AQUA,1)
		for i in 4:

			button(["back","settings","retry","home"][i],["继续战斗","游戏设置","重新挑战","保存并返回主菜单"][i],518,324+77*i,404,59,1 if i==0 else 0,21)
	elif kind=="loadout_warning":
		txt("建议补充出战卡",720,220,30,GOLD,1,1)
		var reasons={D.MINT:"缺少持续金币收入，后续扩建会更慢。",11:"雾区和隐形敌机需要侦测塔才能锁定。",D.RAFT:"无法在蓝色裂谷上建造防御塔。"}
		if a.endless: reasons[11]="隐形编队来袭时，需要侦测塔反隐。"
		for i in a.missing.size():
			var k=a.missing[i]
			var y=292+i*74
			frame(455,y-33,530,66,Color("0d2b44"),LINE,4)

			badge(k,492,y,55)
			txt(D.T[k],531,y,18,GOLD,0,1)
			txt(reasons[k],621,y,16,LIGHT)
		button("back","返回选塔",510,504,420,62,1,23)
		button("anyway","保持阵容出战",510,585,420,56)
	elif kind=="result":
		var s=a.sim.s
		var title="守城失利" if a.lost else ("冰城永存" if a.level==D.LAST else "防线坚守")
		if a.endless: title="无尽战报"
		txt(title,720,243,43,RED if a.lost else GOLD,1,1)
		if s.outcome>0:
			txt("★  ".repeat(s.outcome)+"☆  ".repeat(3-s.outcome),731,327,45,GOLD,1)
			txt("城墙  %d%%      击落  %d      冰晶  +%d" % [int(s.hp*100.0/s.maxhp),s.kills,a.earned],720,409,22,LIGHT,1)
		else:
			txt("守住 %d 波     /     击落 %d 架敌机" % [s.cleared,s.kills],720,339,24,LIGHT,1)
			if not a.endless: txt("试试在城墙前再留一道火力线",720,407,19,MUTED,1)
		var more=not a.lost and a.level<D.LAST and not a.endless
		txt("合金   +%d" % a.alloy_earned,720,369,19,GOLD,1,1)
		button("next" if more else "retry","下一关    ›" if more else "重新挑战",510,489,420,62,1,23)
		button("back","返回主菜单" if a.endless else "战役地图",510,572,202,58)
		button("workshop","防御塔工坊",725,572,205,58,2,18)
	else:
		var exiting=kind=="exit"
		txt("退出游戏？" if exiting else "开始新的战斗？",720,277,34,GOLD,1,1)
		var hint="已保存的守城进度将保留" if exiting else "当前档案中未完成的战斗将被替换"
		txt(hint,720,362,20,LIGHT,1)
		button("quit" if exiting else "start","确认退出" if exiting else "开始守城",510,451,420,65,1)
		button("back","取消",510,541,420,58)

func circle_field(p:Vector2,r:float,c:Color):
	var outline=PackedVector2Array()
	if r<.06: return
	for i in 64: outline.append(a.world.xy(p+Vector2.from_angle(i*TAU/64)*minf(r,9),.055))
	draw_colored_polygon(outline,Color(c,.14))
	outline.append(outline[0])
	draw_polyline(outline,c,2.3,true)

func battle():
	var s=a.sim.s
	var w=a.world
	var sim=a.sim
	var k=a.pick
	var boss=null
	if w.view=="city":
		grad(0,451,1440,359,Color("07152800"),Color("071528fe"),true)
		light(Vector2(1113,175),450,Color(GOLD,minf(.76,a.win_delay*.17)))
		txt("冰 城 永 存",720,620,53,GOLD,1,1)
		txt("机械帝国的舰队已经撤退，城内的灯火又一次迎来了黎明。",720,697,22,LIGHT,1)
		return
	if a.intro>0 or a.cinematic>0:
		rect(0,0,1440,99,INK)
		rect(0,677,1440,133,INK)
		var title=("无尽模式    /    " if s.endless else "")+D.CHAPTERS[a.chapter]
		var intro="先用浮台跨过冰裂谷。第 2 波起，留意两翼的横掠轰炸。" if s.endless else D.INTRO[a.chapter]
		txt(title if a.intro>0 else a.boss_name,720,50,36,GOLD,1,1)
		txt(intro if a.intro>0 else "首领接近，全线迎击！",720,739,24,LIGHT,1)
		button("skip","跳过   ›",1250,715,146,51)
		return
	for pos in w.beacons:
		var p=w.camera.unproject_position(pos)
		light(p,20+5*sin(clock*4),Color("ff5935d9"))
		diamond(p.x,p.y,3,RED)
	for pos in w.vapor:
		for i in 4:
			var t=fmod(i*.25+clock*.35,1.0)
			var p=w.camera.unproject_position(pos+Vector3(t,3*t,0))
			light(p,30+t*54,Color(INK,.68*(1-t)))
	if a.chapter==4 and fmod(clock,14.1)<.14: rect(0,0,1440,810,Color("bacdff49"))
	if s.time>=240 or s.e.size()>=6:
		grad(0,0,1440,300,Color("090c31aa"),Color("04112800"),true)
	if a.ability>=0: circle_field(w.ground(m),2.9,AQUA if a.ability==0 else RED)
	if k in D.TOOLS and a.terrain_ok():
		var cell=a.tool_cell(k)
		var c=AQUA if sim.tool_valid(k,cell) and sim.cooldown(k)<=0 and sim.can_afford(D.COST[k]) else RED
		var center=sim.pos(cell,0)
		if k==D.BOMB: circle_field(center,2.2,c)
		elif k==D.COVER and sim.at_cell(cell)!=null: circle_field(sim.at_cell(cell).p,.5*D.footprint(sim.at_cell(cell).type)+.3,c)

		else:

			var pts=PackedVector2Array()
			for off in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
				pts.append(w.xy(center+off*.49,.06))
			draw_colored_polygon(pts,Color(c,.38))
			draw_polyline(pts,c,3,true)
	elif k>=0 and a.terrain_ok():
		var cell=w.cell(m)
		var center=sim.pos(cell,k)
		var fits=sim.cooldown(k)<=0 and sim.free_cell(cell,k) and sim.can_afford(D.COST[k])
		var c=Color("168ab6") if fits else Color("fb4f3c")
		var plan=W.at(s.blueprints,k)
		var radius=W.reach(k,plan.tier,plan.branch)
		if k==11: circle_field(center,W.core(plan.tier),AQUA if fits else RED)
		if k==7:
			draw_line(w.xy(center-Vector2.RIGHT*radius,.5),w.xy(center+Vector2.RIGHT*radius,.5),c,6,true)
		elif radius<20: circle_field(center,radius,c)
		var points=PackedVector2Array()
		for delta in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]:
			points.append(w.xy(center+delta*.5*D.footprint(k),.046))
		draw_colored_polygon(points,Color(c,.23))
		draw_polyline(points,c,3,true)
	if a.selected!=null and a.selected.type!=7 and sim.reach(a.selected)<20: circle_field(a.selected.p,sim.reach(a.selected),Color("2788c1"))
	for t in s.t:
		if t.cover>0:
			var cap=w.xy(t.p,1.78 if D.footprint(t.type)==1 else 2.18)
			rect(cap.x-25,cap.y,50,6,INK)
			rect(cap.x-24,cap.y+1,48*t.cover/80.0,4,AQUA)
		if t.type in [11,14,18,20] and t.hp>0 and (a.selected==t or a.pick==t.type):
			if a.selected!=t: circle_field(t.p,sim.reach(t),Color("3fabc199"))
			if t.type==11: circle_field(t.p,W.core(t.tier),Color("59ffdcb0"))
		if t.type in [19,22] and t.hp>0 and t.disabled<=0:
			var tag=w.xy(t.p,-.04)+Vector2(0,20)
			var label=["补给" if t.cd>0 else "待命","寒息" if t.wing.breath else "追击","返航"][t.wing.state]
			frame(tag.x-24,tag.y-9,48,21,Color("071e35e0"),LINE,3)
			txt(label,tag.x,tag.y+1,13,GOLD if t.type==19 else AQUA,1)
		if t.type==D.MINT and t.hp>0:
			var at=w.xy(t.p,1.52)
			rect(at.x-23,at.y,46,6,INK)
			rect(at.x-22,at.y+1,44*t.cd,4,GOLD)
		if t.hp<100 or t.disabled>0 or t.type==7:
			var p=w.xy(t.p,1.12)
			rect(p.x-21,p.y,42,6,INK)
			rect(p.x-20,p.y+1,.4*t.hp,4,AQUA if t.hp>34 else RED)
			if t.hp<=0: txt("残骸",p.x,p.y-14,15,RED,1,1)
	for cell in s.thickets:
		var center=sim.pos(cell,0)
		var remaining=sim.scramble_time(cell)
		var p=w.xy(center,.23)
		var targeted=k==D.BOMB and a.terrain_ok() and sim.pos(w.cell(m),0).distance_to(center)<=2.2
		var accent=GOLD if targeted else RED if remaining>=0 else Color("75fbc2")
		if remaining>=0 or targeted:
			var text="起飞 %.1f" % remaining if remaining>=0 else "摧毁林巢"
			frame(p.x-43,p.y-69,86,26,INK,accent,4)
			txt(text,p.x,p.y-56,14,accent,1,1)
			draw_arc(p,24,0,TAU,32,accent,2,true)
		else:
			frame(p.x-21,p.y+12,42,19,Color("0b2528ed"),accent,3)
			txt("林巢",p.x,p.y+21,12,accent,1)
		if p.distance_to(m)<25 and k<0: info="林巢    /    敌机会从这里起飞，震爆弹可摧毁机库"
	for bomb in s.bombs: bomb_marker(bomb.p,1.0)
	for e in s.e:
		if e.type==D.RAIDER and not e.payload.is_empty(): raid_warning(e,sim)
		if e.boss: boss=e
		var pos=w.actors[e.id].position if w.actors.has(e.id) else Vector3(e.p.x,e.height,e.p.y)
		var p=w.camera.unproject_position(pos+Vector3.UP*.45)
		if e.hidden: continue
		if e.get("lit",false) and e.has("tracked_until"):
			var contact=clampf((e.tracked_until-s.time)/W.TRACK_TIME,0,1)
			rect(p.x-18,p.y+5,36*contact,2,Color("56ffcd"))
			for side in [-1,1]:
				var corner=p+Vector2(22*side,10)
				draw_polyline(PackedVector2Array([corner-Vector2(0,9),corner,corner-Vector2(6*side,0)]),Color("56ffcd"),2,true)
		for j in sim.sigils(e):
			diamond(p.x-12+j*10,p.y-6,5,Color("d797ff"))
		if e.hp<e.max*.38:
			for j in 3:
				var trail=fmod(.33*j+clock*1.75,1.0)
				light(p-Vector2(8*sin(trail*6),trail*30),15+21*trail,Color(INK,.67*(1-trail)))
		rect(p.x-19,p.y,38,5,INK)
		rect(p.x-18,p.y+1,36*clampf(e.hp/e.max,0,1),3,AQUA if e.shield>0 else Color("ff6a45"))
		if e.freeze>0 or e.fire>0 or e.slow>0:
			light(p+Vector2(0,22),42,Color("67ebffdc") if e.fire<=0 else Color("ff993bce"))
	for fx in a.effects:
		var t=1.0-fx[-2]/fx[-1]
		match fx[0]:
			"income","theft":
				var at=w.xy(fx[1],1.61+t*.91)
				light(at,39,Color("ffb132",1-t))
				frame(at.x-34,at.y-16,68,30,Color("2b2519ee"),GOLD,5)
				txt(("+%d" if fx[0]=="income" else "−%d") % fx[2],at.x,at.y,18,GOLD if fx[0]=="income" else RED,1,1)
			"ring": circle_field(fx[1],t*(3 if fx[-1]> .7 else .81),Color(fx[2],1-t))
			"hurt":
				grad(0,550,1440,260,Color(RED,0),Color(RED,.59*(1-t)),true)
			"trace":
				var p=w.camera.unproject_position(fx[4]) if fx[4]!=null else w.xy(fx[1],1.0)
				var q=w.xy(fx[2],.89)
				draw_line(p,q,Color(fx[3],1-t),5,true)
				draw_line(p,q,Color(Color.WHITE,1-t),1.8,true)
			"burst":
				var p=w.xy(fx[1],fx[2]*(1.0-t*t))
				light(p,86*(1-t),Color("ff8b36"))
				draw_circle(p,18*(1-t),Color("fff5be"))
				for j in 9:
					var d=Vector2.from_angle(j*2.39)*t*(30+j*3)
					draw_circle(p+d,4.5*(1-t),Color("e95523") if j%2 else INK)
	grad(0,0,1440,135,Color("04162abf"),Color("02182a00"),true)
	frame(18,14,477,65,PANEL,LINE)
	draw_texture_rect(CREST,Rect2(32,25,41,41),false)
	txt("城墙  %d / %d" % [s.hp,s.maxhp],86,37,17,LIGHT,0,1)
	rect(86,54,129,7,LINE)
	rect(86,54,129*s.hp/float(s.maxhp),7,AQUA if s.hp>s.maxhp*.4 else RED)
	line(235,29,235,65)
	draw_circle(Vector2(264,46),10,GOLD)
	draw_circle(Vector2(264,46),6,Color("c47c30"))
	txt(s.money,284,46,22 if s.money<100000 else 17,GOLD,0,1)
	diamond(388,46,9,AQUA)
	txt(int(s.energy),405,46,21,AQUA,0,1)
	frame(507,14,533,65,PANEL,LINE)
	txt(("无尽" if s.endless else D.label(a.level))+"   "+D.CHAPTERS[a.chapter],532,35,17,LIGHT,0,1)
	txt("第 %d 波" % s.wave if s.wave>0 else "来袭倒计时  %d" % ceili(30-s.time),806,35,16,GOLD,1)
	txt("击落   %d" % s.kills,1010,35,16,MUTED,2)
	rect(533,56,479,5,LINE)
	rect(533,56,479*minf(1,s.time/s.last),5,AQUA)
	for j in [100,204,255]:
		diamond(533+479*j/s.last,58,5.5,GOLD if s.time>=j else MUTED)
	button("center","视角复位",1053,14,136,65,0,17)
	button("speed","× "+str(a.speed),1200,14,103,65,2,23)
	button("pause","暂停",1314,14,108,65)
	if boss!=null:
		frame(455,89,530,65,PANEL,RED)
		txt(D.E[boss.type]+"   ·   阶段 %d" % (1+boss.phase),720,111,18,RED,1,1)
		rect(473,131,493,7,LINE)
		rect(473,131,493*clampf(boss.hp/boss.max,0,1),7,RED)
	if s.shield>0 or s.slow>0:
		frame(22,99,238,44,PANEL,AQUA)
		txt("屏障 %ds     凝滞 %ds" % [maxi(0,ceili(s.shield)),maxi(0,ceili(s.slow))],140,121,17,AQUA,1)
	var y=702
	grad(0,650,1440,160,Color("06183300"),Color("051224fa"),true)
	frame(18,y,1053,97)
	var step=86 if s.army.size()>10 else 100
	var start=30 if s.army.size()>10 else 46
	for i in s.army.size():
		var t=s.army[i]
		var x=start+i*step
		var wcard=step-5
		var mid=x+wcard*.5
		var hover=on(x,y+6,wcard,85,"pick/"+str(t))
		frame(x,y+6,wcard,85,Color("264965") if k==t or hover else Color("102942"),GOLD if k==t else LINE,5)
		badge(t,mid,y+30,46)
		level_marks(x+wcard-14,y+31,t,s.blueprints)
		txt(D.HOTLABELS[i],x+7,y+18,13,MUTED)
		txt(D.T[t],mid,y+56,13,LIGHT,1)
		txt(str(D.COST[t]),mid,y+74,14,GOLD if sim.can_afford(D.COST[t]) else RED,1,1)
		var left=sim.cooldown(t)
		var fill=1.0-left/D.BUILD_CD[t]
		rect(x+6,y+84,wcard-12,4,Color("294e64"))
		rect(x+6,y+84,(wcard-12)*fill,4,AQUA if left>0 else Color("6cacae"))
		if left>0:
			rect(x+3,y+9,wcard-6,39,Color("041426d8"))
			txt("%.1f s" % (ceilf(left*10)*.1),mid,y+30,17,GOLD,1,1)
		if hover: info=card_description(t,s.blueprints)+"   ·   冷却 %.1f 秒" % D.BUILD_CD[t]
	if s.army.size()<=6:
		txt("选择卡片后点击地面建造" if k<0 else "右键取消     Shift 连续建造",1047,y+46,17,MUTED,2)
	frame(1082,y,340,97)
	for i in s.skills.size():
		var id=s.skills[i]
		var x=1091+109*i
		var hover=on(x,y+8,103,81,"cast/"+str(id))
		frame(x,y+8,103,81,Color("154060") if a.ability==id or hover else Color("0f2741"),AQUA if a.ability==id or hover else LINE,5)
		txt(D.SKILL[id],x+51,y+33,16,LIGHT if sim.can_cast(id) else MUTED,1,1)
		txt("◆  %d" % D.PRICE[id],x+51,y+62,16,AQUA,1)
		if hover: info=D.EXPLAIN[id]
	if a.selected==null:
		if k in D.TOOLS:
			frame(395,637,650,48,PANEL,AQUA)
			txt("对准林巢引爆，可阻止后续起飞并腾出空地" if k==D.BOMB and s.thickets else D.USE[k],720,661,17,AQUA,1)
		elif k in [10,11]:
			frame(395,637,650,48,PANEL,AQUA)
			txt(mechanic(k),720,661,17,AQUA,1)
		elif k in D.ORDER and a.terrain_ok() and sim.vents.any(func(c): return Rect2i(w.cell(m),Vector2i.ONE*D.footprint(k)).has_point(c)):
			frame(463,637,514,48,PANEL,GOLD)
			txt("地热口    /    该塔不受影响" if k in [7,11,14,20,D.MINT] else "地热口    /    工作速度 +50%    每 10 秒损失 12 耐久",720,661,17,GOLD,1)
	if a.selected!=null: inspector(a.selected)
	elif a.ability>=0:
		frame(479,630,482,51,PANEL,AQUA)
		txt("选择技能目标区域   ·   右键取消",720,655,20,AQUA,1)
	elif s.time<30 and s.t.is_empty() and k<0:
		frame(461,566,518,64,PANEL,GOLD)
		var note=D.advice(a.level,a.endless)
		txt(note if note!="" else "先选下方的炮塔，再点击雪地上的空格",720,598,17 if note!="" else 21,GOLD,1)

func inspector(t):
	var x=28 if a.world.xy(t.p).x>720 else 1110
	on(x,187,303,425,"block")
	frame(x,187,303,425,Color("071c31fb"),GOLD)
	txt(D.T[t.type],x+22,226,23,GOLD,0,1)
	button("close","×",x+245,201,41,40)
	var mint=t.type==D.MINT
	var stats="等级 %d    耐久 %d" % [t.tier,t.hp]
	if not mint: stats+=("   半宽 %.1f" if t.type==7 else "   范围 %.1f") % a.sim.reach(t)
	if t.hot: stats+="  热"
	if t.cover>0: txt("护罩 %d" % t.cover,x+235,225,14,AQUA,2)
	txt(stats,x+22,273,16,LIGHT)
	var desc=W.mint_output(t.tier,t.branch) if mint else D.USE[t.type]
	txt(desc,x+22,311,16,GOLD if mint else MUTED)
	var cost=a.sim.repair_price(t)
	if t.hp>0:
		if mint:
			txt("距下次产出  %.1f 秒" % ((1-t.cd)*a.sim.mint_period(t)),x+151,355,17,LIGHT,1)
			rect(x+24,378,254,5,LINE)
			rect(x+24,378,254*t.cd,5,GOLD)
		elif t.type in [3,7,9,11,14,18,20,24]:
			var status={3:"范围冻结",7:"横向拦截   ·   可维修",9:"残骸储备   %d / 3" % t.get("charge",0),11:"常显 %.2f 格   /   每 4 秒旋扫" % W.core(t.tier),14:"月光增幅   +%d%%" % W.moon_bonus(t.tier,t.branch),18:"自动维修",20:"逆转跃迁",24:"冲击波蓄力   %.1f 秒" % maxf(0,t.cd/a.sim.factor(t))}
			txt(status[t.type],x+151,368,18,AQUA,1)
		else: button("priority","优先攻击    "+D.PRIORITY[t.target],x+20,344,263,48)
		var specialization="专精    "+W.names(t.type)[t.branch-1] if t.branch>0 else "建造成本    %d 金币" % D.COST[t.type]
		txt(specialization,x+151,426,17,AQUA,1)
		if t.hp<100: button("repair","维修    %d 金币" % cost,x+20,473,263,48)
		else: txt("耐久已满",x+151,496,16,MUTED,1)
		button("sell","出售    +%d 金币" % floori(t.paid*.7),x+20,536,263,50,3)
	else:
		button("repair","重建    %d 金币" % cost,x+20,368,263,59,1)
		button("sell","清理残骸",x+20,473,263,59,3)

func mechanic(k,short:=false):
	if k==11:
		if short: return "近距常显，4 秒一圈，扫过后追踪 1.75 秒"
		return "内圈持续反隐，外圈每 4 秒旋扫，扫过后追踪 1.75 秒。多座天线同速错峰扫描"
	if short: return "穿甲叠咒，第三击起斩杀剩余耐久 ≤15% 的普通机"
	return "穿甲咒印维持 3 秒，最多叠两层。第三击起可斩杀命中后耐久 ≤15% 的普通机"

func card_description(k,plans):
	var title=D.T[k]
	if k not in D.TOOLS:
		var plan=W.at(plans,k)
		title+="  %d 级" % plan.tier
		if plan.branch: title+="  "+W.names(k)[plan.branch-1]
	return title+"   ·   "+(mechanic(k) if k in [10,11] else W.description(k,plans))

func level_marks(x,y,k,plans):
	if k in D.TOOLS: return
	var rank=W.at(plans,k).tier
	for j in 3:
		rect(x,y-j*6,7,4,GOLD if j<rank else Color("41607b"))

func alloy_icon(x,y):
	for i in 3:
		var p=Vector2(x+[-6,6,0][i],y+[3,3,-5][i])
		draw_colored_polygon(PackedVector2Array([p+Vector2(-6,3),p+Vector2(-3,-4),p+Vector2(4,-4),p+Vector2(6,3)]),Color("cf8042"))
		line(p.x-3,p.y-3,p.x+3,p.y-3,GOLD,3)

func workshop():
	var k=a.focus_tower
	var plan=W.at(pf.blueprints,k)
	var tier=plan.tier
	var branch=plan.branch
	var maxed=tier==W.MAX_TIER
	var catalog=W.catalog()
	grad(0,0,965,810,Color("041329ff"),Color("05182e00"))
	grad(0,0,1440,185,Color("061427f9"),Color("06142700"),true)
	grad(0,340,1440,470,Color("03142a00"),Color("03142afe"),true)
	button("back","‹  返回",46,35,122,47)
	txt("防御塔工坊",190,56,31,LIGHT,0,1)
	txt("升级永久保存，同种塔共享等级。新配置从下一局开始生效。",191,97,16,MUTED)
	var balance="合金  %d" % pf.alloy
	var size=21 if pf.alloy<1000000 else 17
	alloy_icon(1366-bold.get_string_size(balance,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x,58)
	txt(balance,1390,56,size,GOLD,2,1)
	frame(42,132,727,626,Color("081e35f6"),LINE)
	txt("选择防御塔",67,166,22,LIGHT,0,1)
	var open=catalog.filter(func(id):return W.can_edit(pf,id)).size()
	txt("已解锁  %d / %d" % [open,catalog.size()],745,166,17,AQUA,2)
	for i in catalog.size():
		var id=catalog[i]
		var x=62+i%8*86
		var y=198+floori(i/8.0)*83
		var owned=W.can_edit(pf,id)
		var selected=k==id
		var hover=on(x,y,81,77,"focus/"+str(id) if owned else "block")
		frame(x,y,81,77,Color("21516c") if selected else Color("0d2942" if owned else "081b30"),GOLD if selected else (AQUA if hover else LINE if owned else Color("193954")),5)
		if owned:
			badge(id,x+40,y+27,51)
			txt(D.T[id],x+40,y+60,14,GOLD if selected else LIGHT,1)
			level_marks(x+67,y+24,id,pf.blueprints)
			if hover: info=card_description(id,pf.blueprints)
		else:
			diamond(x+40,y+27,6,Color("345573"))
			txt(D.label(D.unlock_level(id)),x+40,y+51,14,LINE,1)
			if hover: info=D.T[id]+"    /    "+D.label(D.unlock_level(id))+" 解锁"
	alloy_icon(80,722)
	txt("胜利 +30    首通再得 60    每颗新星 +20    失利或无尽每守一波 +5",105,721,16,GOLD)
	frame(795,133,217,57,Color("061b32eb"),GOLD)
	txt(D.T[k],812,161,22,LIGHT,0,1)
	txt("%d 级" % tier,997,161,19,GOLD,2,1)
	txt("右键拖动旋转",1387,158,15,LIGHT,2)
	frame(792,407,605,351,Color("081e35fb"),LINE)
	txt(mechanic(k,true) if k in [10,11] else D.USE[k],820,442,16 if k in [10,11] else 19,LIGHT,0,1)
	if tier>1: button("refund","重置此塔",1251,423,123,38,0,16)
	line(818,476,1373,476,Color(LINE,.69))
	var current=W.stats(k,tier,branch)
	var upcoming=W.stats(k,mini(3,tier+1),1 if tier==2 else branch)

	for j in 2:
		var x=820+j*282
		txt(current[j][0],x,499,15,MUTED)
		txt(current[j][1],x,531,21,LIGHT,0,1)
		if not maxed:
			txt("›",x+123,530,24,LINE)
			txt(upcoming[j][1],x+151,531,21,AQUA,0,1)
	line(1087,492,1087,548,LINE)
	var names=W.names(k)
	var details=W.details(k)
	if a.refund_pending:
		txt("恢复到 1 级并返还全部 %d 合金？" % W.investment(tier),1094,598,20,GOLD,1,1)
		button("keep","保留等级",820,650,258,65)
		button("refund","确认重置",1101,650,268,65,3)
	elif maxed:
		txt("三级专精    /    局外可免费切换",820,578,16,GOLD)
		for i in 2:
			var x=820+i*282
			var chosen=branch==i+1
			var hover=on(x,604,271,92,"specialize/"+str(i+1))
			var accent=GOLD if chosen else (AQUA if hover else LINE)
			frame(x,604,271,92,Color("1d4357") if chosen else Color("0c2841"),accent)
			txt(names[i],x+16,630,19,accent if chosen else LIGHT,0,1)
			txt("已启用" if chosen else "切换",x+252,630,15,accent if chosen else MUTED,2)
			txt(details[i],x+16,668,15,LIGHT)
		txt("已达到最高等级",1094,725,16,AQUA,1)
	else:
		txt("三级解锁   "+names[0]+"   /   "+names[1]+"      ·      可免费切换专精",820,587,16,MUTED)
		var cost=W.price(tier)
		var can=pf.alloy>=cost
		button("invest","升至 %d 级       %d 合金" % [tier+1,cost],820,617,550,64,1 if can else 0,22)
		var hint="升级后剩余 %d 合金" % (pf.alloy-cost) if can else "还差 %d 合金，完成战斗可获得" % (cost-pf.alloy)
		if tier==2 and can: hint+="    ·    默认启用"+names[0]
		txt(hint,1094,715,16,AQUA if can else GOLD,1)


func bomb_marker(pos:Vector2,urgency:float):
	var p=a.world.xy(pos,.14)
	var r=19+5*(1-urgency)
	var color=Color("ff5738")
	draw_circle(p,r+2,Color("ff3d231e"))
	for i in 4:
		var angle=PI*i*.5
		draw_arc(p,r,angle+.14,angle+1.43,13,Color("581c2d"),5,true)
		draw_arc(p,r,angle+.14,angle+1.43,13,color,2.6,true)
		var d=Vector2.from_angle(angle)
		draw_line(p+d*(r-6),p+d*(r+6),GOLD,2.3,true)
	light(p,23,Color(color,.23+urgency*.31))

func raid_warning(e,sim):
	var side=e.side
	var half=sim.sz.x*.5
	var start=a.world.xy(Vector2(clampf(e.p.x,-half,half),e.p.y),.14)
	var end=a.world.xy(Vector2(half*side,e.p.y),.14)
	var color=Color("ff7352")
	if start.distance_to(end)>1:
		draw_line(start,end,Color("531a35a0"),5,true)
		draw_dashed_line(start,end,color,2.5,13,true,true)
		var direction=start.direction_to(end)
		for j in 5:
			var tip=start.lerp(end,fposmod(clock*.25+j*.2,1.0))
			draw_polyline(PackedVector2Array([tip-direction.rotated(-.58)*10,tip,tip-direction.rotated(.58)*10]),GOLD,2.7,true)
	for p in e.payload:
		bomb_marker(p,clampf(1-e.warning/2.4,0,1))
	if e.warning>0:
		var x=clampf(start.x+68*side,94,1346)
		var y=clampf(start.y-43,157,663)
		frame(x-79,y-21,158,42,Color("381827ee"),color,6)
		txt(("左翼" if side==1 else "右翼")+"来袭  %.1f" % e.warning,x,y,17,GOLD,1,1)

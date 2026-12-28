extends MeshInstance3D
# All 3D tracers and spell geometry share one depth-tested transparent surface.
const D=preload("res://scripts/data.gd")
const Weapon=preload("res://scripts/weapon.gd")
const SKY=Color("54efff")
const ICE=Color("edffff")
const FIRE=Color("ff6933")
const GOLD=Color("ffdc6d")
const VIOLET=Color("ba8cff")
const JADE=Color("58ffac")
const UP=Vector3.UP
var geometry=ImmediateMesh.new()
var ink=StandardMaterial3D.new()
var eye:Basis
var eye_pos:Vector3
var started=false
var detail=1

func _init():
	mesh=geometry
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.vertex_color_use_as_albedo=true
	ink.vertex_color_is_srgb=true
	ink.render_priority=3
	custom_aabb=AABB(Vector3(-40,-6,-40),Vector3(80,36,80))

func vertex(p:Vector3,c:Color):
	if not started:
		geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
		started=true
	geometry.surface_set_color(c)
	geometry.surface_add_vertex(p)

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color):
	vertex(a,col)
	vertex(b,col)
	vertex(c,col)

func strip(a:Vector3,b:Vector3,width:float,c:Color):
	var side=(b-a).cross(eye_pos-a).normalized()*(width*.5)
	tri(a-side,a+side,b+side,c)
	tri(a-side,b+side,b-side,c)

func flare(p:Vector3,r:float,c:Color,segments:=10):
	var dim=Color(c,0)
	var prev=p+eye.x*r
	for i in segments:
		var a=(i+1)*TAU/segments
		var tip=p+(eye.x*cos(a)+eye.y*sin(a))*r
		vertex(p,c)
		vertex(prev,dim)
		vertex(tip,dim)
		prev=tip

func radial(a:float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

func ring(p:Vector3,r:float,width:float,c:Color,n:=48,start:=0.0,span:=TAU):
	var prev=radial(start)
	for j in n:
		var d=radial(start+span*(j+1)/n)
		tri(p+prev*r,p+d*r,p+d*(r+width),c)
		tri(p+prev*r,p+d*(r+width),p+prev*(r+width),c)
		prev=d

func aura(p:Vector3,r:float,col:Color):
	# A soft pool beneath the glyph gives luminous strokes contrast on white snow.
	var prev=Vector3.RIGHT*r
	for i in 48:
		var next=radial((i+1)*TAU/48)*r
		vertex(p,col)
		vertex(p+prev,Color(col,col.a*.62))
		vertex(p+next,Color(col,col.a*.62))
		prev=next

func shard(p:Vector3,dir:Vector3,r:float,c:Color):
	var b=dir.normalized().cross(Vector3.BACK).normalized()*r
	var d=dir.normalized().cross(b)
	var tip=p+dir
	tri(p-b,p+d,tip,c)
	tri(p+d,p+b,tip,Color(c.lightened(.55),c.a))
	tri(p+b,p-d,tip,Color(c.darkened(.32),c.a))
	tri(p-d,p-b,tip,Color(ICE,c.a))

func projectile(shot:Dictionary,dest:Vector3,t:float):
	var k=shot.k
	var c=Color(D.TINT[k])
	var muzzle=Weapon.path(shot,dest,0)
	var tip=Weapon.path(shot,dest,t)
	var heavy=k in [4,15]
	var tail=Weapon.path(shot,dest,maxf(0,t-.3))
	var middle=Weapon.path(shot,dest,maxf(0,t-.12))
	strip(tail,middle,.034,Color(c,.69))
	strip(middle,tip,.091 if heavy else .049,c)
	strip(middle,tip,.019,ICE)
	flare(tip,.24 if heavy else .14,c)
	if k==15:
		var dir=middle.direction_to(tip)
		if dir.length_squared()>.01:
			shard(tip-dir*.26,dir*.31,.079,ICE)
			strip(tip-dir*.26,tip-dir*.49,.061,FIRE)
			flare(tip-dir*.26,.16,GOLD)
	elif k==1:
		ring(tip,.086,.038,c,9,t*8)
		flare(tip,.135,Color("ff5481"))
	else:
		shard(tip-eye.y*.065,eye.y*.13,.043 if heavy else .03,ICE)
	if t<.52:
		var size=(1-t/.52)*.32
		flare(muzzle,size*1.45,Color(c,.75))
		flare(muzzle,size*.72,ICE)
		strip(muzzle-eye.x*size,muzzle+eye.x*size,.034,Color(ICE,.86))

func blizzard(p:Vector3,t:float):
	var u=smoothstep(0,.26,t)
	var a=1-smoothstep(1.55,2.45,t)
	var core=p+UP*.061
	aura(core,2.90*u,Color("0756b0",a*.64))
	ring(core,2.84*u,.058,Color(SKY,a))
	for k in 3:
		var theta=k*TAU/3-t*3.45
		for j in 15:
			var q=j/15.0
			var radius=2.35+.24*sin(theta+q*2)
			var y=.22+q*1.85
			var v=core+radial(theta+q*2.7)*radius+UP*y
			var end=core+radial(theta+q*2.7+.18)*radius+UP*(y+.125)
			strip(v,end,.17,Color("2196ec",.37*a*sin(PI*q)))
			strip(v,end,.042,Color(ICE,a*sin(PI*q)))
	ring(core,2.64*u,.027,Color(ICE,a*.8))
	ring(core,2.66*u,.19,Color(SKY,.26*a))
	for j in 6:
		var angle=j*TAU/6+t*.49
		var d=radial(angle)
		strip(core,core+d*2.5*u,.042,Color(ICE,.91*a))
		for side in [-1,1]:
			for dist in [1.12,1.72]:
				strip(core+d*dist*u,core+(d*dist+radial(angle+side*.85)*.64)*u,.047,Color(SKY,a))
		ring(core+UP*(.15+.31*(j%3)),(2.84-j*.27)*u,.038,Color(ICE,a*.73),18,angle-t*(2+j*.28),1.1)
	for j in 18:
		var d=radial(j*TAU/18)
		var h=(.6+.54*(.5+.5*sin(3.7*j)))*smoothstep(0,.4,t-.014*j)*a
		if h>.03: shard(core+d*2.71,(UP+d*.31)*h,.143,Color(SKY,a*.92))
	for j in (26 if detail==0 else 62):
		var age=fposmod(t*.96+j*.618,1.0)
		var d=radial(j*2.4-t*3.8-age)
		var q=core+d*(.45+2.36*age)*u+UP*(.32+2.45*(1-age))
		strip(q,q+(UP-d.cross(UP))*.135,.036,Color(ICE,a*(1-age*.38)))

func barrage(p:Vector3,t:float):
	var fade=1.0-smoothstep(.75,1.85,t)
	var core=p+UP*.105
	aura(core,2.9,Color("bf2312",.42*fade))
	for j in 4:
		var angle=PI*.5*j
		ring(core,2.86,.065,Color(FIRE,fade),13,angle+.11,PI*.5-.22)
		strip(core+radial(angle)*2.35,core+radial(angle)*3.12,.068,Color(GOLD,fade))
	for j in 9:
		var hit=core+radial(2.4*j)*sqrt(j*.72)
		var u=t-j*.095
		if u<-.22 or u>1: continue
		var high=hit+Vector3(-.8,6.8,.28)
		if u<.11:
			var q=hit.lerp(high,clampf(-u*4.6,0,1))
			strip(q,high,.23,Color(FIRE,.75))
			strip(q,high,.062,ICE)
			flare(q,.68,GOLD)
		if u<0: continue
		var life=1-u
		flare(hit+UP*.37,1.48*life,Color(FIRE,.95))
		flare(hit+UP*.44,.87*life,Color(GOLD,.98))
		ring(hit,.1+1.12*sqrt(u),.07*life,Color(GOLD,life),24)
		for i in 10:
			var d=radial(i*2.4+j)
			var v=d*(.62+(.5+.5*sin(i*4.3)))+UP*(3.2+sin(j+i)*1.6)
			var q=hit+v*u-UP*3.8*u*u
			if q.y>.1: strip(q,q+(v-UP*7.6*u)*.061,.049,Color(GOLD,life))

func barrier(half:float,z:float,t:float,life:float):
	var a=minf(1,life*2)
	var h=smoothstep(0,.32,10.0-life+.06)*2.1
	var c=Color("1163d6")
	var center=Vector3(0,.06,z-.07)
	for side in [-1,1]:
		var edge=center+Vector3.RIGHT*half*side
		strip(edge,edge+UP*h,.074,Color(ICE,a))
		flare(edge+UP*h,.43,Color(SKY,a))
		strip(center+UP*h,edge+UP*h,.063,Color(SKY,a))
		strip(center+UP*(h-.09),edge+UP*(h-.09),.027,Color(ICE,a*.8))
	for x in range(-int(half)-1,int(half)+1):
		for row in 3:
			var pivot=center+Vector3(x+.5*(row%2),(.16+.34*row)*h,0)
			if absf(pivot.x)>half+.01: continue
			var pulse=.5+.5*cos(t*3.4-absf(x)*.65-row*.45)
			var last=pivot+UP*.222*h
			for k in 6:
				var angle=(k+1)*TAU/6
				var q=pivot+Vector3(.539*sin(angle),.222*h*cos(angle),0)
				tri(pivot,last,q,Color(c,a*(.3+pulse*.32)))
				strip(last,q,.029,Color(SKY,a*(.64+.36*pulse)))
				last=q
	var y=h*fposmod(t*.7,1.0)
	strip(center+Vector3(-half,y,0),center+Vector3(half,y,0),.046,Color(ICE,a*.82))

func clock_field(z:float,t:float,life:float):
	var a=minf(1,life*2)*smoothstep(0,.41,12.06-life)
	var core=UP*.095
	var r=z*.79
	var c=Color(VIOLET,a*.88)
	aura(core,r+.1,Color("351589",.42*a))
	ring(core,r,.082,c,64)
	ring(core,r-.19,.022,Color(ICE,a*.61),64)
	for i in 60:
		var d=radial(i*TAU/60)
		var thick=i%5==0
		strip(core+d*(r-.29),core+d*(r-(.69 if thick else .44)),.069 if thick else .028,Color(GOLD,a) if thick else c)
	for j in 2:
		var d=radial(-PI*.5-t*(.18 if j==0 else 1.12))
		strip(core,core+d*r*(.46 if j==0 else .75),.088,c)
		strip(core,core+d*r*(.46 if j==0 else .75),.026,Color(ICE,a))
	flare(core,.55,Color(VIOLET,a))
	for j in 3:
		var phase=fposmod(.43*t+j/3.0,1.0)
		ring(core+UP*phase*.6,r*(.65+phase*1.48),.043,Color(VIOLET,(1-phase)*a*.63),60)

func restore_wall(half:float,z:float,t:float):
	var a=1.0-smoothstep(1.35,2.1,t)
	for j in int(half*2):
		var point=Vector3(j-half+.5,.45,z+.4)
		var u=fposmod(t*.85+j*.314,1.0)
		var q=point+UP*(.62+u*1.84)
		var life=a*sin(u*PI)
		flare(q,.67,Color(JADE,life*.95))
		strip(point,q,.093,Color(JADE,.38*life))
		for d in [eye.x,eye.y]:
			strip(q-d*.177,q+d*.177,.107,Color(ICE,life))
		ring(point+UP*.54,.38,.041,Color(JADE,a),14)
	for j in 3:
		var y=.93+fposmod(j*.33+t*.92,1.0)
		strip(Vector3(-half,y,z+.22),Vector3(half,y,z+.22),.045,Color(JADE,a*.81))

func update_view(world,sim,alpha:float,clock:float):
	geometry.clear_surfaces()
	started=false
	detail=world.quality
	eye=world.camera.global_basis
	eye_pos=world.camera.global_position
	var s=sim.s
	installations(world,sim,clock)
	for cell in s.thickets:
		var center=sim.point(sim.pos(cell,0),.285)
		var remaining=sim.scramble_time(cell)
		var pulse=.5+.5*sin(clock*4.5)
		if remaining>=0:
			ring(center,.43,.075,FIRE,32,clock*2)
			ring(center,.47+.41*remaining/D.SCRAMBLE,.035,Color(GOLD,.89),32)
			for i in 3:
				var up=fposmod(clock*1.6+i/3.0,1.0)
				ring(center+UP*up*.99,.28,.044,Color(FIRE,1-up),18)
			flare(center+UP*.17,.73,FIRE)
		else:
			flare(center,.44,Color(GOLD,.36+.33*pulse))
		for signum in [-1,1]:
			var p=center+Vector3(signum*.32,.16,.33)
			flare(p,.37 if remaining>=0 else .19,Color(FIRE,.68+pulse*.29))
	for bomb in s.bombs:
		var t=clampf((clock-bomb.at)/bomb.life,0,1)
		var q=bomb.from.lerp(sim.point(bomb.p,.16),t)
		q.y=lerpf(bomb.from.y,.16,t*t)
		var dir=Vector3(sim.point(bomb.p,.16)-bomb.from).normalized()
		shard(q-dir*.18,dir*.31,.125,GOLD)
		strip(q-dir*.62,q,.08,Color(FIRE,.9))
		flare(q,.38,Color(GOLD,.84))
	zones(sim,clock)
	bursts(sim,clock)
	for shot in s.shots:
		var dest=Vector3(shot.p.x,shot.h,shot.p.y)
		if world.actors.has(shot.aim): dest=world.actors[shot.aim].position
		var t=clampf((shot.total-shot.life-(1-alpha)*sim.STEP)/shot.total,0,1)
		projectile(shot,dest,t)
	for spell in sim.spells:
		var t=maxf(0,clock-spell[2])
		var target=Vector3(spell[1].x,0,spell[1].y)
		match spell[0]:
			0: blizzard(target,t)
			1: barrage(target,t)
			4: restore_wall(sim.sz.x*.5,sim.radius,t)
	if s.shield>0: barrier(sim.sz.x*.5,sim.radius,clock,s.shield)
	if s.slow>0: clock_field(sim.radius,clock,s.slow)
	for e in s.e:
		if e.hidden or not world.actors.has(e.id): continue
		var q=world.actors[e.id].position
		if e.type==D.RAIDER:
			for j in [-1,1]:
				var thruster=q-Vector3.RIGHT*e.side*.38+Vector3.BACK*.27*j
				strip(thruster,thruster-Vector3.RIGHT*e.side*.48,.085,FIRE)
				flare(thruster,.3,GOLD)
		if e.has("rise"):
			var ground=sim.point(e.p,.22)
			strip(ground,q,.09,GOLD)
			flare(q-UP*.12,.42,FIRE)
			for j in 6:
				var d=radial(j*TAU/6+clock*3)
				var u=fposmod(clock*2.7+j*.614,1)
				flare(ground+d*u*.65+UP*.12,.32,Color(ICE,.62*(1-u)))
		var layers=sim.sigils(e)
		if layers>0:
			for i in layers:
				ring(q+UP*(.24-i*.41),.47,.04,VIOLET,6,clock*(1 if i==0 else -1))
		if e.has("victim") and world.actors.has(e.victim):
			var target=world.actors[e.victim].position+UP*.16
			for i in 9:
				var u=fposmod(.11*i+clock*.81,1)
				strip(q.lerp(target,u),q.lerp(target,minf(1,u+.062)),.051,FIRE)
			ring(target,.57+.06*sin(clock*18),.065,FIRE,24)
			flare(q,.41,Color(FIRE,.79))
		if e.type==25 or e.get("loot",0)>0:
			ring(q+UP*.19,.36,.046,GOLD,12,clock*3,4.98)
			flare(q+UP*.27,.26,GOLD)
		if e.type==35:
			ring(q,.48,.043,VIOLET,8,-clock*2,4.9)
		if e.broken>0: ring(q,.46,.038,GOLD,6,clock,4.6)
		if e.shield>0: ring(q,.52,.045,SKY,15,clock*2,5.8)
		if e.freeze>0:
			for i in 4:
				shard(q+radial(i*PI*.5)*.29-UP*.22,UP*(.49+.12*sin(clock+i)),.106,Color(SKY,.83))
		elif s.slow>0: ring(q,.42,.038,Color(VIOLET,.9),12,clock,4.6)
	if started: geometry.surface_end()


func dome(p:Vector3,r:float,t:float):
	var top=p+UP*r*1.1
	var prev=p+Vector3.RIGHT*r
	var mid=prev.lerp(top,.39)+Vector3.RIGHT*r*.23
	for i in 12:
		var d=radial((i+1)*TAU/12)
		var q=p+d*r
		var m=q.lerp(top,.39)+d*r*.23
		var c=Color("2191fa",.11+.06*sin(i+t*2))
		tri(prev,q,mid,c)
		tri(mid,m,q,c)
		tri(top,m,mid,c)
		tri(prev,q,prev-UP*p.y,c)
		tri(prev-UP*p.y,q,q-UP*p.y,c)
		strip(mid,m,.024,Color(SKY,.82))
		if i%2:
			strip(m,top,.015,Color(ICE,.6))
			strip(m,q-UP*p.y,.018,Color(SKY,.67))
		mid=m
		prev=q
	ring(p,r,.033,SKY,24)
	ring(p-UP*(p.y-.09),r,.033,SKY,24)

func field_wall(p:Vector3,r:float,t:float,hp:int):
	var col=SKY if hp>34 else FIRE
	var a=p-Vector3.RIGHT*r
	var b=p+Vector3.RIGHT*r
	for j in 2:
		var c=Color("128efe" if hp>34 else "ff6740",.26+j*.09)
		var y=UP*.69*j
		tri(a+y,b+y,b+y+UP*.69,c)
		tri(a+y,b+y+UP*.69,a+y+UP*.69,c)
		strip(a+y,b+y,.033,col)
	for i in 13:
		var q=a.lerp(b,i/12.0)
		var u=q+UP*(1.38 if i%2==0 else .69)
		strip(q,u,.019,Color(col,.64))
		if i%2==0:
			strip(q+UP*.69,u,.024,Color(ICE,.65))
			if i<12:
				strip(q,a.lerp(b,(i+1)/12.0)+UP*.69,.029,col)
				strip(q+UP*1.38,a.lerp(b,(i+1)/12.0)+UP*.69,.029,col)
	strip(a+UP*1.38,b+UP*1.38,.06,col)
	var y=UP*(.69+.66*sin(t*2.8))
	strip(a+y,b+y,.04,Color(ICE,.72))

func plume(a:Vector3,b:Vector3,t:float,frost:bool):
	var c=SKY if frost else FIRE
	var side=(b-a).cross(UP).normalized()
	var radius=1.78 if frost else 1.38
	for signum in [-1,1]:
		var end=b+side*radius*signum
		tri(a,b,end,Color(c,.26))
		strip(a,end,.03,Color(c,.66))
	if frost:
		strip(a,b,.58,Color("1070ff",.49))
		for i in 5:
			var u=fposmod(t*1.82+i*.2,1.0)
			var core=a.lerp(b,u)
			var d=side*(.11+u*.96)
			strip(core-d,core+d,.032,Color(ICE,1-u))
	strip(a,b,.27,Color(c,.65))
	strip(a,b,.068,ICE if frost else GOLD)
	flare(a,.39,ICE if frost else GOLD)
	for j in (14 if detail==0 else 30):
		var u=fposmod(t*2.5+j*.618,1.0)
		var tip=b+side*(sin(j*17.0)*radius)+UP*(cos(j*.93)*.54)
		var q=a.lerp(tip,u)
		strip(q,q+(tip-a)*.093,.045,Color(ICE if frost else GOLD,1-u*.63))
		if j%2: flare(q,.15+.32*u,Color(c,.82),6)
		elif frost: shard(q,(tip-a)*.082,.054,ICE)

func installations(world,sim,clock:float):
	for t in sim.s.t:
		if t.hp<=0: continue
		var p=sim.point(t.p,.085)
		if t.get("iced",0)>clock: ring(p,.54,.075,SKY,9,clock)
		if t.cover>0: dome(p+UP*.71,.37+.54*D.footprint(t.type),clock)
		if t.disabled>0: continue
		var r=sim.reach(t)
		match t.type:
			7: field_wall(p,r,clock,t.hp)
			9:
				for j in t.get("charge",0): flare(p+UP*1.34+radial(j*TAU/3+clock*2)*.44,.24,JADE)
			11:
				var angle=sim.W.bearing(t,clock)
				var inner=sim.W.core(t.tier)
				var col=SKY if t.branch==1 else JADE
				ring(p,inner,.037,Color(col,.88),36)
				ring(p,r,.023,Color(col,.48),60)
				for j in 24:
					var d=radial(TAU*j/24)
					strip(p+d*(r-(.23 if j%3==0 else .11)),p+d*r,.032,Color(col,.67))
				for j in 12:
					var d=radial(angle-sim.W.BEAM*j/12)
					var trail=radial(angle-sim.W.BEAM*(j+1)/12)
					tri(p,p+d*r,p+trail*r,Color(col,.38-.029*j))
				var edge=p+radial(angle)*r
				var receiver=p+UP*1.16+radial(angle-sim.W.BEAM*.5)*.28
				strip(p,edge,.048,col)
				strip(receiver,edge,.027,Color(col,.7))
				flare(edge,.23,col)
				flare(receiver,.39,col)
			14:
				for a in sim.s.t:
					if a.id==t.id or not sim.active(a) or t.p.distance_to(a.p)>r: continue
					var end=sim.point(a.p,.14)
					strip(p,end,.028,Color(GOLD,.73))
					flare(p.lerp(end,fposmod(clock*.8,1.0)),.13,GOLD)
			19,22:
				if not world.escorts.has(t.id): continue
				var wing=world.escorts[t.id]
				var q=wing.position
				var nose=-wing.basis.z
				if t.type==19:
					for side in [-1,1]:
						var hub=q+wing.basis.x*.36*side+UP*.076
						ring(hub,.18,.031,Color(SKY,.84),12)
						var d=radial(clock*37*side)*.205
						strip(hub-d,hub+d,.047,ICE)
					if t.wing.state!=0:
						strip(q-nose*.28,q-nose*1.22,.056,GOLD)
						flare(q-nose*.31,.29,GOLD)
				elif t.wing.breath:
					var dir=Vector3(nose.x,0,nose.z).normalized()
					plume(q+nose*.85,Vector3(q.x,.74,q.z)+dir*3.3,clock,true)
			20:
				ring(p,r,.028,VIOLET,40)
				for i in 12:
					var d=radial(i*TAU/12)
					strip(p+d*(r-.2),p+d*r,.051,ICE)
				strip(p,p+radial(-clock)*r,.034,Color(VIOLET,.7))
			24:
				var u=clampf(1-t.cd/D.CD[24],0,1)
				ring(p,1.03,.073,SKY,36,clock,u*TAU)
				flare(p+UP*1.85,.3+u*.49,Color(ICE,.8))

func zones(sim,clock:float):
	for z in sim.s.zones:
		var p=sim.point(z.p,.085)
		var r=z.r
		var t=1-z.left/z.total
		match z.k:
			12:
				aura(p,r,Color("34aa23",.36))
				for i in 15:
					var q=p+radial(i*2.4+t*3)*r*.79*sin(i+.71)+UP*(.68+.45*cos(i*7+t*5))
					flare(q,.84,Color("aaff5a",.52),8)
					ring(q,.11,.022,Color(JADE,.81),8)
			13:
				aura(p,r,Color("28104c",.52))
				for j in 5:
					var u=fposmod(j*.2+clock*.81,1)
					ring(p+UP*u*.53,(1-u)*r,.079,Color(VIOLET,.85),22,clock*5+j,4.7)
				flare(p+UP*.57,.51,VIOLET)
			23:
				aura(p,r,Color("ef7016",.35))
				ring(p,r,.055,GOLD,30)
				ring(p,(1-t)*r,.06,ICE,30)
				for j in 4:
					var d=radial(PI*.5*j)
					strip(p+d*r*.7,p+d*r*1.21,.06,FIRE)
				strip(p,p+UP*7,.045,GOLD)
			24:
				ring(p,r*t,.19,Color(SKY,.93),88)
				ring(p+UP*.62,r*t,.056,ICE,88)
				ring(p+UP*.3,r*t,.38,Color("558eff",.49),88)

func bursts(sim,clock:float):
	for trace in sim.pulses:
		var k=trace[0]
		var p=trace[1]
		var q=trace[2]
		var r=trace[3]
		var t=clampf((clock-trace[4])/trace[5],0,1)
		if t>=1: continue
		var a=1-t
		var c=Color(D.TINT[k],a) if k<D.TINT.size() else Color(SKY,a)
		match k:
			D.MINT:
				for j in 9:
					var leaf=p+radial(j*2.4)*t*.96+UP*(t*(4.4+.34*sin(j))-3.8*t*t)
					flare(leaf,.33*a,GOLD)
					strip(leaf-eye.y*.08,leaf+eye.y*.08,.096,Color(GOLD,a))
			3,9,7,19,D.COVER:
				ring(p,r*sqrt(t),.083,c,32)
				if k==3:
					for i in 12: shard(p+radial(i*TAU/12)*r*sqrt(t),UP*.78*a,.095,c)
				flare(p,.88*a,c)
			4,15,D.BOMB:
				if k==D.BOMB: p+=UP*.52
				flare(p,r*a*1.74,Color(FIRE,a))
				flare(p+UP*.21,r*a,Color(GOLD,a))
				ring(p,r*sqrt(t),.12*a,Color(GOLD,a),32)
				for j in 17:
					var d=radial(j*2.4)
					var v=d*r*(.6+.4*sin(j))+UP*(1.4+sin(j))
					var pos=p+v*t-UP*1.7*t*t
					strip(pos,pos+v*.17,.07,Color(GOLD,a))
			6: plume(p,q,clock,false)
			8,17:
				var last=p
				for j in 8:
					var tip=p.lerp(q,(j+1)/8.0)
					if j<7: tip+=eye.x*sin(j*29+t*5)*.17+UP*.1*cos(j*4+t*4)
					strip(last,tip,.16,c)
					strip(last,tip,.036,Color(ICE,a))
					last=tip
				if k==17: ring(q,r*sqrt(t),.06,c,22)
			23:
				strip(p,q,.88*a,Color(FIRE,a))
				strip(p,q,.41*a,Color(GOLD,a))
				strip(p,q,.15*a,ICE)
				flare(p+UP*.6,1.82*a,GOLD)
				ring(p+UP*.21,r*sqrt(t),.16*a,Color(GOLD,a))
			10:
				ring(q+UP*.29,.58*a,.05,c,6,clock*3)
				ring(q-UP*.29,.58*a,.05,c,6,-clock*3)
				strip(q-UP*.65,q+UP*.65,.079,c)
			_:
				if k==16: c.a=.84
				strip(p,q,(.09+.035*r) if k==16 else .105,c)
				strip(p,q,.027,Color(ICE,c.a))
				flare(q,.35,c)
				if k==18:
					for d in [eye.x,eye.y]: strip(q-d*.17,q+d*.17,.061,JADE)

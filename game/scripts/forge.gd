extends RefCounted
const Weapon=preload("res://scripts/weapon.gd")
# Small procedural mesh builder. Each landscape or unit uses one vertex-colour draw call.
var v=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var rng=RandomNumberGenerator.new()
const D=preload("res://scripts/data.gd")
const ICE=Color("c1e7fc")
const WHITE=Color("effaff")
const BLUE=Color("3264a0")
const TRIM=Color("efb560")
const DARK=Color("152944")
const IRON=Color("395572")
const CYAN=Color("41e3ff")
const GLASS=Color("69b9ef")

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color):
	var n=(b-a).cross(c-a).normalized()
	for pt in [a,c,b]:
		v.push_back(pt)
		normals.push_back(n)
		colors.push_back(col)

func quad(a,b,c,d,col):
	tri(a,b,c,col)
	tri(a,c,d,col)

func box(p:Vector3,s:Vector3,col:Color,b:=Basis.IDENTITY):
	var x=b.x*s.x*.5
	var y=b.y*s.y*.5
	var z=b.z*s.z*.5
	quad(p-x+y+z,p+x+y+z,p+x+y-z,p-x+y-z,col)
	quad(p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,col)
	for i in [-1,1]:
		var a=x*i
		var c=z*i
		quad(p-a-y+c,p+a-y+c,p+a+y+c,p-a+y+c,col)
		quad(p+a-y+c,p+a-y-c,p+a+y-c,p+a+y+c,col)

func cone(p:Vector3,r:float,rt:float,h:float,col:Color,sides:=8,axis:=Vector3.UP):
	var up=axis.normalized()
	var x=Vector3.RIGHT if absf(up.x)<.99 else Vector3.FORWARD
	x=(x-up*x.dot(up)).normalized()
	var z=x.cross(up)
	var tip=p+up*h
	for j in sides:
		var q=(j+.5)*TAU/sides
		var a=x*cos(q)+z*sin(q)
		var b=x*cos(q+TAU/sides)+z*sin(q+TAU/sides)
		tri(p+a*r,tip+a*rt,p+b*r,col)
		if rt>0:
			tri(p+b*r,tip+a*rt,tip+b*rt,col)
			tri(tip,tip+b*rt,tip+a*rt,col)
		tri(p,p+a*r,p+b*r,col)

func gem(p:Vector3,r:float,h:float,col:Color):
	cone(p,r,0,h,col,5)
	cone(p,r,0,h*.7,col.darkened(.16),5,Vector3.DOWN)

func pine(p:Vector3,h:float,snow:=true):
	cone(p,.045*h,.03*h,h*.4,Color("564557"),5)
	var green=Color("154154").lerp(Color("317885"),rng.randf()*.7)
	for k in 3:
		var q=p+Vector3.UP*h*(.13+k*.21)
		var r=h*(.255-k*.047)
		cone(q,r,0,h*.46,green,6)
		if snow: cone(q+Vector3.UP*h*.057,r*.86,0,h*.42,ICE,6)

func spire(p:Vector3,h:float,r:float,roof:Color):
	cone(p,r*1.18,r,h*.57,Color("82a8cb"))
	cone(p+Vector3.UP*h*.47,r*1.1,r*1.32,h*.07,BLUE)
	cone(p+Vector3.UP*h*.54,r*1.42,r*1.4,h*.032,TRIM)
	cone(p+Vector3.UP*h*.57,r*1.5,.02,h*.39,roof)
	cone(p+Vector3.UP*h*.66,r*1.21,.015,h*.32,ICE)
	cone(p+Vector3.UP*h*.91,r*.12,.006,h*.17,TRIM)
	for i in 8:
		var b=Basis(Vector3.UP,i*TAU/8)
		box(p+Vector3.UP*h*.39+b.z*r,Vector3(.3*r,.11*h,.12*r),Color("ffda76"),b)
		box(p+Vector3.UP*h*.61+b.z*r*1.28,Vector3(.4*r,.12*h,.14*r),BLUE,b)
		box(p+Vector3.UP*h*.67+b.z*r*1.28,Vector3(.45*r,.018*h,.18*r),TRIM,b)

func house(p:Vector3,r:float,h:float):
	box(p+Vector3.UP*h*.45,Vector3(r,h,r*.85),Color("6881a5"))
	for x in [-1,1]:
		box(p+Vector3(x*r*.25,h+.18*r,0),Vector3(.86*r,.13*r,r*1.1),ICE,Basis(Vector3.BACK,-x*.81))
		for z in [-1,1]:
			box(p+Vector3(x*r*.23,h*.56,z*r*.43),Vector3(.14*r,h*.32,.02),Color("ffcb60"))
		box(p+Vector3(x*r*.51,h*.54,0),Vector3(.02,h*.29,.25*r),Color("ffca5b"))
	box(p+Vector3(r*.29,h+r*.27,r*.24),Vector3(.12,.36,.12),DARK)

func mountain(p:Vector3,h:float,r:float):
	var peak=p+Vector3(rng.randf_range(-.31,.31)*r,h,0)
	var points=[]
	var caps=[]
	for i in 11:
		var a=i*TAU/11
		var pt=p+Vector3(cos(a),0,sin(a))*r*rng.randf_range(.8,1.25)
		points.append(pt)
		caps.append(pt.lerp(peak,rng.randf_range(.31,.77))+Vector3(cos(a),0,sin(a))*.65)
	for i in 11:
		tri(caps[i],peak,caps[i-1],ICE.lerp(WHITE,rng.randf()))
		quad(points[i-1],points[i],caps[i],caps[i-1],Color("5779a3").lerp(Color("243757"),rng.randf()))

func tower(k:int,tier:=1,branch:=0,with_dish:=true):
	var tint=Color(D.TINT[k])
	if k in D.TOOLS:
		match k:
			D.RAFT:
				box(Vector3(0,.38,0),Vector3(1.09,.26,1.09),DARK)
				box(Vector3(0,.53,0),Vector3(1.11,.08,1.11),TRIM)
				for i in 5: box(Vector3(.21*i-.42,.62,0),Vector3(.185,.116,1.03),IRON)
				for x in [-.42,.42]:
					for z in [-.42,.42]: gem(Vector3(x,.71,z),.094,.105,CYAN)
			D.COVER:
				var center=Vector3.UP*.72
				for j in 8:
					var a=Basis(Vector3.UP,TAU*j/8)
					var b=Basis(Vector3.UP,TAU*(j+1)/8)
					tri(center+a.z*.62,center+b.z*.62,center+Vector3.UP*.67,CYAN if j%2 else GLASS)
					tri(center+a.z*.62,center+b.z*.62,center-Vector3.UP*.65,BLUE)
				cone(center,.66,.66,.057,TRIM)
			D.BOMB:
				gem(Vector3.UP*.56,.49,.56,Color("ec4b22"))
				for j in 8:
					var d=Basis(Vector3.UP,TAU*j/8).z
					cone(Vector3.UP*.56+d*.22,.134,.025,.52,TRIM,5,d)
				cone(Vector3.UP*.97,.18,.16,.24,IRON)
				gem(Vector3.UP*1.26,.095,.18,Color("ffcf49"))
		return
	var gold=TRIM if tier>1 else IRON
	cone(Vector3.ZERO,.51,.45,.16,DARK,8)
	cone(Vector3.UP*.1,.48,.46,.055,tint)
	cone(Vector3.UP*.155,.46,.32,.24,BLUE)
	cone(Vector3.UP*.355,.34,.39,.06,gold)
	cone(Vector3.UP*.41,.38,.345,.12,ICE)
	for j in 4+tier:
		var b=Basis(Vector3.UP,j*TAU/(4+tier))
		box(b.z*.34+Vector3.UP*.48,Vector3(.14,.23,.12),gold if tier==3 else GLASS,b)
		box(b.z*.38+Vector3.UP*.51,Vector3(.08,.15,.063),tint,b)
	for j in tier-1: cone(Vector3.UP*(.22+.075*j),.43-.04*j,.43-.04*j,.031,TRIM)
	var root=Vector3.UP*.54
	if k==D.MINT:
		cone(root,.32,.36,.12,TRIM)
		cone(root+Vector3.UP*.12,.30,.20,.13,DARK)
		for j in 6:
			var b=Basis(Vector3.UP,j*TAU/6)
			cone(root+b.z*.325,.08,.065,.33,TRIM,5)
			gem(root+b.z*.325+Vector3.UP*.33,.073,.135,CYAN)
		for j in 4:
			cone(root+Vector3.UP*(.2+.065*j),.23,.23,.045,Color("ffca38"),12)
		var face=root+Vector3.UP*.789
		for i in [-1,1]:
			var axis=Vector3(0,.45,i).normalized()
			cone(face,.33,.33,.062,TRIM,12,axis)
			cone(face+axis*.062,.27,.27,.011,Color("c36e16"),12,axis)
			box(face+axis*.084,Vector3(.23,.23,.048),Color("ffde64"),Basis(Vector3.RIGHT,-i*.425)*Basis(Vector3.BACK,.7854))
	elif k>=29:
		var ring_count=3+(k-29)%5
		var top=root+Vector3.UP*(.49+.085*((k-29)/5))
		cone(root,.24,.11,top.y-root.y,DARK,8)
		gem(top,.25,.39,tint)
		for j in ring_count:
			var b=Basis(Vector3.UP,TAU*j/ring_count)
			var q=root+b.z*.34
			var dir=(top-q).normalized()
			match (k-29)/5:
				0: cone(q,.1,0,.58,tint,5,Vector3.UP+b.z*.31)
				1:
					cone(q,.06,.06,.47,TRIM,6)
					gem(q+Vector3.UP*.54,.1,.18,tint)
				2: box(q+Vector3.UP*.23,Vector3(.165,.79,.099),tint,b*Basis(Vector3.RIGHT,-.38))
				3: cone(q,.115,.07,.55,GLASS,6,dir)
				_: gem(q+Vector3.UP*.44,.14,.4,tint)
		if k>=39:
			cone(top-Vector3.UP*.03,.44,.44,.074,TRIM,ring_count*2)
			cone(top+Vector3.UP*.044,.41,.41,.034,tint,ring_count*2)
	elif k==19:
		# Octagonal recovery deck with twin guide rails and a lit landing cross.
		cone(root,.48,.60,.14,IRON,8)
		cone(root+Vector3.UP*.14,.6,.60,.05,tint,8)
		cone(root+Vector3.UP*.19,.56,.56,.035,DARK,8)
		for signum in [-1,1]:
			box(root+Vector3(.39*signum,.26,0),Vector3(.06,.09,.69),CYAN)
			box(root+Vector3(.15*signum,.237,0),Vector3(.055,.025,.42),WHITE)
			box(root+Vector3(.35*signum,.34,.32),Vector3(.07,.19,.06),TRIM)
		box(root+Vector3(0,.237,0),Vector3(.29,.025,.055),WHITE)
	elif k==11:
		cone(root,.28,.17,.33,WHITE,8)
		cone(root+Vector3.UP*.31,.22,.22,.08,gold,10)
		cone(root+Vector3.UP*.39,.13,.13,.33,IRON,8)
		cone(root+Vector3.UP*.45,.15,.15,.056,CYAN,8)
		if with_dish: dish()
		return
	elif k==7:
		for signum in [-1,1]:
			box(root+Vector3(.31*signum,.32,0),Vector3(.12,.64,.27),IRON)
			box(root+Vector3(.31*signum,.35,.15),Vector3(.07,.53,.05),CYAN)
			gem(root+Vector3(.31*signum,.7,0),.13,.21,tint)
		gem(root+Vector3.UP*.34,.22,.35,tint)
	elif k in Weapon.CANNONS:
		box(root+Vector3.UP*.14,Vector3(.54,.35,.48),DARK)
		box(root+Vector3.UP*.32,Vector3(.42,.065,.48),tint)
		for side in [-1,1]: box(root+Vector3(side*.26,.17,0),Vector3(.12,.34,.53),IRON if k!=2 else WHITE)
		var guns=Weapon.barrel_count(k,branch)
		for g in guns:
			var barrel=Weapon.breech(g,guns)
			var dir=Weapon.AXIS
			var rad=(.158 if k in [4,15] else .11)/sqrt(guns)
			var length=Weapon.length_for(k,tier,branch)
			cone(barrel,rad,rad*.8,length,IRON,8,dir)
			cone(barrel+dir*length*.7,rad*1.24,rad*1.24,.16,gold,8,dir)
			cone(barrel+dir*length*.84,rad*.91,rad,.12,tint,8,dir)
			cone(barrel+dir*(Weapon.opening(length)-.01),rad*.67,rad*.67,.01,DARK,8,dir)
		if k==5:
			for side in [-1,1]: box(root+Vector3(side*.34,.31,-.42),Vector3(.53,.07,.09),TRIM,Basis(Vector3.UP,side*.31))
	elif k==1:
		for i in 8: cone(root+Vector3.UP*i*.075,.085,.085,.075,WHITE if i%2 else tint)
		for i in 8:
			var a=i*PI/8
			cone(root+Vector3(.16-.16*cos(a),.6+.16*sin(a),0),.091,.09,.09,tint if i%2 else WHITE,7,Vector3(sin(a),cos(a),0))
	else:
		cone(root,.25,.12,.27,TRIM)
		gem(root+Vector3.UP*.49,.23+.025*(k%3),.42,tint)
		var count=3+k%5
		for i in count:
			var b=Basis(Vector3.UP,i*TAU/count)
			cone(root+b.z*.26,.085,0,.32+.09*(k%4),gold,5,Vector3.UP+b.z*.31)
		if k in [7,11,13,20,21,24]:
			for j in 14:
				var a=j*TAU/14
				box(root+Vector3(.42*cos(a),.47+.42*sin(a),0),Vector3(.19,.039,.05),tint,Basis(Vector3.BACK,a+PI*.5))
		if k in [3,6,8,12,22]:
			for side in [-1,1]: gem(root+Vector3(.32*side,.42,0),.1,.27,tint)
	for side in [-1,1]:
		var b=Basis(Vector3.FORWARD,side*.32)
		match k:
			4:
				cone(root+Vector3(.31*side,.17,.08),.19,.16,.15,IRON,9,Vector3.RIGHT*side)
				cone(root+Vector3(.46*side,.17,.08),.13,.12,.02,TRIM,9,Vector3.RIGHT*side)
			8,17:
				for bar in 3: box(root+Vector3(.39*side,.23+bar*.17,0),Vector3(.13,.048,.35),tint,b)
			14:
				gem(root+Vector3(.52*side,.68,0),.129,.22,TRIM)
			15:
				box(root+Vector3(side*.28,.33,.01),Vector3(.28,.29,.77),DARK,Basis(Vector3.RIGHT,.33))
				for u in [-1,1]:
					cone(root+Vector3(side*.28+.06*u,.46,-.36),.065,0,.21,tint,6,Vector3(0,.3,-1))
			18:
				box(root+Vector3(0,.44,.29),Vector3(.39,.112,.067),WHITE)
				box(root+Vector3(0,.44,.29),Vector3(.112,.39,.067),WHITE)
			22:
				tri(root+Vector3(0,.43,0),root+Vector3(.77*side,.91,.15),root+Vector3(.66*side,.21,.31),GLASS)
				tri(root+Vector3(0,.43,0),root+Vector3(.66*side,.21,.31),root+Vector3(.27*side,.01,.28),CYAN)
			23:
				cone(root+Vector3(side*.36,.22,0),.09,.055,.76,TRIM,6)
				gem(root+Vector3(side*.36,1.0,0),.08,.28,tint)
			24:
				for j in 3: gem(root+Vector3(side*.5,.25+j*.22,0),.077,.11,TRIM)
	if branch!=0: gem(root+Vector3.UP*1.04,.12,.17,TRIM if branch==1 else CYAN)

# Concave reflector, alternating metal panels, feed horn and perimeter bracing.
func dish():
	var pivot=Vector3.UP*1.24
	var axis=Vector3(0,.62,1).normalized()
	var up=axis.cross(Vector3.RIGHT)
	var socket=pivot+axis*.38
	cone(pivot-axis*.19,.14,.08,.2,IRON,10,axis)
	cone(pivot,.031,.025,.4,TRIM,6,axis)
	gem(socket,.065,.09,Color("57ffc7"))
	for j in 20:
		var a=Vector3.RIGHT*cos(j*TAU/20)+up*sin(j*TAU/20)
		var b=Vector3.RIGHT*cos((j+1)*TAU/20)+up*sin((j+1)*TAU/20)
		var m=pivot+axis*.042+a*.25
		var n=pivot+axis*.042+b*.25
		var p=pivot+axis*.18+a*.49
		var q=pivot+axis*.18+b*.49
		tri(pivot,m,n,BLUE if j%2 else GLASS)
		quad(m,p,q,n,ICE if j%2 else WHITE)
		tri(pivot,n,m,IRON)
		quad(n,q,p,m,BLUE if j%2 else IRON)
		cone(p,.022,.022,p.distance_to(q),CYAN,5,q-p)
		if j%5==0: cone(p,.014,.014,p.distance_to(socket),TRIM,4,socket-p)

func raider():
	var z=Vector3.BACK
	var shell=Color("7d3348")
	var stripe=Color("ff6538")
	cone(-z*.85,.078,.23,.99,DARK,8,z)
	cone(z*.14,.23,.04,.68,shell,8,z)
	box(Vector3(0,.2,.23),Vector3(.21,.105,.36),Color("ffbb50"),Basis(Vector3.RIGHT,.2))
	for signum in [-1,1]:
		var side=Vector3.RIGHT*signum
		var b=Basis(Vector3.UP,signum*.35)
		box(side*.58,Vector3(1.12,.102,.38),shell,b)
		box(side*.58+z*.15,Vector3(1.11,.119,.07),stripe,b)
		box(side*.23-z*.64+Vector3.UP*.115,Vector3(.081,.41,.4),stripe,Basis(z,signum*-.37))
		for j in 2:
			var p=side*(.39+j*.45)-z*(.21+j*.14)
			cone(p,.137,.115,.65,IRON,8,z)
			cone(p,.14,.14,.12,stripe,8,z)
			cone(p,.11,.065,.19,TRIM,8,-z)
			cone(p+z*.65,.115,0,.17,DARK,8,z)
		box(side*.59+Vector3.UP*.119,Vector3(.089,.07,.42),TRIM,b)

func craft(k:int):
	if k==D.RAIDER:
		raider()
		return
	var boss=k in D.BOSS
	var accent=[Color("fa5135"),Color("ffc050"),Color("ed6bc0"),Color("b093ff"),Color("ff6741")][D.chapter(D.aircraft_level(k))]
	var plate=[Color("883e53"),Color("4d4964"),Color("734580"),Color("713652"),Color("be4650")][k%5]
	if k>=25:
		accent=[Color("ffdd56"),Color("ff7d41"),Color("82fff5"),Color("b58aff"),Color("91fb95")][(k-25)%5]
		if k in [30,34,42,49]: accent=Color("ff4e2b")
		if k in [35,37,39]: plate=Color("474689")
	var len=.85+.12*(k%4)
	var width=.49+.09*(k%5)
	var z=Vector3.BACK
	cone(z*-.57*len,.12,.185,len*.64,DARK,6,z)
	cone(z*.02*len,.191,.02,len*.62,plate,6,z)
	cone(z*.4*len,.093,.014,.23*len,accent,6,z)
	box(Vector3(0,.157,.06),Vector3(.17,.12,.32),Color("ff9651"),Basis(Vector3.RIGHT,.29))
	for i in [-1,1]:
		var b=Basis(Vector3.UP,i*(.23+.11*(k%4)))
		var q=Vector3(i*width*.51,0,-.06)
		box(q,Vector3(width,.091,.29),plate,b)
		box(q+Vector3(0,.025,.078),Vector3(width,.07,.06),accent,b)
		q=Vector3(i*width*.85,.04,-.22)
		cone(q-z*.27,.098,.108,.46,DARK,6,z)
		cone(q-z*.14,.104,.114,.15,accent,6,z)
		cone(q+z*.19,.12,0,.17,IRON,6,z)
		cone(q-z*.26,.079,.015,.2,Color("ffbf53"),6,-z)
		box(Vector3(.115*i,.156,-.37),Vector3(.038,.25,.26),accent,Basis(Vector3.BACK,-.32*i))
		if boss or k in [6,17,22,23]:
			box(Vector3(.38*i,.14,.01),Vector3(.21,.19,len*.69),IRON)
			for u in 4: box(Vector3(.38*i,.25,.22-.14*u),Vector3(.15,.03,.06),accent)
	for side in [-1,1]:
		var b=Basis(Vector3.UP,-side*.56)
		match k:
			1,11,20:
				box(Vector3(.47*side,.09,0),Vector3(.11,.127,.65),accent)
				gem(Vector3(.47*side,.1,.26),.095,.17,WHITE)
			2,3,7,13:
				tri(Vector3(0,.07,.44),Vector3(.89*side,.12,-.66),Vector3(.08*side,.16,-.47),plate)
				box(Vector3(.43*side,.13,-.23),Vector3(.08,.08,1.0),accent,Basis(Vector3.UP,side*-.69))
			6,12,16,18,22,23:
				cone(Vector3(side*.35,.01,-.49),.154,.17,1.16,plate,7,z)
				cone(Vector3(side*.35,.01,.67),.17,.015,.18,accent,7,z)
			4:
				for i in 4:
					box(Vector3(side*(.45+.18*i),.12*i-.03,-.12-.15*i),Vector3(.29,.129,.54),plate,b)
					cone(Vector3(side*(.45+.18*i),.12*i-.03,-.39-.15*i),.13,.02,.16,accent,5,-z)
			9:
				cone(Vector3(side*.43,.11,-.84),.16,.38,1.1,plate,8,z)
				cone(Vector3(side*.43,.11,.26),.38,.14,.55,accent,8,z)
				for i in 3: box(Vector3(side*.55,.43,.15-i*.14),Vector3(.35,.061,.086),DARK)
			14:
				for i in 3: gem(Vector3(side*(.66+.19*i),.31+i*.18,-.23*i),.2,.62,accent)
			19:
				cone(Vector3(side*.56,.03,0),.27,.225,.67,DARK)
				cone(Vector3(side*.56,.62,0),.26,.26,.1,accent)
				gem(Vector3(side*.56,.79,0),.18,.43,Color("ffbe50"))
			24:
				box(Vector3(.66*side,.16,-.05),Vector3(.55,.38,1.53),DARK)
				box(Vector3(.66*side,.367,-.05),Vector3(.48,.05,1.4),IRON)
				for i in 7:
					box(Vector3(.85*side,.395,-.64+i*.18),Vector3(.045,.03,.14),accent)
					box(Vector3(.442*side,.395,-.64+i*.18),Vector3(.045,.03,.14),TRIM)
				cone(Vector3(.61*side,.45,-.52),.17,.11,.39,IRON)
				gem(Vector3(.61*side,.84,-.52),.071,.149,accent)
				box(Vector3(.11*side,.2,.66),Vector3(.12,.126,.77),IRON)
	if k>=25:
		var q=Vector3.UP*.18
		for side in [-1,1]:
			var w=Vector3(width*side*.78,.14,0)
			match k:
				25,32,38:
					for i in 3: cone(w+Vector3.UP*.065*i,.184,.184,.052,TRIM if k!=38 else CYAN,10)
				30,34,42,49:
					cone(w-Vector3.BACK*.28,.15,.14,.54,DARK,6,Vector3.BACK)
					cone(w+Vector3.BACK*.26,.143,0,.44,accent,6,Vector3.BACK)
					tri(w,w+Vector3(side*.37,.16,-.67),w+Vector3(0,0,-.5),accent)
				35,37,39:
					tri(Vector3(0,.23,.57),Vector3(1.14*side,.12,-.52),Vector3(0,.16,-.65),plate)
					tri(Vector3(.26*side,.25,.27),Vector3(1.14*side,.13,-.52),Vector3(.41*side,.22,-.18),CYAN)
				29,40,43,46:
					cone(w,.26,.26,.086,accent,8)
					cone(w+Vector3.UP*.086,.184,.184,.05,IRON,8)
					gem(w+Vector3.UP*.13,.085,.18,WHITE)
				_:
					box(w,Vector3(.23,.112,.81),accent,Basis(Vector3.UP,side*.54))
					gem(w+Vector3.UP*.13,.135,.23,accent)
		if k==29:
			box(q+Vector3.UP*.09,Vector3(.41,.057,.12),WHITE)
			box(q+Vector3.UP*.09,Vector3(.12,.057,.41),WHITE)
		else: gem(q+Vector3.UP*.09,.118,.195,accent)
	if boss:
		cone(Vector3.UP*.14,.33,.21,.17,DARK)
		gem(Vector3.UP*.35,.16,.16,accent)

func finish(unlit:=false) -> ArrayMesh:
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.74
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	if unlit: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if not unlit:
		var glow=ShaderMaterial.new()
		glow.shader=preload("res://art/ice.gdshader")
		m.surface_set_material(0,glow)
	else:
		m.surface_set_material(0,mat)
	return m


func hangar():
	# A recessed amber launch bay, screened by a horseshoe of snowy firs.
	var lawn=Color("205550")
	var rim=Color("739389")
	var rust=Color("f87e27")
	box(Vector3(0,.026,0),Vector3(.99,.068,.99),lawn)
	cone(Vector3.UP*.05,.48,.42,.13,DARK,8)
	cone(Vector3.UP*.18,.41,.42,.05,rim,8)
	cone(Vector3.UP*.23,.37,.36,.025,rust,8)
	cone(Vector3.UP*.255,.31,.31,.012,DARK,8)
	for j in 8:
		var b=Basis(Vector3.UP,TAU*j/8)
		box(b.z*.34+Vector3.UP*.26,Vector3(.115,.023,.065),TRIM,b)
	for j in 7:
		var angle=PI*.025+PI*j/6.0
		var p=Vector3(cos(angle)*.48,.055,sin(angle)*.48)
		var h=[.53,.85,.66,1.04,.71,.86,.54][j]
		var col=[Color("15534e"),Color("146454"),Color("269072")][j%3]
		cone(p,.053,.044,h*.48,Color("54362a"),5)
		for index in 3:
			var q=p+Vector3.UP*h*(.17+.238*index)
			var radius=(.25-.046*index)*h
			cone(q,radius,0,h*.49,col.lightened(index*.065),7)
			cone(q+Vector3.UP*h*.16,radius*.7,0,h*.35,ICE,7)
	for side in [-1,1]:
		var p=Vector3(.32*side,.06,.33)
		cone(p,.115,.07,.29,IRON,6)
		cone(p+Vector3.UP*.29,.089,.076,.084,rust,6)
		gem(p+Vector3.UP*.39,.054,.072,TRIM)

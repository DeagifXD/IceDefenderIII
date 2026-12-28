extends Node3D
const Weapon=preload("res://scripts/weapon.gd")
const F=preload("res://scripts/forge.gd")
const D=preload("res://scripts/data.gd")
var camera=Camera3D.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var scene=Node3D.new()
var actors={}
var hangars={}
var visuals
var cache={}
var grid:MeshInstance3D
var ghost:MeshInstance3D
var wall:MeshInstance3D
var patrol:MeshInstance3D
var places=[]
var view="city"
var clock=0.0
var sz=Vector2i(12,8)
var yaw=0.0
var shift=Vector2.ZERO
var zoom=1.0
var backdrop=0
var preview:MeshInstance3D
var angle=0.0
var r=RandomNumberGenerator.new()
var quality=1
var wrecks=[]
var vapor=[]
var banners=[]
var beacons=[]
var auxiliaries=[]
var fog_bank:ShaderMaterial
var decks=0
var escorts={}

func _ready():
	add_child(camera)
	add_child(sun)
	add_child(scene)
	var world=WorldEnvironment.new()
	add_child(world)
	world.environment=env
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ShaderMaterial.new()
	sky.shader=preload("res://art/polar.gdshader")
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("93beed")
	env.ambient_light_energy=.52
	env.fog_sky_affect=.05
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled=true
	env.fog_light_color=Color("87b6da")
	env.fog_density=.011
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure=.93
	sun.rotation_degrees=Vector3(-42,132,0)
	sun.light_color=Color("ffe3bd")
	sun.light_energy=1.46
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=48
	sun.shadow_bias=.03
	camera.current=true
	camera.far=240
	city()

func detail(q:int):
	quality=q
	sun.shadow_enabled=q>0
	get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][q]

func reset(mode:String,chapter:=0):
	for n in scene.get_children():
		scene.remove_child(n)
		n.queue_free()
	actors.clear()
	hangars.clear()
	wrecks.clear()
	vapor.clear()
	banners.clear()
	beacons.clear()
	auxiliaries.clear()
	escorts.clear()
	decks=0
	fog_bank=null
	r.seed=17042+chapter
	places.clear()
	clock=0
	backdrop=chapter
	view=mode
	env.fog_enabled=true
	env.fog_density=.009 if mode!="field" else .002
	env.ambient_light_color=Color(["9ec9fb","87c7ef","92a4e7","e6aaa5","88a6d8"][chapter])
	env.fog_light_color=Color(["8bbbdb","6bb2d4","52598d","d58974","677b9f"][chapter])
	sun.light_color=Color(["ffdfab","ccedff","aab9ff","ffb365","ccd7ff"][chapter])
	sun.light_energy=.85 if chapter!=2 else .56
	if mode=="city":
		env.ambient_light_color=Color("7793b5")
		env.fog_light_color=Color("3d76a2")
		sun.light_color=Color("7cb9ff")
		sun.light_energy=.86
	env.sky.sky_material.set_shader_parameter("horizon",env.fog_light_color)
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.fov=43.0
	shift=Vector2.ZERO
	yaw=0
	zoom=1

func instance(mesh:Mesh,p:=Vector3.ZERO,scale_by:=1.0) -> MeshInstance3D:
	var mi=MeshInstance3D.new()
	mi.mesh=mesh
	scene.add_child(mi)
	mi.position=p
	mi.scale=Vector3.ONE*scale_by
	return mi

func model(k:int,enemy:=false,tier:=1,branch:=0,with_dish:=true):
	var key=[k,enemy,tier,branch,with_dish]
	if not cache.has(key):
		var f=F.new()
		if enemy: f.craft(k)
		else: f.tower(k,tier,branch,with_dish)
		cache[key]=f.finish()
	return cache[key]

func sea(f,z):
	f.box(Vector3(0,z-.16,0),Vector3(180,.25,160),Color("24537b") if backdrop!=3 else Color("c45229"))
	for j in 350:
		f.box(Vector3(r.randf_range(-34,34),z,r.randf_range(-29,25)),Vector3(r.randf_range(.2,2.2),.016,.048),Color("508bb0") if backdrop!=3 else Color("ffb245"))

func ridge(f):
	for i in 34:
		var a=i*TAU/34
		var d=r.randf_range(33,66)
		f.mountain(Vector3(cos(a)*d,-4,sin(a)*d),r.randf_range(9,25),r.randf_range(8,17))
	for j in 19:
		var x=r.randf_range(-35,35)
		var z=r.randf_range(-25,-17)
		f.mountain(Vector3(x,-2,z),r.randf_range(4,10),r.randf_range(4,9))

func city():
	reset("city")
	var f=F.new()
	f.rng.seed=462
	sea(f,-.6)
	ridge(f)
	for i in 3:
		var p=Vector3(4.5,.05+i*.67,-1)
		f.cone(p-Vector3.UP*2,11.0-i*2.4,10.3-i*2.4,2,Color("416796"),18)
		f.cone(p,10.4-i*2.4,10.36-i*2.4,.13,F.ICE,18)
	for j in 56:
		var a=j*2.4
		var d=r.randf_range(3.6,9.6)
		f.house(Vector3(4.5+d*cos(a),.19+.67*floorf((10.3-d)/2.4),-1+d*sin(a)),r.randf_range(.71,1.21),r.randf_range(.62,1.36))
	for i in 15:
		var a=i*TAU/15
		var p=Vector3(4.5+cos(a)*9.85,.09,-1+sin(a)*9.85)
		var b=Basis(Vector3.UP,-a)
		f.box(p+b.z*2+Vector3.UP*.62,Vector3(.41,1.28,4.3),F.BLUE,b)
		f.box(p+b.z*2+Vector3.UP*1.28,Vector3(.51,.14,4.3),F.ICE,b)
		f.spire(p,r.randf_range(2.3,3.6),.57,F.BLUE)
	for i in 11:
		var a=i*TAU/11
		var d=3.6 if i%2 else 2.4
		var p=Vector3(4.5+cos(a)*d,1.48,-1+sin(a)*d)
		f.spire(p,r.randf_range(4.3,7.4),r.randf_range(.6,.94),F.BLUE)
	f.spire(Vector3(4.5,1.5,-1),9.9,1.52,F.BLUE)
	f.gem(Vector3(4.5,12.8,-1),.49,1.06,F.CYAN)
	for side in [-1,1]:
		for j in 42:
			var p=Vector3(side*(r.randf_range(6,19))+2,-.96,r.randf_range(6.8,19))
			f.cone(p,2.7,1.7,1.24,F.ICE)
			f.pine(p+Vector3.UP*.9,r.randf_range(2.6,7))
	for i in 13:
		var p=Vector3(r.randf_range(-17,21),-.61,r.randf_range(10,16))
		f.cone(p,1,.91,.24,F.ICE,6)
	for side in [-1,1]:
		for j in 5:
			var start=Vector3(4.5+side*(1.6+j*1.03),.26,8.82-.095*j*j)
			f.box(start+Vector3.UP*.6,Vector3(.77,1.24,.18),F.IRON)
			f.box(start+Vector3.UP*1.24,Vector3(.79,.12,.23),F.ICE)
			for column in [-1,1]:
				f.box(start+Vector3(column*.29,.58,.12),Vector3(.055,1.21,.06),F.TRIM)
			f.box(start+Vector3(0,.76,.14),Vector3(.26,.78,.037),Color("9e3048"))
			f.gem(start+Vector3(0,.78,.17),.078,.19,F.TRIM)
		f.spire(Vector3(4.5+side*1.45,.15,8.97),3.3,.49,F.BLUE)
		var pole=Vector3(4.5+side*1.45,3.65,8.97)
		f.cone(pole,.027,.023,1.07,F.TRIM)
		banners.append(pole+Vector3.UP*.97)
	f.box(Vector3(4.5,.03,15),Vector3(2.2,.28,14),F.ICE)
	for j in 9:
		for side in [-1,1]:
			var p=Vector3(4.5+side*1.1,.1,9+j*1.4)
			f.cone(p,.12,.08,.78,F.DARK,5)
			f.gem(p+Vector3.UP*.87,.15,.24,Color("ffe194"))
	instance(f.finish())
	patrol=instance(model(5,true))
	move_cam(0)

func map_view(ch:int):
	reset("map",ch)
	var f=F.new()
	sea(f,-.9)
	ridge(f)
	for i in 10:
		var col=i if i<5 else 9-i
		var p=Vector3((col-2)*(3.58 if i<5 else 3.02),0,(-2.27 if i<5 else 3.32)+.27*sin(i*2.2))
		places.append(p+Vector3.UP*1.03)
		f.cone(p-Vector3.UP*1.62,2.16,1.5,1.68,F.IRON,9)
		f.cone(p,1.52,1.4,.22,F.ICE,9)
		f.spire(p+Vector3.UP*.22,1.9,.42,F.BLUE)
		for j in 17:
			var a=j*2.4
			var d=r.randf_range(.68,1.33)
			f.pine(p+Vector3(cos(a)*d,.2,sin(a)*d),r.randf_range(.5,1.3))
	instance(f.finish())
	camera.position=Vector3(0,12,13)
	camera.look_at(Vector3(0,.44,0))

func exhibit(k:int,enemy:bool):
	reset("show")
	var f=F.new()
	sea(f,-.42)
	ridge(f)
	f.cone(Vector3(2,-.9,0),2.7,2.4,1,F.IRON,10)
	f.cone(Vector3(2,.1,0),2.44,2.42,.095,F.TRIM,10)
	f.cone(Vector3(2,.19,0),2.35,2.31,.07,F.ICE,10)
	instance(f.finish())
	preview=instance(model(k,enemy),Vector3(2,1.55 if enemy else .26,0),1.67 if enemy and k in D.BOSS else 2.28)
	camera.position=Vector3(0,4.4,9)
	camera.look_at(Vector3(0,1.45,0))

func workshop(k:int,tier:int,branch:int):
	if view!="workshop":
		reset("workshop")
		var f=F.new()
		sea(f,-1.4)
		ridge(f)
		camera.position=Vector3(0,4.7,10)
		camera.look_at(Vector3(0,1,0))
		var center=camera.project_position(Vector2(1105,246),8.2)-Vector3.UP*.94
		f.cone(center-Vector3.UP*.41,1.42,1.52,.32,F.DARK,12)
		f.cone(center-Vector3.UP*.09,1.52,1.51,.051,F.TRIM,12)
		f.cone(center-Vector3.UP*.039,1.47,1.42,.039,F.IRON,12)
		instance(f.finish())
		preview=instance(model(k,false,tier,branch),center,1.24)
		angle=PI-.98
	else: preview.mesh=model(k,false,tier,branch)
	preview.rotation.y=angle+clock*.32+.4

func field(sim):
	reset("field",D.chapter(sim.level))
	env.fog_enabled=not sim.s.endless
	visuals=preload("res://scripts/fx.gd").new()
	scene.add_child(visuals)
	sz=sim.sz
	var f=F.new()
	var w=sz.x*.5
	var h=sz.y*.5
	sea(f,-.56)
	ridge(f)
	if sim.foggy:
		var plane=PlaneMesh.new()
		plane.size=Vector2(sz.x+9,sz.y+12)
		var layer=instance(plane,Vector3(0,2.5,0))
		fog_bank=ShaderMaterial.new()
		fog_bank.shader=preload("res://art/fog_bank.gdshader")
		fog_bank.set_shader_parameter("noise_tex",preload("res://art/mist.png"))
		fog_bank.set_shader_parameter("half_size",Vector2(sz)*.5)
		layer.material_override=fog_bank
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ground=Color(["c3e2fc","9ed2f4","a3b6ef","ecb69f","aec6ea"][backdrop])
	for x in sz.x:
		for z in sz.y:
			var p=Vector3(x-w+.5,-.032,z-h+.5)
			var cell=Vector2i(x,z)
			if cell in sim.gaps:
				f.box(p-Vector3.UP*.33,Vector3(1,.088,1),Color("1268a2"))
				for j in 4:
					f.box(p+Vector3(r.randf_range(-.36,.36),-.28,r.randf_range(-.44,.44)),Vector3(.23,.015,.025),F.CYAN)
				for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
					if cell+dir in sim.gaps: continue
					var d=Vector3(dir.x,0,dir.y)
					f.box(p+d*.49,Vector3(.065+absf(d.z)*.94,.066,.065+absf(d.x)*.94),F.CYAN)
				continue
			f.box(p-Vector3.UP*.32,Vector3(1,.54,1),F.GLASS)
			f.box(p-Vector3.UP*.045,Vector3(1,.07,1),F.ICE)
			if cell in sim.vents:
				f.box(p,Vector3(.995,.065,.995),Color("80372a"))
				f.cone(p+Vector3.UP*.04,.414,.414,.015,Color("ff7012"),8)
				f.cone(p+Vector3.UP*.055,.27,.27,.01,F.DARK,8)
				for j in 3: f.box(p+Vector3(0,.075,.125*j-.125),Vector3(.32,.018,.053),Color("ffe250"))
				continue
			f.box(p,Vector3(.995,.065,.995),ground.darkened(r.randf()*.05))
			for i in 3:
				f.box(p+Vector3(r.randf_range(-.44,.44),.035,r.randf_range(-.45,.45)),Vector3(.066,.002,.018),F.WHITE)
			if cell in sim.s.thickets:
				if not cache.has("hangar"):
					var bunker=F.new()
					bunker.hangar()
					cache.hangar=bunker.finish()
				hangars[cell]=instance(cache.hangar,p+Vector3.UP*.036)
			elif cell in sim.blocked:
				f.cone(p,.49,.36,.32,F.IRON,7)
				f.cone(p+Vector3.UP*.32,.39,.31,.08,F.WHITE,7)
				for j in 4:
					f.gem(p+Vector3(r.randf_range(-.23,.23),.45,r.randf_range(-.23,.23)),.2,.56*r.randf()+.23,Color("3b9acd") if backdrop!=3 else Color("ec683c"))
	for side in [-1,1]:
		for i in 20:
			var p=Vector3(side*(w+2.4+r.randf_range(0,5)),-1.46,r.randf_range(-h-6,h+3))
			f.cone(p,2.25,1.53,1.65,F.IRON,7)
			f.cone(p+Vector3.UP*1.65,1.6,1.58,.2,F.ICE,7)
			match backdrop:
				0: f.pine(p+Vector3.UP*1.76,r.randf_range(1.3,3.6))
				1:
					var height=r.randf_range(1.3,3.4)
					f.cone(p+Vector3.UP*1.76,1.1,.86,height,F.BLUE,6)
					f.cone(p+Vector3.UP*(height+1.76),.93,.93,.18,F.WHITE,6)
					for j in 4: f.cone(p+Vector3(-side*.89,height+1.75,.24*j-.45),.14,0,height*.77,F.CYAN,6,Vector3.DOWN)
				2:
					f.pine(p+Vector3.UP*1.76,r.randf_range(2.4,4.3),false)
					f.gem(p+Vector3(-side*.91,2.45,0),.19,.86,Color("39f6f9"))
				3:
					var stack=r.randf_range(1.8,3.9)
					f.cone(p+Vector3.UP*1.76,.72,.49,stack,F.DARK)
					f.cone(p+Vector3.UP*(stack+1.33),.6,.6,.16,Color("ffbf30"))
					f.cone(p+Vector3.UP*(stack+1.76),.41,.41,.05,Color("ff6632"))
					vapor.append(p+Vector3.UP*(stack+1.9))
				4:
					f.spire(p+Vector3.UP*1.76,r.randf_range(2.4,4.3),.92,F.BLUE)
		for i in 12:
			var p=Vector3(r.randf_range(-w-8,w+8),-.91,-h-r.randf_range(3.8,9.2))
			f.cone(p,2.4,1.7,1.3,F.ICE)
			f.pine(p+Vector3.UP*.38,r.randf_range(1.1,3.8))
	for i in 3:
		var x=w*(i-1)*.79
		for signum in [-1,1]:
			var p=Vector3(x+signum*.85,-.74,-h-2.15)
			f.cone(p,.48,.22,1.75,F.DARK,5)
			f.gem(p+Vector3.UP*1.27,.16,.35,Color("ff7239"))
			beacons.append(p+Vector3.UP*1.27)
	for j in sz.x+8:
		var p=Vector3(j-w-4,-.62,h+2.4+r.randf())
		f.house(p,1.15,1.22)
		if j%3==0: f.spire(p+Vector3.BACK,3,.66,F.BLUE)
	instance(f.finish())
	f=F.new()
	for i in sz.x:
		var p=Vector3(i-w+.5,0,h+.46)
		f.box(p,Vector3(1,1.08,.78),F.BLUE)
		f.box(p+Vector3.UP*.51,Vector3(.99,.12,.87),F.ICE)
		f.box(p+Vector3(0,.14,.412),Vector3(.8,.067,.05),F.TRIM)
		for j in [-1,1]:
			f.box(p+Vector3(j*.26,.65,.25),Vector3(.29,.28,.27),F.GLASS)
		if i%3==0 or i==sz.x-1:
			f.cone(p,.56,.48,1.03,F.IRON)
			f.cone(p+Vector3.UP*.89,.57,.57,.08,F.TRIM)
			f.cone(p+Vector3.UP*1.03,.58,0,.51,F.ICE)
			f.gem(p+Vector3(0,.53,.47),.1,.24,F.CYAN)
	wall=instance(f.finish())
	f=F.new()
	for x in sz.x+1: f.box(Vector3(x-w,.017,0),Vector3(.024,.008,sz.y),Color("498caf"))
	for z in sz.y+1: f.box(Vector3(0,.017,z-h),Vector3(sz.x,.008,.024),Color("498caf"))
	grid=instance(f.finish(),Vector3.ZERO)
	grid.visible=false
	ghost=instance(model(0))
	ghost.visible=false
	move_cam(0)

func move_cam(dt:float,intro:=0.0):
	clock+=dt
	match view:
		"city":
			camera.position=Vector3(1.6*sin(clock*.09),4.5+.4*sin(clock*.13),25)
			camera.look_at(Vector3(-.7,6.05,-1))
			patrol.position=Vector3(10*sin(.13*clock+.4),8.7+sin(clock*.37),8)
			patrol.rotation.y=PI*.5*cos(.13*clock+.4)
			patrol.rotation.z=sin(.13*clock+.4)*.34
		"show","workshop":
			preview.rotation.y=angle+clock*.32+.4
		"field":
			var base=Vector3(shift.x,.13,shift.y+.77)
			var pitch=deg_to_rad(50.5-25*intro)
			var dist=(sz.y*.79+4.92+maxf(0,sz.x-12)*.077)*zoom*(1-.24*intro)
			camera.fov=40
			camera.position=base+Vector3(sin(yaw+intro*.34)*cos(pitch),sin(pitch),cos(yaw+intro*.34)*cos(pitch))*dist/.728
			camera.look_at(base)

func xy(p:Vector2,h:=.0):
	return camera.unproject_position(Vector3(p.x,h,p.y))

func ground(mouse:Vector2) -> Vector2:
	var p=camera.project_ray_origin(mouse)
	var v=camera.project_ray_normal(mouse)
	var q=p-v*p.y/v.y
	return Vector2(q.x,q.z)

func cell(mouse:Vector2) -> Vector2i:
	return Vector2i((ground(mouse)+Vector2(sz)*.5).floor())

func sync(sim,mouse:Vector2,pick:int,allow:bool,alpha:=1.0):
	var s=sim.s
	var render_time=maxf(0,s.time-sim.STEP*(1-alpha))
	for cell in hangars.keys():
		if cell not in s.thickets:
			hangars[cell].queue_free()
			hangars.erase(cell)
	grid.visible=pick>=0
	ghost.visible=pick in D.ORDER and pick not in D.TOOLS and allow and sim.cooldown(pick)<=0 and sim.free_cell(cell(mouse),pick)
	if ghost.visible:
		var p=sim.pos(cell(mouse),pick)
		var stats=sim.W.at(s.blueprints,pick)
		ghost.mesh=model(pick,false,stats.tier,stats.branch)
		ghost.position=Vector3(p.x,.03,p.y)
		ghost.scale=Vector3.ONE*(1.22 if D.footprint(pick)>1 else .8)
		ghost.transparency=.32
	while decks<s.rafts.size():
		var p=sim.pos(s.rafts[decks],0)
		if not cache.has("deck"):
			var f=F.new()
			f.box(Vector3(0,-.16,0),Vector3(.96,.31,.96),F.DARK)
			f.box(Vector3(0,-.056,0),Vector3(.99,.08,.99),F.TRIM)
			for i in 5: f.box(Vector3(.183*i-.366,-.016,0),Vector3(.16,.044,.92),F.IRON)
			for x in [-.38,.38]:
				for z in [-.38,.38]: f.box(Vector3(x,.01,z),Vector3(.13,.035,.13),F.CYAN)
			cache.deck=f.finish()
		instance(cache.deck,Vector3(p.x,0,p.y))
		decks+=1
	if fog_bank!=null:
		var lamps=PackedVector2Array()
		var radii=PackedVector2Array()
		var beams=PackedVector2Array()
		for t in s.t:
			if t.type==11 and sim.active(t):
				lamps.append(t.p)
				radii.append(Vector2(sim.W.core(t.tier),sim.reach(t)))
				beams.append(Vector2.from_angle(sim.W.bearing(t,render_time)-sim.W.BEAM*.5))
		fog_bank.set_shader_parameter("count",lamps.size())
		lamps.resize(256)
		radii.resize(256)
		beams.resize(256)
		fog_bank.set_shader_parameter("beams",beams)
		fog_bank.set_shader_parameter("lamps",lamps)
		fog_bank.set_shader_parameter("radii",radii)
		fog_bank.set_shader_parameter("clock",render_time)
		fog_bank.set_shader_parameter("visibility",.39 if pick>=0 else 1.17)
		fog_bank.set_shader_parameter("steps",[4,7,10][quality])
	var alive={}
	var tracks={}
	for aircraft in s.e: tracks[aircraft.id]=aircraft
	wall.scale.y=.42+.58*s.hp/s.maxhp
	for enemy in [false,true]:
		for unit in (s.e if enemy else s.t):
			var id=unit.id
			alive[id]=true
			if not actors.has(id): actors[id]=instance(model(unit.type,enemy))
			var node=actors[id]
			var p=unit.p
			if enemy:
				p=unit.get("previous",unit.p).lerp(unit.p,alpha)
				var height=unit.height
				if unit.has("rise"):
					height=lerpf(.13,unit.cruise,smoothstep(0,.95,.95-unit.rise-sim.STEP*(1-alpha)))
				node.position=Vector3(p.x,height+.052*sin(render_time*3+id),p.y)
				if unit.boss: node.rotation.y=sin(render_time*.6)*.2
				elif unit.type==D.RAIDER: node.rotation.y=unit.side*PI*.5
				elif unit.type in [30,49]:
					var delta=unit.p-unit.get("previous",unit.p)
					if delta.length_squared()>.00001: node.rotation.y=atan2(delta.x,delta.y)
				node.rotation.z=sin(render_time*2+id)*.15
				node.scale=Vector3.ONE*((1.92+unit.phase*.13) if unit.boss else .68)
				node.visible=not unit.hidden
				node.transparency=.35 if unit.has("mirror") else 0.0
			else:
				node.mesh=model(unit.type,false,unit.tier,unit.branch,unit.type!=11)
				if unit.type==11:
					if node.get_child_count()==0:
						if not cache.has("dish"):
							var dish=F.new()
							dish.dish()
							cache.dish=dish.finish()
						var antenna=MeshInstance3D.new()
						antenna.mesh=cache.dish
						node.add_child(antenna)
					if sim.active(unit):
						node.get_child(0).rotation.y=PI*.5-sim.W.bearing(unit,render_time)+sim.W.BEAM*.5
				node.position=Vector3(p.x,Weapon.BASE_HEIGHT,p.y)
				var target=tracks.get(unit.get("tracking",-1))
				if target!=null and render_time-unit.fired>.12 and unit.hp>0 and not target.hidden:
					var dest=target.get("previous",target.p).lerp(target.p,alpha)
					var lead=dest+sim.velocity(target)*clampf(p.distance_to(dest)/12,.06,.46)
					var angle=atan2(p.x-lead.x,p.y-lead.y)
					node.rotation.y=lerp_angle(unit.aim,angle,smoothstep(.12,.30,render_time-unit.fired))
				elif target!=null or render_time-unit.get("fired",-10)<.12:
					node.rotation.y=unit.aim
				elif not unit.has("tracking"): node.rotation.y=unit.aim
				node.scale=Vector3.ONE*Weapon.scale_for(unit.type)
				if unit.hp<=0: node.scale.y=.14
				node.transparency=.48 if unit.disabled>0 else .0
	escorts.clear()
	var idx=0
	for tower in s.t:
		if tower.type not in [19,22] or tower.hp<=0: continue
		var dragon=tower.type==22
		if idx>=auxiliaries.size():
			auxiliaries.append(instance(model(1,true)))
		var wing=auxiliaries[idx]
		wing.visible=true
		var key="dragon" if dragon else "drone"
		if not cache.has(key):
			var mesh=F.new()
			if dragon:
				mesh.cone(Vector3(0,0,-.46),.205,.073,1.18,F.BLUE,7,Vector3.BACK)
				mesh.cone(Vector3(0,0,-.5),.18,.087,.36,F.CYAN,5,Vector3.FORWARD)
				mesh.gem(Vector3(0,.026,-.57),.21,.17,F.GLASS)
				mesh.cone(Vector3(0,0,.69),.082,.053,.44,F.BLUE,6,Vector3(.36,.13,1))
				mesh.cone(Vector3(.15,.05,1.09),.055,0,.43,F.CYAN,6,Vector3(-.31,.22,1))
				mesh.gem(Vector3(.057,.12,1.4),.094,.19,F.CYAN)
				for j in 6:
					mesh.cone(Vector3(0,.1,.16*j-.22),.064,0,.21-j*.017,F.CYAN,5,Vector3(0,1,.68))
				for signum in [-1,1]:
					mesh.cone(Vector3(.086*signum,.08,-.59),.069,0,.36,F.TRIM,5,Vector3(.31*signum,.5,.45))
					for j in 2:
						var foot=Vector3(.1*signum,-.06,-.23+j*.54)
						mesh.cone(foot,.075,.035,.29,F.GLASS,6,Vector3(.42*signum,-1,.72))
						mesh.gem(foot+Vector3(.1*signum,-.19,.17),.051,.08,F.TRIM)
					mesh.gem(Vector3(.086*signum,.092,-.76),.042,.106,F.TRIM)
			else:
				mesh.box(Vector3.ZERO,Vector3(.43,.2,.64),F.DARK)
				for signum in [-1,1]:
					mesh.cone(Vector3(.36*signum,0,0),.23,.23,.076,F.CYAN)
					mesh.cone(Vector3(.36*signum,.076,0),.17,.17,.022,F.IRON)
					mesh.box(Vector3(.24*signum,0,0),Vector3(.35,.06,.09),F.TRIM)

					mesh.gem(Vector3(.07*signum,.06,-.29),.059,.06,F.CYAN)
			cache[key]=mesh.finish()
		wing.mesh=cache[key]
		var w=tower.wing
		escorts[tower.id]=wing
		var q=w.prev.lerp(w.p,alpha)
		var a=render_time*(7.6 if dragon else 14.0)+tower.id
		wing.position=Vector3(q.x,lerpf(w.prev_h,w.h,alpha)+.038*sin(a),q.y)
		wing.rotation.y=lerp_angle(w.last,w.yaw,alpha)
		wing.rotation.z=.09*sin(a*.42)
		wing.rotation.x=-.32 if w.breath else 0.0
		wing.scale=Vector3.ONE*(1.16 if dragon else .93)
		if dragon and wing.get_child_count()==0:
			for side in [-1,1]:
				var fin=MeshInstance3D.new()
				wing.add_child(fin)
				var key_side="fin"+str(side)
				if not cache.has(key_side):
					var f=F.new()
					var start=Vector3(0,.1,-.3)
					var tip=Vector3(1.28*side,.1,.04)
					var joint=Vector3(.63*side,.26,-.49)
					var fan=[start,Vector3(.10*side,.09,.35),Vector3(.32*side,.1,.28),Vector3(.5*side,.012,.67),Vector3(.71*side,.06,.26),Vector3(.97*side,.035,.45),Vector3(1.01*side,.035,.09),tip]

					for j in range(1,fan.size()):
						var col=F.CYAN if j%2==0 else Color("2065cb")
						f.tri(joint,fan[j-1],fan[j],col)
						f.tri(joint,fan[j],fan[j-1],col)
						if j%2: f.cone(joint,.036,.013,joint.distance_to(fan[j]),F.ICE,5,fan[j]-joint)
					f.cone(start,.071,.047,start.distance_to(joint),F.ICE,5,joint-start)
					f.cone(joint,.061,0,.28,F.TRIM,5,Vector3(.3*side,.3,-1))
					cache[key_side]=f.finish()
				fin.mesh=cache[key_side]
		for j in wing.get_child_count():
			wing.get_child(j).visible=dragon
			wing.get_child(j).rotation.z=(j*2-1)*(.28+.49*sin(a))
		idx+=1
	for j in range(idx,auxiliaries.size()): auxiliaries[j].visible=false
	visuals.update_view(self,sim,alpha,render_time)
	for id in actors.keys():
		if not alive.has(id):
			actors[id].queue_free()
			actors.erase(id)


func crash(k:int,p:Vector2,h:float):
	var big=k in D.BOSS
	var wreck=instance(model(k,true),Vector3(p.x,h,p.y),1.9 if big else .68)
	wrecks.append([wreck,0.0,1.75 if big else .73,h,r.randf_range(-.8,.8)])

func falling(dt:float):
	for j in range(wrecks.size()-1,-1,-1):
		var data=wrecks[j]
		data[1]+=dt
		var t=data[1]/data[2]
		var node=data[0]
		node.position+=Vector3(data[4]*dt,0,.8*dt)
		node.position.y=data[3]*(1-t*t)
		node.rotation.z=t*5.4
		node.rotation.x=t*1.4
		node.scale*=pow(.32,dt)
		if t>=1:
			node.queue_free()
			wrecks.remove_at(j)

func boss_camera(s,t):
	for e in s.e:
		if not e.boss: continue
		var point=Vector3(e.p.x,e.height,e.p.y)
		var at=point+Vector3(sin(t*2.2)*3,2.4,5.5)
		var k=smoothstep(0,.55,t)*smoothstep(0,.5,2.85-t)
		var turn=Transform3D(Basis.IDENTITY,at).looking_at(point,Vector3.UP)
		camera.transform=camera.transform.interpolate_with(turn,k)
		break

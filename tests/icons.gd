extends SceneTree
const World=preload("res://scripts/world.gd")
func _initialize(): start.call_deferred()
func start():
	var view=SubViewport.new()
	view.size=Vector2i(192,192)
	view.transparent_bg=true
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.msaa_3d=Viewport.MSAA_4X
	root.add_child(view)
	var world=World.new()
	view.add_child(world)
	world.reset("atlas")
	world.env.background_mode=Environment.BG_COLOR
	world.env.fog_enabled=false
	world.camera.position=Vector3(-2.1,2.6,-3.3)
	world.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	world.camera.size=1.91
	world.sun.rotation_degrees=Vector3(-38,-131,0)
	world.sun.light_energy=1.03
	world.env.ambient_light_energy=.81
	var unit=world.instance(world.model(0))
	var sheet=Image.create(1920,2112,false,Image.FORMAT_RGBA8)
	for i in world.D.T.size()+world.D.E.size():
		var enemy=i>=51
		var k=i-51 if enemy else i
		unit.mesh=world.model(k,enemy)
		world.camera.size=2.95 if enemy and (k in world.D.BOSS or k==world.D.RAIDER) else (2.33 if enemy and k>=25 else 2.03)
		world.camera.look_at(Vector3(0,0 if enemy else .69,0))
		unit.rotation.y=2.94 if enemy else 0
		await process_frame
		await RenderingServer.frame_post_draw
		var im=view.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(im,Rect2i(0,0,192,192),Vector2i((i%10)*192,floori(i/10.0)*192))
	sheet.save_png(ProjectSettings.globalize_path("res://art/units.png"))
	quit()

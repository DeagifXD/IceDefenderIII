extends SceneTree
const World=preload("res://scripts/world.gd")
const Battle=preload("res://scripts/battle.gd")
func _initialize(): test.call_deferred()
func snap(n):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.tools/"+n+".png"))
func test():
	var world=World.new()
	root.add_child(world)
	await snap("city")
	var sim=Battle.new()
	sim.setup(0,[0,1,2,3],[0,1,2],[0,0,0,0],false)
	sim.s.money=999
	for i in 4: sim.place(Vector2i(i*2+2,3),i)
	for i in 6: sim.spawn(i,i*.3-.85,0,-2)
	world.field(sim)
	world.sync(sim,Vector2(630,410),0,true)
	await snap("field")
	world.map_view(2)
	await snap("map")
	quit()

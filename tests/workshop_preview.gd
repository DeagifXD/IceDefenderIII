extends SceneTree
# Scripted playthrough of the workshop flow, isolated from player saves.
const Main=preload("res://scripts/main.gd")
const D=preload("res://scripts/data.gd")
var a

func _initialize(): run.call_deferred()

func run():
	a=Main.new()
	a.test=true
	root.add_child(a)
	a.sound.quiet=false
	a.sound.loop_track(2,"wind")
	var b=a.sim
	a.profile.unlocked=44
	a.profile.alloy=420
	a.profile.gems=22
	a.profile.towers=[0,25,22,19,17,18,7,28,8,2]
	a.brief(44)
	a.start()
	a.intro=0
	a.mouse=Vector2(-50,-50)
	b.s.outcome=3
	b.s.kills=98
	b.s.cleared=6
	a.finish()
	a.fade=0
	var cell=Vector2i(9,5)
	for i in 1080:
		match i:
			70: a.mouse=Vector2(828,598)
			97:
				a.action("workshop")
				a.mouse=Vector2(-50,-50)
			169: a.mouse=Vector2(1080,644)
			196: a.action("invest")
			302:
				a.action("invest")
				a.mouse=Vector2(-50,-50)
			386: a.mouse=Vector2(1210,650)
			412: a.action("specialize/2")
			483: a.mouse=Vector2(100,58)
			504: a.action("back")
			548: a.mouse=Vector2(722,519)
			568: a.action("next")
			623: a.mouse=Vector2(108,607)
			672: a.mouse=Vector2(1105,745)
			693:
				a.action("confirm")
				assert(a.page=="battle")
				a.intro=0
				a.world.zoom=.78
				b.s.time=110
				b.s.cleared=2
				b.s.wave=3
				b.s.queue=b.s.queue.filter(func(q):return q[3]>=3)
				while not b.free_cell(cell,22): cell.y+=1
				a.mouse=Vector2(-50,-50)
			726:
				a.action("pick/22")
				a.mouse=a.world.xy(b.pos(cell,0))
			767:
				a.interact()
				assert(b.s.t.size()==1 and b.s.t[0].tier==3 and b.s.t[0].branch==2)
				for j in 5: b.spawn(1 if j%2 else 0,-.18+.09*j,2,-4.2+j*.33)
			802:
				a.interact()
				assert(a.selected!=null)
				a.mouse=Vector2(-50,-50)
			973: a.action("close")
			1063: a.sound.silence()
		await process_frame
	quit()

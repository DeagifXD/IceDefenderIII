extends Node
var channels=[]
var pool=[]
var last={}
var current=""
var layers:AudioStreamSynchronized
var mix=0.0
var volumes=[.68,.8,.52]
var quiet=false

func _ready():
	for j in 14:
		var a=AudioStreamPlayer.new()
		add_child(a)
		if j<3:
			channels.append(a)
		else:
			pool.append(a)
	loop_track(2,"wind")

func loop_track(i:int,title:String,start:=true):
	var a=channels[i]
	a.stop()
	if title=="": return
	a.stream=load("res://sound/"+title+".ogg")
	a.stream.loop=title not in ["victory","loss"]
	a.volume_db=-70
	if not quiet and start: a.play()

func music(title:String):
	if title==current: return
	current=title
	mix=0
	layers=null
	if title.begins_with("snow"):
		# One mixer and one playback clock for both parts, including the loop boundary.
		var player=channels[0]
		player.stop()
		layers=AudioStreamSynchronized.new()
		layers.stream_count=2
		for i in 2:
			var cue=title if i==0 else title.replace("snow","siege")
			var stem=load("res://sound/"+cue+".ogg")
			stem.loop=true
			layers.set_sync_stream(i,stem)
		player.stream=layers
		adjust(0,0)
		if not quiet: player.play()
	else: loop_track(0,title)

func adjust(dt:float,danger:float):
	mix=move_toward(mix,danger,dt*.52)
	if layers!=null:
		layers.set_sync_stream_volume(0,linear_to_db(.75-.13*mix))
		layers.set_sync_stream_volume(1,linear_to_db(maxf(.0001,.55*mix)))
	channels[0].volume_db=linear_to_db(maxf(.0001,volumes[0]*(.75 if layers==null else 1.0)))
	channels[2].volume_db=linear_to_db(maxf(.0001,volumes[2]*.39))

func play(key:String):
	if quiet or volumes[1]<.01: return
	var t=Time.get_ticks_msec()
	if t-last.get(key,-2000)<(85 if key in ["shot","boom","ice"] else 40): return
	last[key]=t
	var a=pool.pop_front()
	pool.append(a)
	a.stream=load("res://sound/"+key+".ogg")
	a.volume_db=linear_to_db(volumes[1]*(.53 if key in ["shot","boom","ice","magic"] else .78))
	a.pitch_scale=randf_range(.89,1.1) if key in ["shot","ice","boom"] else 1.0
	a.play()

func silence():
	quiet=true
	layers=null
	for a in channels+pool:
		a.stop()
		a.stream=null

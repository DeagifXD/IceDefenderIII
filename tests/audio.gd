extends SceneTree
const Sheet=preload("res://scripts/audio.gd")
func _initialize(): run.call_deferred()
func run():
	var sound=Sheet.new()
	root.add_child(sound)
	for key in ["title","victory","loss","boss","snow0","snow1","snow2","snow3","snow4"]:
		sound.music(key)
		sound.adjust(.2,.6)
		await create_timer(.14).timeout
		if not sound.channels[0].playing or sound.channels[0].get_playback_position()<=0:
			printerr("No audio ",key)
			quit(1)
			return
		if key.begins_with("snow"):
			var layers=sound.channels[0].stream
			if not layers is AudioStreamSynchronized or layers.stream_count!=2:
				printerr("No common playback clock ",key)
				quit(1)
				return
			var base=layers.get_sync_stream(0)
			var rhythm=layers.get_sync_stream(1)
			if not is_equal_approx(base.get_length(),rhythm.get_length()) or not base.loop or not rhythm.loop or base==rhythm:
				printerr("Layer mismatch ",key)
				quit(1)
				return
			var prev=layers.get_sync_stream_volume(1)
			sound.adjust(2,1)
			if layers.get_sync_stream_volume(1)<=prev:
				printerr("No dynamic mix ",key)
				quit(1)
				return
			print(key," synchronized, ",base.get_length()," seconds")
	for key in ["tap","pick","shot","build","boom","ice","magic","upgrade","crack","jet","alarm","hit","blizzard","barrage","barrier","timewarp","repair","coin","launch","wing","frost","zap","burst"]:
		sound.play(key)
		await create_timer(.034).timeout
	sound.silence()
	await create_timer(.55).timeout
	print("Audio streams passed")
	quit()

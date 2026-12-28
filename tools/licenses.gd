extends SceneTree

func _initialize():
	var args=OS.get_cmdline_user_args()
	var file=FileAccess.open(args[0] if args.size() else "res://../build/Godot-LICENSE.txt",FileAccess.WRITE)
	if not file:
		printerr("Could not write license file")
		quit(1)
		return
	file.store_string(Engine.get_license_text()+"\n")
	var licenses=Engine.get_license_info()
	file.store_line("\nThird-party components")
	for section in Engine.get_copyright_info():
		file.store_line("\n"+section.name)
		for part in section.parts:
			for author in part.copyright: file.store_line("Copyright "+author)
			file.store_line(part.license)
	for key in licenses:
		file.store_line("\n"+key+"\n"+licenses[key])
	file.close()
	quit()

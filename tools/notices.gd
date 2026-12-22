extends SceneTree

func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_line(Engine.get_license_text())
	for entry in Engine.get_copyright_info():
		f.store_line("\n"+entry.name)
		for part in entry.parts:
			f.store_line("Files: "+", ".join(part.files))
			f.store_line("Copyright: "+"\n".join(part.copyright))
			f.store_line("License: "+part.license)
	var licenses := Engine.get_license_info()
	for key in licenses:
		f.store_line("\n"+key+"\n"+licenses[key])
	f.close()
	quit()

extends SceneTree
## Export the hand-drawn Godot lettering at the game's startup resolution.
func _initialize():
	var mark := preload("res://village/lettering.gd").title()
	if not mark:
		quit(1)
		return
	var banner := mark.get_image()
	banner.clear_mipmaps()
	banner.resize(635,169,Image.INTERPOLATE_LANCZOS)
	var ok := banner.save_png("res://assets/living/start.png")==OK
	print("PASS title" if ok else "FAIL export")
	quit(int(not ok))

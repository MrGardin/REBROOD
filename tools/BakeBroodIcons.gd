extends SceneTree
## Regenerate the seven shop eggs from the same layers after an art edit.
## Run once after importing the SVGs. Existing .import UIDs stay unchanged.
const Art = preload("res://mutations/BroodArt.gd")

func _init() -> void:
	for i in 7:
		var path := "res://mutations/icon%d.png"%i
		var result := Art.shell(1<<i).save_png(path)
		if result!=OK:
			push_error("Could not update "+path)
			quit(1)
			return
	quit()

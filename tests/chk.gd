extends SceneTree
func _init():
	for s in ["res://scripts/Game.gd","res://scripts/Figure.gd","res://scripts/Scenes.gd","res://scripts/Talk.gd","res://scripts/World.gd","res://scripts/Main.gd"]:
		var r = load(s)
		print(s, " ", r != null and r.can_instantiate())
	print("CHECK DONE")
	quit()

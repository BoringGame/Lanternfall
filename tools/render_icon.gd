extends SceneTree
## Build helper: rasterise res://icon.svg to res://icon.png (512x512).
## Godot's boot splash and Windows executable icon only accept a raster image.

func _init() -> void:
	var img := Image.new()
	var err := img.load("res://icon.svg")
	if err != OK:
		printerr("render_icon: cannot load res://icon.svg (error %d)" % err)
		quit(1)
		return
	img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	err = img.save_png("res://icon.png")
	if err != OK:
		printerr("render_icon: cannot write res://icon.png (error %d)" % err)
		quit(1)
		return
	print("render_icon: wrote res://icon.png (%dx%d)" % [img.get_width(), img.get_height()])
	quit(0)

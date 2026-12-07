class_name Finish
## The look of a part the art maker drew in layers: its plain picture with paint, wear and light put over
## it by shaders/finish.gdshader. A picture `name.png` has `name_finish.png` and `name_bumps.png` beside it.

const SHADER := preload("res://shaders/finish.gdshader")
const RUST_FLECKS_PER_M := 55.0   # how fine the rust is on the real part


## A sprite of the layered picture at `path` (without ".png"), with its middle on the node's position.
## `paint` is the colour it is painted, or "" for bare metal. `px_per_m` is the picture's own scale.
static func sprite(path: String, paint: String, px_per_m: float) -> Sprite2D:
	var made := Sprite2D.new()
	made.texture = load(path + ".png")
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	dress(made, path, px_per_m)
	coat(made, paint, 0.0)
	return made


## Whether the picture at `path` (without ".png") has a finish layer, so can be painted and worn.
static func has(path: String) -> bool:
	return ResourceLoader.exists(path + "_finish.png")


## Give a sprite showing the picture at `path` its finish. A picture with no bumps beside it is a finished
## painting: paint and rust go over it and take its own light.
static func dress(picture: Sprite2D, path: String, px_per_m: float) -> void:
	var look := ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter("finish", load(path + "_finish.png"))
	if ResourceLoader.exists(path + "_bumps.png"):
		look.set_shader_parameter("bumps", load(path + "_bumps.png"))
	else:
		look.set_shader_parameter("lit", 1.0)
	look.set_shader_parameter("grain", picture.texture.get_width() / px_per_m * RUST_FLECKS_PER_M)
	picture.material = look


## Paint a layered sprite ("" strips it to bare metal) and wear it: 0 new, 1 mostly rust.
static func coat(picture: Sprite2D, paint: String, wear: float) -> void:
	var look: ShaderMaterial = picture.material
	look.set_shader_parameter("painted", 0.0 if paint == "" else 1.0)
	if paint != "":
		look.set_shader_parameter("paint", Color(paint))
	look.set_shader_parameter("wear", wear)

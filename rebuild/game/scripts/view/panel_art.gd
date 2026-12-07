class_name PanelArt
extends Polygon2D
## The picture of one panel: its outline filled, with its paint, wear and edge shading done by
## shaders/panel.gdshader, and its stencils on top, cut off at its edge. Drawn in the rig's own frame.

const SHADER := preload("res://shaders/panel.gdshader")
const STENCIL := preload("res://shaders/sticker.gdshader")
const STICKERS := "res://art/stickers/"
const FAR_SIDE_DIM := 0.62   # a panel behind the frame is on the rig's far side, in its shade


## Make the picture of a panel as RigModel.panels holds it.
func setup(panel: Dictionary, catalog: PartsCatalog) -> void:
	var outline := PackedVector2Array()
	for point: Vector2 in panel["points"]:
		outline.append(ViewSpace.local(point))
	polygon = outline
	antialiased = true
	clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var stock := catalog.entry("panel_stock", panel["stock"])
	var dim := FAR_SIDE_DIM if panel["behind"] else 1.0
	var edges: Array[Vector4] = []
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		edges.append(Vector4(a.x, a.y, b.x, b.y))
	while edges.size() < RigModel.PANEL_MOST_POINTS:
		edges.append(Vector4.ZERO)
	var look := ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter("edges", edges)
	look.set_shader_parameter("edge_count", outline.size())
	look.set_shader_parameter("painted", 0.0 if panel["paint"] == "" else 1.0)
	if panel["paint"] != "":
		look.set_shader_parameter("paint", Color(panel["paint"]))
	look.set_shader_parameter("bare", Color(String(stock["bare"])))
	look.set_shader_parameter("rusts", 1.0 if stock.get("rusts", true) else 0.0)
	look.set_shader_parameter("wear", panel["wear"])
	look.set_shader_parameter("px_per_m", ViewSpace.PIXELS_PER_METRE)
	look.set_shader_parameter("flecks_per_m", Finish.RUST_FLECKS_PER_M)
	look.set_shader_parameter("rivet_every_m", stock.get("rivet_every_m", 0.0))
	look.set_shader_parameter("dim", dim)
	material = look
	for stuck: Dictionary in panel["stickers"]:
		var art: Texture2D = load(STICKERS + String(catalog.entry("stickers", stuck["art"])["file"]))
		var stencil := Sprite2D.new()
		stencil.texture = art
		stencil.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		stencil.position = ViewSpace.local(stuck["at"])
		stencil.rotation = -deg_to_rad(stuck["turn"])
		stencil.scale = Vector2.ONE * stuck["size"] * ViewSpace.PIXELS_PER_METRE / art.get_width()
		var sprayed := ShaderMaterial.new()
		sprayed.shader = STENCIL
		sprayed.set_shader_parameter("colour", Color(String(stuck["colour"])))
		sprayed.set_shader_parameter("wear", panel["wear"])
		sprayed.set_shader_parameter("flecks_per_px", Finish.RUST_FLECKS_PER_M / ViewSpace.PIXELS_PER_METRE)
		sprayed.set_shader_parameter("dim", dim)
		# a sprite's own pixels run from its middle; the shader wants them in the panel's
		var onto := stencil.transform
		sprayed.set_shader_parameter("onto_panel", Basis(Vector3(onto.x.x, onto.x.y, 0.0), Vector3(onto.y.x, onto.y.y, 0.0), Vector3(onto.origin.x, onto.origin.y, 1.0)))
		stencil.material = sprayed
		add_child(stencil)

class_name HudSkin
## The driving HUD's look: a riveted, rusted scrap-steel plate (art/ui/plate9.png, a nine-slice made from a Krea
## Turbo painting: corner rivets kept, rivet-free stretches for the edges, a darkened recess for the text) drawn at
## any size. Panels use a thick frame, buttons a thin one; a lit button glows amber in its recess.

const TEX := preload("res://art/ui/plate9.png")
const M := 82.0   # the nine-slice margin in the file (px): the whole frame, inner bevel and all (splice_heal.py nine --margin 164 --scale 0.5)

## the plate over rect r, its frame `border` px wide on screen (shrunk to fit a small rect)
static func plate(ci: CanvasItem, r: Rect2, border := 10.0, mod := Color.WHITE) -> void:
	var b: float = minf(border, minf(r.size.x, r.size.y) * 0.32)
	var ts := Vector2(TEX.get_width(), TEX.get_height())
	var sx := [0.0, M, ts.x - M, ts.x]
	var sy := [0.0, M, ts.y - M, ts.y]
	var dx := [r.position.x, r.position.x + b, r.end.x - b, r.end.x]
	var dy := [r.position.y, r.position.y + b, r.end.y - b, r.end.y]
	for j in 3:
		for i in 3:
			var dst := Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j])
			if dst.size.x <= 0.0 or dst.size.y <= 0.0:
				continue
			ci.draw_texture_rect_region(TEX, dst, Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j]), mod)

## a HUD panel: the plate with a thick frame
static func panel(ci: CanvasItem, r: Rect2, border := 10.0) -> void:
	plate(ci, r, border)

## a button: a small plate; lit, its recess glows in `glow`; greyed out, it's dimmed
static func button(ci: CanvasItem, r: Rect2, lit: bool, glow := Color(1.0, 0.65, 0.2), dim := false) -> void:
	plate(ci, r, 5.0, Color(0.55, 0.55, 0.55) if dim else Color.WHITE)
	if lit:
		var inner := r.grow(-4.0)
		ci.draw_rect(inner, Color(glow, 0.28))
		ci.draw_rect(inner, Color(glow, 0.75), false, 1.0)

class_name RepairTool
extends GarageTool
## The workshop's counter: what the road has done to the rig, a job for each single thing that is wrong
## with its price and a button to have that one done, and one button for the lot. Nothing is mended that
## the driver has not asked for: a bent frame can be kept bent, and everything else mended round it.


func title() -> String:
	return "Repairs"


func hint() -> String:
	return "Have one thing put right at a time, or all of it. What you leave stays as it is."


func fill_panel(into: VBoxContainer) -> void:
	var model := garage.model
	var jobs := RigHarm.workshop_jobs(model)
	if jobs.is_empty():
		into.add_child(PanelKit.text(Label.new(), "Nothing on the rig needs the workshop.", 15, PanelKit.INK))
		return
	var money: Variant = garage.purse.call() if garage.purse.is_valid() else null
	if money != null:
		into.add_child(PanelKit.text(Label.new(), "In the book: $%d." % money if money >= 0 else "In the book: you owe $%d." % -money, 15, PanelKit.INK))
	if garage.bent():
		into.add_child(PanelKit.text(Label.new(), "The frame is bent, and can stay bent. Only its tubes cannot be changed until it is straightened.", 14, PanelKit.DIM))
	var all := PanelKit.button("Repair all%s" % _price(garage.price_of("")), garage.repair.bind("", -1))
	all.add_theme_font_size_override("font_size", 18)
	all.custom_minimum_size.y = 38.0
	into.add_child(all)
	for job in jobs:
		var one := PanelKit.button("%s%s" % [job["words"], _price(garage.price_of(job["what"], job["at"]))], garage.repair.bind(job["what"], job["at"]))
		one.alignment = HORIZONTAL_ALIGNMENT_LEFT
		one.custom_minimum_size.y = 32.0
		into.add_child(one)


# A price as it stands on a button: ": $45", ": free", or nothing where nobody is charging.
static func _price(dollars: int) -> String:
	return "" if dollars < 0 else (": free" if dollars == 0 else ": $%d" % dollars)

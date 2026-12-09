class_name RepairTool
extends GarageTool
## The workshop's counter: what the road has done to the rig, a job for each kind of harm with its price
## and a button to have that one done, and one button for the lot. Nothing is mended that the driver has
## not asked for. While the frame is bent this is the only tool the garage hands over (Garage.bent()).


func title() -> String:
	return "Repairs"


func hint() -> String:
	return "Have one thing put right, or all of it. What you leave stays as it is."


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
		into.add_child(PanelKit.text(Label.new(), "The frame is bent: until it is straightened the rig cannot be changed here. It can still be driven.", 14, PanelKit.AMBER))
	var all := PanelKit.button("Repair all%s" % _price(garage.price_of("")), garage.repair.bind(""))
	all.add_theme_font_size_override("font_size", 18)
	all.custom_minimum_size.y = 38.0
	into.add_child(all)
	for job in jobs:
		var one := PanelKit.button("%s%s" % [job["words"], _price(garage.price_of(job["what"]))], garage.repair.bind(job["what"]))
		one.alignment = HORIZONTAL_ALIGNMENT_LEFT
		one.custom_minimum_size.y = 32.0
		if job["cannot"] != "":
			one.disabled = true
			one.text += "  (%s)" % job["cannot"]
		into.add_child(one)


# A price as it stands on a button: ": $45", ": free", or nothing where nobody is charging.
static func _price(dollars: int) -> String:
	return "" if dollars < 0 else (": free" if dollars == 0 else ": $%d" % dollars)

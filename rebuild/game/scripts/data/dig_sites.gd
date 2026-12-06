class_name DigSites
extends RefCounted
## Every digging the player has made, kept by its place in the world so that it is there again whenever a
## drive passes that way. A site is one run of dug ground; its cells are kept from the lie of the ground at
## its first column, so it sits right on ground that has since been retuned or rescaled.

const FORMAT := 1
const APART := 100   # columns of untouched ground that part one site from the next (20 m)

var sites: Array[Dictionary] = []   # { place: where its first column is (see GroundSource.place_of), cells: [[across, up, what], ...] }
var _path := ""
var _laid: Array[Dictionary] = []   # the sites that are on the ground being driven now


static func load_saved(path: String) -> DigSites:
	var kept := DigSites.new()
	kept._path = path
	if not FileAccess.file_exists(path):
		return kept
	var data: Variant = JsonFile.read(path)
	if data == null:
		return kept
	if int(data.get("format", 0)) != FORMAT:
		push_error("%s: this build reads diggings format %d" % [path, FORMAT])
		return kept
	kept.sites.assign(data["sites"])
	return kept


func save() -> bool:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % _path)
		return false
	file.store_string(JSON.stringify({ "format": FORMAT, "sites": sites }, "", false, true))
	return true


## Lay every kept site that is on this ground into its diggings. Call once as a drive begins.
func lay_on(ground: GroundSource, front: FrontGround) -> void:
	_laid.clear()
	for site in sites:
		var x := ground.x_of(site["place"])
		if is_nan(x):
			continue
		front.diggings.add_rows(site["cells"], _first_cell(front, floori(x / Diggings.CELL)))
		_laid.append(site)


## Take the diggings as they are now in place of the sites that were laid on this ground. Sites elsewhere
## are left as they were.
func take_from(ground: GroundSource, front: FrontGround) -> void:
	var elsewhere := sites.filter(func(site: Dictionary) -> bool: return not _laid.has(site))
	_laid.clear()
	var rows := front.diggings.to_rows()
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var first := Vector2i.ZERO
	var last_column := 0
	var site := {}
	for row: Array in rows:
		if site.is_empty() or row[0] - last_column > APART:
			var place := ground.place_of(Diggings.middle(row[0]))
			if place.is_empty():
				return   # ground that is nowhere that lasts keeps nothing
			first = _first_cell(front, row[0])
			site = { "place": place, "cells": [] }
			_laid.append(site)
		site["cells"].append([row[0] - first.x, row[1] - first.y, row[2]])
		last_column = row[0]
	sites = elsewhere + _laid


## Where on the map there are diggings, as [longitude, latitude] pairs.
func on_map() -> Array[Vector2]:
	var places: Array[Vector2] = []
	for site in sites:
		if site["place"].has("lon"):
			places.append(Vector2(site["place"]["lon"], site["place"]["lat"]))
	return places


# The cell a site's cells are counted from: its first column, and the highest row there that is ground.
func _first_cell(front: FrontGround, column: int) -> Vector2i:
	return Vector2i(column, floori(front.surface(Diggings.middle(column)) / Diggings.CELL - 0.5))

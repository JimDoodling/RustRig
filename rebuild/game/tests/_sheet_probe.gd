extends SceneTree
## Dev probe: how fast the map answers, on one thread and on many, and what it holds.
## godot --headless --path rebuild/game -s tests/_sheet_probe.gd -- [--pack=north_america]

var _map: MapData
var _ids := {}
var _lock := Mutex.new()


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var t := Time.get_ticks_msec()
	_map = MapData.load_pack(args.get("pack", "australia"))
	print("%s opened in %d ms; main thread is number %d" % [_map.name, Time.get_ticks_msec() - t, OS.get_thread_caller_id()])
	var lon := lerpf(_map.west, _map.east, 0.52)
	var lat := lerpf(_map.north, _map.south, 0.5)
	t = Time.get_ticks_usec()
	_map.height_at(lon, lat)
	print("first height (reads a sheet): %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	t = Time.get_ticks_usec()
	var sum := 0.0
	for n in 200000:
		sum += _map.height_at(lon + n * 1e-6, lat)
	print("200,000 heights on one thread: %.2f us each" % ((Time.get_ticks_usec() - t) / 200000.0))
	t = Time.get_ticks_usec()
	for n in 200000:
		sum += _map.surface_at(lon + n * 1e-6, lat)
	print("200,000 surfaces: %.2f us each" % ((Time.get_ticks_usec() - t) / 200000.0))
	t = Time.get_ticks_usec()
	var group := WorkerThreadPool.add_group_task(_work.bind(lon, lat), 8, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(group)
	print("8 x 200,000 heights on the pool: %.2f us each; thread numbers %s" % [(Time.get_ticks_usec() - t) / 1600000.0, _ids.keys()])
	t = Time.get_ticks_msec()
	var across := 0
	for j in 60:
		for i in 110:
			var x := lerpf(_map.west, _map.east, (i + 0.5) / 110.0)
			var y := lerpf(_map.north, _map.south, (j + 0.5) / 60.0)
			sum += _map.height_at(x, y) + _map.surface_at(x, y) + _map.land_colour(x, y).r
			across += 1
	var held := 0.0
	var loads := 0
	for layer in _map.layers():
		held += layer.held_mb()
		loads += layer.loads
	print("%d places right across the map in %d ms: %d sheets read, %.0f MB held (heights %.0f of %.0f)" % [across, Time.get_ticks_msec() - t, loads, held, _map.layers()[0].held_mb(), _map.layers()[0].most_mb()])
	print("memory: %.0f MB static" % (OS.get_static_memory_usage() / 1048576.0))
	quit(0)


func _work(_n: int, lon: float, lat: float) -> void:
	_lock.lock()
	_ids[OS.get_thread_caller_id()] = true
	_lock.unlock()
	var sum := 0.0
	for n in 200000:
		sum += _map.height_at(lon + n * 1e-6, lat - _n * 0.5)

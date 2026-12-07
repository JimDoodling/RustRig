class_name Prof
extends RefCounted
## Times the parts of a frame, for the measuring run (PerfRun). Off, as it is in play, a mark does nothing.
## start() where a stretch of work begins, then mark(name) after each part of it. The run can also have one
## job left out for a while (`without`), to find out what that job costs on the graphics card's side.

static var on := false
static var without := ""   # a job the measuring run has the game leave out for a stage, to see what it costs: see PerfRun.STAGES
static var parts := {}   # what each part has taken since the measuring run last looked, in microseconds
static var _last := 0


static func start() -> void:
	if on:
		_last = Time.get_ticks_usec()


static func mark(part: String) -> void:
	if on:
		var now := Time.get_ticks_usec()
		parts[part] = parts.get(part, 0) + now - _last
		_last = now

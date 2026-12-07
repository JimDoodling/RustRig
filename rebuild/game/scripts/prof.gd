class_name Prof
extends RefCounted
## Times the parts of a frame, for the measuring run (PerfRun). Off, as it is in play, a mark does nothing.
## start() where a stretch of work begins, then mark(name) after each part of it.

static var on := false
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

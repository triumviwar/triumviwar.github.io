class_name TickPace
extends Node
## WHEN THE GAME IS BUSY (perf-late-game, docs/perf_late_game.md): how many of the game's ticks one frame may run
## (Engine.max_physics_steps_per_frame), worked out every frame from how long the last frame and its ticks took.
##
## The game ticks 30 times a second whatever the frame rate. Before, a frame that took 250 ms made the engine run up to 8
## ticks in the next frame to catch up, which took longer still: the "spiral" of the owner's late game on Frostfang
## (0.38.286: 6.8 ticks a frame, 4 frames a second at 12:00, a still picture for a quarter of a second at a time).
## Now (Settings.busy_slow, SLOW DOWN, the default):
##   - normally a frame may run 2 ticks (more at a faster game speed): a short hitch is caught up at once;
##   - when the last frame was long (over SLOW_MS) and the game's ticks were most of it (TICK_SHARE), the computer can't
##     keep up with the game at all: one tick a frame. The game goes slower than the clock (it would anyway: there is no
##     time for more), and the picture comes as often as it can instead of in rare jerks;
##   - a frame long because of the drawing (a slow graphics chip) keeps the 2 ticks: the game keeps its pace.
## Never on a headless program (the ranked match server, the study tools) unless a tool asks (Settings.steps_cap_force).
## The game plays out the same either way: a tick is always 1/30 s of game time, only how many come in a frame changes.

const SLOW_MS := 50.0
const TICK_SHARE := 0.5

static var last_frame_ms := 0.0
static var last_tick_ms := 0.0

var _t0 := 0
var _sum := 0
var _frame_t := 0


class _End extends Node:
	var pace: TickPace

	func _ready() -> void:
		process_physics_priority = 1000000      # (the last thing in each tick)
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _physics_process(_delta: float) -> void:
		pace._sum += Time.get_ticks_usec() - pace._t0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -1000000         # (the first thing in each tick)
	process_priority = -1000000                 # (the first thing in each frame's own work, after its ticks)
	var e := _End.new()
	e.pace = self
	add_child(e)


func _physics_process(_delta: float) -> void:
	_t0 = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _frame_t > 0:
		last_frame_ms = (now - _frame_t) / 1000.0
	_frame_t = now
	last_tick_ms = _sum / 1000.0
	_sum = 0
	var cap := Settings.steps_cap(last_frame_ms, last_tick_ms)
	if Engine.max_physics_steps_per_frame != cap:
		Engine.max_physics_steps_per_frame = cap

class_name ComboRingMinigame
extends Minigame
## Timing minigame: an outer ring shrinks onto a fixed inner circle. Press SPACE / E /
## click the moment the ring lands on the circle.
##
## Rules
##  - Hitting inside `hit_window` seconds of the perfect moment = a hit, and the streak
##    grows. Anything else (too early, too late, or letting the ring pass) breaks the
##    streak back to 0 — in the ventilation room that is the dirt coming back.
##  - The minigame ends successfully once the streak reaches `target_streak` in a row.
##  - Each new ring is a little faster, so a full streak keeps getting tenser.
##
## Everything is drawn in code, so there is no scene file to keep in sync.
##
## Usage (standard Minigame contract):
##     var mg := ComboRingMinigame.new()
##     parent.add_child(mg)
##     mg.target_streak = 5
##     mg.start()
##     var r: Dictionary = await mg.finished   # success, streak, hits, misses

## Fires on every attempt. `streak` is the streak after this attempt.
signal attempt(hit: bool, streak: int)
## Fires when a streak is broken, so the room can put its dirt back.
signal streak_broken(at: int)

## How many perfect presses in a row are needed.
@export var target_streak := 5
## Seconds the ring takes to close in on the circle (first ring).
@export var approach_time := 1.6
## Each ring after a hit is this much quicker (multiplier).
@export var speed_up := 0.92
## Fastest the ring is ever allowed to get, in seconds.
@export var min_approach_time := 0.9
## Press within this many seconds of the perfect moment to count as a hit.
@export var hit_window := 0.16
## Pause after an attempt before the next ring starts.
@export var beat_pause := 0.55
## Radius of the inner circle.
@export var inner_radius := 26.0
## Radius the outer ring starts at.
@export var outer_radius := 92.0

var streak := 0
var hits := 0
var misses := 0
var best_streak := 0

var _ring_time := 0.0        ## seconds the current ring has been closing in
var _current_approach := 0.0 ## approach time of the current ring
var _waiting := 0.0          ## pause left before the next ring
var _ring_active := false
var _flash := 0.0            ## white pop right after a press
var _flash_hit := false
var _label: Label
var _hint: Label
var _pips: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func start(cfg: Resource = null) -> void:
	streak = 0
	hits = 0
	misses = 0
	best_streak = 0
	_current_approach = approach_time
	_ring_time = 0.0
	_ring_active = false
	_waiting = 0.3
	super.start(cfg)
	_refresh_ui()


func _process(delta: float) -> void:
	if not running:
		return
	_flash = maxf(_flash - delta * 3.0, 0.0)
	if not _ring_active:
		_waiting -= delta
		if _waiting <= 0.0:
			_ring_active = true
			_ring_time = 0.0
		queue_redraw()
		return
	_ring_time += delta
	# Ring went past the circle without a press.
	if _ring_time > _current_approach + hit_window:
		_resolve(false)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not running or not _ring_active:
		return
	var pressed: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") \
		or event.is_action_pressed("attack") \
		or (event is InputEventMouseButton and event.pressed
			and event.button_index == MOUSE_BUTTON_LEFT)
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	press()


## Public so a test can drive the minigame without real input.
func press() -> void:
	if not running or not _ring_active:
		return
	_resolve(absf(_ring_time - _current_approach) <= hit_window)


func _resolve(hit: bool) -> void:
	_ring_active = false
	_waiting = beat_pause
	_flash = 1.0
	_flash_hit = hit
	if hit:
		hits += 1
		streak += 1
		best_streak = maxi(best_streak, streak)
		_current_approach = maxf(_current_approach * speed_up, min_approach_time)
	else:
		misses += 1
		if streak > 0:
			streak_broken.emit(streak)
		streak = 0
		# Broken streak: back to the starting (easiest) speed.
		_current_approach = approach_time
	attempt.emit(hit, streak)
	_refresh_ui()
	queue_redraw()
	if streak >= target_streak:
		_finish({
			"success": true,
			"streak": streak,
			"hits": hits,
			"misses": misses,
			"best_streak": best_streak,
		})


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if not running:
		return
	var c := size / 2.0
	# Inner circle: the target.
	var inner_col := Color(0.4, 0.8, 1.0, 0.25)
	if _flash > 0.0:
		inner_col = (Color(0.5, 1.0, 0.6, 0.6) if _flash_hit
			else Color(1.0, 0.4, 0.4, 0.6)).lerp(inner_col, 1.0 - _flash)
	draw_circle(c, inner_radius, inner_col)
	draw_arc(c, inner_radius, 0.0, TAU, 48, Color(0.75, 0.9, 1.0, 0.95), 2.0, true)

	if not _ring_active:
		return
	# Outer ring closing in. Its colour warms up as the perfect moment nears.
	var t := clampf(_ring_time / maxf(_current_approach, 0.01), 0.0, 1.4)
	var r := lerpf(outer_radius, inner_radius, minf(t, 1.0))
	var near := clampf(1.0 - absf(_ring_time - _current_approach) / maxf(hit_window * 3.0, 0.01), 0.0, 1.0)
	var col := Color(0.6, 0.75, 1.0).lerp(Color(1.0, 0.95, 0.5), near)
	draw_arc(c, maxf(r, 2.0), 0.0, TAU, 56, col, 3.0, true)


# ------------------------------------------------------------------ ui

func _build_ui() -> void:
	_hint = Label.new()
	_hint.text = "Tekan SPASI / E tepat saat lingkaran luar menyentuh lingkaran tengah"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_font_size_override("font_size", 6)
	_hint.add_theme_color_override("font_color", Color(0.8, 0.88, 1.0, 0.9))
	_hint.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08))
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.anchor_left = 0.0
	_hint.anchor_right = 1.0
	_hint.offset_left = 20.0
	_hint.offset_right = -20.0
	_hint.offset_top = -22.0
	_hint.offset_bottom = -4.0
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 8)
	_label.add_theme_color_override("font_color", Color(1, 0.92, 0.6))
	_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.08))
	_label.add_theme_constant_override("outline_size", 4)
	_label.anchor_right = 1.0
	_label.offset_top = 4.0
	_label.offset_bottom = 16.0
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_pips = row
	_pips.anchor_right = 1.0
	_pips.offset_top = 16.0
	_pips.offset_bottom = 26.0
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pips)


func _refresh_ui() -> void:
	if _label == null:
		return
	_label.text = "COMBO  %d / %d" % [streak, target_streak]
	for child in _pips.get_children():
		child.queue_free()
	for i in target_streak:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(8, 8)
		pip.color = Color(1, 0.85, 0.35) if i < streak else Color(1, 1, 1, 0.18)
		_pips.add_child(pip)

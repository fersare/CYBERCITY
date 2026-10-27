class_name CombatGestureInput
extends RefCounted

signal action_requested(action: String)
signal tap_requested(point: Vector2)

# Coordinates are in the native arena, so thresholds are identical at both viewports.
const SWIPE_DISTANCE := 48.0
const TAP_SLOP := 18.0
const HOLD_SECONDS := 0.24
const AXIS_DOMINANCE := 1.2

var pointer_id := -1
var origin := Vector2.ZERO
var position := Vector2.ZERO
var age := 0.0
var peak_distance := 0.0
var cover_active := false
var spent := false

func begin(id: int, point: Vector2) -> bool:
	if pointer_id != -1: return false
	pointer_id = id
	origin = point
	position = point
	age = 0.0
	peak_distance = 0.0
	cover_active = false
	spent = false
	return true

func advance(delta: float) -> void:
	if pointer_id == -1 or spent or cover_active: return
	age += maxf(0.0, delta)
	if age >= HOLD_SECONDS and peak_distance <= TAP_SLOP:
		cover_active = true
		action_requested.emit("guard_start")

func move(id: int, point: Vector2) -> void:
	if id != pointer_id or pointer_id == -1: return
	position = point
	var travel := point - origin
	peak_distance = maxf(peak_distance, travel.length())
	if spent: return
	if cover_active and peak_distance > TAP_SLOP:
		cover_active = false
		action_requested.emit("guard_end")
	if absf(travel.y) >= SWIPE_DISTANCE and absf(travel.y) >= absf(travel.x) * AXIS_DOMINANCE:
		spent = true
		action_requested.emit("attack" if travel.y < 0.0 else "dodge")
	elif absf(travel.x) >= SWIPE_DISTANCE and absf(travel.x) >= absf(travel.y) * AXIS_DOMINANCE:
		spent = true
		if travel.x < 0.0: action_requested.emit("parry")

func end(id: int, point: Vector2, canceled := false) -> void:
	if id != pointer_id or pointer_id == -1: return
	if canceled:
		cancel()
		return
	move(id, point)
	var was_cover := cover_active
	if cover_active: action_requested.emit("guard_end")
	var is_tap := not spent and not was_cover and age < HOLD_SECONDS and peak_distance <= TAP_SLOP
	pointer_id = -1
	cover_active = false
	spent = true
	if is_tap: tap_requested.emit(point)

func cancel() -> void:
	if cover_active: action_requested.emit("guard_end")
	pointer_id = -1
	cover_active = false
	spent = true

func hold_progress() -> float:
	if pointer_id == -1 or spent or peak_distance > TAP_SLOP: return 0.0
	return clampf(age / HOLD_SECONDS, 0.0, 1.0)

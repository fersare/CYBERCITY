class_name WorldClock
extends RefCounted

const MINUTES_PER_DAY: int = 24 * 60

var total_minutes: int = 0


func _init(starting_minutes: int = 0) -> void:
	total_minutes = maxi(starting_minutes, 0)


func advance_by_action(minutes: int) -> bool:
	if minutes <= 0:
		return false
	total_minutes += minutes
	return true


func reset(minutes: int = 0) -> void:
	total_minutes = maxi(minutes, 0)


func day_number() -> int:
	return (total_minutes / MINUTES_PER_DAY) + 1


func formatted_time() -> String:
	var minutes_today: int = total_minutes % MINUTES_PER_DAY
	var hours: int = minutes_today / 60
	var minutes: int = minutes_today % 60
	return "DAY %02d  %02d:%02d" % [day_number(), hours, minutes]

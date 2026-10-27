extends RefCounted

## Frontend time is real local time, deliberately independent of a saved life.
static func period_for_hour(hour: int) -> String:
	hour = posmod(hour, 24)
	if hour >= 5 and hour < 9: return "dawn"
	if hour >= 9 and hour < 17: return "day"
	if hour >= 17 and hour < 20: return "sunset"
	return "night"


static func current() -> Dictionary:
	var now := Time.get_datetime_dict_from_system(false)
	return {"period": period_for_hour(int(now.hour)), "clock": "%02d:%02d" % [now.hour, now.minute]}

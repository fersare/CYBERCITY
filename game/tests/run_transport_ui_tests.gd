extends SceneTree

## Covers the transport authorization surface in isolation.  The control gets
## only a copied display context, never a LifeState or a TravelService, so these
## checks also protect the boundary that makes the later charge atomic.

var _checks: int = 0
var _failures: int = 0
var _host: Control
var _authorizer: NexusTransportAuthorizer
var _authorized_contexts: Array[Dictionary] = []
var _cancel_count: int = 0


func _initialize() -> void:
	root.size = Vector2i(720, 1280)
	_host = Control.new()
	_host.name = "TransportAuthorizationTestHost"
	_host.size = Vector2(720.0, 1280.0)
	root.add_child(_host)
	_authorizer = NexusTransportAuthorizer.new()
	_authorizer.name = "TransportAuthorizerUnderTest"
	_host.add_child(_authorizer)
	_authorizer.authorized.connect(_on_authorized)
	_authorizer.cancelled.connect(_on_cancelled)
	await process_frame
	await process_frame
	await _test_card_swipe_authorizes_without_mutating_life()
	await _test_vehicle_key_turn_authorizes_once()
	await _test_incomplete_gestures_do_not_authorize_or_mutate_life()
	await _test_insufficient_credits_rejects_without_mutating_life()
	await _test_cancellation_and_duplicate_input()
	_host.queue_free()
	await process_frame
	if _failures == 0:
		print("PASS: %d transport authorization UI checks" % _checks)
	else:
		printerr("FAIL: %d of %d transport authorization UI checks" % [_failures, _checks])
	quit(_failures)


func _test_card_swipe_authorizes_without_mutating_life() -> void:
	var life := LifeState.create_new(930001)
	life.economy["credits"] = 99
	var before: String = CanonicalJson.stringify(life.to_dict())
	var received_before: int = _authorized_contexts.size()
	_authorizer.request_trip(_trip_context("metro", 18, 99), null)
	await process_frame
	_swipe_card()
	await create_timer(1.70).timeout
	_expect_equal(_authorized_contexts.size() - received_before, 1, "metro card swipe authorizes exactly once")
	_expect_equal(str(_authorized_contexts.back().get("mode_id", "")), "metro", "metro authorization preserves its mode context")
	_expect_equal(int(_authorized_contexts.back().get("fare", -1)), 18, "metro authorization preserves its fare context")
	_expect_equal(CanonicalJson.stringify(life.to_dict()), before, "card authorizer does not mutate Life or debit credits")
	_expect_equal(_authorizer._state, &"approved", "successful card swipe enters the approved state")
	_authorizer.dismiss()
	_expect_true(not _authorizer.is_open(), "approved card terminal can be dismissed silently by its owner")


func _test_vehicle_key_turn_authorizes_once() -> void:
	var life := LifeState.create_new(930002)
	life.economy["credits"] = 72
	var before: String = CanonicalJson.stringify(life.to_dict())
	var received_before: int = _authorized_contexts.size()
	_authorizer.request_trip(_trip_context("vehicle", 12, 72), null)
	await process_frame
	_turn_key_right()
	await create_timer(1.48).timeout
	_expect_equal(_authorized_contexts.size() - received_before, 1, "90 degree vehicle key turn authorizes exactly once")
	_expect_equal(str(_authorized_contexts.back().get("mode_id", "")), "vehicle", "vehicle authorization preserves its mode context")
	_expect_true(_authorizer._turn_degrees >= NexusTransportAuthorizer.IGNITION_TARGET - 0.1, "key reaches the 90 degree ignition target")
	_expect_equal(CanonicalJson.stringify(life.to_dict()), before, "ignition authorizer does not mutate Life or debit credits")
	_authorizer.dismiss()


func _test_incomplete_gestures_do_not_authorize_or_mutate_life() -> void:
	var life := LifeState.create_new(930004)
	life.economy["credits"] = 72
	var before: String = CanonicalJson.stringify(life.to_dict())
	var received_before: int = _authorized_contexts.size()
	_authorizer.request_trip(_trip_context("metro", 12, 72), null)
	await process_frame
	_swipe_card(NexusTransportAuthorizer.CARD_THRESHOLD * 0.45)
	await process_frame
	_expect_equal(_authorizer._state, &"ready", "short card swipe stays ready and does not enter payment validation")
	_expect_equal(_authorized_contexts.size() - received_before, 0, "short card swipe does not authorize a trip")
	_authorizer.dismiss()

	received_before = _authorized_contexts.size()
	_authorizer.request_trip(_trip_context("vehicle", 12, 72), null)
	await process_frame
	_turn_key_right(42.0)
	await process_frame
	_expect_equal(_authorizer._state, &"ready", "incomplete key turn stays ready and does not start ignition")
	_expect_equal(_authorized_contexts.size() - received_before, 0, "incomplete key turn does not authorize a trip")
	_expect_equal(CanonicalJson.stringify(life.to_dict()), before, "incomplete transport gestures leave Life and credits unchanged")
	_authorizer.dismiss()


func _test_insufficient_credits_rejects_without_mutating_life() -> void:
	var life := LifeState.create_new(930003)
	life.economy["credits"] = 4
	var before: String = CanonicalJson.stringify(life.to_dict())
	var received_before: int = _authorized_contexts.size()
	_authorizer.request_trip(_trip_context("taxi", 35, 4), null)
	await process_frame
	_swipe_card()
	await create_timer(0.95).timeout
	_expect_equal(_authorized_contexts.size() - received_before, 0, "insufficient funds never authorize a taxi terminal")
	_expect_equal(_authorizer._state, &"rejected", "insufficient funds present a rejected terminal state")
	_expect_true(_authorizer.is_open(), "rejected terminal remains visible so the player can read the result")
	_expect_equal(CanonicalJson.stringify(life.to_dict()), before, "rejected terminal leaves Life and credits unchanged")
	var cancelled_before: int = _cancel_count
	var cancel_center: Vector2 = _authorizer._cancel_rect().get_center()
	_authorizer._gui_input(_mouse_button(cancel_center, true))
	await process_frame
	_expect_equal(_cancel_count - cancelled_before, 1, "rejected terminal exposes a visible return action")
	_expect_true(not _authorizer.is_open(), "visible return action closes a rejected terminal")


func _test_cancellation_and_duplicate_input() -> void:
	var received_before: int = _authorized_contexts.size()
	var cancelled_before: int = _cancel_count
	_authorizer.request_trip(_trip_context("metro", 16, 90), null)
	await process_frame
	_expect_true(_authorizer.handle_key(_key_event(KEY_ENTER)), "accessible card authorization key is accepted")
	await create_timer(0.05).timeout
	_authorizer.cancel()
	await create_timer(1.65).timeout
	_expect_equal(_cancel_count - cancelled_before, 1, "cancel during validation emits one cancellation")
	_expect_equal(_authorized_contexts.size() - received_before, 0, "cancel during validation suppresses the delayed authorization")
	_expect_true(not _authorizer.is_open(), "cancel during validation closes the terminal")

	received_before = _authorized_contexts.size()
	_authorizer.request_trip(_trip_context("metro", 16, 90), null)
	await process_frame
	_expect_true(_authorizer.handle_key(_key_event(KEY_ENTER)), "first accessible swipe input is accepted")
	_expect_true(_authorizer.handle_key(_key_event(KEY_ENTER)), "second accessible swipe input is safely consumed")
	await create_timer(1.70).timeout
	_expect_equal(_authorized_contexts.size() - received_before, 1, "duplicate authorization input cannot create a second callback")
	_authorizer.dismiss()


func _trip_context(mode_id: String, fare: int, credits: int) -> Dictionary:
	return {
		"mode_id": mode_id,
		"fare": fare,
		"credits": credits,
		"origin_label": "Mercado Neón",
		"destination_label": "Terminal de prueba",
		"minutes": 14,
		"route_id": "test-route",
	}


func _swipe_card(distance: float = NexusTransportAuthorizer.CARD_THRESHOLD + 28.0) -> void:
	var card: Rect2 = _authorizer._card_rect()
	var start: Vector2 = card.get_center()
	var end: Vector2 = start + Vector2(distance, 0.0)
	_authorizer._gui_input(_mouse_button(start, true))
	_authorizer._gui_input(_mouse_motion(end))
	_authorizer._gui_input(_mouse_button(end, false))


func _turn_key_right(degrees: float = NexusTransportAuthorizer.IGNITION_TARGET) -> void:
	var center: Vector2 = _authorizer._key_center()
	var start: Vector2 = center + Vector2(94.0, 0.0)
	var end: Vector2 = center + Vector2(cos(deg_to_rad(degrees)), sin(deg_to_rad(degrees))) * 94.0
	_authorizer._gui_input(_mouse_button(start, true))
	_authorizer._gui_input(_mouse_motion(end))
	_authorizer._gui_input(_mouse_button(end, false))


func _mouse_button(position_value: Vector2, pressed_value: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = position_value
	event.pressed = pressed_value
	return event


func _mouse_motion(position_value: Vector2) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = position_value
	return event


func _key_event(keycode_value: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode_value
	event.pressed = true
	return event


func _on_authorized(context: Dictionary) -> void:
	_authorized_contexts.append(context.duplicate(true))


func _on_cancelled() -> void:
	_cancel_count += 1


func _expect_true(value: bool, label: String) -> void:
	_checks += 1
	if not value:
		_failures += 1
		printerr("FAIL: " + label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	_expect_true(actual == expected, "%s (actual=%s expected=%s)" % [label, str(actual), str(expected)])

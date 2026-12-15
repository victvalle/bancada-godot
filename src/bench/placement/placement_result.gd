class_name PlacementResult
extends RefCounted

enum Reason { NONE, LOCKED, ROTATION_NOT_ALLOWED, OUT_OF_BOUNDS, OCCUPIED, CUSTOM, GRID_LIMIT, EDGE_NOT_EMPTY }

var ok: bool = true
var reason: Reason = Reason.NONE
var message: String = ""


static func success() -> PlacementResult:
	return PlacementResult.new()


static func fail(p_reason: Reason, p_message: String) -> PlacementResult:
	var result := PlacementResult.new()
	result.ok = false
	result.reason = p_reason
	result.message = p_message
	return result

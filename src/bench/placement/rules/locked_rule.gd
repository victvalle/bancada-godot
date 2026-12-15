class_name LockedRule
extends PlacementRule
## A posição fica bloqueada quando o combate começa.


func validate(ctx: PlacementContext) -> PlacementResult:
	if ctx.board.locked:
		return PlacementResult.fail(PlacementResult.Reason.LOCKED, "Posições bloqueadas: o combate começou.")
	return PlacementResult.success()

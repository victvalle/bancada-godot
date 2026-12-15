class_name OverlapRule
extends PlacementRule
## Cada célula aceita no máximo uma peça (a própria peça sendo movida não conta).


func validate(ctx: PlacementContext) -> PlacementResult:
	for cell in ctx.cells:
		var other := ctx.board.piece_at(cell)
		if other != null and other != ctx.piece:
			return PlacementResult.fail(PlacementResult.Reason.OCCUPIED, "Célula ocupada por %s." % other.definition.display_name)
	return PlacementResult.success()

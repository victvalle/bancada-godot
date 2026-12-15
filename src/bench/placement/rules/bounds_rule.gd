class_name BoundsRule
extends PlacementRule
## Todas as células do formato precisam estar dentro do grid.


func validate(ctx: PlacementContext) -> PlacementResult:
	for cell in ctx.cells:
		if not ctx.board.is_inside(cell):
			return PlacementResult.fail(PlacementResult.Reason.OUT_OF_BOUNDS, "A peça não cabe: sai do grid.")
	return PlacementResult.success()

class_name RotationAllowedRule
extends PlacementRule
## Delega à RotationPolicy da peça (strategy dentro de strategy).


func validate(ctx: PlacementContext) -> PlacementResult:
	var def := ctx.piece.definition
	if not def.policy().is_allowed(def.shape, ctx.rotation):
		return PlacementResult.fail(PlacementResult.Reason.ROTATION_NOT_ALLOWED, "%s não pode ficar nessa rotação." % def.display_name)
	return PlacementResult.success()

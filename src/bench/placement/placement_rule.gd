class_name PlacementRule
extends Resource
## STRATEGY: uma regra de posicionamento. O tabuleiro roda a lista de regras em ordem
## e para na primeira que falhar. Regras do tabuleiro valem para todas as peças;
## regras em PieceDefinition.placement_rules valem só para aquela peça.

func validate(_ctx: PlacementContext) -> PlacementResult:
	return PlacementResult.success()

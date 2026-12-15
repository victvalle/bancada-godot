class_name AxisSwapRotation
extends RotationPolicy
## Alterna entre o formato original e o girado 90° (1×2 <-> 2×1). Ingredientes 1×2 usam esta.


func allowed_rotations(_shape: PieceShape) -> Array[int]:
	var result: Array[int] = [0, 1]
	return result

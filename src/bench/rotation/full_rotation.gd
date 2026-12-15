class_name FullRotation
extends RotationPolicy
## Aceita as 4 rotações (útil para formatos não retangulares no futuro).


func allowed_rotations(_shape: PieceShape) -> Array[int]:
	var result: Array[int] = [0, 1, 2, 3]
	return result

class_name TagsComponent
extends PieceComponent
## Exemplo de componente: etiquetas livres (ex.: &"tempero", &"laticinio").
## Base futura para regras de adjacência/sinergia.

@export var tags: Array[StringName] = []


func has_tag(tag: StringName) -> bool:
	return tags.has(tag)

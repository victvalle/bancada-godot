class_name PieceDefinition
extends Resource
## Dado estático de uma peça (ingrediente, prato...). Montada por COMPOSIÇÃO:
## forma + estratégia de rotação + regras de posicionamento próprias + componentes.
## Pode ser criada em código (PieceCatalog) ou como .tres no editor.

@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: StringName = &"ingredient"
@export var color: Color = Color.WHITE
@export var shape: PieceShape
@export var rotation_policy: RotationPolicy
## Regras extras só desta peça (somadas às regras do tabuleiro).
@export var placement_rules: Array[PlacementRule] = []
@export var components: Array[PieceComponent] = []


func policy() -> RotationPolicy:
	if rotation_policy == null:
		rotation_policy = NoRotation.new()
	return rotation_policy


func get_component(component_script: Script) -> PieceComponent:
	for c in components:
		if is_instance_of(c, component_script):
			return c
	return null


func has_component(component_script: Script) -> bool:
	return get_component(component_script) != null

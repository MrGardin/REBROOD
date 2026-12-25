class_name ElementData extends Resource

enum Category { EFFECT, CREATURE_EGG }
@export var category := Category.EFFECT
@export var element_id: StringName
@export var display_name := "Элемент"
@export var icon: Texture2D
@export_range(1, 99, 1) var price := 5
@export var effect_script: Script
@export var parameters: Dictionary = {}
@export var visual_material: ShaderMaterial
@export var creature_texture: Texture2D

@export var behavior_script: Script
@export var priority: int = 0

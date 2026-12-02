extends Area2D
# CIBLE — apparaît, rétrécit, puis disparaît si personne ne clique.
# Utilisé pour les cibles et pour les pièges.

signal clique(cible)
signal expire(cible)

## Durée de vie de la cible, en secondes.
@export var duree_vie := 1.8


func _ready():
	input_pickable = true
	input_event.connect(_on_input_event)
	# La cible rétrécit pendant sa vie : le joueur voit le temps passer.
	var t = create_tween()
	t.tween_property(self, "scale", Vector2(0.4, 0.4), duree_vie)
	t.tween_callback(_expirer)


func _on_input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clique.emit(self)


func _expirer():
	expire.emit(self)
	queue_free()

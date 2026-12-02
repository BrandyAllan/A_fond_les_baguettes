extends Node
# RÈGLES — CLICKER
# Cliquer sur les cibles avant leur disparition, éviter les pièges.
# Cible cliquée : +1 point. Cible manquée ou piège cliqué : une vie en moins.

@export var cible: PackedScene
@export var piege: PackedScene
## Part des pièges parmi les objets (0 à 1).
@export var part_pieges := 0.3
## Délai entre deux apparitions : au départ, puis au minimum.
@export var delai_depart := 1.0
@export var delai_min := 0.45
## Durée de vie d'une cible au départ, puis au minimum.
@export var vie_depart := 1.8
@export var vie_min := 0.9

@onready var main = get_parent()
var duree_vie := 0.0


func _ready():
	duree_vie = vie_depart
	$Apparition.wait_time = delai_depart
	$Apparition.timeout.connect(faire_apparaitre)
	$Apparition.start()


func faire_apparaitre():
	var est_piege = randf() < part_pieges
	var e = (piege if est_piege else cible).instantiate()
	e.position = Vector2(randf_range(70, 890), randf_range(140, 650))
	e.duree_vie = duree_vie
	e.clique.connect(_on_clique.bind(est_piege))
	if not est_piege:
		e.expire.connect(_on_expire)
	main.get_node("Elements").add_child(e)
	# La difficulté augmente peu à peu.
	duree_vie = max(vie_min, duree_vie - 0.03)
	$Apparition.wait_time = max(delai_min, $Apparition.wait_time - 0.02)


func _on_clique(e, est_piege):
	if est_piege:
		main.perdre_vie(e.position)
	else:
		main.gagner(1, e.position)
	e.queue_free()


func _on_expire(e):
	main.perdre_vie(e.position)

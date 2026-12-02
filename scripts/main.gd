extends Node2D
# MAIN — commun aux quatre genres.
# Il tient le score, les vies, le temps et la fin de partie.
# Les règles propres à votre genre sont dans regles.gd.

## Durée d'une partie, en secondes.
@export var duree_partie := 60.0
## Nombre de vies au départ.
@export var vies_depart := 3

var score := 0
var vies := 0


func _ready():
	vies = vies_depart
	$Chrono.timeout.connect(fin_partie)
	$Chrono.start(duree_partie)
	maj_hud()


func _process(_delta):
	$HUD/Temps.text = str(ceili($Chrono.time_left))
	# Partie finie : Entrée pour rejouer.
	if get_tree().paused:
		if Input.is_action_just_pressed("ui_accept"):
			get_tree().paused = false
			get_tree().reload_current_scene()


# Appelée par regles.gd quand le joueur réussit.
func gagner(points, pos):
	score += points
	maj_hud()
	retour_succes(pos)


# Appelée par regles.gd quand le joueur échoue.
func perdre_vie(pos):
	vies -= 1
	maj_hud()
	retour_echec(pos)
	if vies <= 0:
		fin_partie()


func fin_partie():
	if get_tree().paused:
		return
	$HUD/Fin.text = "Partie terminée\nScore : " + str(score) + "\nEntrée pour rejouer"
	$HUD/Fin.show()
	get_tree().paused = true


func maj_hud():
	$HUD/Score.text = "Score : " + str(score)
	$HUD/Vies.text = "Vies : " + str(vies)


# ===== SÉANCE 7 — RETOURS AU JOUEUR =====
# Ajoutez ici vos sons, Tweens, « +1 » et secousses (voir séance 4).
# pos = position de l'événement à l'écran.

func retour_succes(_pos):
	pass


func retour_echec(_pos):
	pass

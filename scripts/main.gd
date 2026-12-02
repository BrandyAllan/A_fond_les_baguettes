extends Node2D

const DUREE := 60.0
const MAX_ETOILES := 5
const BONUS := "Sésame"

var recette: Array[String] = [
	"Riz", "Bœuf", "Œuf", "Carotte", "Épinards", "Champignon"
]
var ingredients_trouves: Array[String] = []
var erreurs: Array[String] = []
var etoiles := MAX_ETOILES
var bonus_collecte := false
var partie_terminee := false
var hud: CanvasLayer
var recette_ui: CanvasLayer

@onready var chrono: Timer = $Chrono
@onready var regles = $Regles

func _ready():
	var chemin := "res://scenes/hud.tscn"
	if not ResourceLoader.exists(chemin) or not ResourceLoader.exists("res://scenes/recette_ui.tscn") :
		push_warning("HUD absent : fusionner la branche interface avant de jouer.")
		return
	var scene = load(chemin)
	hud = scene.instantiate()
	add_child(hud)
	recette_ui = load("res://scenes/recette_ui.tscn").instantiate()
	add_child(recette_ui)
	hud.layer = 3
	recette_ui.layer = 2
	hud.connect("rejouer_demande", rejouer)
	recette_ui.call("afficher_recette", recette, ingredients_trouves, BONUS, bonus_collecte)
	hud.call("afficher_etoiles", etoiles)
	hud.call("afficher_temps", int(DUREE))
	chrono.timeout.connect(fin_partie)
	chrono.start(DUREE)
	regles.demarrer()

func _process(_delta):
	if not is_instance_valid(hud):
		return
	if not partie_terminee:
		hud.call("afficher_temps", ceili(chrono.time_left))
	elif Input.is_action_just_pressed("ui_accept"):
		rejouer()

func collecter_ingredient(nom: String):
	if partie_terminee or nom not in recette or nom in ingredients_trouves:
		return
	ingredients_trouves.append(nom)
	recette_ui.call("afficher_recette", recette, ingredients_trouves, BONUS, bonus_collecte)
	if ingredients_trouves.size() == recette.size():
		fin_partie()

func enregistrer_erreur(nom: String):
	if partie_terminee:
		return
	erreurs.append(nom)
	etoiles = maxi(0, etoiles - 1)
	recette_ui.call("ajouter_erreur", nom)
	hud.call("afficher_etoiles", etoiles)
	if etoiles == 0:
		fin_partie()

func activer_bonus():
	if partie_terminee or bonus_collecte:
		return
	bonus_collecte = true
	etoiles = MAX_ETOILES
	hud.call("afficher_etoiles", etoiles)
	recette_ui.call("afficher_recette", recette, ingredients_trouves, BONUS, bonus_collecte)

func fin_partie():
	if partie_terminee:
		return
	partie_terminee = true
	hud.call("afficher_temps", ceili(chrono.time_left))
	chrono.stop()
	regles.arreter()
	var resultat := "incomplet"
	if ingredients_trouves.size() == recette.size():
		resultat = "reussi"
	elif etoiles == 0 or ingredients_trouves.is_empty():
		resultat = "rate"
	hud.call("afficher_resultat", resultat, etoiles, ingredients_trouves.size(), recette.size())

func rejouer():
	if partie_terminee:
		get_tree().reload_current_scene()

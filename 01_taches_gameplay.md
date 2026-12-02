# À fond les baguettes ! — Fiche 1 : Gameplay et intégration

**Responsable : toi (PC 1)** · Godot 4.x · Gray-box 960 × 720

Objectif : transformer le prototype en jeu de collecte. Ta binôme réalise les scènes visuelles et leurs scripts dans la fiche 2. Vous relisez et testez ensemble les deux parties, puis inversez les rôles pour les corrections.

## 0 — Travail Git commun

Avant de commencer, vérifier que le projet initial est envoyé sur GitHub et que ta binôme a accepté l'invitation et cloné le dépôt. Utiliser la même version de Godot. Depuis le dossier contenant `project.godot` :

```bash
git switch main
git pull --ff-only
git switch -c feature/gameplay
```

Tu modifies exclusivement `scripts/main.gd`, `scripts/regles.gd` et `scenes/main.tscn`. Ne renomme pas les anciennes scènes ni les scripts de ta binôme. Ne versionne pas `.godot/`. Ne modifie pas `project.godot` en parallèle.

## 1 — Règles communes (à valider à deux)

- 60 secondes, 5 étoiles au départ et au maximum.
- Recette de test : bibimbap (Riz, Bœuf, Œuf, Carotte, Épinards, Champignon), une unité de chaque.
- Dix ingrédients différents par vague, positions mélangées sur 5 colonnes × 2 lignes, durée maximale 2 secondes.
- Un clic termine la vague. Aucun clic : nouvelle vague sans pénalité.
- Au moins un ingrédient obligatoire non trouvé par vague ; ceux déjà collectés ne reviennent pas.
- Mauvais ingrédient : historique à droite et −1 étoile.
- Sésame : bonus facultatif, une seule apparition (première vague après un instant aléatoire entre 6 et 15 secondes) ; restaure 5 étoiles. Une partie terminée avant cet instant peut ne pas le montrer.
- Fin : recette complète, 0 étoile ou temps écoulé. Résultat : réussi si recette complète, raté si 0 étoile ou aucun bon ingrédient, incomplet sinon. Cette classification est une proposition à ajuster ensemble.

## 2 — Préparer la scène principale

Ouvre `scenes/main.tscn`. L'archive d'origine contient déjà `Main` (Node2D), `Fond` (ColorRect), `Camera` (Camera2D), `Elements` (Node2D), `Regles` (Node), `Regles/Apparition` (Timer), `Chrono` (Timer) et `HUD` (CanvasLayer).

1. Conserve tous ces nœuds sauf l'ancien `HUD`, que tu supprimes. Le nouveau HUD sera instancié par le code après la fusion des branches.
2. Conserve `Fond` sur 960 × 720 avec Mouse Filter = Ignore et `Camera` à (480, 360).
3. `Chrono` et `Apparition` : One Shot = On, Autostart = Off.
4. Les scripts restent attachés à `Main` et `Regles`. Les anciennes propriétés exportées `cible` et `piege` deviennent inutiles. Ne supprime pas les fichiers historiques pendant ce sprint.
5. Sauvegarde. La scène complète ne sera jouable qu'après la fusion avec la fiche 2. Ne lance pas l'ancien jeu avec la moitié des nouveaux scripts.

## 3 — État de la partie : `scripts/main.gd`

Remplace intégralement son contenu. Le HUD est instancié dynamiquement pour éviter une référence manquante sur ta branche avant l'intégration.

```gdscript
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

@onready var chrono: Timer = $Chrono
@onready var regles = $Regles

func _ready():
    var chemin := "res://scenes/hud.tscn"
    if not ResourceLoader.exists(chemin):
        push_warning("HUD absent : fusionner la branche interface avant de jouer.")
        return
    var scene = load(chemin)
    hud = scene.instantiate()
    add_child(hud)
    hud.connect("rejouer_demande", rejouer)
    hud.call("afficher_recette", recette, ingredients_trouves, BONUS, bonus_collecte)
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
    hud.call("afficher_recette", recette, ingredients_trouves, BONUS, bonus_collecte)
    if ingredients_trouves.size() == recette.size():
        fin_partie()

func enregistrer_erreur(nom: String):
    if partie_terminee:
        return
    erreurs.append(nom)
    etoiles = maxi(0, etoiles - 1)
    hud.call("ajouter_erreur", nom)
    hud.call("afficher_etoiles", etoiles)
    if etoiles == 0:
        fin_partie()

func activer_bonus():
    if partie_terminee or bonus_collecte:
        return
    bonus_collecte = true
    etoiles = MAX_ETOILES
    hud.call("afficher_etoiles", etoiles)
    hud.call("afficher_recette", recette, ingredients_trouves, BONUS, bonus_collecte)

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
```

**À comprendre à deux :** `Main` possède toutes les données de partie. Le HUD ne modifie jamais les étoiles lui-même. `fin_partie()` est protégée contre un double appel ; les timers sont arrêtés sans mettre tout l'arbre en pause. Rejouer recharge la scène et réinitialise les variables.

## 4 — Vagues et clics : `scripts/regles.gd`

Remplace intégralement le script. La nouvelle scène d'ingrédient sera créée par ta binôme.

```gdscript
extends Node

const NOMBRE := 10
const DUREE_VAGUE := 2.0
const CHEMIN_INGREDIENT := "res://scenes/ingredient.tscn"

var mauvais: Array[String] = [
    "Tomate", "Citron", "Fromage", "Poulet", "Pomme", "Chocolat",
    "Banane", "Fraise", "Poisson", "Avocat", "Orange", "Ananas"
]
var vague_active := false
var bonus_apparu := false
var temps_bonus := 0.0
var scene_ingredient: PackedScene

@onready var main = get_parent()
@onready var timer: Timer = $Apparition
@onready var elements: Node2D = main.get_node("Elements")

func _ready():
    timer.one_shot = true
    timer.timeout.connect(faire_apparaitre)

func demarrer():
    if not ResourceLoader.exists(CHEMIN_INGREDIENT):
        push_error("ingredient.tscn absent : intégrer la branche interface.")
        main.fin_partie()
        return
    scene_ingredient = load(CHEMIN_INGREDIENT)
    temps_bonus = randf_range(6.0, 15.0)
    faire_apparaitre()

func vider_vague():
    for enfant in elements.get_children():
        enfant.hide()
        enfant.queue_free()

func arreter():
    vague_active = false
    timer.stop()
    vider_vague()

func faire_apparaitre():
    if main.partie_terminee:
        return
    vague_active = false
    timer.stop()
    vider_vague()

    var restants: Array[String] = []
    for nom in main.recette:
        if nom not in main.ingredients_trouves:
            restants.append(nom)
    if restants.is_empty():
        main.fin_partie()
        return

    var vague: Array[String] = []
    vague.append(restants.pick_random())
    var ecoule: float = main.DUREE - main.chrono.time_left
    if not bonus_apparu and ecoule >= temps_bonus:
        vague.append(main.BONUS)
        bonus_apparu = true

    var catalogue: Array[String] = []
    for nom in restants + mauvais:
        if nom not in vague and nom not in catalogue:
            catalogue.append(nom)
    catalogue.shuffle()
    while vague.size() < NOMBRE and not catalogue.is_empty():
        vague.append(catalogue.pop_back())
    vague.shuffle()

    for i in range(vague.size()):
        var ingredient = scene_ingredient.instantiate()
        ingredient.nom_ingredient = vague[i]
        ingredient.position = Vector2(100 + (i % 5) * 133, 220 + floori(i / 5.0) * 175)
        ingredient.clique.connect(_on_clique)
        elements.add_child(ingredient)
    vague_active = true
    timer.start(DUREE_VAGUE)

func _on_clique(ingredient):
    if not vague_active or main.partie_terminee or ingredient.is_queued_for_deletion():
        return
    vague_active = false
    timer.stop()
    var nom: String = ingredient.nom_ingredient
    if nom == main.BONUS:
        main.activer_bonus()
    elif nom in main.recette:
        main.collecter_ingredient(nom)
    else:
        main.enregistrer_erreur(nom)
    if not main.partie_terminee:
        faire_apparaitre.call_deferred()
```

**À comprendre :** `pick_random()` garantit une bonne réponse ; `shuffle()` mélange les positions ; `vague_active` bloque les clics multiples ; `bonus_apparu` est différent de `bonus_collecte`. `queue_free()` supprime les anciennes instances en fin de frame ; le garde sur les instances en cours de suppression évite les clics obsolètes.

## 5 — Contrat avec la fiche 2

Le fichier `scenes/ingredient.tscn` expose `nom_ingredient: String` et le signal `clique(ingredient)` ; son origine est au centre de la carte (120 × 90). Le fichier `scenes/hud.tscn` est un CanvasLayer, avec les méthodes suivantes :

```text
afficher_etoiles(nombre)
afficher_temps(secondes)
afficher_recette(recette, trouves, bonus, bonus_collecte)
ajouter_erreur(nom)
afficher_resultat(etat, etoiles, trouves, total)
signal rejouer_demande
```

Ne modifiez pas ces signatures sans vous prévenir. Les états sont `reussi`, `incomplet`, `rate`.

## 6 — Envoyer et intégrer

```bash
git status
git add scripts/main.gd scripts/regles.gd scenes/main.tscn
git commit -m "Gameplay : recette, vagues, étoiles et bonus"
git push -u origin feature/gameplay
```

Ouvre une Pull Request vers `main`. Ta binôme relit le code. Fusionnez d'abord la PR interface puis la PR gameplay. Entre les deux, `main` peut être temporairement incomplet : ne considérez pas la version comme validée avant les tests communs.

```bash
git switch main
git pull --ff-only
```

Rouvrir Godot si nécessaire, puis F5. Ne fusionnez pas de modifications locales non enregistrées.

## 7 — Tests communs et échange de rôles

- [ ] 5 étoiles et 60 secondes au départ.
- [ ] Dix cartes distinctes et au moins un bon ingrédient à chaque vague.
- [ ] Après 2 secondes sans clic : changement de vague, pas de pénalité.
- [ ] Bon clic : contour vert ; aucun doublon ultérieur.
- [ ] Mauvais clic : historique et −1 étoile exactement.
- [ ] Bonus : tester après quelques erreurs, puis le manquer dans une autre partie ; jamais deux apparitions.
- [ ] Fin sur les trois conditions, aucun clic ne change le résultat.
- [ ] Rejouer réinitialise tout, y compris erreurs et bonus.
- [ ] Ta binôme explique le gameplay ; tu expliques le HUD et ses signaux.

Pour échanger les rôles : sur une nouvelle branche, ta binôme ajuste la durée ou la probabilité des vagues ; toi, tu ajustes la disposition du HUD. Relisez les modifications ensemble.

**Limite :** code préparé à partir de l'archive initiale, non exécuté dans Godot ici. Tester dans votre moteur avant de considérer le gray-box terminé. Aucun asset ni son nécessaire.

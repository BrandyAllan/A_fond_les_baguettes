# À fond les baguettes ! — PC 1 : gestion de partie et écran de résultat

Tu réalises le gameplay des étoiles, de la collecte, du chrono, du bonus (effet) et de la fin, ainsi que l'interface du haut et l'overlay de résultat. Ta binôme réalise les vagues, les clics, la recette et les erreurs visuelles. Chacun code des règles et crée des scènes.

## 0 — Git

Depuis le dossier contenant project.godot, après le premier push :
```bash
git switch main
git pull --ff-only
git switch -c feature/partie-resultat
```
Fichiers réservés : `scenes/main.tscn`, `scripts/main.gd`, `scenes/hud.tscn`, `scripts/hud.gd`. Ne touche pas aux fichiers de PC 2.

## Règles communes (à valider ensemble)

60 secondes, 5 étoiles, 10 cartes distinctes par vague de 2 secondes maximum ; un clic renouvelle la vague, aucun clic ne coûte rien. Bibimbap : Riz, Bœuf, Œuf, Carotte, Épinards, Champignon. Sésame facultatif, une seule apparition au maximum (entre 6 et 15 s, à la vague suivante). Bon clic : validation verte ; mauvais clic : −1 étoile et historique. Fin à 0 étoile, chrono écoulé ou recette complète. Résultat réussi si recette complète, raté si 0 étoile ou aucun bon ingrédient, incomplet sinon. Aucun son ni image. Les choix de recette, de vagues et de résultat sont provisoires.

## Contrat entre les deux branches

- `main.gd` possède `DUREE`, `BONUS`, `recette`, `ingredients_trouves`, `partie_terminee`, `chrono` et les méthodes `collecter_ingredient(nom)`, `enregistrer_erreur(nom)`, `activer_bonus()`, `fin_partie()`.
- `regles.gd` expose `demarrer()` et `arreter()` ; il décide quels ingrédients apparaissent et comment interpréter les clics.
- `ingredient.tscn` : Area2D avec `nom_ingredient` et signal `clique(ingredient)`.
- `hud.tscn` : CanvasLayer avec `afficher_etoiles(nombre)`, `afficher_temps(secondes)`, `afficher_resultat(etat, etoiles, trouves, total)` et signal `rejouer_demande`.
- `recette_ui.tscn` : CanvasLayer avec `afficher_recette(recette, trouves, bonus, bonus_collecte)` et `ajouter_erreur(nom)`.
- `Main` instancie les deux CanvasLayer, HUD au-dessus (layer 3), recette au layer 2. Aucun Control plein écran visible hors overlay.

Ne changez pas les signatures sans vous consulter. Utilisez la même version de Godot 4.x. Le jeu complet se teste après les deux fusions.

## 1 — Préparer main.tscn

1. Conserve tous ces nœuds sauf l'ancien `HUD`, que tu supprimes. Les deux nouvelles interfaces seront instanciées par le code après la fusion des branches.
2. Conserve `Fond` sur 960 × 720 avec Mouse Filter = Ignore et `Camera` à (480, 360).
3. `Chrono` et `Apparition` : One Shot = On, Autostart = Off.
4. Les scripts restent attachés à `Main` et `Regles`. Les anciennes propriétés exportées `cible` et `piege` deviennent inutiles. Ne supprime pas les fichiers historiques pendant ce sprint.
5. Sauvegarde. La scène complète ne sera jouable qu'après la fusion avec la fiche 2. Ne lance pas l'ancien jeu avec la moitié des nouveaux scripts.


## 2 — Gameplay : main.gd

Remplace intégralement le script.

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
```

À comprendre : état central, validation sans doublons, effet du bonus, arrêt des timers, résultat et redémarrage. Le HUD ne décide jamais du score.

## 3 — Interface : créer hud.tscn

Nouvelle scène CanvasLayer, racine HUD, script scripts/hud.gd. Crée les nœuds suivants :
```text
HUD (CanvasLayer)
├── Etoiles (Label)
├── Titre (Label)
├── Temps (Label)
└── Overlay (ColorRect)
    └── Fenetre (Panel)
        ├── Titre (Label)
        ├── Plat (Panel)
        │   └── Etat (Label)
        ├── Etoiles (Label)
        ├── Progression (Label)
        └── Rejouer (Button)
```
Ancres haut gauche, positions relatives au parent. Texte foncé sur fond clair, centrer les labels de l'overlay. Mouse Filter Ignore pour les labels ; Stop pour l'overlay ; garder le bouton interactif.

| Nœud | Position | Taille | Texte / réglage |
|---|---|---|---|
| Etoiles | 24,16 | 250×50 | ★★★★★, taille 28 |
| Titre | 275,16 | 410×50 | À fond les baguettes !, centré, taille 24 |
| Temps | 736,16 | 200×50 | 60 s, aligné à droite, taille 28 |
| Overlay | 0,0 | 960×720 | noir, alpha 0,65 ; Visible = Off |
| Overlay/Fenetre | 250,100 | 460×520 | Panel |
| Fenetre/Titre | 20,20 | 420×55 | centré, taille 26 |
| Fenetre/Plat | 100,90 | 260×210 | Panel gris |
| Fenetre/Plat/Etat | 0,0 | 260×210 | centré |
| Fenetre/Etoiles | 20,315 | 420×65 | centré, taille 32 |
| Fenetre/Progression | 20,385 | 420×35 | centré |
| Fenetre/Rejouer | 120,440 | 220×55 | Rejouer |

## 4 — Code hud.gd

```gdscript
extends CanvasLayer

signal rejouer_demande

@onready var fenetre: Panel = $Overlay/Fenetre

func _ready():
    $Overlay.hide()
    $Overlay/Fenetre/Rejouer.pressed.connect(_on_rejouer)

func _on_rejouer():
    rejouer_demande.emit()

func texte_etoiles(nombre: int) -> String:
    nombre = clampi(nombre, 0, 5)
    return "★".repeat(nombre) + "☆".repeat(5 - nombre)

func afficher_etoiles(nombre: int):
    $Etoiles.text = texte_etoiles(nombre)

func afficher_temps(secondes: int):
    $Temps.text = str(maxi(0, secondes)) + " s"

func afficher_resultat(etat: String, etoiles: int, trouves: int, total: int):
    match etat:
        "reussi":
            fenetre.get_node("Titre").text = "Miam Miam !"
            fenetre.get_node("Plat/Etat").text = "PLAT RÉUSSI"
        "rate":
            fenetre.get_node("Titre").text = "Beurk, dommage !"
            fenetre.get_node("Plat/Etat").text = "PLAT RATÉ"
        _:
            fenetre.get_node("Titre").text = "Presque réussi !"
            fenetre.get_node("Plat/Etat").text = "PLAT INCOMPLET"
    fenetre.get_node("Etoiles").text = texte_etoiles(etoiles)
    fenetre.get_node("Progression").text = str(trouves) + " / " + str(total) + " ingrédients trouvés"
    $Overlay.show()
```

## 5 — Tests locaux

Lance hud.tscn avec F6. Ajoute temporairement dans `_ready()` après les connexions :
```gdscript
    afficher_etoiles(3)
    afficher_temps(42)
    afficher_resultat("incomplet", 3, 2, 6)
```
Teste aussi `reussi` et `rate`. Retire ces lignes avant le commit. Le bouton émet un signal ; le redémarrage réel nécessite Main. Le gameplay complet nécessite les scènes PC 2. Explique à ta binôme la gestion des étoiles et les signaux du HUD ; elle te montre la génération des vagues.

## Envoyer et intégrer

```bash
git status
git add scenes/main.tscn scripts/main.gd scenes/hud.tscn scripts/hud.gd
```
Ajoutez également les `.uid` générés pour vos nouveaux scripts s'ils existent (pas `.godot/`).
```bash
git commit -m "Gestion de partie et interface résultat"
git push -u origin feature/partie-resultat
```
Ouvrez chacun une Pull Request vers `main`. Relisez ensemble, fusionnez d'abord PC 2 puis PC 1. Fermez Godot avant de changer de branche, sauvegardez et vérifiez que `git status` est propre.
```bash
git switch main
git pull --ff-only
```
Rouvrez Godot et lancez F5. Testez ensemble les 5 étoiles, le chrono, les dix cartes, la validation verte, les erreurs, le bonus pris et manqué, les trois fins et Rejouer. Corrigez sur une nouvelle branche en vous répartissant les fichiers.

**Limite :** ces scripts et scènes n'ont pas été exécutés dans Godot ici. Les tests locaux et communs sont indispensables.

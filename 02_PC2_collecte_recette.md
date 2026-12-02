# À fond les baguettes ! — PC 2 : vagues, ingrédients et interface de collecte

Tu réalises le gameplay des vagues, du clic, du catalogue, de l'apparition unique du bonus et de la classification des sélections, ainsi que la scène ingrédient, la recette et l'historique des erreurs. Ton binôme réalise l'état de partie, le chrono, les étoiles et l'overlay. Chacun travaille sur le gameplay et l'interface.

## 0 — Git

Si nécessaire, clone le dépôt après avoir accepté l'invitation et configuré SSH :
```bash
git clone git@github.com:BrandyAllan/A_fond_les_baguettes.git
cd A_fond_les_baguettes
```
Sinon, ouvre le dossier existant.
```bash
git switch main
git pull --ff-only
git switch -c feature/collecte-recette
```
Fichiers réservés : `scripts/regles.gd`, `scenes/ingredient.tscn`, `scripts/ingredient.gd`, `scenes/recette_ui.tscn`, `scripts/recette_ui.gd`. Ne modifie pas main.tscn ni les fichiers PC 1.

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

## 1 — Gameplay : regles.gd

Remplace intégralement le script. Le timer Apparition existant sera conservé par PC 1.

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

À comprendre : mélange du catalogue, garantie d’un bon ingrédient, durée des vagues, garde contre les doubles clics, apparition unique du bonus. Main applique les conséquences de la sélection.

## 2 — Créer la scène d'ingrédient

Dans Godot, ouvre `scenes/cible.tscn` et utilise **Scene → Save Scene As** pour enregistrer une copie `scenes/ingredient.tscn`. Ne renomme pas le fichier original. Détache l'ancien script de la nouvelle racine (sans supprimer `cible.gd`), puis attache un nouveau script `scripts/ingredient.gd`.

Renomme `Cible` en `Ingredient` et `Visuel/Lettre` en `Visuel/Nom`.

```text
Ingredient (Area2D)
├── Visuel (ColorRect)
│   └── Nom (Label)
└── Collision (CollisionShape2D)
```

Dans l'inspecteur, configure les offsets du ColorRect : Left −60, Top −45, Right 60, Bottom 45. Couleur gris clair, Mouse Filter = Ignore. Le Label enfant commence à (0,0) et mesure 120 × 90 ; alignements horizontal et vertical Center, taille du texte 15, couleur foncée, Mouse Filter = Ignore. Pour la collision, duplique ou rends unique la ressource RectangleShape2D si nécessaire, puis définis Size = (120,90). Position de la collision = (0,0). Garde Input Pickable actif et Collision Layer 1. Le centre de la carte correspond à la position de son Area2D.

### Code complet : `scripts/ingredient.gd`

```gdscript
extends Area2D

signal clique(ingredient)

@export var nom_ingredient := "Riz"
var selectionne := false

func _ready():
    input_pickable = true
    $Visuel/Nom.text = nom_ingredient
    input_event.connect(_on_input_event)

func _on_input_event(_viewport, event, _shape_idx):
    if selectionne:
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        selectionne = true
        clique.emit(self)
```

À comprendre : le signal transmet l'instance sélectionnée ; cette scène ne connaît pas les règles de recette. Le gestionnaire de gameplay positionne les cartes et les fait disparaître.

**Test local :** ouvrir la scène, vérifier le rectangle et la collision dans l'éditeur. Pour un test F6 plus lisible, créer une scène temporaire Node2D, instancier `ingredient.tscn` à (200,200), lancer F6. Ajouter temporairement `print(nom_ingredient)` juste avant `clique.emit(self)` ; vérifier que le clic fonctionne une seule fois. Retirer le print et ne pas versionner la scène temporaire.

## 3 — Interface : recette_ui.tscn

Nouvelle scène CanvasLayer nommée RecetteUI, enregistrée dans scenes/recette_ui.tscn ; attache scripts/recette_ui.gd.
```text
RecetteUI (CanvasLayer)
├── Recette (Panel)
│   ├── Plat (Panel)
│   │   └── Nom (Label)
│   ├── Titre (Label)
│   ├── Progression (Label)
│   └── Liste (HBoxContainer)
└── Erreurs (Panel)
    ├── Titre (Label)
    └── ScrollContainer (ScrollContainer)
        └── Liste (VBoxContainer)
```
Ancres haut gauche. Positions relatives au parent. Fond gris, texte lisible, Mouse Filter Ignore sur les décorations, garder le ScrollContainer interactif. Laisser la zone centrale libre.

| Nœud | Position | Taille | Réglage |
|---|---|---|---|
| Recette | 20,558 | 920×144 | Panel gris |
| Recette/Plat | 12,12 | 128×120 | Panel gris moyen |
| Recette/Plat/Nom | 0,0 | 128×120 | Bibimbap (placeholder), centré |
| Recette/Titre | 155,8 | 350×28 | Recette à réaliser |
| Recette/Progression | 690,8 | 215×28 | 0 / 6, aligné à droite |
| Recette/Liste | 155,43 | 750×86 | Separation = 4 |
| Erreurs | 737,96 | 203×444 | Panel |
| Erreurs/Titre | 10,10 | 183×32 | Erreurs, centré |
| Erreurs/ScrollContainer | 10,50 | 183×384 | Horizontal Scroll Mode = Disabled |
| Erreurs/ScrollContainer/Liste | géré par le parent | automatique | Horizontal Expand + Fill |

## 4 — Code recette_ui.gd

```gdscript
extends CanvasLayer

@onready var liste_recette: HBoxContainer = $Recette/Liste
@onready var liste_erreurs: VBoxContainer = $Erreurs/ScrollContainer/Liste

func afficher_recette(recette: Array[String], trouves: Array[String], bonus: String, bonus_collecte: bool):
    for enfant in liste_recette.get_children():
        liste_recette.remove_child(enfant)
        enfant.queue_free()
    for nom in recette:
        var valide := nom in trouves
        var texte := nom
        if valide:
            texte += "\n✓"
        liste_recette.add_child(creer_carte(texte, Vector2(100, 86), valide))
    var texte_bonus := bonus + "\nBonus"
    if bonus_collecte:
        texte_bonus += "\n✓"
    liste_recette.add_child(creer_carte(texte_bonus, Vector2(100, 86), bonus_collecte))
    $Recette/Progression.text = str(trouves.size()) + " / " + str(recette.size())

func creer_carte(texte: String, dimensions: Vector2, valide: bool = false) -> Panel:
    var carte := Panel.new()
    carte.custom_minimum_size = dimensions
    carte.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#dddddd")
    style.border_color = Color("#278440") if valide else Color("#888888")
    style.set_border_width_all(3 if valide else 1)
    style.set_corner_radius_all(4)
    carte.add_theme_stylebox_override("panel", style)
    var label := Label.new()
    label.text = texte
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_color_override("font_color", Color("#333333"))
    label.add_theme_font_size_override("font_size", 13)
    carte.add_child(label)
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    return carte

func ajouter_erreur(nom: String):
    var carte := creer_carte(nom + "   -1 ★", Vector2(160, 55))
    liste_erreurs.add_child(carte)
    $Erreurs/ScrollContainer.ensure_control_visible.call_deferred(carte)

```

## 5 — Tests locaux

Ouvre recette_ui.tscn et ajoute temporairement au script :
```gdscript
func _ready():
    var test_recette: Array[String] = ["Riz", "Bœuf", "Œuf", "Carotte", "Épinards", "Champignon"]
    var test_trouves: Array[String] = ["Riz", "Œuf"]
    afficher_recette(test_recette, test_trouves, "Sésame", false)
    ajouter_erreur("Citron")
```
F6 : vérifie les contours verts, la progression et la zone d'erreurs. Retire le `_ready()` temporaire avant commit. Teste aussi l'ingrédient comme indiqué à l'étape 2. Ne lance pas F5 sur l'ancien Main avec le nouveau regles.gd : leurs interfaces sont incompatibles avant la fusion. Explique à ton binôme les vagues, le signal de clic et la liste dynamique ; il te montre le chrono et la gestion des étoiles.

## Envoyer et intégrer

```bash
git status
git add scripts/regles.gd scenes/ingredient.tscn scripts/ingredient.gd scenes/recette_ui.tscn scripts/recette_ui.gd
```
Ajoutez également les `.uid` générés pour vos nouveaux scripts s'ils existent (pas `.godot/`).
```bash
git commit -m "Vagues et interface de collecte"
git push -u origin feature/collecte-recette
```
Ouvrez chacun une Pull Request vers `main`. Relisez ensemble, fusionnez d'abord PC 2 puis PC 1. Fermez Godot avant de changer de branche, sauvegardez et vérifiez que `git status` est propre.
```bash
git switch main
git pull --ff-only
```
Rouvrez Godot et lancez F5. Testez ensemble les 5 étoiles, le chrono, les dix cartes, la validation verte, les erreurs, le bonus pris et manqué, les trois fins et Rejouer. Corrigez sur une nouvelle branche en vous répartissant les fichiers.

**Limite :** ces scripts et scènes n'ont pas été exécutés dans Godot ici. Les tests locaux et communs sont indispensables.

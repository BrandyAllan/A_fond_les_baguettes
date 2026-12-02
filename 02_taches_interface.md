# À fond les baguettes ! — Fiche 2 : Interface et ingrédients

**Responsable : ta binôme (PC 2)** · Godot 4.x · Gray-box 960 × 720

Objectif : construire les scènes réutilisables, détecter les clics et afficher les retours du gameplay. Ton binôme réalise la logique de partie dans la fiche 1. Vous relisez ensemble les deux codes, puis inversez les rôles pour les corrections.

## 0 — Git

Après avoir accepté l'invitation GitHub, si le projet n'est pas encore cloné :

```bash
cd ~/Documents
git clone git@github.com:BrandyAllan/A_fond_les_baguettes.git
cd A_fond_les_baguettes
```

Cette adresse suppose que ta clé SSH est configurée. Si le projet est déjà cloné, ouvre simplement son dossier. Utilisez la même version de Godot. Depuis le dossier contenant `project.godot` :

```bash
git switch main
git pull --ff-only
git switch -c feature/interface
```

Tu crées uniquement `scenes/ingredient.tscn`, `scripts/ingredient.gd`, `scenes/hud.tscn`, `scripts/hud.gd` et leurs fichiers `.uid` générés par Godot. Ne modifie ni `main.tscn`, ni `main.gd`, ni `regles.gd`, ni les anciens fichiers `cible` et `piege`. N'ajoute pas `.godot/` à Git.

## 1 — Règles et disposition communes

- 60 secondes, 5 étoiles maximum, dix ingrédients par vague, 2 secondes maximum.
- Recette : Riz, Bœuf, Œuf, Carotte, Épinards, Champignon. Sésame = bonus facultatif.
- Les cartes de la zone centrale ne révèlent pas si un ingrédient est correct.
- Bon clic : carte de recette entourée en vert. Mauvais clic : historique à droite et −1 étoile.
- Bonus : restaure 5 étoiles ; une seule apparition au maximum.
- Overlay final : réussi, incomplet ou raté. Le gameplay décide de l'état ; le HUD l'affiche.
- Aucun son ni image : uniquement des rectangles et des textes.

Disposition à reproduire (coordonnées de la fenêtre 960 × 720) :

```text
┌───────────────────────────────────────────────────────────┐
│ ★★★★★           À fond les baguettes !             60 s │
├─────────────────────────────────────────────┬─────────────┤
│  Zone des ingrédients (5 colonnes × 2)       │ Erreurs     │
│  [Riz] [Citron] [Œuf] [Poulet] [Carotte]     │ Citron -1 ★ │
│                                             │             │
│  [...] [...] [...] [...] [...]              │             │
├─────────────────────────────────────────────┴─────────────┤
│ [Plat]  Recette à réaliser                         0 / 6 │
│         [Riz][Bœuf][Œuf][Carotte][Épinards][Champ.][Bonus]│
└───────────────────────────────────────────────────────────┘
```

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

## 3 — Construire le HUD dans l'éditeur

Créer une nouvelle scène avec une racine CanvasLayer nommée `HUD`. Enregistrer `scenes/hud.tscn`, attacher `scripts/hud.gd` (code à l'étape 4).

Créer les nœuds exactement comme ci-dessous. Pour les Control sous CanvasLayer, fixer les ancres en haut à gauche. Les positions des enfants sont relatives à leur parent.

```text
HUD (CanvasLayer)
├── Etoiles (Label)
├── Titre (Label)
├── Temps (Label)
├── Recette (Panel)
│   ├── Plat (Panel)
│   │   └── Nom (Label)
│   ├── Titre (Label)
│   ├── Progression (Label)
│   └── Liste (HBoxContainer)
├── Erreurs (Panel)
│   ├── Titre (Label)
│   └── ScrollContainer (ScrollContainer)
│       └── Liste (VBoxContainer)
└── Overlay (ColorRect)
    └── Fenetre (Panel)
        ├── Titre (Label)
        ├── Plat (Panel)
        │   └── Etat (Label)
        ├── Etoiles (Label)
        ├── Progression (Label)
        └── Rejouer (Button)
```

### En-tête et recette

| Nœud | Position X,Y | Taille | Texte / réglage |
|---|---|---|---|
| Etoiles | 24,16 | 250×50 | ★★★★★, taille 28 |
| Titre | 275,16 | 410×50 | À fond les baguettes !, centré, taille 24 |
| Temps | 736,16 | 200×50 | 60 s, aligné à droite, taille 28 |
| Recette | 20,558 | 920×144 | Panel gris |
| Recette/Plat | 12,12 | 128×120 | Panel gris moyen |
| Recette/Plat/Nom | 0,0 | 128×120 | Bibimbap (placeholder), centré |
| Recette/Titre | 155,8 | 350×28 | Recette à réaliser |
| Recette/Progression | 690,8 | 215×28 | 0 / 6, aligné à droite |
| Recette/Liste | 155,43 | 750×86 | Separation = 4 |

### Zone d'erreurs

| Nœud | Position X,Y | Taille | Réglage |
|---|---|---|---|
| Erreurs | 737,96 | 203×444 | Panel |
| Erreurs/Titre | 10,10 | 183×32 | Erreurs, centré |
| Erreurs/ScrollContainer | 10,50 | 183×384 | Horizontal Scroll Mode = Disabled |
| Erreurs/ScrollContainer/Liste | géré par le parent | automatique | Horizontal Expand + Fill |

### Overlay de fin

| Nœud | Position X,Y | Taille | Réglage |
|---|---|---|---|
| Overlay | 0,0 | 960×720 | noir, alpha 0,65 ; Visible = Off |
| Overlay/Fenetre | 250,100 | 460×520 | Panel |
| Fenetre/Titre | 20,20 | 420×55 | centré, taille 26 |
| Fenetre/Plat | 100,90 | 260×210 | Panel gris |
| Fenetre/Plat/Etat | 0,0 | 260×210 | centré |
| Fenetre/Etoiles | 20,315 | 420×65 | centré, taille 32 |
| Fenetre/Progression | 20,385 | 420×35 | centré |
| Fenetre/Rejouer | 120,440 | 220×55 | Rejouer |

Pour les panels, personnaliser Theme Overrides → Styles → Panel avec un StyleBoxFlat si souhaité. Garder des couleurs grises contrastées et les textes lisibles (les trois Labels du haut doivent être foncés sur le fond clair du jeu). Les Labels et les panels décoratifs peuvent avoir Mouse Filter = Ignore ; le ScrollContainer et le Button gardent leurs réglages interactifs. L'Overlay utilise Mouse Filter = Stop. Laisse la zone centrale libre : aucun Control plein écran visible ne doit bloquer les Area2D.

## 4 — Code complet : `scripts/hud.gd`

```gdscript
extends CanvasLayer

signal rejouer_demande

@onready var liste_recette: HBoxContainer = $Recette/Liste
@onready var liste_erreurs: VBoxContainer = $Erreurs/ScrollContainer/Liste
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

À comprendre : la liste est construite depuis les tableaux transmis par Main ; elle ne possède pas de recette en dur. `StyleBoxFlat` permet de changer les contours sans image. Le signal `rejouer_demande` informe Main sans recharger la scène depuis le HUD.

## 5 — Tester l'interface indépendamment du gameplay

Dans `_ready()` de `hud.gd`, ajoute temporairement ces lignes **après** la connexion du bouton :

```gdscript
    var test_recette: Array[String] = ["Riz", "Bœuf", "Œuf", "Carotte", "Épinards", "Champignon"]
    var test_trouves: Array[String] = ["Riz", "Œuf"]
    afficher_recette(test_recette, test_trouves, "Sésame", false)
    afficher_etoiles(4)
    afficher_temps(42)
    ajouter_erreur("Citron")
```

Ouvre `hud.tscn` et lance F6. Contrôle les dimensions, le contour vert sur Riz et Œuf, quatre étoiles, 42 s et l'erreur à droite. Pour tester l'overlay, ajoute temporairement `afficher_resultat("incomplet", 4, 2, 6)` à la suite. Essaie aussi `reussi` et `rate`. Le bouton émet un signal mais ne relance pas la scène seule, puisque Main n'est pas présent.

**Retire toutes les lignes de test** avant le commit. Ne modifie pas le contrat : `afficher_recette`, `afficher_etoiles`, `afficher_temps`, `ajouter_erreur`, `afficher_resultat`, `rejouer_demande` sont utilisés par le gameplay.

## 6 — Envoyer ton travail

```bash
git status
git add scenes/ingredient.tscn scenes/hud.tscn scripts/ingredient.gd scripts/hud.gd
```

Si Godot a créé les deux fichiers `.uid`, ajoute-les aussi :

```bash
git add scripts/ingredient.gd.uid scripts/hud.gd.uid
```

```bash
git commit -m "Interface : ingrédients, recette, erreurs et résultat"
git push -u origin feature/interface
```

Ouvre une Pull Request vers `main`. Ton binôme relit et teste tes scènes. Fusionnez d'abord l'interface, puis le gameplay. Ensuite, chacun récupère le projet complet :

```bash
git switch main
git pull --ff-only
```

Lancez F5 après les deux fusions. Si une erreur apparaît, copiez le message exact de Godot et corrigez sur une nouvelle branche.

## 7 — Validation à deux et inversion des rôles

- [ ] Les cartes sont lisibles, cliquables et non superposées.
- [ ] La recette est en bas, sans débordement ; le contour vert apparaît après un bon clic.
- [ ] Les erreurs apparaissent à droite, le défilement fonctionne.
- [ ] Les cinq étoiles, le chrono et la progression sont actualisés correctement.
- [ ] Les trois overlays correspondent aux trois états.
- [ ] Le bouton Rejouer et Entrée réinitialisent le jeu après intégration.
- [ ] Tu expliques à ton binôme les nœuds, signaux et méthodes du HUD ; il t'explique les vagues et l'état de partie.

Pour la séance suivante, inversez les rôles : tu ajustes un paramètre gameplay (durée des vagues ou bonus), et ton binôme ajuste la mise en page. Ne travaillez pas simultanément dans le même fichier.

**Limite :** le guide a été préparé à partir des scènes du ZIP initial, sans exécution de Godot ici. La recette, les dimensions et la classification des résultats sont des choix provisoires de gray-box, à valider ensemble.

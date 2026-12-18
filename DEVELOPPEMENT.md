# Guide de développement — UniverCity

Ce document présente les **outils et technologies utilisés**, l'**architecture du projet** ainsi que les **procédures concrètes pour poursuivre le développement** d'**UniverCity** (ajout de bâtiments, équilibrage, tutoriel, débogage et export).

---

## 1. Outils et technologies utilisés

| Catégorie | Outil / Technologie | Rôle dans le projet |
|---|---|---|
| **Moteur de jeu** | **Godot Engine 4.7** (`GL Compatibility`) | Moteur 2D/UI principal, gestion de scènes, rendu OpenGL compatible sur la majorité des machines |
| **Langage** | **GDScript 2.0** (typage statique) | Ensemble de la logique métier, gestion de l'économie, de la population, des ressources et des cinématiques |
| **Rendu & effets** | **Shaders GLSL Godot (`.gdshader`)** | Jauges arrondies du HUD (`rounded_gauge.gdshader`), verre dépoli du menu (`frosted_glass.gdshader`), effets atmosphériques et fin de partie |
| **Interface & typographie** | **Godot Control UI** + `Baloo 2` & `Fredoka` | HUD dynamique, popups contextuelles au survol, *Carnet du Maire*, tutoriel interactif, menu debug |
| **Gestion de versions** | **Git & GitLab** (`git.unistra.fr`) | Branches `main` (stable), `dev` (intégration) et branches de fonctionnalités, tags de release |
| **Export & distribution** | **Godot Export Templates 4.7** | Compilation d'exécutables autonomes (`.pck` embarqué) pour Windows 64 bits (`.exe`) et Linux 64 bits (`.x86_64`) |

---

## 2. Organisation du dépôt et architecture du code

```text
T3/
├── README.md                  # Présentation générale, captures et installation
├── DESCRIPTION.md             # Concept ludique et objectifs pédagogiques
├── DEVELOPPEMENT.md           # Ce guide technique (stack, architecture, extension)
├── photos/                    # Captures d'écran de la documentation
└── un-jeu/                    # Projet Godot 4.7 (ouvrir project.godot)
    ├── project.godot          # Configuration moteur, scène d'entrée (main_menu.tscn)
    ├── export_presets.cfg     # Presets d'export Windows Desktop & Linux
    ├── Assets/                # Sprites bâtiments, icônes métiers, audio (musique & SFX)
    ├── Fonts/                 # Polices Baloo 2 et Fredoka
    ├── Scenes/                # Scènes Godot (.tscn) : menu, carte principale, 9 bâtiments, tuto
    ├── Shaders/               # Shaders GLSL (.gdshader)
    └── Scripts/               # Scripts GDScript (.gd)
```

### Scripts principaux (`un-jeu/Scripts/`)

| Script | Responsabilité |
|---|---|
| `game_manager.gd` | Orchestrateur central (`scene1.tscn`) : placement/suppression sur grille `TileMapLayer`, budget (`score_money`, `+$/s`), paliers de science (`max_science_per_tier`), déblocages, HUD, popups et déclenchement des fins |
| `building.gd` | Classe de base `Building` partagée par les 9 bâtiments : coût, empreinte (`footprint`), production argent/science/ressources, jauge au-dessus des écoles (`SchoolOverheadUI`), badge vert « plein » (`FullBadge`) et lancement de l'animation de construction |
| `population_manager.gd` | Gestion des **100 citoyens fixes** (`Citizen`) : cycles de formation séquentiels dans les écoles, embauche automatique (bâtiments vitaux Ferme/Labo en priorité), mobilisation de travailleurs vers Lycée/Université |
| `resource_manager.gd` | Simulation des réserves **Agricole** et **Pilules** (ère débloquée au palier 3), délais de grâce et déclenchement du signal `game_over_triggered` |
| `building_hover_popup.gd` | Popup dynamique au survol d'un bâtiment posé : effectifs, réglages `+ / -` et bouton `Relancer` des écoles, état grisé lorsqu'il n'y a plus de candidat à former, avancement de la Fusée |
| `tutoriel_manager.gd` | Tutoriel interactif pas-à-pas lancé automatiquement au démarrage (`auto_start = true`) |
| `how_to_play_popup.gd` | *Carnet du Maire* (bouton `i` du HUD) : pense-bête illustré sans spoiler |
| `debug_screen.gd` | Panneau de test temps réel (`F3` ou `Ctrl+Maj+D`) : argent, science, paliers, population, vitesse `x0.5`–`x10`, skip tutoriel, calques de debug et test direct des fins |
| `camera.gd` | Caméra 2D avec zoom vers le curseur, déplacement sur les bords et verrouillage cinématique |
| `world_timer.gd` | Cadenceur 1 s (`second_tick`) qui déclenche le versement périodique des revenus |
| `construction_fx.gd`, `rocket_ending_cinematic.gd`, `game_over_cinematic.gd`, `moon_dlc_popup.gd` | Effets de chantier, cinématiques de victoire/défaite et écran de fin |

---

## 3. Comment poursuivre le développement

### 3.1. Préparer l'environnement local

1. Installer **Godot Engine 4.7** (standard ou Mono — le projet est 100 % GDScript et ne nécessite aucun SDK C# pour l'exécution).
2. Cloner le dépôt et basculer sur `dev` :
   ```bash
   git clone https://git.unistra.fr/t3-des-enfers/goj26-t3-a.git
   cd goj26-t3-a
   git checkout dev
   ```
3. Ouvrir `un-jeu/project.godot` dans Godot et appuyer sur **F5**.
4. Pour valider rapidement la syntaxe d'un script en ligne de commande sans lancer l'éditeur :
   ```bash
   godot --headless --path un-jeu --check-only --script res://Scripts/game_manager.gd
   ```

### 3.2. Ajouter un nouveau bâtiment

1. Créer une nouvelle scène dans `un-jeu/Scenes/<nom>.tscn` avec un nœud racine `Node2D` attaché à `res://Scripts/building.gd` et un enfant `Sprite2D`.
2. Configurer dans l'inspecteur ses propriétés exportées (`footprint`, `display_name`, `building_cost`, `building_type` = `PRODUCTION` ou `SCHOOL`, `money_production`, `science_production`, `max_capacity`, `qualification_level`, et éventuellement `produced_resource` / `worker_resource_production`).
3. Dans `un-jeu/Scenes/scene1.tscn` : ajouter son `TextureButton` dans `CanvasLayer/BarreBatiment/HBoxContainer` ainsi que son visuel dans `images_batiments` et `images_infos` sur `GameManager`.
4. Dans `un-jeu/Scripts/game_manager.gd` :
   - Exporter la scène `@export var <nom>_scene: PackedScene`.
   - L'ajouter à `building_buttons`, `building_names`, `_get_building_scene_by_index()`, aux callbacks de `_ready()` et au palier correspondant dans `_get_batiments_du_palier()`.

### 3.3. Modifier l'équilibrage ou ajouter un palier d'innovation

- **Paliers de science & coût des écoles** (`un-jeu/Scripts/game_manager.gd`) :
  - `max_science_per_tier` (actuellement `[6, 14, 44, 120, 345]`) définit le seuil de chaque palier.
  - `school_cost_scaling` (actuellement `2.0`) contrôle la multiplication du prix des écoles posées en double.
  - `score_money` définit le budget initial (`650 $` — veiller à ce qu'il reste `>= coût Ferme + coût École` pour le tutoriel).
  - Pour ajouter un palier supplémentaire : incrémenter `PALIER_MAX`, ajouter son seuil dans `max_science_per_tier`, son déblocage dans `_get_batiments_du_palier()`, son titre dans `noms_innovations` et sa description dans `innovations_descriptions`.
- **Statistiques d'un bâtiment** : modifier directement les propriétés exportées dans le fichier `un-jeu/Scenes/<batiment>.tscn` correspondant (les fiches clic droit `InfoAchatBatiment` se mettent à jour dynamiquement).
- **Survie (Nourriture & Pilules)** : régler les `@export` de `un-jeu/Scripts/resource_manager.gd` (stocks initiaux, intervalles de production/consommation, délais de grâce).

### 3.4. Faire évoluer le tutoriel ou le *Carnet du Maire*

- **Tutoriel interactif** : éditer `_construire_liste_etapes()` dans `un-jeu/Scripts/tutoriel_manager.gd` (chaque étape est un dictionnaire typé `TEXTE_SEUL`, `PLACER_BATIMENT` ou `MODIFIER_ECOLE`).
- **Pense-bête (bouton `i`)** : éditer `_build_main_spread()` dans `un-jeu/Scripts/how_to_play_popup.gd`.

### 3.5. Utiliser les outils de débogage intégrés

En jeu, appuyer sur **`F3`** (ou **`Ctrl+Maj+D`**) ouvre le panneau flottant `DebugScreen` (`un-jeu/Scripts/debug_screen.gd`) :
- **Passer le tutoriel** en 1 clic dès le lancement.
- **Économie & temps** : modifier l'argent/science, sauter au palier suivant, activer la construction gratuite/instantanée, accélérer la simulation (`x0.5` à `x10`).
- **Survie & population** : ajuster ou geler les stocks, ajouter des citoyens par diplôme, diplômer instantanément les élèves en cours.
- **Inspecteur & fins** : afficher les calques `IslandZone`, `ZonesBlocages` et cases occupées, ou déclencher directement les cinématiques (Game Over, Fusée, DLC Lune).

### 3.6. Exporter une nouvelle version

Les presets sont prêts dans `un-jeu/export_presets.cfg` (avec `binary_format/embed_pck=true` pour produire un exécutable unique autonome). Après avoir installé les *Export Templates* de Godot 4.7 :

```bash
mkdir -p exports/windows exports/linux
godot --headless --path un-jeu --export-release "Windows Desktop" ../exports/windows/UniverCity.exe
godot --headless --path un-jeu --export-release "Linux" ../exports/linux/UniverCity.x86_64
```

Les exécutables peuvent ensuite être compressés en `.zip` et publiés dans une nouvelle **Release GitLab** associée à un tag (`git tag -a v1.x.0 -m "..."`).

---

## 4. Conventions de code et workflow Git

- **Branches** : développer sur une branche dédiée (`feature/<nom>` ou `fix/<nom>`), intégrer et tester sur `dev`, puis fusionner `dev` dans `main` pour les livraisons stables.
- **Commits** : préfixes explicites (`feat:`, `fix:`, `style:`, `balance:`, `docs:`, `chore:`).
- **GDScript** : typage statique systématique (`var`, paramètres et retours de fonctions), variables privées préfixées par `_`, vérifications `is_instance_valid(...)` avant d'accéder aux nœuds dynamiques, et aucun fichier temporaire (`*.tmp`) dans le dépôt.

# Présentation du projet

**UniverCity** est un jeu sérieux qui modélise la transition d'une société agricole vers une société technologique.

Le joueur construit des infrastructures, forme sa population, gère ses ressources et débloque des innovations pour répondre aux besoins de sa société tout en observant l'impact de la massification scolaire.

Pour davantage d'explications sur le sujet et les objectifs pédagogiques, veuillez voir [DESCRIPTION.md](./DESCRIPTION.md).

## Captures d'écran

### Interface d'accueil
![Écran d'intro](./photos/accueil.png)

### Interface en jeu
![jeu](./photos/interface_jeu.png)

### Interface de fin de partie
![fin](./photos/end_game.png)

## Procédures d'installation et d'exécution

### 1. Depuis les exécutables (recommandé)

Télécharger la dernière version du jeu sur la page des releases GitLab : [Télécharger UniverCity (v1.0.0)](https://git.unistra.fr/t3-des-enfers/goj26-t3-a/-/releases).

- **Windows (64 bits)** :
  1. Télécharger `UniverCity-Windows-x86_64.zip` et décompresser l'archive.
  2. Double-cliquer sur `UniverCity.exe` pour lancer le jeu.
- **Linux (64 bits)** :
  1. Télécharger `UniverCity-Linux-x86_64.zip` et décompresser l'archive.
  2. Rendre le binaire exécutable si nécessaire (`chmod +x UniverCity.x86_64`) puis lancer `./UniverCity.x86_64`.

### 2. Depuis les sources (Godot 4.7)

1. Cloner le dépôt :
   ```bash
   git clone https://git.unistra.fr/t3-des-enfers/goj26-t3-a.git
   ```
2. Ouvrir le dossier `un-jeu/` dans **Godot Engine 4.7** (moteur de rendu *Compatibility*).
3. Appuyer sur **F5** (ou cliquer sur *Lancer le projet*) pour démarrer **UniverCity**.

## Outils, technologies et poursuite du développement

- **Stack technique** : **Godot Engine 4.7** (`GL Compatibility`), **GDScript 2.0** (typage statique), **shaders GLSL** (`.gdshader`), polices `Baloo 2` / `Fredoka`, **Git / GitLab** et **Godot Export Templates** (Windows & Linux 64 bits).
- **Poursuivre le développement** : l'architecture complète des scènes et scripts, les procédures pour ajouter un bâtiment ou un palier d'innovation, modifier l'équilibrage, utiliser le panneau de debug (`F3`) et exporter de nouvelles versions sont détaillées dans **[DEVELOPPEMENT.md](./DEVELOPPEMENT.md)**.

## Contributeurs
  - [ALGLAVE Alexia](https://github.com/alexiaa26)
  - [SOOBRAYEN Ethan](https://github.com/EthanAymeric)
  - [LONGO Fabio](https://github.com/nexxooo)
  - [GALATI Maxime](https://github.com/GalatiMaxime)

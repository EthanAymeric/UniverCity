# DESCRIPTION

## 1. Description générale du jeu

**UniverCity** est un *serious game* de type *city-builder*. C'est un jeu de gestion qui modélise la transition progressive d'une société agricole vers une société technologique.

Au fil de la partie, la carte se remplit et l'espace disponible devient limité : pour continuer à faire évoluer sa ville, le joueur est amené à construire des bâtiments technologiques de plus en plus complexes et à réorganiser progressivement les infrastructures de début de partie, comme les exploitations agricoles ou les usines.

Cette transformation modifie directement la structure des besoins en main-d'œuvre. Lors de la partie, les usines laissent place à des infrastructures plus avancées, et la demande en ouvriers diminue au profit d'une population davantage formée (Techniciens puis Ingénieurs).

Le joueur doit ainsi accompagner ce changement par la massification scolaire afin de stimuler de nouvelles innovations, avec pour objectif final d'atteindre le palier 5 pour construire le bâtiment ultime — la **Fusée qui décoiffe** — puis remplir la barre de Science pour partir conquérir l'espace.

## 2. Objectifs pédagogiques choisis

Le projet s'articule autour de la thématique de la **massification de l'éducation** et de son impact sur l'évolution d'une société.

À travers ses mécaniques de gestion, **UniverCity** aborde plusieurs notions clés :

- Le phénomène de **massification scolaire** : c'est-à-dire l'élévation globale du niveau d'éducation d'une population fixe de 100 habitants.
- **L'évolution des besoins de la société** en termes de niveaux d'études et de qualifications, ainsi que la réduction progressive du besoin en main-d'œuvre peu qualifiée au profit de profils plus formés.
- Le **temps long** propre aux cycles de formation, dont les effets demandent de l'anticipation avant d'être pleinement visibles, avec une progression volontairement de plus en plus lente à chaque palier.
- L'équilibre à trouver entre investissements éducatifs, infrastructures économiques et besoins vitaux de la société.

Ces besoins sont représentés par des jauges dynamiques qui évoluent au fil de la partie en fonction de la structure de la ville et de l'avancement technologique.

Le lien entre ces objectifs et l'apprentissage repose directement sur la transformation visuelle et structurelle de la carte au fil des investissements dans l'éducation. Lorsque le joueur investit dans la formation de sa population, de nouvelles innovations se débloquent et permettent d'implanter des bâtiments technologiques plus avancés, ce qui rend peu à peu secondaires les infrastructures du début de partie.

Cette mutation s'accompagne également d'une évolution de la nutrition et des modes de consommation : la population commence avec une alimentation agricole brute produite par les fermes, avant de découvrir en milieu de partie des pilules nutritives produites dans des laboratoires de haute technologie.

Le joueur observe ainsi concrètement comment la montée en qualification de la main-d'œuvre transforme à la fois l'économie, les infrastructures et les besoins quotidiens de la société.

## 3. Actions du joueur

- Construire des bâtiments de production (Jolie ferme, Usine polluante, Bureaux ennuyeux, Labo sans saveur, Datacenter, Fusée qui décoiffe).
- Construire des bâtiments d'éducation (École facile, École plus dure, École très dure).
- Choisir l'emplacement de chaque bâtiment sur la carte (avec pose en série via `Maj + Clic`).
- Détruire des bâtiments existants pour libérer de l'espace ou réorganiser la ville.
- Ajuster et relancer les cycles de formation pour faire monter le niveau de qualification de la population et débloquer de nouvelles innovations.
- Consulter les fiches de bâtiments (clic droit), la Route des innovations, les paramètres du jeu, le tutoriel interactif et le *Carnet du Maire* (bouton `i`).

## 4. Informations renvoyées au joueur

### Bouton innovation

En haut à gauche de l'interface, un bouton illustré par l'innovation en cours permet d'ouvrir la fenêtre dédiée à la **Route des innovations**. Le joueur peut y visualiser l'ensemble des innovations déjà débloquées ainsi que celles restant à débloquer au fil de sa progression.

![route](./photos/Route_inno.png)

### Ressources (points de science et argent)

Le panneau latéral gauche affiche en continu les ressources clés de la partie : la jauge de **points de science** (dont le seuil augmente progressivement à chaque palier) et le budget disponible en **dollars (`$`)**, accompagné du **compteur global de gain par seconde (`+X $/s`)**. Ces indicateurs permettent au joueur de suivre sa capacité d'investissement et l'avancement global de sa société.

### Barres de besoins en main-d'œuvre

Toujours dans le panneau latéral gauche, des barres indiquent la répartition de la main-d'œuvre selon les niveaux de qualification : habitants non diplômés, puis Ouvriers, Techniciens et Ingénieurs (verrouillés par des cadenas tant que les paliers correspondants ne sont pas atteints), en distinguant les habitants en poste et au chômage. Sur la carte, un badge vert `✓` dans le coin d'un bâtiment indique qu'il est plein.

### Jauges de nutrition

En haut à droite de l'écran, des jauges dédiées à la nutrition reflètent l'évolution de l'alimentation de la société : d'abord les produits agricoles issus de la ferme, puis l'apparition des pilules nutritives au palier 3. Si les réserves alimentaires restent vides trop longtemps, la partie se termine sur un Game Over.

### Barres de progression de formations

Sur la carte, de petites jauges s'affichent directement au-dessus des écoles actives. Elles permettent au joueur de suivre en temps réel la progression, le temps restant et de relancer un nouveau cycle de formation en un clic (elles se masquent automatiquement lorsqu'il n'y a plus aucun habitant éligible à former).

### Fenêtres de passage de niveau

À chaque passage de palier, une fenêtre s'affiche pour informer le joueur des nouveaux bâtiments qu'il vient de débloquer. Elle propose également un texte qui raconte l'histoire de l'innovation associée à ce nouveau palier.

![inno](./photos/unlock_inno.png)

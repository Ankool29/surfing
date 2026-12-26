# Étape 8 — Trouver le meilleur spot du jour

Statut : Terminée (2026-12-26, confirmée sur téléphone)

## Objectif
Un vrai jeu : une météo tirée au hasard, plusieurs spots, et une seule bonne question, « où aller surfer aujourd'hui ? ». On répond comme un vrai surfeur : on va sur la plage et on regarde casser les vagues.

## Déroulement d'une journée
1. **Météo du jour** : houle et vent tirés au hasard, affichés en une ligne.
2. **Quatre spots** sur une même côte. On passe de l'un à l'autre en glissant le doigt sur le côté.
3. **Observer** : on arrive sur la plage du spot et on regarde les vagues. Aucune note n'est affichée : c'est à l'œil de juger.
4. **Surfer ici** : trois vagues sur ce spot. La meilleure donne le score.
5. **Verdict** : le jeu montre les quatre spots classés, lequel était le meilleur et pourquoi (« trop de vent de mer », « fermait »). Puis « Nouvelle journée ».

## Vue de la plage
- On est debout en haut de la dune, face à la mer, le soleil sur l'horizon. On voit tout le spot, environ 600 m de large.
- **Ce sont les vraies vagues du spot**, pas un décor : les crêtes, la ligne de cassure et la mousse viennent du calcul de l'étape 6 (phase de la houle, réfraction, heure de cassure). Une droite qui déroule 20 s se voit dérouler 20 s ; une vague qui ferme se voit fermer.
- Le vent se voit aussi : panache d'embruns, clapot, moutons, herbes de la dune qui se couchent dans le bon sens.
- Glisser le doigt de haut en bas : jumelles, pour regarder un pic de près. Toucher la mer : partir de ce pic si la vague y est surfable.
- **Décor selon la famille** : dune et herbes (bancs de sable), avancée de rochers (pointe), côte basse et rocheuse (récif). Quelques petits surfeurs dans l'eau donnent l'échelle.
- Même style que le reste : pixel art, coucher de soleil, même palette.

## Ce qui différencie les spots
- **La famille et le fond**, comme à l'étape 6.
- **L'orientation de la côte** (jusqu'à 40° de chaque côté) : la même houle arrive de face sur un spot et de travers sur un autre ; le même vent est de terre ici et de côté là. Une côte de travers reçoit moins d'énergie : hauteur multipliée par √cos(écart), puis réfraction calculée comme aujourd'hui.
- Au moins un spot sur quatre est surfable chaque jour ; sinon, on tire une autre météo.

## Note d'un spot (cachée jusqu'au verdict)
Les études de surf retiennent la hauteur, la période, le vent, la direction et l'angle de déroulement. La note combine ce que le jeu calcule déjà : durée de la vague, hauteur, creux, vent, régularité du déroulement. Elle est vérifiée par le pilote automatique : le spot le mieux noté doit être celui où il fait les meilleurs scores.

## Score d'une vague
Secondes debout, secondes dans le tube comptées plus fort, rollers, vitesse maximale. Une chute garde le score acquis avant elle.

## Interface
- À l'ouverture : la plage du premier spot, avec trois éléments discrets : la météo en haut, « Surfer ici » en bas, quatre petits points pour les spots.
- Une petite icône de carte ouvre le panneau actuel (carte, tempête, vent) en **mode libre**, qui reste disponible comme aujourd'hui.
- Pendant les trois vagues : le numéro de la vague et le score, rien d'autre. Une icône de plage permet de revenir observer.

## Méthode
1. Essai isolé de la vue de la plage, montré en image et en vidéo **avant** de l'intégrer au jeu.
2. Après accord : journée, choix, score et verdict.

Technique : une seule nappe et un shader qui lit une petite texture donnée par `SpotSim` (phase, hauteur, distance à la cassure). Le décor est fait par script ; PixelLab seulement pour les éléments dessinés (rochers, herbes), si le rendu par script ne suffit pas.

## Choix faits en codant
- Retour du joueur (2026-12-26) : de la dune, on ne se rend pas compte des vagues. La vue s'ouvre maintenant au bord de l'eau, un peu après la fin de la vague, d'où on la voit venir et dérouler ; le regard reste sur la cassure quand on marche. La dune et les jumelles restent accessibles d'un geste vertical.
- Retour du joueur (2026-12-26, soir) : on ne voyait pas si la vague fait des tubes. La nappe de la plage ne pouvait pas se replier ; autour de la cassure, elle est remplacée par la vraie coupe 3D de la vague surfée (`vague3d.gdshader`, mode `plage`), une instance par crête, avec l'heure, la place, la hauteur et le creux calculés pour le spot. On regarde depuis l'épaule, dans l'ouverture du tube.
- Mise en scène : rivage ramené à 95 m derrière la cassure, distances réduites de moitié, hauteur des vagues doublée, chute de la lèvre ralentie trois fois (sinon le tube, resserré, serait trop court pour être vu) ; les vagues s'éteignent avant d'arriver sur nous. Place et heure de la cassure restent celles du calcul.
- Le doigt glissé sur le côté tourne la tête (la pointe ne tient pas en entier à l'écran) ; on change de spot avec les boutons « Autre spot ».
- Pas de choix du pic en touchant la mer : deux boutons, « Surfer la gauche » et « Surfer la droite », selon les vagues qui existent.
- L'atténuation d'une côte de travers n'est pas ajoutée à la main : le calcul de réfraction la contient déjà.
- Une vague ratée au départ ne compte pas dans les trois. Sur la plage, vent et houle sont donnés sans dire si le vent est de terre : c'est à l'œil de juger.
- Chaque fond a sa houle de prédilection (1 à 2,6 m) : certains spots marchent petits, d'autres gros.

## Résultats sans écran (2026-12-26)
50 journées : 48 avec un spot noté au moins 20 sur 100, 20 % de spots insurfables, meilleur spot 11 fois une pointe, 24 un récif, 15 une plage ; note et pilote d'accord sur 53 paires de spots sur 55 ; durée du déroulement sur la plage et dans la vague surfée : rapport médian 1,04.

## Hors étape
Marée, vent qui tourne dans la journée, séries de grosses vagues, lumières du matin et de midi, sons, sauvegarde des records, plusieurs jours enchaînés. Le vent qui tourne était prévu ici : je propose de le garder pour plus tard, l'étape est déjà grande.

## Critères de réussite (sur le téléphone)
1. En regardant la plage, on reconnaît une vague qui déroule d'une vague qui ferme.
2. La vague surfée ressemble à celle qu'on a observée.
3. Les quatre spots d'une journée sont vraiment différents.
4. Le verdict paraît juste et on comprend pourquoi.
5. On a envie de relancer une journée.
6. Au moins 60 images par seconde sur la plage, et toujours autour de 120 en surfant.

## Allègement de la plage (2026-12-26)
25 images/s relevées sur le téléphone. Mesure ici (rendu logiciel, deux spots) : 408 → 147 ms et 343 → 120 ms par image, soit environ 2,8 fois moins de travail. Les bandes de vagues hors champ ne sont plus calculées, une ligne de vague l'est 2 fois au lieu de 5, les gouttes naissent directement sur la crête (1 600 au lieu de 20 000), mer et sol ont des maillages plus légers. Validé par le joueur sur téléphone le 2026-12-26 (chiffre exact non relevé).

## Contrôle sans écran
Banc `tools/banc_journee.gd` : sur 50 journées, au moins un spot surfable, écart net entre le meilleur et le moins bon, meilleur spot différent selon les jours (aucune famille ne gagne presque toujours) ; accord entre la note et les scores du pilote ; heure et place de la cassure identiques sur la plage et dans la vague surfée.

## Risques
- La vue de la plage est un nouveau rendu complet : c'est la partie longue de l'étape.
- Quatre spots à calculer au lancement d'une journée (environ 0,1 à 0,5 s chacun ici) : calcul en tâche de fond pendant qu'on regarde le premier.

## Sources
- Paramètres d'un indice de surf (vague, vent, angle de déroulement) : J. Tausia Hoyal, mémoire — https://javitausia.github.io/DeliWaves/TausiaHoyalJavier-Surfing.pdf
- Échelle de surfabilité en dix points, testée 24 mois à Imperial Beach : ASCE, *Coastal Engineering Practice* (2011) — https://ascelibrary.com/doi/10.1061/41190%28422%2949
- Réfraction, déroulement, creux et vent : sources des étapes 6 et 7.

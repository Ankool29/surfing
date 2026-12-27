# Étape 10 — Les manœuvres

Statut : En cours (cahier validé le 2026-12-27 ; livré, à tester sur téléphone)

## Objectif
Que la façon de surfer compte, pas seulement le temps passé debout : trois figures reconnues, notées sur leur qualité, toujours avec un seul pouce.

## Constat (essais sans écran, vagues de 1,5 et 2,3 m)
- Les virages existent déjà : la planche tourne vite et la vitesse est crédible (27 à 37 km/h).
- Le compteur actuel ne voit presque rien : 1 virage compté au plus sur une suite de cinq ordres haut et bas.
- Le retour vers la mousse s'amorce (la planche repart bien en arrière), mais il finit mal : vitesse tombée à 20 km/h, puis la lèvre sur la tête. À régler avant de le noter.

## Les trois figures
| Figure | Geste du pouce | Reconnue quand |
|---|---|---|
| **Virage en bas** (bottom turn) | descendre, puis remonter | dans le tiers bas, la planche passe de la descente à la montée |
| **Virage en haut** (snap) | monter, puis redescendre | dans le tiers haut, la planche passe de la montée à la descente |
| **Retour** (cutback) | partir loin devant, tirer en arrière, puis repartir | sur l'épaule, la planche fait demi-tour vers la mousse, puis repart |

- Reconnaissance d'après la trajectoire réelle (`scripts/figures.gd`, sans nœud), jamais d'après le geste.
- Une figure compte une fois terminée, encore debout une demi-seconde après. Une chute l'annule.
- Aucune animation imposée, aucune perte de contrôle.

## Points
- **Qualité de chaque figure** : angle du virage × vitesse à l'entrée × place sur la vague. Près de la cassure, elle rapporte bien plus que loin sur l'épaule ; le retour, lui, se juge à l'endroit où il finit.
- **Enchaînement** : un virage en bas rapporte peu seul, mais renforce la figure qui suit dans les 2 secondes.
- **Variété** : la même figure répétée rapporte de moins en moins (100 %, 60 %, 35 %…).
- **Tube** : inchangé, toujours ce qui rapporte le plus.
- **Temps debout** : rapporte moins qu'aujourd'hui.
- Réglages : `data/surfeur.json` (« figures ») et `data/journee.json` (temps, tube, vitesse).

## À l'écran
- Nom de la figure et points affichés une seconde, petits, près du surfeur, sans cacher la vague.
- Verdict : le détail de la meilleure vague (figures, tube, temps).
- Éventail d'eau et son de gerbe plus forts selon la qualité.
- Corps : épaules et regard tournés vers la sortie du virage, bras vers l'eau dans les virages appuyés.

## Glisse à régler
- Retour : garder assez de vitesse pour revenir près de la mousse et repartir. La force vient toujours de la pente ; pas de poussée invisible.
- Le reste de la glisse, déjà validé, ne change pas.

## Hors étape
Sauts (aerials), 360, rebond sur la mousse (roundhouse complet), planches différentes, records, tutoriel.

## Critères de réussite (sur le téléphone)
- On réussit les trois figures en quelques vagues, et on comprend pourquoi un virage rapporte plus qu'un autre.
- Une vague bien surfée bat une vague où l'on file tout droit.
- Aucune figure annoncée alors qu'on n'a rien fait, aucune belle figure oubliée.
- Le surfeur reste aussi agréable à diriger ; environ 120 images/s.

## Contrôle sans écran
- Banc `tools/banc_figures.gd` : trois pilotes (tout droit, figures, tube) sur vingt vagues ; chaque figure réussie par le pilote est reconnue une fois et une seule ; le pilote tout droit n'en déclenche aucune.
- Ordre attendu des scores : tout droit < figures < beau tube.
- Bancs du surfeur et des séries toujours bons.

## Résultats sans écran (2026-12-27)
- `tools/banc_figures.gd`, vingt vagues : tout droit 156 points, figures 341, tube 605 en moyenne. Aucune figure annoncée au pilote qui file tout droit.
- Reconnues / faites par le pilote : virage en bas 24 / 24, virage en haut 28 / 24, retour 17 / 20.
- Retour : le rail mord 1,5 fois mieux pendant le demi-tour (`prise_retour`) et tirer en arrière ne freine plus sur l'épaule. 13 retours sur 13 sans chute, finis près de la cassure. Près de la cassure, tirer en arrière freine toujours, pour le tube.

## Sources
- Critères des juges (engagement et difficulté, nouveauté, combinaison, variété, vitesse-puissance-fluidité) : WSL — https://www.worldsurfleague.com/posts/479058/surf-judging-explained
- Figures dans la partie la plus critique de la vague : manuel SLSA — https://www.manula.com/manuals/slsa/surf-sports-manual-37th-edition/1/en/topic/7-4-1-short-board-wave-riding-criteria
- Vitesses mesurées (9,2 m/s à la descente, 11,5 au virage en bas, 10,1 à l'entrée du virage suivant) : PLOS ONE 15(4) e0232035 — https://pmc.ncbi.nlm.nih.gov/articles/PMC7173857/
- Rotation de pointe : plus de 200 °/s pour un snap, plus de 300 °/s pour un cutback (brevet US 9697743) — https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/9697743 (le jeu tourne au plus à 286 °/s)
- Le cutback : monter sur l'épaule, revenir vers la cassure sans perdre de vitesse, finir dans la partie critique — https://link.springer.com/chapter/10.1007/978-3-030-49186-4_22

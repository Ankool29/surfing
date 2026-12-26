# Étape 4 — La vague dessinée en pixel art, à partir de profils enregistrés

Statut : Terminée (2026-12-26, vague en vraie 3D validée sur téléphone : 121 images/s sur le Galaxy S25 Ultra ; crête ondulée ajoutée ensuite à la demande du joueur)

## Reprise du 2026-12-26 — vague en vraie 3D
À la demande du joueur, la vague dessinée (images PixelLab) est remplacée par une nappe 3D avec surplomb. Différence avec la 3D abandonnée à l'étape 3 : la forme ne vient plus de la simulation de fluide (bruitée) mais d'une coupe propre, calculée selon l'âge du déferlement : face concave, lèvre en chute libre (x = X·s, y = 1 − s², temps de chute √(2H/g)), gerbe, effondrement en mousse. Le décalage d'âge le long de la crête vaut distance / vitesse de déroulement.
Pilotage par la physique : hauteur au déferlement, type (Iribarren), vitesse de déroulement, vitesse de l'onde, durée du cycle (période).
À vérifier sur téléphone : beauté et lisibilité de la vague, fluidité (images/s affichées), différence tube / glissante, effet de la hauteur.
Tout ce qui suit décrit l'ancienne version (images PixelLab), gardé pour mémoire.

## Objectif (révisé le 2026-12-15 après trois maquettes)
Une vague sublime en pixel art, dans le style de l'image d'ancrage `art/reference/style_ancrage.png` (tube au coucher du soleil, face turquoise rétroéclairée, contre-jour). Le dessin vient d'images PixelLab ; la physique pilote ces images (vitesse de déroulement, taille, type de vague, moment de la cassure). Abandonné : dessiner la vague à partir de la simulation (3D puis 2D), illisible.

## Images à générer (toutes avec l'image d'ancrage comme référence de style)
Résolution du jeu en vue de face : 256 × 144 comme l'image d'ancrage (pixels identiques, pas de mise à l'échelle irrégulière).
1. Ciel et soleil couchant (fond), 256 × 144 — environ 9 générations.
2. Mer au loin avec le reflet du soleil, bande 256 × 48 — environ 9.
3. Rouleau plongeant (lèvre + tube), fond transparent, puis animé en boucle (8 images) — environ 30.
4. Crête qui s'écroule (vague glissante), même principe — environ 30.
5. Face lisse de l'épaule, bande rendue raccordable par script — environ 9.
6. Mousse qui suit le rouleau, animée en boucle — environ 30.
7. Embruns : petites gouttes et paquets d'écume (planche de sprites) ou dessinés par script — 0 à 9.
Total estimé : 120 à 150 générations, plus les reprises. Pas de plafond fixé par le joueur. Suivi dans `docs/SPRITES.md`.

## Ce que fait la physique
- Vitesse de déroulement v = c / tan α : vitesse à laquelle le rouleau traverse l'écran.
- Hauteur de houle au déferlement (étape 1) : taille de la vague, par paliers entiers pour garder des pixels nets.
- Type de vague (nombre d'Iribarren) : rouleau plongeant, crête qui s'écroule, ou vague qui monte sans casser (épaule seule, puis mousse).
- Cycle : la houle arrive (l'épaule monte), la vague casse, le rouleau déroule, la mousse suit, puis la vague suivante selon la période.
- Les profils enregistrés (étape 2) servent à vérifier les proportions (taille du tube par rapport à la hauteur).

## Contenu
1. Génération des images, une par une ; validation du rouleau animé avant le reste du lot.
2. Nouvelle vue de face 2D par couches (ciel, mer, épaule, rouleau, mousse, embruns), pilotée par la physique. Elle remplace la vue de face 3D ; les vues large et rapprochée restent des outils de réglage.
3. Réglages conservés : houle, période, pente, déroulement, gauche / droite.

## Hors étape
Spot procédural et réfraction (étape 5), vent (étape 6), choix du spot (étape 7), surfeur (étape 8), son.

## Critères de réussite (sur le téléphone)
1. Tu trouves la vague belle, au niveau de l'image d'ancrage, et tu la reconnais comme une vague qui déroule.
2. Les types se distinguent : tube (plongeant), crête qui s'écroule (glissant), vague qui monte sans casser (frontal).
3. Fluide : 60 images par seconde visées (plus de simulation de fluide pendant le jeu).
4. Les curseurs changent la vague sans délai (plus d'attente de 20 s).

## Comment tester
`jeu surfing` dans Termux, ▶, bouton de vue jusqu'à la vue de face.

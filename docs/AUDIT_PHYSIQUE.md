# Audit de la physique, vague et surfeur (2026-12-28)

Mesures : `PARTIE=vagues|spots|glisse|depart|mousse_v|hasard|score_abus godot --headless --path . -s res://tools/audit.gd`. Rien n'a été changé dans le jeu.

## Conforme
- Vitesse au sol, vague de 2 m : 9,3 m/s en moyenne, 10,5 à 11,7 m/s en pointe. Exemple mesuré : 9,2 au drop, 11,5 après le virage en bas, 10,1 au début du retour (PLoS One 2020, PMC7173857, fig. 2). Compétition : 33 km/h de pointe en moyenne, 45 au plus (Farley 2012).
- Forme du tube : longueur/largeur 1,9 à 2,1 au moment où la lèvre touche ; repère √3 = 1,73, axe à environ 45° (jeu : 33° pour une plongeante).
- Vitesse des vagues : c²/gH de 1,8 à 2,1 selon les régions ; Sandwell retient 1,28 (hauteur comptée autrement).
- Même résultat à 30, 60 et 120 images/s (0,2 m d'écart après 50 m).
- Départs sur les vraies vagues des spots : 202 sur 210 au pilote, jusqu'à 6 m. Deux vagues seulement au-dessus de 6 m : une réussie au mieux.
- 1 869 vagues au pouce tiré au hasard : aucune valeur folle, aucun blocage ; deux petits sauts d'image.

## À corriger ou améliorer
1. Angle de déroulement presque identique pour tous les niveaux (médiane 46 à 50°, du niveau 1 au 5). Repère : 70 à 90° pour débuter, 30 à 50° pour les confirmés (Lewis 2015).
2. Pomper ne sert à rien : tout droit 5,7 m/s le long de la vague de 2 m, 4,0 à 5,5 en montant et descendant selon la cadence.
3. Partie déjà cassée (âge > 2) : à-coups de plus de 8 g et vitesses au-delà de 1,6 fois le repère, sur environ 0,2 % des images au pouce hasardeux. Cause non cherchée.
4. Rotation de la planche : 260°/s dans les virages (elle est au plafond du réglage), contre 97 à 109°/s en virage en bas et 126 à 183°/s en retour, valeurs moyennes mesurées (PMC7173857).
5. Points : pilote qui enchaîne les 360 sur une vague de 25 s, 822 points ; dans le tube, 584.
6. Vagues de moins de 1 m : prises 10 fois sur 13 sur les spots ; à 0,6 m d'essai, presque jamais.

## Non simulé
Courants, remous entre vagues, eau brassée après la cassure. Le poids du surfeur ne change rien à la planche (viendra avec les quatre planches, étape 16).

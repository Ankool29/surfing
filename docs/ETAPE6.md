# Étape 6 — Le spot procédural

Statut : Terminée (2026-12-26, confirmée sur téléphone : 120 images/s, spots jugés différents)

## Objectif
Chaque spot a son fond marin, généré. C'est ce fond qui décide où la vague casse, à quelle vitesse elle déroule, si elle creuse ou si elle ferme. Le curseur « angle » de la vague disparaît : l'angle devient un résultat.

## Physique
- **Réfraction** : la houle ralentit quand le fond remonte, donc ses crêtes se tournent vers les lignes de fond. Sur une grille (environ 260 × 150 cases de 2 × 4 m), on avance du large vers la plage :
  - nombre d'onde k(h) par la dispersion (déjà dans `houle.gd`) ;
  - direction : ∂kz/∂x = ∂kx/∂z, avec kx = √(k² − kz²) ;
  - hauteur par conservation de l'énergie : ∂(F)/∂x + ∂(F·tan θ)/∂z = 0, avec F = H²·cg·cos θ (shoaling et réfraction ensemble) ; léger lissage le long de la plage à la place de la diffraction.
- **Cassure** : premier point, sur chaque ligne vers la plage, où H/h dépasse l'indice de Weggel (pente locale du fond).
- **Déroulement** : l'angle α entre la crête et la ligne de cassure donne la vitesse v = c / tan α, qui varie le long du spot. 0° : la vague ferme d'un coup. Limite citée pour les professionnels : environ 27° ; plus l'angle est grand, plus c'est facile.
- **Creux** : Iribarren avec la pente du fond mesurée dans le sens de la houle, au point de cassure. Plus elle est raide, plus la vague est creuse.

## Contenu
1. **Trois familles de fonds**, avec variations aléatoires (graine) :
   - *Pointe* : longue vague dans un seul sens ;
   - *Récif en A* : un pic, une droite et une gauche ;
   - *Bancs de sable* : pics courts, passages qui ferment.
   Recette commune des bons spots : rampe, plateau juste assez profond pour ne pas casser, puis marche oblique et raide.
2. **Contrôle du spot** : un fond qui ne donne aucune section surfable est rejeté et regénéré.
3. **La vague du jeu suit le spot** : date de cassure, hauteur et creux varient le long de la crête, à la place de la vitesse constante actuelle. Le surfeur part au pic ; la vague accélère, ralentit, creuse ou ferme selon le fond.
4. **Sens** : gauche ou droite vient du spot ; sur un pic, on choisit.
5. **Carte du spot** : petite vue de dessus en pixel art (fond, crêtes, ligne de cassure colorée du facile au fermé), ouverte par une petite icône. Bouton « Nouveau spot » et choix de la famille dans le même panneau.
6. **Curseurs** : hauteur, période et direction de la houle. La même houle doit donner des vagues différentes d'un spot à l'autre.
7. Réglages dans `data/spots.json`.

## Hors étape
Vent et marée (étape 7), carte des spots et conditions du jour (étape 8), courants, décor de côte, plusieurs vagues à la fois, score.

## Critères de réussite (sur le téléphone)
1. On voit sur la carte pourquoi la vague casse là, et la vague jouée correspond.
2. Une pointe, un récif et un banc de sable se surfent différemment.
3. La vitesse de déroulement change pendant un ride, sans saut ni déchirure visible de la vague.
4. Changer la direction ou la taille de la houle change vraiment le spot.
5. « Nouveau spot » répond en moins d'une seconde.
6. Au moins 60 images par seconde.

## Contrôle sans écran
Banc `tools/banc_spot.gd` : loi de Snell sur fond à lignes parallèles (à 2 %), énergie conservée avant cassure (à 2 %), plage plane face à la houle = vague qui ferme, 30 graines par famille avec au moins une section surfable, pilote automatique sur chaque famille.

## Essai préalable (prototype hors du jeu, houle de 1,5 m et 12 s)
![Trois spots](etape6_essai.png)
- Calcul d'un spot : environ 30 ms sur ordinateur en Python ; à mesurer sur le téléphone.
- Première pointe essayée, sans plateau : angle de 3 à 21°, presque partout infranchissable. La réfraction couche la vague sur le fond, comme décrit dans la littérature.
- Avec plateau et marche oblique à 10 % : pointe surtout de 18 à 39°, récif surtout de 25 à 50°. Bancs de sable : de 13 à 64°, irréguliers.

## Choix faits en codant
- Vitesse de l'onde pour la réfraction : loi linéaire à la profondeur h + H (soit √(g·(h + H)) en eau peu profonde), comme la vague du jeu. Avec h seul, les vagues se couchaient trop sur le fond.
- Limite de vitesse du surfeur mesurée au pilote : il tient jusqu'à environ 80 % de √(c² + 2gH), soit un angle d'environ 40° ; en dessous, il est rattrapé. Une section est dite surfable jusqu'à 84 % (`v_max_part`).
- Un spot est généré pour la houle du moment ; si on change ensuite la houle, le fond reste le même.
- La pente du fond ne se règle plus que pour les vues de côté.

- Dans le tube, la lèvre devient tramée devant le surfeur, pour ne jamais le perdre de vue.

## Résultats sans écran (2026-12-26)
Snell et énergie à 0,0 % ; plage plane : ferme ; 30 graines sur 30 surfables par famille (voir le banc) ; ride moyen : pointe 25 s, récif 27 s, bancs 8 s ; le pilote tient au moins 90 % du ride sur chaque famille.

## Risques
- La forme de la vague est calculée deux fois (shader et `VagueForme`) : les variations le long de la crête doivent être identiques des deux côtés.
- Limite du calcul : pas de vraie diffraction ; peu fiable quand les crêtes tournent de plus de 70° ou se croisent.

## Sources
- Angle de déroulement, composantes des récifs, creux selon la pente : Scarfe, Elwany, Mead, Black (2003), *The Science of Surfing Waves and Surfing Breaks* — https://escholarship.org/content/qt6h72j1fz/qt6h72j1fz.pdf
- Limites d'angle par niveau (d'après Hutt et al. 2001), configurations de fonds : Scarfe et al., *Surfing Conditions Around Jetties* — https://escholarship.org/content/qt28612336/qt28612336.pdf
- 28 spots mondiaux relevés, rôle de chaque composante : thèse de S. Mead, Waikato — https://researchcommons.waikato.ac.nz/handle/10289/13967
- Réfraction qui réduit l'angle de déroulement : brevet US 10 207 168 — https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/10207168
- Calcul de la houle par avancée du large vers la côte : SnapWave et modèles antérieurs, GMD 18 (2025) — https://gmd.copernicus.org/articles/18/9469/2025/

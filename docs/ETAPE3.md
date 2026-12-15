# Étape 3 — La vague qui déroule, vue de face en 3/4 (sans surfeur)

Statut : Close (2026-12-15) — remplacée par la direction « la physique décide, l'art dessine ».
Acquis gardés : vitesse de déroulement v = c / tan α, tranches décalées dans le temps, profils par colonne (mode 5 de mpm.glsl), vue de face 3/4 avec caméra fixe. Limite constatée : afficher directement la simulation de fluide ne donne pas un rendu agréable pour un jeu.

## Objectif
Voir la vague comme le surfeur la vivra : de face, depuis le bord, un peu en hauteur. La vague casse progressivement le long de la crête (elle « déroule ») : épaule lisse d'un côté, lèvre qui se projette au milieu, mousse de l'autre. Tout vient de la simulation de l'étape 2, rien n'est dessiné à la main.

## Principe physique
- Sur un spot, le point de déferlement se déplace le long de la crête parce que le fond change le long de la plage. On le mesure par l'**angle de déroulement α** (peel angle) : l'angle entre la traînée de mousse et la crête encore intacte (Mead 2001 ; Hutt, Black et Mead 2001).
- La crête avance vers la plage à la vitesse c ; le point de cassure glisse le long de la crête à **v_d = c / tan α**. Un surfeur doit aller à c / sin α pour rester devant la mousse. Petit α : la vague déroule vite (difficile) ; α proche de 90° : elle casse d'un bloc (inutilisable).
- Hypothèse : chaque tranche de la vague (perpendiculaire à la plage) vit le même déferlement que la simulation 2D, avec un retard qui dépend de sa position : retard = distance le long de la crête / v_d. C'est l'approximation dite « quasi 2D » ; elle ne simule pas les courants le long de la plage.

## Contenu
1. **Mémoire du déroulé** (révisé le 2026-12-15) : à chaque image, la simulation calcule pour chaque colonne le profil de l'eau (dessus, dessous de la lèvre, face sous la lèvre, écume) ; ces profils sont gardés dans un anneau d'environ 25 s (une couche toutes les 0,05 s).
2. **Rendu de face** (révisé) : une vraie nappe d'eau 3D (trois surfaces : dessus, dessous de la lèvre, face dans le tube) dont chaque rangée le long de la plage lit le profil retardé, avec mélange entre deux couches. Ciel, horizon, mer au loin, soleil, rendu basse résolution en pixel art. Caméra fixe, vue depuis la plage : la cassure traverse l'écran à la vitesse de déroulement (révisé : une caméra qui suit la cassure donnait une image figée, puisque chaque tranche y montre toujours le même instant du déferlement ; elle reviendra avec le surfeur). Premier essai abandonné : lancer de rayon par pixel dans la tranche, illisible sur téléphone (aplats et traînées).
3. **Curseur « Angle de déroulement »** (30° à 80°) et choix du sens (vague gauche / droite).
4. **Bouton de vue** qui passe par : Vue large → Vue rapprochée (coupe) → Vue de face.
5. Constantes (angle par défaut, inclinaison de la caméra, nombre de couches, cadence d'enregistrement) dans `data/face.json`.

## Hors étape
Le surfeur, les commandes tactiles, la caméra qui suit un surfeur, le vent, les graphismes PixelLab, le son, les vagues de forme différente d'une tranche à l'autre (vraie 3D).

## Critères de réussite (sur le téléphone)
1. On voit la face de la vague, avec l'épaule lisse d'un côté et la mousse de l'autre.
2. Sur un fond qui fait plonger la vague (≈ 8 % ou plus), la lèvre se projette vers nous et on devine l'intérieur sombre du tube.
3. Plus l'angle de déroulement est petit, plus la zone qui casse file vite le long de la vague.
4. Le sens gauche / droite inverse le déroulement.
5. Au moins 30 images par seconde (la simulation 2D reste la même ; le rendu ajoute un lancer de rayon par pixel).

## Comment tester
`jeu surfing` dans Termux, ▶, puis le bouton de vue jusqu'à « Vue de face ». Attendre l'arrivée de la première vague (environ 20 s).

## Sources
- Définition de l'angle de déroulement : Scarfe, Elwany, Black et Mead (Scripps), *Surfing conditions around jetties*, §2.1.2 — https://escholarship.org/content/qt28612336/qt28612336.pdf
- Hutt, Black et Mead 2001, *Classification of Surf Breaks in Relation to Surfing Skill*, Journal of Coastal Research, p. 66-81.
- Vitesse latérale = c / sin α : brevet US 10 233 660 (vagues de surf par générateurs décalés) — https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/10233660
- Déroulement et vitesse de planche (peel rate, Iribarren) : ICCE — https://icce-ojs-tamu.tdl.org/icce/article/download/4469/4150/18763

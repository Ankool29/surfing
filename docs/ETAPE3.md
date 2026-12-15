# Étape 3 — La vague qui déroule, vue de face en 3/4 (sans surfeur)

Statut : En cours (cahier à valider)

## Objectif
Voir la vague comme le surfeur la vivra : de face, depuis le bord, un peu en hauteur. La vague casse progressivement le long de la crête (elle « déroule ») : épaule lisse d'un côté, lèvre qui se projette au milieu, mousse de l'autre. Tout vient de la simulation de l'étape 2, rien n'est dessiné à la main.

## Principe physique
- Sur un spot, le point de déferlement se déplace le long de la crête parce que le fond change le long de la plage. On le mesure par l'**angle de déroulement α** (peel angle) : l'angle entre la traînée de mousse et la crête encore intacte (Mead 2001 ; Hutt, Black et Mead 2001).
- La crête avance vers la plage à la vitesse c ; le point de cassure glisse le long de la crête à **v_d = c / tan α**. Un surfeur doit aller à c / sin α pour rester devant la mousse. Petit α : la vague déroule vite (difficile) ; α proche de 90° : elle casse d'un bloc (inutilisable).
- Hypothèse : chaque tranche de la vague (perpendiculaire à la plage) vit le même déferlement que la simulation 2D, avec un retard qui dépend de sa position : retard = distance le long de la crête / v_d. C'est l'approximation dite « quasi 2D » ; elle ne simule pas les courants le long de la plage.

## Contenu
1. **Mémoire du déroulé** : la simulation de l'étape 2 tourne en continu ; on garde ses dernières images (masse et écume) dans une texture à couches (anneau d'environ 4 s, 64 couches mises à jour une par une), sur le GPU.
2. **Rendu de face** (shader) : chaque colonne de l'écran = une tranche le long de la plage ; elle lit la couche correspondant à son retard. Pour chaque pixel, un lancer de rayon traverse la tranche depuis le bord vers le large, avec une caméra inclinée (3/4), et s'arrête sur la première eau rencontrée : face, lèvre repliée, intérieur sombre du tube, mousse, embruns. Pixel art : basse résolution, palette tramée comme les vues précédentes.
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

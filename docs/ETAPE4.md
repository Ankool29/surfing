# Étape 4 — La vague dessinée en pixel art, à partir de profils enregistrés

Statut : En cours (cahier à valider)

## Objectif
Une vague belle à regarder, vue de face en 3/4, qui reste fidèle à la physique : sa forme vient des profils de déferlement enregistrés avec la simulation de fluide (étape 2), mais le jeu ne calcule plus le fluide en direct. Le rendu est dirigé artistiquement (palette, lumière, écume, embruns, décor).

## Contenu
1. **Bibliothèque de profils** (outil hors jeu, `tools/enregistrer_profils.gd`, lancé ici avec le Vulkan logiciel) : pour trois fonds types — glissant (pente ≈ 2 %), plongeant (≈ 8 %), frontal (≈ 15 %, houle longue et faible) — on enregistre un cycle complet de déferlement, 20 profils par seconde : pour chaque colonne, dessus de l'eau, dessous de la lèvre, face dans le tube, écume. Les profils sont rangés sans dimension (distances divisées par la hauteur de la vague, temps par la période) et livrés compressés dans `data/profils/` (chargés par `bytes_to_var`, sans calcul au lancement).
2. **Vague du jeu** : la nappe 3D de l'étape 3 lit ces profils au lieu de la simulation en direct. Hauteur et période viennent du modèle de l'étape 1 ; la forme passe d'un type à l'autre selon le nombre d'Iribarren (mélange des deux profils les plus proches).
3. **Direction artistique pixel art** :
   - palette limitée (8 à 12 couleurs) : bas de la face sombre, eau turquoise et translucide vers la lèvre, liseré clair sur la crête, intérieur du tube dans l'ombre ;
   - écume texturée qui suit la mousse des profils, embruns en particules à la cassure, petits reflets de soleil scintillants ;
   - décor : ciel, nuages, horizon, plage, éventuellement rochers — images générées avec PixelLab (quelques générations, à valider avant) ;
   - caméra cadrée comme dans les jeux de surf : sur l'épaule, devant la partie qui casse, pour voir dans le tube.
4. **Maquette d'abord** : une image fixe de la vague et du décor est envoyée pour validation du style avant l'intégration au jeu (au plus trois essais avant de redemander l'avis).
5. Réglages conservés : houle, période, pente, déroulement, gauche / droite.

## Hors étape
Spot procédural et réfraction (étape 5), vent (étape 6), choix du spot (étape 7), surfeur (étape 8), son.

## Critères de réussite (sur le téléphone)
1. Tu trouves la vague agréable à regarder et tu la reconnais comme une vague qui déroule.
2. Les trois types se distinguent : mousse qui coule (glissant), lèvre et tube (plongeant), eau qui monte d'un bloc (frontal).
3. Fluide : 60 images par seconde visées (plus de simulation de fluide pendant le jeu).
4. Les curseurs changent la vague sans délai (plus d'attente de 20 s).

## Comment tester
`jeu surfing` dans Termux, ▶, bouton de vue jusqu'à la vue de face.

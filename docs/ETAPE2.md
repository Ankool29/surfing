# Étape 2 — Le tube simulé (vraie simulation de fluide dans la zone de déferlement)

Statut : Terminée (2026-12-15, critères confirmés sur téléphone)

## Objectif
Le tube n'est pas dessiné : la lèvre qui se projette, retombe en enfermant une poche d'air, puis rejaillit, doit sortir d'une vraie simulation de l'eau (équations du mouvement d'un fluide, en 2D, dans le plan de la coupe). Le reste de la mer garde le calcul léger de l'étape 1.

## Méthode retenue
- **MLS-MPM 2D** (Hu et al. 2018) : l'eau est faite de particules qui échangent leur mouvement avec une grille à chaque pas. Simple, stable, gère sans effort une lame d'eau qui se replie et se casse. Préférée au SPH (aussi capable de reproduire le déferlement plongeant, mais plus lourd à cause de la recherche de voisins).
- **Fenêtre de simulation** : 48 m × 11,2 m (480 × 112 mailles de 0,1 m), environ 35 000 à 55 000 particules, placée pour que la vague casse vers les deux tiers de la fenêtre. Fond = la pente du spot ; si la vraie plage est hors fenêtre, une plage absorbante raide (20 %) la termine pour que l'eau ne s'entasse pas au bord (révisé : une éponge contre un mur faisait monter l'eau).
- **Raccord avec la houle** (révisé) : un batteur à piston, comme dans un canal à houle de laboratoire. Sa vitesse suit la méthode de Goring, u = c·η/(h + η), où η est la surface voulue (forme cnoïdale de l'étape 1) : la vague entre avec la bonne hauteur, période et forme. Un premier essai avec un mouvement sinusoïdal simple donnait des fronts trop raides qui plongeaient même sur fond très doux.
- **Calcul sur la carte graphique du téléphone** par compute shader (RenderingDevice, Vulkan). Point de risque : la documentation de Godot dit que la prise en charge des compute shaders sur les GPU mobiles peut être limitée. D'où un **test de faisabilité en premier** (voir Contenu, point 1).
- **Affichage** : les particules sont projetées dans une texture de densité ; un shader dessine la surface (y compris quand elle se replie : c'est ce qui fait le tube), l'écume là où l'eau est très agitée ou aérée, et les embruns (particules isolées).
- **Vue rapprochée** à l'échelle réelle (pas d'exagération du relief, sinon la physique serait fausse) : environ 0,08 m par pixel.

## Contenu
1. Scène de test « GPU » : un petit compute shader, chronométré, affiche « compute OK, x ms » ou l'erreur. Le joueur la lance avant tout le reste.
2. Simulation MPM dans la fenêtre, raccordée à la houle de l'étape 1.
3. Bouton « Vue large / Vue rapprochée ». La vue large reste celle de l'étape 1 ; la vue rapprochée montre la simulation.
4. Constantes (taille de fenêtre, maille, nombre de particules, rigidité de l'eau, pas de temps) dans `data/fluide.json`.
5. Banc d'essai sans écran : rupture de barrage (comparée à la solution de Ritter), puis vérification que la vague entrante garde sa hauteur et sa période.

## Hors étape
Vue en 3D ou déroulement de la vague le long du spot, surfeur, vent, graphismes PixelLab, son.

## Critères de réussite (sur le téléphone)
1. La scène de test GPU affiche « compute OK ».
2. Fond moyen à raide (déferlement plongeant) : la crête se dresse, une lame d'eau se projette vers l'avant et retombe en enfermant une poche d'air visible (le tube), puis un rejaillissement.
3. Fond très doux (glissant) : pas de vrai tube, la crête s'effondre en mousse sur l'avant.
4. Fond très raide avec houle longue (frontal) : pas de tube, l'eau monte sur la plage d'un bloc.
5. Au moins 30 images par seconde en vue rapprochée (60 visé).

## Plan B (si le test GPU échoue)
Simulation sur la grille seulement (fluide eulérien avec surface libre), calculée dans des shaders ordinaires (textures en ping-pong), qui fonctionnent partout. Moins précis sur les embruns, mais le tube reste simulé.

## Résultats sans écran (Vulkan logiciel, 2026-12-15)
- Rupture de barrage : front à 1,42 largeur de colonne pour T = 0,91, sous la limite idéale de Ritter (2,29), comme dans les expériences ; même résultat à 0,2 m et 0,1 m de maille.
- Pente 1 % et 5 % (Iribarren 0,10 et 0,31) : déferlement glissant, l'écume coule sur l'avant de la crête. Pente 8 % (0,8) : le front se creuse, une lèvre part en avant et enferme une poche d'air. Pente 15 % avec houle longue et faible (6,2) : l'eau monte sur la plage sans casser.

## Mesure sur le Galaxy S25 Ultra (Adreno 830)
Cas le plus lourd (houle 4 m, période 5 s, pente 15 %) : 82 790 particules, 20,6 ms de calcul par image, temps réel ×0,82. Lèvre, poche d'air, écume et embruns visibles.

## Sources
- Génération de houle longue par piston (méthode de Goring) : Goring 1978, thèse Caltech ; Dean & Dalrymple, *Water Wave Mechanics for Engineers and Scientists*, chap. 6.
- MLS-MPM : Hu et al. 2018, *A Moving Least Squares Material Point Method*, ACM TOG 37(4) — https://www.math.ucla.edu/~cffjiang/research/mlsmpm/hu2018mlsmpm.pdf
- MPM sur GPU : Gao et al. 2018, *GPU Optimization of Material Point Methods* — https://people.csail.mit.edu/kuiwu/GPU_MPM/GPU_MPM.pdf
- Déferlement plongeant (lame, impact, rejaillissement) simulé par particules : Dalrymple et al., GPUSPH — https://www.ce.jhu.edu/dalrymple/GPUSPH/References_files/JalaliSpheric2012.pdf ; Lowe et al. 2019, Ocean Modelling 144 — https://doi.org/10.1016/j.ocemod.2019.101481 ; SPH 2D sur plage (TU Delft) — https://repository.tudelft.nl/file/File_796751a4-5b1a-4b7a-926d-2ceba4b1b81d
- Compute shaders et rendu Mobile de Godot 4.8 : https://docs.godotengine.org/en/4.8/engine_details/architecture/internal_rendering_architecture.html

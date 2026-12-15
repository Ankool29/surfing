# Étape 1 — Une houle qui arrive sur un fond et déferle (vue en coupe)

Statut : En cours (cahier validé le 2026-12-15, code livré, à tester sur téléphone)

## Objectif
Valider la physique de base avant tout le reste : en vue de côté, une houle arrive du large, ralentit, se raccourcit, grandit sur le fond, puis déferle au bon endroit et de la bonne façon.

## Contenu
- Écran paysage en pixel art 480×270 : ciel, mer en coupe, fond sableux, mousse simple sur les vagues cassées.
- Fond réglable : pente constante (curseur), profondeur au large fixe.
- Houle réglable : hauteur H0 et période T (curseurs).
- Physique (voir `CONCEPTION.md`) : dispersion, shoaling, asymétrie des crêtes, déferlement à H/h ≈ 0,78, type de déferlement par le nombre d'Iribarren.
- Affichage en haut : H0, T, ξ0 et type annoncé (glissant / plongeant / frontal).
- Accélérer, ralentir ou mettre en pause le temps (bouton).
- Constantes dans `data/physique.json`.
- Fichiers prévus : `scripts/houle.gd` (calcul pur), `scripts/coupe.gd` (affichage et curseurs), `shaders/coupe.gdshader`, `scenes/main.tscn`, `tools/verif.gd`, `tools/banc_houle.gd` (contrôle chiffré sans écran).

## Hors étape
Le vent, le surfeur, le tube dessiné, les embruns, la vue 2D du spot, les graphismes PixelLab, le son.

## Critères de réussite (à vérifier sur le téléphone)
1. En approchant du bord, les vagues ralentissent visiblement et se resserrent.
2. Elles grandissent puis cassent à peu près quand leur hauteur atteint les ¾ de la profondeur.
3. Fond très doux → la vague casse loin et longtemps en mousse (glissant). Fond raide → elle se dresse et casse d'un coup près du bord (plongeant).
4. Plus de période (houle longue) → vagues plus hautes au déferlement, à hauteur de départ égale.
5. Fluide (60 images/s) sur le S25 Ultra.
6. Le banc d'essai sans écran retrouve les valeurs théoriques (vitesse en eau profonde et peu profonde, point de déferlement) à 2 % près.

## Comment tester
`jeu surfing` dans Termux, puis dans Godot : Importer > `surfing/project.godot`, puis ▶. Jouer avec les trois curseurs.

## Sources
- Iribarren et types de déferlement (Battjes 1974) : https://en.wikipedia.org/wiki/Iribarren_number
- Indice de déferlement, critère de Miche : Bosboom & Stive, *Coastal Dynamics*, §5.2.5 — https://geo.libretexts.org/Bookshelves/Oceanography/Coastal_Dynamics_(Bosboom_and_Stive)/05%3A_Coastal_hydrodynamics/5.02%3A_Wave_transformation/5.2.5%3A_Wave_breaking
- Breaker index : https://marinespecies.org/traits/wiki/Breaker_index
- Limites de l'Iribarren : https://digibug.ugr.es/bitstream/handle/10481/62431/jmse-08-00296-v2.pdf
- Eau peu profonde en temps réel (pour plus tard) : Chentanez & Müller 2010, https://matthias-research.github.io/pages/publications/hfFluid.pdf

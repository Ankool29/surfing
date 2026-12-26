# Étape 5 — Le surfeur

Statut : En cours (cahier validé le 2026-12-26 ; testé sur téléphone le même jour : 121 images/s, « ça semble bien » ; roller ajouté ensuite, à revoir)

## Objectif
Prendre la vague et la surfer : ramer, se lever, descendre la face, remonter, rester devant la mousse, entrer dans le tube. La glisse vient de la physique, pas d'animations toutes faites.

## Physique de la glisse
- Le surfeur est un point posé sur la nappe 3D de l'étape 4. Le jeu relit la même forme que le shader (`data/vague3d.bin`, mêmes ondulations) : position, pente et normale en tout point de la face. Calcul pur dans `scripts/surfeur.gd`, sans nœud.
- Repère de la vague : l'eau remonte la face à la vitesse de l'onde c ; la planche avance par rapport à cette eau.
- Forces : pesanteur projetée sur la pente (moteur), traînée (∝ vitesse² + surface mouillée), force latérale du rail et des dérives (la planche va où elle pointe et dérape si on la braque trop), poussée de l'eau qui monte.
- Descendre donne de la vitesse, remonter en consomme : v² = c² + 2·g·Δh sans pertes (Sandwell). Repères : vague de 2 m, c ≈ 5 m/s → environ 8 m/s en bas de la descente ; mesures réelles : 9,2 puis 11,5 m/s sur un bottom turn (PLOS ONE 2020), pointes moyennes de 33 km/h en compétition (GPS).
- Pour rester devant la mousse, il faut avancer le long de la crête au moins à la vitesse de déroulement v = c / tan α.

## Contenu
1. **Départ** : couché sur la planche, il rame seul quand la vague arrive. Un appui sur l'écran pour se lever. Trop tôt : la vague passe dessous. Trop tard : il part avec la lèvre et tombe.
2. **Commande à un pouce** : on pose le pouce n'importe où, on le glisse. Vers la crête : la planche remonte ; vers le bas : elle descend ; vers l'avant : trajectoire tendue ; vers l'arrière : cutback / freinage. Un petit repère discret s'affiche sous le pouce, aucun bouton fixe.
3. **Tube** : il se baisse tout seul sous la lèvre ; ralentir pour y rester, accélérer pour en sortir.
4. **Chutes** : touché par la lèvre, rattrapé par la mousse, planche plantée en bas, passage derrière la crête. Reprise en moins de 2 secondes sur la vague suivante.
5. **Personnage** : silhouette 3D simple (corps articulé et planche) rendue avec la vague, donc même pixel art et même lumière ; postures calculées (flexion, inclinaison dans les virages, bras d'équilibre). Pas de génération PixelLab.
6. **Effets** : sillage sur la face, gerbe du rail dans les virages.
7. **Caméra** : suit le surfeur et garde la cassure visible.
8. **Affichage** : vitesse, durée du ride, temps passé dans le tube.
9. Réglages dans `data/surfeur.json`.

## Hors étape
Figures aériennes, score et objectifs, choix de planche, son, spots et vent.

## Critères de réussite (sur le téléphone)
1. On comprend comment se lever et diriger sans explication après deux ou trois essais.
2. On sent la vitesse monter en descendant et baisser en remontant.
3. On peut rester devant la mousse sur une vague à 50°, et se faire rattraper si on traîne.
4. On peut entrer dans le tube et en ressortir.
5. Les chutes paraissent justes, jamais au hasard.
6. Au moins 60 images par seconde.

## Contrôle sans écran
Banc `tools/banc_surfeur.gd` : conservation de l'énergie sans frottement (à 2 %), vitesse en bas de descente comparée à √(c² + 2gH), pilote automatique qui tient une vague entière à 50° et qui échoue à 30° sur petite houle.

## Choix faits en codant
- Vitesse de l'onde : c = √(g·(h + H)) (onde solitaire) au lieu de √(g·h), trop lente pour une vague haute ; la vague déroule donc un peu plus vite qu'à l'étape 4 (5,1 m/s au lieu de 3,5 par défaut).
- Aide discrète : sans ordre de monter ou descendre, la planche cherche la bonne hauteur sur la face (`aide`, `hauteur_ideale`). Elle s'efface après 2 s sans monter ni descendre (`aide_s`) et revient dès qu'on pilote.
- Le pouce commande la trajectoire vue de la plage ; le cap de la planche en est déduit exactement.
- Roller : en montant avec de l'élan, la planche engage seule le virage avant l'arête (`roller_*`), au lieu d'être emportée par la lèvre.
- Au fond du tube, la caméra passe dans l'axe de l'ouverture.

## Résultats sans écran (2026-12-26)
Énergie conservée à 0,0 % sans frottement ; pilote : 10 vagues sur 10 tenues devant la cassure, 10 sur 10 avec plus de 3 s dans le tube ; vitesses maximales 35 km/h (2 m) et 50 à 56 km/h (4 m) ; échec attendu à 30° sur petite houle.

## Sources
- Énergie du surfeur, vitesses par style de vague : D. T. Sandwell (Scripps), *Physics of Surfing* — https://topex.ucsd.edu/ps/energy.pdf.2006
- Vitesses mesurées, bottom turn et cutback : PLOS ONE 15(4) e0232035 (2020) — https://pmc.ncbi.nlm.nih.gov/articles/PMC7173857/
- Vitesses GPS en compétition : https://pubmed.ncbi.nlm.nih.gov/21986691/
- Rame avant la vague (≈ 2 m/s) et pointes à 9 m/s : brevet US 9 697 743 — https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/9697743
- Forces sur la planche : https://annex.exploratorium.edu/the-world/surfing/physics/surfsci2.html

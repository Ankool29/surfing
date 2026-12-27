# Étape 9 — Le son et les séries de vagues

Statut : En cours (cahier validé le 2026-12-26). Son validé sur téléphone le 2026-12-27 ; séries de vagues livrées, à tester.

## Objectif
Entendre la mer, et avoir une vraie décision à prendre au pic : partir sur cette vague, ou attendre la plus grosse qui arrive derrière.

## Ordre de travail
Le 2026-12-27, après l'extrait, le joueur a demandé à juger le son en jeu : le point 3 est passé avant le 2.
1. **Essai des sons** : un extrait d'une trentaine de secondes à écouter hors du jeu. Rien n'est branché avant l'accord du joueur (Claude ne peut pas écouter, seulement mesurer le spectre).
2. Les séries de vagues.
3. Le son dans le jeu, piloté par la physique.

## Séries de vagues
- Les vagues du jour n'ont plus toutes la même taille. Leur hauteur suit une enveloppe : somme de quelques houles de périodes voisines (théorie linéaire, spectre étroit), tirée avec la graine du jour. Tempête lointaine = houle plus régulière, séries plus longues.
- Ordre de grandeur visé : de 0,6 à 1,3 fois la vague actuelle du spot, séries de 2 à 6 vagues.
- **Vague surfée** : le spot est calculé pour trois tailles (petite, normale, grosse) avec le même `SpotSim` ; une grosse vague casse plus au large et peut fermer là où la normale déroule. La vague qui arrive prend la taille la plus proche, sa hauteur est ajustée.
- **Plage** : la hauteur de chaque crête suit la même enveloppe. La ligne de cassure reste celle de la vague normale (simplification à noter dans A_CORRIGER).

## Au pic : choisir sa vague
- Dix vagues passent pendant une session, on peut en surfer trois. Laisser passer une vague ne coûte rien d'autre qu'une des dix.
- Ne pas toucher l'écran = laisser passer. Se lever = la vague compte, même en cas de chute.
- Petit profil discret en haut de l'écran : la vague qui arrive et les deux suivantes, à la bonne taille, comme on les verrait en se retournant vers le large.
- Le temps mort est raccourci : quelques secondes entre deux vagues, pas les 10 à 15 s réelles. Seul écart assumé à la physique.
- Le verdict compte la meilleure des trois. La note cachée des spots reste celle de la vague normale.

## Son
Sons fabriqués par script Python (`tools/generer_sons.py`), livrés en courtes boucles dans `art/sons/` ; le jeu ne fait que doser volume, grave/aigu et position. Pas de synthèse sur le téléphone.
- **Grondement de la vague** : grave selon la hauteur et le creux. **Impact de la lèvre** : coup sourd seulement si la vague est creuse ; une vague douce chuinte.
- **Mousse** : pétillement de bulles (fréquence de Minnaert, f ≈ 3,26 / rayon en m), qui s'éteint derrière la vague.
- **Vent** : selon la force du vent du spot et la vitesse du surfeur.
- **Planche** : glissement selon la vitesse, gerbe selon l'effort du rail.
- **Tube** : tout s'assourdit et résonne tant que `dans_tube` est vrai, puis s'ouvre à la sortie.
- **Plage** : vagues entendues au loin, avec le retard du son (340 m/s), et ressac sur le sable.
- Un petit bouton haut-parleur coupe le son ; le choix est gardé.
- Un haut-parleur de téléphone ne descend pas dans les graves : le grondement contient aussi des harmoniques entre 150 et 400 Hz.

## Hors étape
Musique, voix, mouettes et ambiance de décor, marée, vent qui tourne, manœuvres notées, records.

## Critères de réussite (sur le téléphone)
- Les yeux fermés, on distingue une vague creuse d'une vague douce, et l'entrée dans le tube.
- On voit venir une série, et attendre la bonne vague rapporte un meilleur score que prendre les trois premières.
- Pas de clic, de coupure ni de boucle audible.
- Même fluidité qu'aujourd'hui (plage au moins 60 images/s, surf environ 120).

## Contrôle sans écran
- Banc : longueur des séries, répartition des hauteurs, trois tailles toujours calculables, pilote qui choisit contre pilote qui prend les trois premières (sur 50 journées).
- Spectre des sons comparé aux mesures ci-dessous, raccord des boucles, absence de saturation.

## Résultats sans écran (2026-12-27)
`tools/banc_series.gd` : 3,3 vagues par série avec une tempête proche, 4,8 avec une lointaine. Sur 30 journées, le pilote qui prend les trois plus grosses vagues marque 487 points, contre 366 avec les trois premières. Au moins une belle vague dans chaque session. Laisser passer une vague : le surfeur plonge dessous (canard).

## Physique retenue et sources
- Tube (refait le 2026-12-27 à la demande du joueur) : cavité ronde, résonances f = z·c / (π·D) avec z = 1,84 ; 3,05 ; 3,83… (conduit circulaire, documentation COMSOL — https://doc.comsol.com/6.4/doc/com.comsol.help.aco/aco_ug_pipe.12.18.html). D ≈ 0,65 fois la hauteur de vague : une grosse vague résonne plus grave.
- Souffle à la sortie du tube : air et embruns comprimés, chassés par l'ouverture — https://howlermag.com/old/?p=4585
- Texture de l'eau : le bon spectre ne suffit pas, chaque bande de fréquences doit varier pour son compte : McDermott et Simoncelli (2011) — https://pmc.ncbi.nlm.nih.gov/articles/PMC4143345
- Séries présentes en mer du vent comme en houle, toutes les 1 à 2 minutes environ ; souvent 2 vagues pour les séries peu énergiques, 6 pour les fortes ; plus la houle est vieille, plus les séries sont longues : modèle de groupes de vagues, ICCE — https://icce-ojs-tamu.tdl.org/icce/article/download/3826/3509/16192
- Enveloppe d'une houle à spectre étroit : Longuet-Higgins (1984) — https://data-ww3.ifremer.fr/BIB/Longuet-Higgins_PTRSLA1984.pdf
- Au moment où une vague casse, chaque bande monte de 5 à 12 dB, le plus à 50 Hz ; les plongeantes ont un son propre, absent des glissantes : Canadian Acoustics — https://jcaa.caa-aca.ca/index.php/jcaa/article/download/2779/2502/3433
- Dans l'air, bosse vers 1 000 Hz sous 1 m de houle, vers 250-400 Hz au-dessus (Bolin et Åbom, cité par) — https://jcaa.caa-aca.ca/index.php/jcaa/article/download/2485/2234/2624 (cet article trouve des spectres assez différents : à régler à l'oreille)
- Sous 500 Hz, seules les plongeantes ajoutent du grave ; au-dessus, ce sont les bulles, environ −5 dB par octave après 1 kHz (mesures sous l'eau) : Loewen et Melville (1994) — https://airsea.ucsd.edu/wp-content/uploads/sites/10/2019/06/1994_LOEWEN_MELVILLE-JOURNAL_OF_THE_ACOUSTICAL_SOCIETY_OF_AMERICA_vol_95.pdf

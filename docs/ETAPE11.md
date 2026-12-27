# Étape 11 — L'image : ciels variés, vrai surfeur, eau plus belle

Statut : En cours (cahier validé le 2026-12-27, avec la balade sur la plage ajoutée par le joueur)

## Objectif
Que deux journées ne se ressemblent plus, que le surfeur ait l'air d'une personne, et que l'image fixe donne envie de jouer. Le style pixel art et la forme de la vague, validés, ne changent pas.

## Étude : ce qui cloche aujourd'hui (captures du 2026-12-27)
1. **Un seul moment de la journée** : toujours le même couchant, avec 33 couleurs orange et mauves. Les teintes sont écrites en dur dans quatre shaders.
2. **Surfeur** : douze capsules et deux boules. Pas d'épaules, de cou, de mains, de pieds ni de visage ; bras qui se détachent du corps. Sa peau a les couleurs du ciel : il s'y perd.
3. **Planche** : une feuille sans épaisseur ; vue par la tranche, elle disparaît.
4. **Sillage** : une bande brune plate, à bords nets, collée sur la face.
5. **Gerbe** : des carrés isolés, tous de la même couleur. On ne lit pas un éventail d'eau.
6. **Crête** : pixels gris et bruns mêlés au vert, là où la palette n'a pas la bonne nuance ; filets de lumière trop réguliers.
7. **Bas de la vague** : grande zone bleu nuit vide, sans relief ni reflet.
8. **Plage** : eau peu profonde presque unie ; le bout d'une vague peut apparaître coupé net au premier plan.

## Méthode : des images d'abord
Chaque partie commence par une maquette envoyée au joueur ; rien n'entre dans le jeu sans son accord. Au plus trois essais entre deux avis.

## A. Le surfeur
- Corps d'un seul tenant, sculpté par script (`tools/generer_surfeur.py`) : épaules, cou, mâchoire, mains, pieds, muscles simples. Il se plie avec un squelette ; les postures calculées par la physique restent et le pilotent.
- Proportions d'un surfeur réel (1,75 m), tête et mains à peine agrandies pour rester lisibles à cette taille.
- Postures revues : appuis plus larges que les hanches, genou arrière rentré, buste penché sur la cuisse avant, regard vers la sortie du virage, main arrière près de l'eau dans le tube.
- **Tenue selon le temps** : short au soleil, combinaison sombre à bandes de couleur quand il fait froid. Quatre planches décorées, avec épaisseur, dérives et reflet.
- **Contour d'un pixel** plus sombre autour du surfeur, et liseré de lumière du côté du soleil : il se détache sur tous les ciels.

## B. Les ambiances
- Six : **aube** rose et bleue, **matin clair**, **plein soleil** (eau turquoise), **temps gris**, **grain** (ciel d'orage, pluie, trouée de lumière), **couchant** (l'actuel).
- Tirées avec la météo du jour : grain ou gris si la tempête est proche et le vent fort, ciel dégagé si elle est loin. Les quatre spots d'une journée partagent la même.
- Chacune a : couleurs du ciel, place et taille du soleil, type de nuages, couleurs de l'eau (profonde, mince, à contre-jour), mousse à l'ombre et au soleil, brume, et sa propre palette. Tout dans `data/ambiances.json` ; plus aucune couleur en dur dans les shaders.
- La couleur de l'eau ne copie pas celle du ciel : le ciel se voit surtout dans les reflets rasants ; de face, c'est la couleur propre de l'eau (bleue au large, verte et laiteuse près d'un banc de sable).
- Références de couleurs faites avec PixelLab, comme pour le style d'origine, à choisir par le joueur.

## C. L'eau et les détails
- Gerbe en éventail : nappe d'eau près du rail, qui se déchire en gouttes de plusieurs tailles, éclairées ou à l'ombre.
- Sillage : trait d'écume fin qui s'ouvre et s'efface, au lieu de la bande.
- Crête et filets : nuances ajoutées à la palette là où elles manquent, filets moins réguliers.
- Bas de la vague : reflets du ciel étirés, traînées d'écume, ombre de la vague.
- Plage : fond de sable vu à travers l'eau, dentelle d'écume, bout de vague coupé corrigé.

## D. Se balader sur la plage (ajout du joueur, fait en dernier)
- Pendant le choix du spot, on marche le long du rivage pour regarder les vagues sous plusieurs angles ; le geste vertical garde la dune et les jumelles.
- Un pouce : le tenir décalé de côté pour marcher (préféré à « pousser le décor », qui obligeait à glisser sans arrêt). Pas de bouton en plus. Le passage d'un spot à l'autre garde un geste ou un bouton distinct, à montrer sur maquette.
- On marche sur le sable mouillé, à vitesse d'homme pressé (à régler : le trajet d'un bout à l'autre du spot ne doit pas ennuyer) ; petit balancement et bruit de pas.
- Limites : les bouts de la plage du spot. La vague 3D et les images par seconde doivent tenir partout, pas seulement à la place actuelle.
- Détail précis (geste, vitesse, bornes) proposé au joueur avant de coder cette partie.

## Avancement
- A (surfeur) et B (ambiances) : dans le jeu, validés par le joueur le 2026-12-27.
- C (eau) : maquette validée le 2026-12-27, dans le jeu, vagues appréciées sur le téléphone, 60 images/s. Fin des vagues près du sable adoucie, à confirmer.
- D (balade) : validée puis codée le 2026-12-27, à confirmer sur le téléphone. Pouce tenu décalé pour marcher (2 à 9 m/s), levé pour s'arrêter ; 560 m de plage, 280 à 360 m à la pointe (pied des rochers) ; marcher depuis la dune fait redescendre. Réglages : `data/plage.json` (« pas »).
- Écart au cahier : PixelLab ne répondait pas (accès refusé), les ambiances ont été composées directement dans le moteur. Les palettes validées sont dans `art/reference/palettes/`, complétées de 8 nuances.

## Hors étape
Nuit, heure qui avance pendant la session, choix du surfeur dans un menu, oiseaux et décor vivant, changement de forme de la vague, progression, appli APK.

## Critères de réussite (sur le téléphone)
- On reconnaît l'ambiance d'un coup d'œil, et la vague reste aussi lisible dans les six.
- Le surfeur se lit bien dans toutes ses postures, sur tous les ciels, sans membre détaché ni déformation.
- Aucun des huit défauts de l'étude ne saute encore aux yeux.
- Environ 120 images/s en surfant, au moins 60 sur la plage.

## Contrôle sans écran
- Planche des six ambiances × vague, tube, plage ; planche du surfeur dans toutes ses postures, sous plusieurs angles.
- Contraste mesuré entre le surfeur et son fond dans chaque ambiance ; coût par image comparé à aujourd'hui.
- Bancs de la glisse, des figures et du son inchangés.

## Sources
- Pixel art en 3D : basse résolution, palette réduite et tramage sous Godot — https://thecodecofficial.github.io/Blog/PixelArt/ ; contours et arêtes éclairées — https://davidholland.netlify.app/articles/3d-pixel-art-rendering
- Couleur de l'eau : bleue par l'eau elle-même, verte et laiteuse par les particules, ciel visible surtout vers l'horizon (SPIE, Optics in the Air) — https://nanolithography.spiedigitallibrary.org/ebooks/PM/Optics-in-the-Air--Observing-Optical-Phenomena-through-Airplane/7/Water-Colors-and-Glitter/10.1117/3.2263346.ch7
- Postures observées en compétition (appuis plus larges que les hanches, poitrine sur le genou, genou arrière rentré, buste fléchi) ; relevées sur des sauts, reprises ici pour la position de base — https://ojs.ub.uni-konstanz.de/cpa/article/view/6883/6179

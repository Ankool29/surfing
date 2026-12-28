# Étape 14 — Nouvelles figures : rebond, floater, dérapage, aérien

Statut : En cours (cahier validé le 2026-12-28) — essai 1 (rebond, dérapage) gardé tel quel le 2026-12-28 : difficile, mais pas trop ; essai 2 (floater) validé ; essai 3 : aérien et 360, à essayer sur le téléphone

## Objectif
Quatre figures de plus, et une version 360 de l'aérien. Toujours un seul pouce, toujours reconnues d'après ce que la planche fait vraiment.

## Principe
- Le pouce commande la trajectoire, comme aujourd'hui. Aucun bouton nouveau.
- La figure sort de la physique ; `scripts/figures.gd` la reconnaît ensuite, jamais d'après le geste.
- Elle compte une demi-seconde après être finie, si on est encore debout. Une chute l'annule.
- Rater coûte : perte de vitesse, d'équilibre, ou chute.

## Les figures

| Figure | Geste | Ce qui se passe | Raté si | Points à qualité parfaite |
|---|---|---|---|---|
| **Rebond** | un retour, puis pouce en haut au contact de la mousse | la mousse, qui avance avec la vague, repousse la planche vers l'épaule | on arrive trop lent ou trop bas : on reste dans la mousse | 130 (retour compris) |
| **Floater** | monter de biais sur une partie qui casse, pouce vers l'avant | la planche glisse sur la lèvre ou la mousse, presque sans poids, puis redescend avec elle | trop lent : enfoncé ; trop vertical : on passe derrière la vague | 110 |
| **Dérapage** | en haut de la face, pouce passé d'un coup du haut vers le bas-arrière, puis relâché | les ailerons décrochent, l'arrière chasse, puis le rail reprend | la planche se met en travers sans reprendre : chute | 120 |
| **Aérien** | virage en bas, puis pouce tout en haut jusqu'à la crête | on quitte la vague par-dessus la crête et on retombe sur la face | réception de travers, trop à plat devant la vague, ou derrière elle | 200 |
| **Aérien 360** | en l'air, pouce vers l'arrière et le garder | un tour complet avant de retomber | tour pas fini à la réception | 320 |

Les points de départ seront ajustés au banc : un beau tube doit rester ce qui rapporte le plus avec l'aérien 360.

## La physique

### Rebond
La mousse retient déjà la planche. On ajoute sa poussée : une force vers la plage et vers l'épaule, proportionnelle à la vitesse relative entre la mousse et la planche, seulement quand le rail lui est présenté. Assez rapide, on ressort avant que l'équilibre soit épuisé.

### Floater
- Aujourd'hui, la lèvre fait tomber dès qu'on la touche. Si on arrive par le dessus, de biais et assez vite, la planche se pose sur elle.
- Sur la lèvre : peu d'appui, donc presque pas de direction ni d'accélération ; la vitesse baisse, et c'est elle qui fixe la durée.
- On redescend avec la lèvre ou avant de perdre toute sa vitesse. La chute libre qui suit s'amortit comme une réception d'aérien.
- Utilité de jeu : franchir une partie qui casse d'un coup, là où la vague était perdue.

### Dérapage
Le rail a déjà une limite d'accroche (`accroche_max`). Près de la crête, ailerons presque hors de l'eau, un renversement brusque la fait tomber pendant une fraction de seconde : la planche pivote plus vite que sa trajectoire. Le rail reprend ensuite si l'angle reste sous une limite.

### Aérien
- **Envol** : la planche garde la vitesse qu'elle a en quittant la crête. Il faut un angle de montée et une vitesse suffisants ; sinon c'est un virage en haut, comme aujourd'hui.
- **Vol** : pesanteur, plus une petite poussée du vent sur la planche. Le vent de mer léger la plaque aux pieds, le vent de terre la soulève et l'écarte.
- **Réception** : on retombe sur la vraie surface de la vague. Bonne si la planche est dans le sens de la marche, sur la face ou la mousse. Le choc dépend de la vitesse perpendiculaire à l'eau : la face penchée amortit, le plat devant la vague non.
- **Rotation** : lancée au départ, réglée au pouce en l'air.

Mesuré sur le modèle actuel (douze vagues de 1,2 à 2,8 m, sans l'aide qui oblige à redescendre) : le pilote arrive en haut avec 2,2 à 3,7 m/s vers le haut. Cela donne déjà un vol de 0,3 à 0,7 m et 0,5 à 0,75 s, sans rien truquer. Une extension des jambes au bon moment ajoutera un peu de hauteur ; un 360 demande près d'une seconde.

L'aide qui fait redescendre en haut de la vague reste active par défaut. Elle s'efface seulement si on garde le pouce tout en haut avec assez de vitesse : un débutant ne décolle pas par accident.

## À l'image
- Cinq postures calculées, comme les actuelles : genoux ramenés en l'air, main sur la planche, réception fléchie, planche à plat sur la lèvre, arrière chassé.
- La gerbe part au décollage, au dérapage et à la réception ; pas de sillage en l'air.
- La caméra monte légèrement avec le surfeur, sans perdre la vague de vue. Pas de ralenti.
- Ombre du surfeur sur l'eau pendant le vol, pour juger la réception.
- Son : silence de l'eau en l'air, claquement à la réception.
- Aucun PixelLab nécessaire.

## Ordre de travail
1. Rebond et dérapage → essai sur le téléphone.
2. Floater → essai.
3. Aérien, puis 360. Une planche d'images du vol envoyée avant d'entrer dans le jeu → essai.

## Essai 1 (2026-12-28) : rebond et dérapage
- **Dérapage** : la planche tourne tant que le pouce reste en bas-arrière. Relâcher vers l'avant avant 120° de travers rend l'accroche ; au-delà, chute. Impossible dans le tube. Il remplace le virage en haut dans les points.
- **Rebond** : revenir pouce en arrière, puis pouce tout en haut quand le nez touche la mousse. Aller plus profond rapporte un peu plus, mais fait tomber plus souvent. Il remplace le retour dans les points.
- Pilote d'essai, vingt vagues (`tools/banc_figures.gd`) : dérapage reconnu 35 fois pour 41 tentatives, rebond 53 pour 74 ; jamais comptés deux fois. Les scores des pilotes « tout droit » et « figures » n'ont pas bougé d'un point.
- Réglages : `derapage` et `rebond` dans `data/surfeur.json`.

## Écran « Apprendre » (demandé le 2026-12-28, prévu d'abord à l'étape 15)
Les gestes étaient trop durs à deviner. Bouton « Apprendre » sur la carte et sur la plage :
- **Démonstration** : le moniteur fait la figure dans le vrai jeu, à demi-vitesse, au quart au moment décisif ; un rond jaune montre son pouce, une phrase dit le geste.
- **À toi** : même vague, déjà debout, même ralenti (« Ralenti : non » pour la vraie vitesse). Rond jaune : le geste à faire ; rond blanc : ton pouce. Une phrase explique l'échec, et ça recommence.
- Banc (`tools/banc_ecole.gd`) : les cinq démonstrations réussissent, et un élève qui suit le rond avec 0 à 0,4 s de retard réussit aussi.
- Gestes assouplis partout : dérapage, 0,35 s pour renverser le pouce (au lieu de 0,28) et rotation plus lente ; rebond, pouce moins loin en arrière (0,35 au lieu de 0,5).
- Aérien et 360 y seront ajoutés avec leur essai.

## Essai 2 (2026-12-28) : floater
- **Geste** : près de la crête, juste avant que ça casse, pouce en haut ET vers l'avant, avec au moins 4 m/s le long de la vague. On le garde pour rester sur la lèvre ; pouce en bas pour redescendre.
- **Sur la lèvre** : ni relance ni virage, la vitesse baisse doucement. Sous 2,5 m/s, il redescend tout seul ; sous 1,5 m/s, il s'enfonce et tombe. Trop vertical, il passe derrière la vague.
- **Descente** : sur la face si elle est encore ouverte, sinon devant, avec un choc qui dépend de la vitesse de chute. L'équilibre perdu là peut faire tomber sur les grosses vagues.
- **Utilité mesurée** (`tools/banc_floater.gd`) : une section de 16 m ferme d'un coup, surfeur tout près de la mousse : 11 passages sur 14 par-dessus, 2 sur 14 en filant. Loin devant la mousse, le floater n'apporte rien de plus.
- Pilote : 13 floaters reconnus pour 13 tentatives. Les scores des pilotes « tout droit », « figures » et « tube » bougent de moins de 1 %.
- Le pouce vers l'avant le sépare du dérapage et du virage en haut, qui se font pouce tout en haut.
- Réglages : `floater` dans `data/surfeur.json`.

## Essai 3 (2026-12-28) : aérien et 360 — images validées le même jour, dans le jeu
- **Envol** : pouce tout en haut et bien droit, tenu entre 0,15 et 1,3 s (un pouce laissé en haut garde l'aide, pour ne pas punir un débutant), avec au moins 1,6 m/s vers le haut près de la crête. L'aide qui fait redescendre s'efface alors.
- **Vol** : pesanteur vraie, plus l'air (vent de mer : plaque ; vent de terre : soulève et écarte). Environ une seconde. Simplification assumée : une petite poussée vers la plage au décollage (1,3 m/s) et l'extension des jambes (0,9 m/s).
- **360** : pouce en arrière et gardé ; relâché, la rotation s'arrête et la planche revient dans sa trajectoire.
- **Réception** : l'angle entre la planche et la marche, et la vitesse perpendiculaire à l'eau, coûtent de l'équilibre. Sur la lèvre, il continue en floater ; derrière la crête, c'est fini.
- Pilote : aérien 21 fois sur 25, 360 20 fois sur 24 ; autres figures inchangées.
- Réglages : `aerien` dans `data/surfeur.json`.

## Audit de la physique (2026-12-28)
Demandé avant de clore l'étape ; mesures et quatre corrections dans `docs/AUDIT_PHYSIQUE.md`.

## Hors étape
Rotation à l'envers, salto, figures sous la lèvre, appel d'air vers l'arrière, figures de longboard (marcher sur la planche), circuit et tournois (étape 15).

## Critères de réussite (sur le téléphone)
- Chaque figure se réussit en quelques vagues d'essai, sauf le 360, qui se mérite.
- On comprend pourquoi on est tombé.
- Aucune figure annoncée sans l'avoir faite, aucune belle figure oubliée.
- La glisse actuelle ne change pas quand on ne tente rien.
- Images par seconde inchangées.

## Contrôle sans écran
- Un pilote par figure, vingt vagues : chaque figure faite est reconnue une fois et une seule ; filer tout droit n'en déclenche aucune.
- Aériens : ni impossibles, ni gratuits. Repère réel : 35 à 70 % de réussite selon le type chez les professionnels.
- Énergie : en vol, la hauteur atteinte correspond à la vitesse de départ, à la poussée des jambes et au vent près.
- Les bancs actuels (surfeur, figures, tube, journée) gardent leurs résultats.

## Sources
- Phases d'un aérien (vitesse, envol, vol, réception), réception au-dessus du centre de la planche ; 121 aériens de 2015 — Forsyth et al., 2018, https://onlinelibrary.wiley.com/doi/10.1111/sms.13055
- Taux de réussite : 360 vers l'avant 70 %, demi-tour vers l'avant 64 %, dos à la vague 35 % ; retomber à mi-hauteur de la face réduit le choc — https://www.scienceofsurfing.com/p/successful-airs
- Les vagues avec un aérien sont mieux notées — https://ro.ecu.edu.au/theses/2347/
- Vent de mer de travers, pas trop fort : il garde la planche aux pieds — https://wavelengthmag.com/?p=27216
- Ne pas aborder la rampe à la verticale : on y perd sa vitesse — https://www.ombe.co/guides/a-guide-to-surfing-airs
- Floater : arriver vite et avec un angle faible, trop d'angle fait sortir derrière la vague — https://barefootsurftravel.com/?p=9815
- Floater : ni relance ni virage sur la lèvre, la vitesse d'arrivée fait tout — https://www.rapturecamps.com/learn-to-surf/surf-maneuvers/floater
- Rebond : la mousse sert de talus et renvoie vers l'avant — https://www.rapturecamps.com/learn-to-surf/surf-maneuvers/cutback
- Dérapage : prolonger le virage en haut jusqu'à libérer les ailerons, jusqu'à 180° — https://www.boardcave.com/surf-school/how-to-tail-slide

Aucune mesure publiée trouvée sur la hauteur ou la durée des vols, ni sur la poussée de la mousse : ces réglages se feront au banc et au pouce.

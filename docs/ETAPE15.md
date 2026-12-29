# Étape 15 — Le circuit : apprendre, gagner des tournois, faire le tour du monde

Statut : En cours (cahier validé le 2026-12-28) — essai 1 validé le même jour ; essai 2 : accueil et régions qui s'ouvrent, images validées, dans le jeu ; essai 3 : tournois et progression resserrée, à essayer

## Objectif
Partir débutant du Finistère et finir à Teahupo'o, en apprenant à surfer en route. Rien ne se perd quand on ferme le jeu.

## Deux façons de jouer
- **Circuit** : une partie qui avance de région en région.
- **Surf libre** : le jeu d'aujourd'hui, toutes les régions ouvertes, sans enjeu. Les records y comptent aussi.

## Le tour du monde
Une région s'ouvre quand on est dans les deux premiers de la finale de la précédente. Tous les spots d'une région ouverte sont surfables.

| Ordre | Région | Tournoi | Niveau habituel | Ce qu'on y apprend | Objectifs (il en faut quatre sur cinq pour s'inscrire, un seul validé par vague) |
|---|---|---|---|---|---|
| 1 | Finistère | La Torche | Facile | tenir debout, tourner en bas | tenir 6 secondes debout ; finir une vague sans tomber ; réussir un virage en bas ; atteindre 32 km/h ; une vague notée 4 sur 10 |
| 2 | Aquitaine | Lacanau | Moyen | tourner en haut | réussir un virage en haut ; virages en bas et en haut sur la même vague ; tenir 9 secondes debout ; finir une vague de 2 m sans tomber ; une vague notée 5 sur 10 |
| 3 | Californie | Steamer Lane | Moyen | les longues vagues | réussir un retour ; trois figures sur une vague ; tenir 12 secondes debout ; virage en haut et retour sur la même vague ; une vague notée 5,5 sur 10 |
| 4 | Porto Rico | Domes | Moyen | la mousse et les vagues rapides | réussir un rebond ou un floater ; pomper trois fois sur une vague ; finir une vague de 2,5 m sans tomber ; atteindre 45 km/h ; une vague notée 6 sur 10 |
| 5 | La Réunion | Saint-Leu | Difficile | le tube, le dérapage | entrer dans un tube ; réussir un dérapage ; un tube et une figure sur la même vague ; quatre figures sur une vague ; une vague notée 6,5 sur 10 |
| 6 | Maui | Honolua Bay | Difficile | voler | réussir un aérien ; rester 2 secondes dans un tube ; trois figures différentes sur une vague ; tenir 11 secondes debout ; une vague notée 7 sur 10 |
| 7 | Oahu | Pipeline | Expert | les grosses vagues creuses | entrer dans un tube à Pipeline ; finir une vague de 4 m sans tomber ; deux figures sur une vague de 3 m ; atteindre 55 km/h ; une vague notée 7,5 sur 10 |
| 8 | Tahiti | Teahupo'o | Expert | tout réunir | rester 3 secondes dans un tube ; un aérien 360, ou une vague notée 8,5 ; finir une vague « Expert » sans tomber ; tube de 1,5 seconde à Teahupo'o ; une vague notée 8 sur 10 |

- Les objectifs se valident sur n'importe quel spot de la région, sauf mention contraire. Un objectif de figure ouvre directement sa leçon dans « Apprendre ». Aucune région n'exige une figure précise : quatre objectifs sur cinq suffisent.
- Les seuils seront réglés avec le pilote automatique : chacun doit être atteignable sur la plupart des journées de sa région.
- Une région qu'on perd de vue n'est jamais refermée.

## Le tournoi
Calqué sur les vraies règles, en plus court.
- Deux manches : une demi-finale puis la finale, à quatre surfeurs. Les deux premiers passent.
- Chaque vague est notée sur 10 ; les deux meilleures s'additionnent, donc un total sur 20.
- Par manche, dix vagues passent et on en surfe quatre au plus. Attendre la grosse série ou assurer : c'est le choix du joueur.
- La note vient des points actuels (durée, tube, figures, vitesse, taille), rapportés à ce que la vague du jour permet : 10 est presque parfait pour ce spot, ce jour-là. Comme pour les vrais juges, la variété compte : la même figure répétée rapporte de moins en moins, une figure différente apporte un petit bonus. Le multiplicateur de difficulté n'y joue pas, puisque tout le monde surfe le même spot.
- **Adversaires** : trois par manche, prénoms inventés, jamais de vrais surfeurs. Chacun a un niveau et un style (régulier, casse-cou, amateur de tubes). Ils prennent des vagues que le joueur laisse passer. Leurs notes sont tirées au hasard autour de leur niveau, pas simulées vague par vague.
- **À l'écran** : une petite ligne en haut avec sa place, son total et la note qu'il faut pour passer. Le classement complet s'affiche entre les vagues.
- Le jour du tournoi, la météo est tirée jusqu'à obtenir une journée surfable au spot.
- On perd ? On se réinscrit le jour suivant, sans pénalité.
- Gagner la finale donne la coupe de la région. Les huit coupes sont le but final.

## Le carnet
- **Planisphère** : régions ouvertes, région suivante avec ce qu'il reste à faire, coupes gagnées.
- **Fiche d'un spot sur la carte** : sa meilleure vague et les conditions de ce jour-là, une fois surfé.
- **Une page de records**, par une petite icône sur la carte : meilleure vague, plus long tube, plus longue vague, vitesse maximale, plus grosse vague finie, meilleur total de tournoi.
- Un record ou un objectif réussi est annoncé en fin de vague.
- Le mode libre avec les réglages ne compte pas.

## La sauvegarde
- Un fichier sur le téléphone (`user://carnet.json`), écrit à chaque fin de vague et au verdict.
- Écriture dans un fichier provisoire puis remplacement, avec une copie de la version d'avant : une coupure ne fait pas perdre le carnet. Fichier abîmé : on reprend la copie.
- Numéro de version dans le fichier, pour les étapes suivantes.
- Limite à connaître : le carnet reste lié à l'éditeur Godot du téléphone. Quand le jeu deviendra une application à part, il faudra le transférer.

## Ordre de travail
1. Sauvegarde, records, objectifs, et la leçon « Pomper » qui manque dans « Apprendre » → essai sur le téléphone.
2. Régions qui s'ouvrent, choix entre Circuit et Surf libre. Maquette des écrans envoyée en image avant → essai.
3. Tournoi : note sur 10, adversaires, classement → essai.

## Essai 1 (2026-12-28) : sauvegarde, records, objectifs
- Bouton « Carnet » sur la carte : cinq records et les trois objectifs de la région affichée, avec le geste ou la leçon.
- Tout compte dès maintenant, dans toutes les régions, sauf en mode libre et dans « Apprendre ». « Finir » une vague : en sortir debout après 4 s au moins.
- Objectif réussi ou record battu : annoncé pendant 5 s après la vague, puis au verdict.
- Fiche du spot : meilleure vague et conditions.
- Les objectifs « note sur 10 » (Oahu, Tahiti) attendent les tournois ; les deux autres suffisent.
- Leçon « Pomper » : neuvième de la liste.
- Le record « meilleur total de tournoi » viendra avec l'essai 3.

## Essai 2 (2026-12-28) : accueil et régions qui s'ouvrent
- Le jeu s'ouvre sur l'accueil : Circuit, Surf libre, Fabriquer une vague (l'ancien « Mode libre »). Bouton « Accueil » sur la carte et la plage.
- Circuit : planisphère numéroté, route tracée, cadenas sur les régions fermées, fiche qui dit quoi faire. Le bouton « Carnet » montre les objectifs réussis.
- En attendant les tournois, deux objectifs sur trois ouvrent la région suivante (`pour_passer` dans `data/circuit.json`). Les objectifs réussis en surf libre comptent.
- La dernière région visitée est retenue.

## Essai 3 (2026-12-29) : tournois, et une progression moins rapide
Le joueur trouvait que le circuit s'ouvrait trop vite. Règles validées le même jour :
- Cinq objectifs par région, quatre pour s'inscrire, un seul par vague, et seulement dans le circuit (le surf libre ne compte que pour les records).
- C'est le tournoi qui ouvre la région suivante : passer la demi-finale, puis finir dans les deux premiers. On perd : on se réinscrit, sans pénalité.
- Les régions déjà ouvertes avec l'ancienne règle le restent. « Recommencer le circuit » (page du carnet, deux appuis) efface objectifs, tournois et régions, garde les records.
- Note sur 10 : points de la vague rapportés à ce que le spot permet ce jour-là (durée, creux), bonus de variété jusqu'à 15 %. Réglages : « note » de `data/circuit.json`. Affichée en fin de vague dans le circuit.
- Le spot du tournoi attend jusqu'à six jours sa vraie vague. Quitter le jeu ou le tournoi en route : la manche est perdue, rien d'autre.
- Mesuré (`tools/banc_tournoi.gd`, pilotes automatiques, trois jours de tournoi par région), part des tournois qui ouvrent la région suivante :

| Tournoi | Niveau des adversaires | Débutant | Moyen | Bon | Coupe, bon pilote |
|---|---|---|---|---|---|
| La Torche | 1,7 | 16 % | 55 % | 61 % | 46 % |
| Lacanau | 3,5 | 2 % | 57 % | 90 % | 78 % |
| Steamer Lane | 4,2 | 0 % | 53 % | 83 % | 61 % |
| Domes | 4,3 | 3 % | 42 % | 56 % | 37 % |
| Saint-Leu | 4,5 | 1 % | 29 % | 48 % | 29 % |
| Honolua Bay | 4,6 | 0 % | 22 % | 42 % | 27 % |
| Pipeline | 4,6 | 15 % | 20 % | 19 % | 8 % |
| Teahupo'o | 4,4 | 13 % | 16 % | 22 % | 5 % |

Limite : à Pipeline et Teahupo'o, les pilotes se ressemblent parce qu'ils ne tentent ni floater ni aérien sur les très grosses vagues. L'équilibre se jugera au téléphone (`adversaires` dans `data/circuit.json`).

## Hors étape
Les planches (étape 16), argent, boutique, sponsors, classement en ligne, adversaires visibles sur la vague, priorité et interférences, plusieurs parties sauvegardées, appli APK.

## Critères de réussite (sur le téléphone)
- Fermer complètement le jeu et le rouvrir : tout est là.
- Un joueur qui débute comprend quoi faire sans explication extérieure.
- On perd parfois, sans trouver ça injuste ; Teahupo'o se mérite.
- Une manche dure moins de cinq minutes.
- Images par seconde inchangées en surfant.

## Contrôle sans écran
- Sauvegarde : écriture coupée, fichier vide, fichier abîmé, ancienne version.
- Objectifs : part des journées où le pilote réussit chacun, par région.
- Tournois : un pilote moyen doit gagner souvent en Finistère et rarement à Tahiti ; un bon pilote doit pouvoir tout gagner.

## Sources
- Manches de deux à quatre surfeurs, deux meilleures vagues sur 10, total sur 20 — https://www.worldsurfleague.com/pages/rules-and-regulations
- Critères des juges (engagement et difficulté, variété, enchaînement, vitesse, puissance, fluidité) — https://olympics.com/en/news/surfing-explained-how-the-new-olympic-sport-is-judged
- Les deux premiers de la manche passent au tour suivant — https://www.surfertoday.com/surfing/all-you-need-to-know-about-surf-judging-criteria

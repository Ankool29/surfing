# Surfing — notes pour Claude

Jeu mobile de surf en pixel art où la physique des vagues est réaliste, de la houle au large jusqu'à la fin du ride.
Principe : physique fondée sur les vraies lois (théorie linéaire de la houle, shoaling, critères de déferlement, eau peu profonde), pas une simulation complète des fluides.
Godot 4.8 (vérifiée le 2026-12-15), GDScript, rendu Mobile, paysage, étirement `canvas_items`, cible Galaxy S25 Ultra. Le joueur parle français : réponses, commentaires et docs en français.

## Façon de travailler
- Applique la skill `ponytail` sur toute tâche de code : plus petit changement qui règle le problème.
- Aucun code sans cahier d'étape validé par le joueur (`docs/ETAPEn.md`, statut en tête).
- Ne lis que les fichiers utiles à la tâche, de façon ciblée. Commence par ce plan, pas par une exploration du dépôt.
- Réponses courtes : ce qui a changé et comment le tester (`jeu surfing` dans Termux, puis ▶ dans Godot).
- Mets à jour `docs/A_CORRIGER.md` quand un défaut est découvert ou corrigé.
- Nouveau phénomène physique : recherche sérieuse d'abord, formules et sources dans le cahier d'étape.

## Règles d'architecture
- Simulation séparée de l'affichage : les scripts de physique ne touchent à aucun nœud.
- Valeurs de jeu et constantes réglables dans `data/` (JSON), pas en dur.
- Calculs par colonne ou par cellule en GDScript seulement s'ils restent petits (quelques centaines de valeurs par image) ; le coloriage pixel par pixel se fait dans un shader.
- Pixel art : vues de réglage en 480×270 (les shaders arrondissent au pixel), vue de face en 240 px de haut, filtre « nearest ». Graphismes PixelLab ; ne jamais mettre la clé PixelLab dans le dépôt.

## Plan du code
- `scripts/houle.gd` (`HouleSim`) : physique en coupe, une valeur par colonne (dispersion par Newton, shoaling, point de déferlement interpolé, type par Iribarren, surface η et mousse à l'instant t). Aucun nœud.
- `scripts/coupe.gd` : écran de l'étape 1 (shader plein écran, curseur de pente, vitesse du temps) ; passe le profil au shader par une texture 1 pixel de haut (r = η, g = profondeur, b = mousse).
- `shaders/coupe.gdshader` : coloriage pixel art (ciel, eau tramée, mousse, sable).
- `data/physique.json` : toutes les constantes (γ, seuils d'Iribarren, échelles, bornes des curseurs).
- `scripts/tube.gd` (`TubeSim`) + `shaders/mpm.glsl` : eau de la zone de déferlement en MLS-MPM 2D sur GPU (RenderingDevice local) ; batteur à piston (méthode de Goring) piloté depuis le CPU, plage absorbante ; lit masse/écume par nœud chaque image. Constantes : `data/fluide.json`.
- `shaders/rapproche.gdshader` : dessin de la vue rapprochée (surface repliée = tube, écume, embruns, air sous la lame).
- `scripts/coupe.gd` gère aussi le bouton de vue (large → rapprochée → de face ; le jeu s'ouvre sur la vue de face), le panneau « Réglages » repliable, le spot choisi et le sens (miroir de l'image).
- `scripts/vue_vague.gd` (`VueVague`, SubViewport 3D de 240 px de haut) : vue de face, vague en vraie 3D avec surplomb. Cycle montée / cassure / déroulement / extinction, caméra sur l'épaule qui suit la cassure. Constantes : `data/vague.json`.
- `scripts/spot.gd` (`SpotSim`, sans nœud) : fond généré (pointe, récif, bancs), réfraction de la houle rangée par rangée, ligne de cassure, meilleures vagues (`rides`) et leur table : par mètre de crête, heure de cassure, hauteur, creux, casse. Réglages : `data/spots.json`. A sa propre `HouleSim`, car la recherche tourne dans un `WorkerThreadPool`.
- `scripts/cote.gd` (`Cote`, sans nœud) : vrais fonds (`data/cote.json`, `data/cote/*.bin`, faits par `tools/generer_spots.py` depuis les dalles Litto3D, jamais dans le dépôt) et marée du jour. `poser()` donne au `SpotSim` (famille `REEL`) le fond autour d'un pic ; `Journee._faire_reel` cherche le meilleur pic du jour. Falaises et rochers : `relief()` → `plage_terre.gdshader` (`solide()`), et `VuePlage._solide` pour marcher. Banc : `tools/banc_cote.gd`.
- `scripts/vent.gd` (`VentSim`, sans nœud) : houle envoyée par une tempête, effet du vent local sur la cassure et le creux, météo au hasard. Réglages : `data/vent.json`. `SpotSim.vent` porte le vent du spot ; `VueVague.regler_vent` le donne à l'eau, aux embruns et au surfeur. `scripts/rose_vent.gd` (`RoseVent`) : flèche de vent au pouce sur la carte. Banc : `tools/banc_vent.gd`.
- `scripts/journee.gd` (`Journee`, sans nœud) : météo du jour, quatre spots orientés différemment, notes, raisons, score. Réglages : `data/journee.json`. Banc : `tools/banc_journee.gd`.
- `scripts/series.gd` (`Series`, sans nœud) : taille de chaque vague du jour (64, dans l'ordre d'arrivée), même suite sur la plage (uniform `serie`), au pic et pour le son. `Journee.vague(spot, sens, facteur)` prend le spot calculé avec la houle la plus proche (`SpotSim.variante`, trois tailles). `scripts/profil_serie.gd` : les trois prochaines vagues dessinées en haut de l'écran. Banc : `tools/banc_series.gd`.
- `scripts/ecran_journee.gd` (`EcranJournee`) : écran d'ouverture (plage, choix, points, verdict), calcul des spots en tâche de fond ; `coupe.gd` lui cède l'écran et reprend la main pour surfer ou en mode libre.
- `scripts/vue_plage.gd` (`VuePlage`) + `shaders/plage_*.gdshader` : la plage à la première personne, tournée vers la vague à l'arrivée. La mer est une nappe (`plage_mer`), sauf autour de la cassure : là, `vague3d.gdshader` en mode `plage` dessine la vraie vague avec son tube (`relais()` dans `plage_champ.gdshaderinc` fait le passage de l'une à l'autre). `VuePlage.champs()` transforme un `SpotSim` en deux petites textures (phase, hauteur, distance à la cassure, creux ; profondeur, terre). Balade : `EcranJournee` lit deux pouces (moitié gauche : `marche`, moitié droite : `tourner`) et l'icône `jumelles` ; `VuePlage._marcher` avance selon le regard, `permis` donne les limites (chevilles, haut de la dune, rochers, bouts de plage). Le relief est calculé deux fois, dans `VuePlage._dune` et `dune()` de `plage_terre.gdshader` : tout changement va dans les deux. Signal `pas_fait` → `Son.pas()`. Banc : `tools/banc_plage.gd`. Réglages : `data/plage.json`. Film : `tools/film_plage.gd` (CAS, FILM, HOULE).
- `scripts/carte_spot.gd` (`CarteSpot`) : panneau du spot (carte vue de dessus, tempête, vent, famille, sens). `tools/banc_spot.gd` : banc d'essai (Snell, énergie, plage plane, fonds, pilote).
- `scripts/son.gd` (`Son`) : dose les boucles de `art/sons/` d'après la physique (`surf()` sur la vague, `plage()` depuis le sable, `silence()`), bus Vague (distance, côté) → Mer (tube) → Master (limiteur), bouton haut-parleur. Dosages : `data/son.json`. Les sons viennent de `tools/generer_sons.py`. Banc : `tools/banc_son.gd` ; enregistrement du vrai jeu avec son : `tools/film_son.gd` (`--write-movie`).
- `scripts/vague_forme.gd` (`VagueForme`, sans nœud) : la même vague calculée sur le CPU (horloge, âge, ondulations, position d'un point) ; TOUT changement de forme dans `vague3d.gdshader` (`spot_en`, `age_en`, `position`, `ondule`) doit y être reporté.
- `scripts/surfeur.gd` (`Surfeur`, sans nœud) : physique de la glisse dans le repère de la vague (eau qui remonte la face, traînée, rail, pesanteur), états RAME / DEBOUT / CHUTE / FINI, tube, chutes. Réglages : `data/surfeur.json`.
- `scripts/figures.gd` (`Figures`, sans nœud, tenu par `Surfeur`) : virage en bas, virage en haut, retour, reconnus d'après la trajectoire ; points et seuils dans `data/surfeur.json` (« figures »). `Journee.score()` et `detail()` les additionnent. Banc : `tools/banc_figures.gd`, pilote `tools/pilote_figures.gd` (FIGURES=1 pour `film_vague.gd`).
- `scripts/corps_surfeur.gd` (`CorpsSurfeur`) + `shaders/surfeur3d.gdshader` (couleurs selon la position de repos : peau, short ou combinaison, décor de planche), `contour3d.gdshader` (trait d'un pixel) : postures calculées → squelette. Le corps et la planche sont sculptés par `tools/generer_surfeur.py` → `data/surfeur3d.bin` et `.json`. Planche de contrôle : `tools/planche_surfeur.gd` (TENUE, DECOR). `scripts/pouce.gd` (`Pouce`) : commande à un pouce. Le sillage est dessiné par `vague3d.gdshader` (points envoyés par `VueVague`).
- `tools/banc_surfeur.gd` : banc d'essai de la glisse (énergie, pilote automatique, dix vagues) ; `tools/pilote.gd` : pilote ; `tools/film_vague.gd` : filme un ride (AGE, DUREE, FAMILLE, GRAINE, H0, T, AUTRE, HAUT, CARTE, VENT, VERS).
- `tools/generer_vague3d.py` → `data/vague3d.bin` (coupe de la vague selon l'âge du déferlement, formes plongeante, glissante et grand tube, mélangées selon le creux : 0 glissante, 1 plongeante, 2 grand tube ; lèvre = jet balistique) et `art/vague3d/eau.png` (risées, écume). C'est là qu'on change la FORME de la vague ; `python3 tools/generer_vague3d.py planche.png` dessine les coupes.
- `shaders/vague3d.gdshader` (nappe, eau, mousse), `ciel.gdshaderinc` (ciel commun au fond et aux reflets), `ciel3d.gdshader`, `embruns3d.gdshader` (gouttes sans état), `pixel.gdshader` (palette de l'ambiance, tramage, pluie). Couleurs écrites en sRGB, converties à la sortie.
- `shaders/gerbe3d.gdshader` : éventail d'eau lancé par le rail (32 départs récents tenus par `CorpsSurfeur._lancer`), complété par les gouttes.
- `scripts/ambiance.gd` (`Ambiance`, statique) + `shaders/ambiance.gdshaderinc` : la lumière du jour (aube, matin, midi, gris, grain, couchant). TOUTES les couleurs du ciel, de l'eau, de la mousse, du sable et de la lumière du surfeur sont dans `data/ambiances.json`, envoyées aux shaders comme paramètres globaux `a_…` (déclarés dans `project.godot`) : jamais de couleur en dur dans un shader. `Journee._ciel()` choisit selon la météo. Palettes : `data/palettes/`, refaites par `tools/planche_ambiances.gd` puis `tools/generer_palettes.py`.
- `tools/enregistrer_profils.gd` : cycles de déferlement enregistrés depuis la simulation (`data/profils/*.bin`), référence de proportions.
- `scripts/test_gpu.gd` (`TestGPU`) + `shaders/test_gpu.glsl` : test de faisabilité des compute shaders (`tools/test_gpu_cli.gd`).
- `tools/banc_houle.gd` : banc d'essai chiffré sans écran. `tools/capture.gd` : captures (xvfb-run, `--rendering-method gl_compatibility`).

## Ailleurs
- `docs/CONCEPTION.md` : décisions de conception et physique retenue. `docs/ETAPEx.md` : cahiers d'étape (lire seulement le dernier). `docs/A_CORRIGER.md` : défauts connus.

## Vérification
`timeout 180 godot --headless --import --path . < /dev/null` puis `timeout 120 godot --headless --path . -s res://tools/verif.gd < /dev/null` (binaire `Godot_v4.8-stable_linux.x86_64`). La même vérification tourne sur GitHub Actions à chaque push.
Compute shaders : `tools/banc_tube.gd` (barrage + houle, variables PENTE, H0, T, DUREE ; images /tmp/tube_XX.bin) et `tools/capture_tube.gd` (PENTE, T0, T1, VUE = nombre d'appuis sur le bouton de vue ; chercher « SHADER ERROR » dans la sortie, `verif.gd` ne voit pas les shaders) et `tools/capture_vague.gd` (vue de face, variable CAS). Installer `mesa-vulkan-drivers` (Vulkan logiciel lavapipe), puis `xvfb-run -a godot --rendering-driver vulkan --path . -s res://tools/test_gpu_cli.gd`.

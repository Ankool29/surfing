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
- Pixel art : vues de réglage en 480×270 (les shaders arrondissent au pixel), vue de face en 144 px de haut, filtre « nearest ». Graphismes PixelLab ; ne jamais mettre la clé PixelLab dans le dépôt.

## Plan du code
- `scripts/houle.gd` (`HouleSim`) : physique en coupe, une valeur par colonne (dispersion par Newton, shoaling, point de déferlement interpolé, type par Iribarren, surface η et mousse à l'instant t). Aucun nœud.
- `scripts/coupe.gd` : écran de l'étape 1 (shader plein écran, curseurs houle / période / pente, vitesse du temps) ; passe le profil au shader par une texture 1 pixel de haut (r = η, g = profondeur, b = mousse).
- `shaders/coupe.gdshader` : coloriage pixel art (ciel, eau tramée, mousse, sable).
- `data/physique.json` : toutes les constantes (γ, seuils d'Iribarren, échelles, bornes des curseurs).
- `scripts/tube.gd` (`TubeSim`) + `shaders/mpm.glsl` : eau de la zone de déferlement en MLS-MPM 2D sur GPU (RenderingDevice local) ; batteur à piston (méthode de Goring) piloté depuis le CPU, plage absorbante ; lit masse/écume par nœud chaque image. Constantes : `data/fluide.json`.
- `shaders/rapproche.gdshader` : dessin de la vue rapprochée (surface repliée = tube, écume, embruns, air sous la lame).
- `scripts/coupe.gd` gère aussi le bouton de vue (large → rapprochée → de face), le curseur « Déroulement » et le sens de la vague.
- `scripts/vue_vague.gd` (`VueVague`, SubViewport 2D de 144 px de haut, affiché ×10 sur le téléphone) : vue de face de l'étape 4, la vague dessinée (images PixelLab de `art/vague/`) pilotée par la physique : type de vague (Iribarren) → rouleau plongeant / glissant / mousse seule ; vitesse de déroulement → défilement de la mousse ; sens → miroir. Caméra qui suit le rouleau. Constantes : `data/vague.json` ; angle de déroulement : `data/face.json`.
- `art/vague/brut/` : sorties PixelLab brutes ; `tools/preparer_vague.py` en tire `art/vague/*.png` (fond élargi à 320, bandes de 8 images aux bords tramés, mousse raccordable). Prompts et coûts : `docs/SPRITES.md` ; image d'ancrage du style : `art/reference/style_ancrage.png`.
- `tools/enregistrer_profils.gd` : cycles de déferlement enregistrés depuis la simulation (`data/profils/*.bin`), référence de proportions.
- `scripts/test_gpu.gd` (`TestGPU`) + `shaders/test_gpu.glsl` : test de faisabilité des compute shaders (`tools/test_gpu_cli.gd`).
- `tools/banc_houle.gd` : banc d'essai chiffré sans écran. `tools/capture.gd` : captures (xvfb-run, `--rendering-method gl_compatibility`).

## Ailleurs
- `docs/CONCEPTION.md` : décisions de conception et physique retenue. `docs/ETAPEx.md` : cahiers d'étape (lire seulement le dernier). `docs/A_CORRIGER.md` : défauts connus.

## Vérification
`timeout 180 godot --headless --import --path . < /dev/null` puis `timeout 120 godot --headless --path . -s res://tools/verif.gd < /dev/null` (binaire `Godot_v4.8-stable_linux.x86_64`). La même vérification tourne sur GitHub Actions à chaque push.
Compute shaders : `tools/banc_tube.gd` (barrage + houle, variables PENTE, H0, T, DUREE ; images /tmp/tube_XX.bin) et `tools/capture_tube.gd` (PENTE, T0, T1, VUE = nombre d'appuis sur le bouton de vue ; chercher « SHADER ERROR » dans la sortie, `verif.gd` ne voit pas les shaders) et `tools/capture_vague.gd` (vue de face, trois cas). Installer `mesa-vulkan-drivers` (Vulkan logiciel lavapipe), puis `xvfb-run -a godot --rendering-driver vulkan --path . -s res://tools/test_gpu_cli.gd`.

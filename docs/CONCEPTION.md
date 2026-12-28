# Conception — Surfing

## Intention
Un jeu de surf sur mobile, en pixel art, où chaque vague est le résultat d'une physique crédible : la houle naît au large, se transforme en arrivant sur le fond du spot, déferle d'une façon qui dépend de ce fond, et le surfeur glisse sur cette surface calculée. Pas de vague « animée à la main ».

## Physique retenue (du large au ride)
1. **Houle au large** : hauteur H0 et période T (plus tard issues du vent : vitesse, durée, distance de soufflage). Longueur d'onde au large L0 = g·T²/2π.
2. **Propagation vers la côte** (théorie linéaire, calcul analytique, très peu coûteux) :
   - relation de dispersion ω² = g·k·tanh(k·h) → la vague ralentit et se raccourcit quand la profondeur h diminue ;
   - vitesse de groupe cg = n·c, avec n = ½·(1 + 2kh / sinh 2kh) ;
   - shoaling : H = H0·√(cg0 / cg) (conservation du flux d'énergie, sans réfraction dans la vue en coupe) ;
   - phase cumulée θ(x) = ∫k dx, surface η(x, t) = H(x)/2 · cos(θ(x) − ωt), avec une asymétrie croissante (crête pointue, creux aplati) quand H/h augmente.
3. **Déferlement** : la vague casse quand H/h atteint l'indice de Weggel γ = b(m) − a(m)·H/(gT²), qui vaut ≈ 0,8 sur fond très doux et jusqu'à ≈ 1,3 sur fond raide (pente plafonnée à 0,1, limite de validité). Sur une longueur d'onde, la hauteur retombe ensuite vers 0,78·h (zone de surf saturée) et la vague devient une mousse (ressaut).
   Forme en eau peu profonde : nombre d'Ursell U = H·L²/h³ ; plus il est grand, plus la crête est étroite et le creux plat (houle cnoïdale), approchée par ((1 + cos ψ)/2)^e, moyenne remise à zéro.
4. **Type de déferlement** : nombre d'Iribarren ξ0 = tan α / √(H0/L0), α = pente du fond. Repères de Battjes (1974) : ξ0 < 0,5 glissant, 0,5 à 3,3 plongeant (tube), > 3,3 frontal ou gonflant. Ce n'est qu'un indicateur imparfait : on le garde comme base, avec des seuils réglables dans `data/`.
5. **Le tube** (étape 2) : simulé, pas dessiné. Vraie simulation de fluide 2D (MLS-MPM, particules + grille, sur le GPU) dans une fenêtre autour du point de déferlement, alimentée par la houle de l'étape 1. La lèvre, la poche d'air et le rejaillissement en sortent naturellement.
6. **Zone de surf en 2D** (plus tard) : équations « shallow water » sur une petite grille pour la mousse, le retour de l'eau et le déroulement de la vague le long du spot.
7. **Surfeur** (plus tard) : glisse sur η(x, t) ; gravité, pente, poussée, frottements, carre.

## Direction du jeu (décidée le 2026-12-15, après l'étape 3)
- **La physique décide, l'art dessine.** La simulation de fluide (étape 2) sert de référence : on enregistre une fois le cycle de déferlement (approche, lèvre, tube, mousse) pour chaque type de fond, sous forme de profils clés. Le jeu dessine la vague en pixel art soigné à partir de ces profils ; il ne calcule plus le fluide en direct. La vue rapprochée reste un outil de réglage.
- **Boucle de jeu : choisir un bon spot.** Le fond de chaque spot est généré procéduralement (bancs, récifs, pointes). Le vent fabrique la houle (taille, période, direction) et agit aussi sur place (vent de terre : vague propre et creuse ; vent de mer : vague molle et hachée). À partir du fond et de la houle, on calcule où et comment les vagues cassent, et à quelle vitesse elles déroulent (l'angle de déroulement vient de la réfraction sur le fond).

## Ordre des étapes (révisé le 2026-12-26 : le surfeur passe avant les spots)
4. Vague de face en vraie 3D (terminée).
5. Le surfeur (terminée).
6. Spot procédural (terminée) : fond en 2D, réfraction de la houle, ligne de déferlement et angle de déroulement calculés.
7. Vent (terminée) → houle (hauteur, période, direction) et effet du vent local sur la qualité des vagues.
8. Choix du spot (cahier : `ETAPE8.md`) : vue de la plage et conditions du jour. Demande du joueur (2026-12-26) : conditions tirées au hasard (houle, période, direction, vent), le but étant de trouver le meilleur spot du jour.
9 à 11. Son et séries, figures, image et balade sur la plage (terminées).
12. Vrais spots du Finistère (cahier : `ETAPE12.md`) : fonds relevés par le Shom et l'IGN, carte, marée. Demande du joueur (2026-12-27).
13. Spots du monde (cahier : `ETAPE13.md`) : une vingtaine de spots de difficultés différentes, vrais fonds quand un relevé libre existe, fond reconstitué et signalé sinon ; difficulté tirée de la hauteur et de l'angle de déroulement. La carte de l'étape 12 est prévue pour s'élargir.
14. Progression (cahier : `ETAPE14.md`) : carnet des records et des spots, quatre planches. Ensuite, au choix : application APK, plage vivante.

## Vue du jeu (décidée le 2026-12-15)
- **Vue de face en 3/4** : on regarde la face de la vague depuis le bord, un peu en hauteur ; le surfeur se déplace le long de la face et la lèvre se replie vers le joueur.
- La face est construite à partir de la simulation 2D (étape 2) : chaque tranche le long de la plage rejoue le même déferlement avec un retard fixé par l'angle de déroulement (vague qui « déroule »).
- La vue de côté (coupe) reste un outil de réglage et de vérification de la physique.
- Écartée : vraie 3D vue de derrière (simulation 3D trop lourde pour le téléphone, s'éloigne du pixel art).

## Rendu
- Basse résolution 480×270, filtre nearest, mise à l'échelle sur l'écran du téléphone.
- La physique calcule une valeur par colonne de pixels (480 valeurs par image) ; un shader colore les pixels (eau, profondeur, écume, ciel).
- Graphismes PixelLab ensuite (surfeur, décor, écume).

## Outils
- Godot natif : `Shader` (canvas_item), `ImageTexture` pour passer le profil au shader, `GPUParticles2D` pour l'écume (plus tard), compute shaders seulement si la grille 2D l'exige.
- Pas d'addon pour l'étape 1. Plus tard, à évaluer : Virtual Joystick (contrôles tactiles), Phantom Camera (suivi du surfeur).

## Plus tard
- Formation de la houle par le vent (spectre JONSWAP), séries de vagues (groupes).
- Spots avec fond réel (banc de sable, reef, point break), réfraction.
- Courants le long de la plage, vagues de forme différente d'une tranche à l'autre.
- Surfeur : take-off, trim, virages, tube, chute.

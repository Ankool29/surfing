# À corriger

- Le relief est exagéré ×3 à l'écran (1 px = 0,67 m en largeur, 4,5 px = 1 m en hauteur) : les vagues paraissent un peu plus raides qu'en vrai.
- Pas encore de lèvre dessinée pour le déferlement plongeant (front très redressé seulement) : prévu avec le tube.
- Weggel n'est valable que jusqu'à une pente de 10 % : au-delà, γ est calculé comme pour 10 %.
- Vue rapprochée : de l'écume apparaît un peu tôt sur l'avant des vagues raides avant qu'elles cassent (critère d'écume par tourbillon numérique).
- Vue rapprochée : le tube reste petit (lèvre de quelques dizaines de centimètres) ; plus de finesse demanderait des mailles plus petites, donc plus de calcul.
- Vue rapprochée : les vitesses ×3 et ×10 n'accélèrent pas la simulation (24 sous-pas maximum par image).
- Vue rapprochée : avec beaucoup d'eau (≈ 80 000 particules), la simulation tourne un peu sous le temps réel (×0,8 sur le S25 Ultra).
- Vue de face 3D : une seule vague à la fois ; la houle suivante ne se voit qu'au loin.
- Vue de face 3D : les filets de lumière sur la face sont un peu réguliers sur les grosses houles.
- Surfeur : sans rien toucher après s'être levé, on tient la vague par défaut jusqu'au bout (aide peut-être trop forte ; `aide` dans `data/surfeur.json`).
- Surfeur : en réglant très bas la houle, le tube est plus petit que lui ; il n'y est pas compté.
- Caméra : tout au fond du tube, juste avant la chute, le rideau d'eau peut cacher le surfeur.

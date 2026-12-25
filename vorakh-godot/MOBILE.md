# Version téléphone

Construire : `python3 tools/web/construire.py <godot 4.5.1> <dossier>` (modèles d'export Web installés). Le site complet est dans `<dossier>/site`.

- Toujours en paysage : écran debout ou rotation verrouillée, la scène et les touches tournent ensemble.
- Boutons utiles seulement (`TouchPad.shown`) : Lame, Esquive, Saut et Plus au calme ; Lourd, Garde, Cible et Épée en danger ; Agir près d'une action ; Bas dans un fort ; Fiole si Vaelen est blessé. « Plus » montre tout pendant 6 s.
- Profils allégés : ombres du soleil proches, lampes et petits objets lointains éteints (`MobileGraphicsManager._lighten`). Place de départ, profil Léger : 3571 à 1084 appels, 2,5 à 0,97 million de triangles.
- Le profil baisse seul sous 27 images par seconde.
- Mesures à l'écran : ajouter `#mesures` à l'adresse.

## Jouabilité

- Regard : `TouchPad.LOOK`, un demi-écran fait environ un quart de tour, mouvement lissé. Curseur « Vitesse du regard » dans les réglages.
- Une touche dont le doigt glisse tourne la caméra. Saut, Agir, Cible et les petites touches n'agissent que si le doigt se lève sans avoir glissé ; Lame, Lourd, Garde et Esquive partent à l'appui.
- Manche : dans l'anneau il marche, au-delà il court (l'anneau s'embrase).
- Marche au calme : 1,8 m/s, foulée allongée de 24 %, épaules qui roulent (`StrideWarp._stroll`).
- Touches dessinées par `tools/web/touches.js` dans `textures/touches/`.

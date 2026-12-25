# Vorakh : l'histoire

## En une phrase

**Un monstre a pris Élia, la fille du chevalier Vaelen. Il traverse tout le royaume pour la ramener.**

## Qui est qui

| | |
|---|---|
| **Vaelen** | Le joueur. Chevalier de Vorakh, et père |
| **Élia** | Sa fille. Elle chante pour calmer les autres enfants, et sait que son père viendra |
| **L'Observateur** | Le monstre. Il est sorti de la faille et vit en haut de la Citadelle |
| **Les soldats** | Ils ont peur du monstre, et tiennent les forts à sa place. Libérer un fort, c'est leur rendre le choix |
| **Alaric** | Le meilleur ami de Vaelen. Il a ouvert la porte au monstre pour sauver la ville |
| **Isaure** | Elle cache les familles. Elle a sauvé douze enfants, mais pas Élia |
| **Corvin** | Sa fille Lise a été prise aussi. Il trahit pour la revoir |

## Ce qui se passe

| Chapitre | Ce que Vaelen fait | Ce qu'il apprend |
|---|---|---|
| **1. Retrouver Élia** | Il aide Béatrice et Eldrin | Élia est vivante. Quelqu'un a ouvert la porte au monstre |
| **2. Le traître** | Il juge Alaric, puis suit la trace des enfants dans les mines | Le monstre ne tue pas les enfants : il a besoin d'eux |
| **3. Le secret du monstre** | Il descend dans la crypte, puis cherche une autre route | Leur lumière garde la faille ouverte. Pour les libérer, un gardien doit prendre leur place |
| **4. Une arme contre lui** | Ignis change sa lame, Aria lui ouvre la route | Il est prêt à prendre la place de sa fille |
| **5. La Citadelle** | Il traverse le Grand Pont et affronte le monstre | Il doit choisir |

**Fins**

- **Le Gardien :** il prend la place d'Élia. Elle est libre, il reste.
- **Père et fille :** ils s'enfuient ensemble, mais la faille reste ouverte.
- **Tous ensemble :** avec assez d'alliés, ils ferment la faille à plusieurs, et rentrent à la maison.

## Règles d'écriture

1. Phrases courtes, mots de tous les jours.
2. Chaque personnage dit ce qu'il sait d'Élia, puis ce qu'il faut faire.
3. Chaque quête se termine par une réponse claire et la prochaine étape.
4. L'écran ne montre que la consigne et les paroles. Le reste est dans le carnet.

## Où sont les textes

Tout est dans `tools/voix/histoire.py`. Après un changement : ce script, puis `tools/make_quests.gd`, `tools/voix/faire_voix.py` (voix) et `tools/make_bible.py`. Les missions sont dans `data/missions.json`, les forts dans `data/forts.json`, les moments où l'on parle dans `data/narration.json`.

Voix de synthèse Supertonic 3 (code MIT, modèle OpenRAIL-M), relues par reconnaissance vocale. Pour de vrais comédiens : mêmes noms de fichiers dans `audio/voix/`.

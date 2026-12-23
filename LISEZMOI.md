# Glisse

Glisse range les fenêtres du Mac avec des gestes sur leur barre de titre, à la manière de Swish.

## Installer

1. Double-clique **Installer Glisse.command** dans ce dossier. Une fenêtre du Terminal s'ouvre et montre l'avancement. La compilation prend une à deux minutes.
2. Glisse s'ouvre toute seule et demande l'autorisation Accessibilité. Clique sur « Ouvrir les réglages », active Glisse dans la liste, puis reviens.
3. Une icône en forme de deux rectangles apparaît dans la barre des menus. Elle donne accès aux réglages et au mode d'emploi.

Si Swish est ouverte, quitte-la, sinon les deux apps réagissent au même geste.

Après une mise à jour du code, relance simplement **Installer Glisse.command**. Il faudra de nouveau autoriser Glisse dans Accessibilité.

## Gestes

Place le curseur sur la barre de titre d'une fenêtre, pose deux doigts sur le trackpad et fais-les glisser. Un aperçu montre la zone visée et la fenêtre s'y range quand tu lèves les doigts.

| Geste sur la barre de titre | Effet |
|---|---|
| Vers la gauche ou la droite | Moitié de l'écran |
| Vers le haut | Tout l'écran |
| En diagonale | Quart d'écran |
| Vers le bas | Dans le Dock |
| Deux fois du même côté | Écran voisin (ou largeur 1/3 puis 2/3, selon le réglage) |
| Pincer | Fermer la fenêtre |
| Écarter deux doigts | Plein écran |
| Pincer une icône du Dock | Quitter l'app (elle peut encore proposer d'enregistrer) |

## Trois doigts, n'importe où (option)

Dans les réglages de Glisse ou dans son menu, coche « Trois doigts n'importe où ». Les balayages marchent alors avec trois doigts, le curseur placé n'importe où sur la fenêtre. Les directions sont les mêmes qu'à deux doigts. Si le curseur est sur le bureau, Glisse range la fenêtre active.

macOS utilise trois doigts par défaut pour Mission Control et pour passer d'une app en plein écran à l'autre. Pour éviter que les deux réagissent, ouvre Réglages Système, Trackpad, Plus de gestes, et règle ces gestes sur quatre doigts. Glisse affiche un avertissement tant que ce n'est pas fait.

Cette option lit directement les doigts sur le trackpad par une bibliothèque interne de macOS. Une future mise à jour de macOS pourrait la casser, sans toucher aux gestes à deux doigts.

## La pause

Tapote ou clique à quatre doigts n'importe où sur le trackpad : l'écran se remplit avec neuf petites tâches d'autrefois et un chat à caresser, sans but, sans fin et sans difficulté. Rien n'est à viser : clique n'importe où, ou glisse franchement un doigt dans n'importe quel sens. La première fois, la pause s'ouvre sur la fenêtre embuée ; ensuite, elle rouvre sur la dernière scène où tu étais.

| Tâche | Ce qu'on y fait |
|---|---|
| Essuyer la vitre | Le doigt efface la buée sur une large bande, elle revient en une vingtaine de secondes ; dehors, une ruelle de village sous la pluie |
| Nourrir les carpes | Le doigt fait des ronds dans l'eau ; un clic laisse tomber une pincée de granulés que les carpes viennent gober |
| Éclater le papier bulle | Appuie sur la bulle la plus proche du doigt : un appui tenu la fait éclater, un clic bref ne fait que l'écraser un peu ; chaque clic sur la pompe en regonfle quelques-unes |
| La boîte à formes | Glisse vers un trou ; si la pièce n'y passe pas, elle va dans le carré, qui prend tout |
| Perforer et classer | Un clic perfore la feuille, un glissement la range dans le classeur |
| Poster le courrier | Un clic tamponne la lettre, un glissement la pose dans le casier |
| Faire des photocopies | Un clic lance les copies, qui s'envolent ; un glissement fait passer un souffle d'air |
| Étendre le linge | Un clic accroche une nouvelle pièce sur la corde, un glissement fait passer une bouffée de vent |
| Caresser le chat | Pose un ou plusieurs doigts et caresse la fourrure : dans le sens du poil, elle se lisse ; à rebrousse-poil, elle se dresse. Plus tu le caresses, plus il ronronne, et le ronronnement s'éteint peu à peu quand tu t'arrêtes ; un clic sans bouger le gratouille |
| La route du soir | Fais glisser un doigt vers la gauche ou la droite pour guider ; sans rien faire, tu frôles le bord |

Pendant la pause, le curseur reste au milieu de l'écran, sans jamais toucher un coin ni les notifications. Balaie franchement à deux doigts vers la gauche ou la droite pour changer de tâche, ou appuie sur Tab. Au clavier, la barre d'espace remplace le clic et les flèches remplacent le glissement. Pour revenir au travail, tapote de nouveau à quatre doigts ou appuie sur Échap. La touche M coupe ou remet le son, comme « Son de la pause » dans le menu de Glisse.

## Clavier

Avec Contrôle et Option, pour la fenêtre active : flèches pour les moitiés, U I J K pour les quarts, D F G pour les tiers, E et T pour les deux tiers, Retour pour agrandir, C pour centrer, Effacer pour revenir à la taille d'origine. Contrôle + Option + P ouvre ou ferme la pause. Si Rectangle est ouverte, ces raccourcis lui restent et Glisse les affiche en gris.

## Désinstaller

Quitte Glisse depuis la barre des menus, puis mets Glisse.app à la corbeille depuis le dossier Applications.

## Contenu du dossier

- `Sources` : le code Swift de l'app.
- `Ressources` : la fiche de l'app (Info.plist), l'icône et les scènes de la pause (dossier `Pause`, avec ses images et ses sons dans `medias`).
- `Outils/route3d` : le code source de la route en 3D et le script qui la regroupe avec three.js.
- `construction` et `construction.log` : créés à chaque installation.

---

<sub>Co-créé avec Claude Opus 5.5</sub>

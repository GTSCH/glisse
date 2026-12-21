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
| Vers le bas | Taille d'origine, ou Dock si la fenêtre n'avait pas été rangée |
| Deux fois du même côté | Écran voisin (ou largeur 1/3 puis 2/3, selon le réglage) |
| Pincer | Fermer la fenêtre |
| Écarter deux doigts | Plein écran |
| Pincer une icône du Dock | Quitter l'app (elle peut encore proposer d'enregistrer) |

## Trois doigts, n'importe où (option)

Dans les réglages de Glisse ou dans son menu, coche « Trois doigts n'importe où ». Les balayages marchent alors avec trois doigts, le curseur placé n'importe où sur la fenêtre. Les directions sont les mêmes qu'à deux doigts. Si le curseur est sur le bureau, Glisse range la fenêtre active.

macOS utilise trois doigts par défaut pour Mission Control et pour passer d'une app en plein écran à l'autre. Pour éviter que les deux réagissent, ouvre Réglages Système, Trackpad, Plus de gestes, et règle ces gestes sur quatre doigts. Glisse affiche un avertissement tant que ce n'est pas fait.

Cette option lit directement les doigts sur le trackpad par une bibliothèque interne de macOS. Une future mise à jour de macOS pourrait la casser, sans toucher aux gestes à deux doigts.

## Clavier

Avec Contrôle et Option, pour la fenêtre active : flèches pour les moitiés, U I J K pour les quarts, D F G pour les tiers, E et T pour les deux tiers, Retour pour agrandir, C pour centrer, Effacer pour revenir à la taille d'origine. Si Rectangle est ouverte, ces raccourcis lui restent et Glisse les affiche en gris.

## Désinstaller

Quitte Glisse depuis la barre des menus, puis mets Glisse.app à la corbeille depuis le dossier Applications.

## Contenu du dossier

- `Sources` : le code Swift de l'app.
- `Ressources` : la fiche de l'app (Info.plist) et l'icône.
- `construction` et `construction.log` : créés à chaque installation.

---

<sub>Co-créé avec Claude Opus 5.5</sub>

# Glisse

Petite app Mac qui range les fenêtres par gestes sur le trackpad. Il suffit de poser deux doigts sur la barre de titre d’une fenêtre et de les faire glisser pour qu’elle prenne la moitié de l’écran, un quart ou toute la surface. Un aperçu montre la zone visée avant que l’on lève les doigts.

Je l’ai construite avec Claude en décembre 2026, en m’inspirant de [Swish](https://highlyopinionated.co/swish/), une app payante qui fait cela très bien. Glisse n’a aucun lien avec Swish et ne reprend pas son code. C’est un prototype pour mon usage, fourni tel quel, sans support et sans garantie.

- **Présentation :** https://guillaumetschupp.com/outils/glisse

## Ce que fait Glisse

| Geste | Effet |
|---|---|
| Deux doigts vers la gauche ou la droite, sur la barre de titre | Moitié gauche ou droite de l’écran |
| Deux doigts vers le haut | Toute la surface de l’écran (la fenêtre reste une fenêtre) |
| Deux doigts en diagonale | Le quart d’écran correspondant |
| Deux doigts vers le bas | Taille d’origine, ou fenêtre placée dans le Dock si elle n’avait pas été rangée |
| Deux fois du même côté | Écran voisin, ou largeur 1/2, 1/3 puis 2/3 selon le réglage |
| Pincer sur la barre de titre | Fermer la fenêtre |
| Écarter deux doigts sur la barre de titre | Plein écran |
| Pincer sur une icône du Dock | Quitter l’app (elle peut encore proposer d’enregistrer) |
| Trois doigts n’importe où sur la fenêtre (option) | Les mêmes balayages qu’à deux doigts |

Glisse ajoute aussi des raccourcis clavier avec Contrôle et Option : flèches pour les moitiés, U I J K pour les quarts, D F G pour les tiers, E et T pour les deux tiers, Retour pour agrandir, C pour centrer et Effacer pour revenir à la taille d’origine. Les réglages et le mode d’emploi s’ouvrent depuis l’icône de Glisse dans la barre des menus.

## Installer

Il faut macOS 13 ou plus récent et les outils de développement d’Apple (Command Line Tools). S’ils manquent, macOS propose de les installer au premier essai.

1. Téléchargez le dépôt (bouton **Code**, puis **Download ZIP**) et décompressez-le.
2. Double-cliquez sur **Installer Glisse.command**. Comme le fichier vient d’internet, macOS le bloque la première fois. Ouvrez alors Réglages Système, Confidentialité et sécurité, et cliquez sur « Ouvrir quand même » en bas de la page.
3. Le Terminal compile Glisse en une à deux minutes, l’installe dans Applications et l’ouvre.
4. Autorisez Glisse dans Réglages Système, Confidentialité et sécurité, Accessibilité. Sans cette autorisation, une app ne peut pas déplacer les fenêtres des autres.

Le déroulé de la construction est noté dans `construction.log`. Pour une nouvelle version du code, relancez simplement `Installer Glisse.command`. Il faudra de nouveau autoriser Glisse dans Accessibilité.

### Trois doigts

macOS utilise par défaut trois doigts pour Mission Control et pour passer d’une app en plein écran à l’autre. Avant d’activer l’option, réglez ces gestes sur quatre doigts dans Réglages Système, Trackpad, Plus de gestes. Glisse affiche un avertissement tant que ce n’est pas fait.

## Comment c’est fait

Glisse est écrite en Swift, avec AppKit et SwiftUI, sans dépendance. Le dossier `Sources` contient tout le code :

- `GestureEngine.swift` intercepte les défilements à deux doigts et les pincements, et décide s’ils commencent sur une barre de titre ;
- `ThreeFingerSwipes.swift` et `Multitouch.swift` lisent les doigts posés sur le trackpad pour l’option à trois doigts ;
- `WindowActions.swift` et `Geometry.swift` calculent les zones et déplacent les fenêtres par l’API d’accessibilité de macOS (`Accessibility.swift`) ;
- `Overlay.swift` dessine l’aperçu, `Hotkeys.swift` gère les raccourcis, `SettingsView.swift` la fenêtre de réglages.

## Limites

- L’option à trois doigts passe par MultitouchSupport, une bibliothèque interne de macOS, comme le font BetterTouchTool ou MiddleClick. Une mise à jour de macOS pourrait la casser, sans toucher aux gestes à deux doigts.
- L’app est signée localement, sans certificat d’Apple. C’est pour cela qu’elle se construit sur votre Mac plutôt que de se télécharger toute faite.
- Je ne l’ai essayée que sur un MacBook Air M3 sous macOS 26, avec le trackpad intégré.

## In English

Glisse is a small Mac app that snaps windows with trackpad gestures, inspired by Swish. Swipe with two fingers on a window’s title bar to send it to a half, a quarter or the full screen, pinch to close it, pinch a Dock icon to quit the app, or turn on three-finger swipes anywhere on the window. To install it, download the repository, double-click `Installer Glisse.command` (allow it once in System Settings, Privacy & Security), then grant Glisse Accessibility access. It needs macOS 13 or later and Apple’s Command Line Tools. The interface is in French. This is a personal prototype, provided as is, without support or warranty.

## Licence

Le code est publié sous licence MIT (voir `LICENSE`).

<sub>Guillaume Tschupp · Co-créé avec Claude Opus 5.5</sub>

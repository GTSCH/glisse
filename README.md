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
| Deux doigts vers le bas | Fenêtre placée dans le Dock |
| Deux fois du même côté | Écran voisin, ou largeur 1/2, 1/3 puis 2/3 selon le réglage |
| Pincer sur la barre de titre | Fermer la fenêtre |
| Écarter deux doigts sur la barre de titre | Plein écran |
| Pincer sur une icône du Dock | Quitter l’app (elle peut encore proposer d’enregistrer) |
| Trois doigts n’importe où sur la fenêtre (option) | Les mêmes balayages qu’à deux doigts |
| Tapoter ou cliquer à quatre doigts n’importe où | Ouvrir ou fermer la pause |

Glisse ajoute aussi des raccourcis clavier avec Contrôle et Option : flèches pour les moitiés, U I J K pour les quarts, D F G pour les tiers, E et T pour les deux tiers, Retour pour agrandir, C pour centrer, Effacer pour revenir à la taille d’origine et P pour la pause. Les réglages et le mode d’emploi s’ouvrent depuis l’icône de Glisse dans la barre des menus.

### La pause

Après une longue séance de travail avec l’IA, j’avais besoin d’un moment où le cerveau ne fait rien. Je repensais aux petites tâches répétitives d’autrefois, celles qu’on faisait sans réfléchir et qui reposaient : perforer des feuilles, faire des photocopies, étendre le linge. Elles ont presque toutes disparu, et il ne reste souvent que le travail difficile. Un tapotement à quatre doigts, n’importe où, ouvre neuf de ces tâches, et un chat à caresser. Aucune n’a de but, de fin ou de difficulté, et il n’y a rien à viser : un clic n’importe où, ou un glissement franc d’un doigt dans n’importe quel sens, suffit.

- **essuyer la vitre**, qui s’ouvre la première fois : la fenêtre d’une vieille maison de village, un soir de pluie d’automne, avec une bougie sur le rebord. Dehors, on voit le jardin, la ruelle mouillée sous le réverbère, les chalets éclairés et les vignes dans la brume. Le doigt efface la buée sur une large bande, et elle revient en une vingtaine de secondes ;
- **nourrir les carpes** : des carpes koï, des nénuphars et quelques feuilles d’érable sur l’eau. Le doigt fait des ronds dans l’eau, et un clic laisse tomber une pincée de granulés que les carpes viennent gober ;
- **éclater le papier bulle** : une feuille posée sur une nappe de lin et reliée par un tuyau à une vieille pompe. On appuie sur la bulle la plus proche du doigt : elle s’écrase, résiste, puis éclate. Un clic bref ne fait que l’écraser un peu, il en faut trois ou quatre, ou un appui tenu. Chaque coup de pompe regonfle quelques bulles ;
- **ranger la boîte à formes** : un jouet en bois peint avec un rond, un carré et un triangle. Un glissement lance la pièce vers le trou visé ; si elle n’y passe pas, elle va dans le carré, qui prend tout. Quand la boîte est pleine, elle se vide ;
- **perforer et classer** : un clic abaisse le levier de la perforatrice, un glissement range la feuille sur les anneaux du classeur, et la perforatrice la perce au passage si on ne l’a pas fait. Un classeur plein se referme, et un autre arrive ;
- **poster le courrier** : un clic tamponne la lettre, un glissement la pose dans le casier. Quand il est plein, le paquet est ficelé et emporté ;
- **faire des photocopies** : un clic appuie sur le bouton vert de la vieille photocopieuse, et les copies jaillissent, s’envolent, tournoient et retombent sur le carrelage. Un glissement fait passer un souffle d’air qui les relève et les emporte ;
- **étendre le linge** : un jardin de chalet face aux montagnes, une corde et des draps, des torchons et des serviettes qui ondulent dans la brise. Un clic accroche une nouvelle pièce avec ses pinces ; quand la corde est pleine, la plus ancienne est décrochée. Un glissement fait passer une bouffée de vent ;
- **caresser le chat** : la fourrure d’un chat couché remplit l’écran. Les doigts posés sur le trackpad, ou la souris, passent dans le pelage : dans le sens du poil, il se lisse et prend la lumière ; à rebrousse-poil, il se dresse, puis reprend peu à peu sa place. Plus on le caresse, plus le chat ronronne, et il respire au rythme de son ronronnement ; quand on s’arrête, le ronronnement s’éteint peu à peu. Un clic sans bouger le gratouille. La robe change d’une pause à l’autre : tigré, roux, gris, noir ou écaille ;
- **la route du soir** : une route vide au crépuscule, en 3D, entre des prés, des forêts de sapins et de mélèzes et de petits villages éclairés. Un doigt glissé vers la gauche ou la droite guide. Sans rien faire, on finit par frôler le bord, sans autre conséquence.

Pendant la pause, le curseur reste immobile au milieu de l’écran : il ne peut atteindre ni un coin actif, ni les notifications, ni le Dock, et il retrouve sa place à la fermeture. Un balayage franc à deux doigts vers la gauche ou la droite passe d’une tâche à l’autre, et la pause rouvre sur la dernière où l’on était. Au clavier, la barre d’espace remplace le clic, les flèches remplacent le glissement et Tab change de tâche. Pour reprendre le travail, il suffit de tapoter de nouveau à quatre doigts ou d’appuyer sur Échap. Les sons peuvent être coupés dans le menu de Glisse. Les images et les sons sont intégrés à l’app : rien n’est chargé depuis internet.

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
- `Overlay.swift` dessine l’aperçu, `Hotkeys.swift` gère les raccourcis, `SettingsView.swift` la fenêtre de réglages ;
- `Pause.swift` ouvre la pause et transmet les doigts aux scènes, dessinées dans `Ressources/Pause/pause.html` (canvas, WebGL et Web Audio). La route utilise [three.js](https://threejs.org), regroupé dans `Ressources/Pause/route3d.js` ; le code source de la route et le script qui le regroupe sont dans `Outils/route3d`.
- Les images et le son de la pause sont dans `Ressources/Pause/medias`, avec leur provenance dans `SOURCES.md`. Le script `fabriquer-medias.py` les rassemble dans `medias.js`.

## Limites

- L’option à trois doigts et le tapotement à quatre doigts passent par MultitouchSupport, une bibliothèque interne de macOS, comme le font BetterTouchTool ou MiddleClick. Une mise à jour de macOS pourrait les casser, sans toucher aux gestes à deux doigts. La pause reste alors accessible par le menu de Glisse et par Contrôle + Option + P.
- Pour régler la détection du tapotement, Glisse note dans `diagnostic-gestes.log`, à la racine du dossier du code, chaque geste à trois doigts ou plus : le nombre de doigts, la durée, le déplacement et ce que Glisse en a fait. Ce fichier reste sur le Mac et n’est pas publié.
- L’app est signée localement, sans certificat d’Apple. C’est pour cela qu’elle se construit sur votre Mac plutôt que de se télécharger toute faite.
- Je ne l’ai essayée que sur un MacBook Air M3 sous macOS 26, avec le trackpad intégré.

## In English

Glisse is a small Mac app that snaps windows with trackpad gestures, inspired by Swish. Swipe with two fingers on a window’s title bar to send it to a half, a quarter or the full screen, pinch to close it, pinch a Dock icon to quit the app, or turn on three-finger swipes anywhere on the window. A four-finger tap anywhere opens a full-screen break with four aimless scenes (a fogged window in the rain, a koi pond, endless bubble wrap and a slow empty road at dusk) that you touch through the trackpad. To install it, download the repository, double-click `Installer Glisse.command` (allow it once in System Settings, Privacy & Security), then grant Glisse Accessibility access. It needs macOS 13 or later and Apple’s Command Line Tools. The interface is in French. This is a personal prototype, provided as is, without support or warranty.

## Licence

Le code est publié sous licence MIT (voir `LICENSE`).

<sub>Guillaume Tschupp · Co-créé avec Claude Opus 5.5</sub>

// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Fenêtre de réglages, avec le mode d'emploi des gestes.

import AppKit
import Combine
import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @AppStorage(Prefs.Key.swipes) private var swipes = true
    @AppStorage(Prefs.Key.pinch) private var pinch = true
    @AppStorage(Prefs.Key.preview) private var preview = true
    @AppStorage(Prefs.Key.invert) private var invert = false
    @AppStorage(Prefs.Key.titleBarHeight) private var titleBarHeight = 52.0
    @AppStorage(Prefs.Key.gap) private var gap = 0.0
    @AppStorage(Prefs.Key.repeatBehavior) private var repeatBehavior = RepeatBehavior.neighborDisplay.rawValue
    @AppStorage(Prefs.Key.shortcuts) private var shortcuts = true
    @AppStorage(Prefs.Key.threeFingers) private var threeFingers = false
    @AppStorage(Prefs.Key.dockPinch) private var dockPinch = true
    @AppStorage(Prefs.Key.pause) private var pause = true
    @AppStorage(Prefs.Key.pauseSound) private var pauseSound = true
    @State private var gestureConflict = SystemGestures.threeFingerConflict
    private let refresh = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    @ObservedObject private var state = AppState.shared
    @State private var launchAtLogin = SettingsView.loginItemActive()
    @State private var loginMessage: String?

    var body: some View {
        Form {
            if !state.trusted {
                Section {
                    Text("Glisse a besoin de l'autorisation Accessibilité pour lire les gestes du trackpad et déplacer les fenêtres des autres apps.")
                    Text("Ouvre les réglages, active Glisse dans la liste, puis reviens ici. Si Glisse y figure déjà, retire-la avec le bouton moins et ajoute-la de nouveau.")
                        .foregroundStyle(.secondary)
                    Button("Ouvrir les réglages d'accessibilité") {
                        Permissions.prompt()
                        Permissions.openAccessibilitySettings()
                    }
                } header: {
                    Text("Une étape avant de commencer")
                }
            } else if !state.engineRunning {
                Section {
                    Text("Glisse ne reçoit pas les gestes du trackpad. Quitte Glisse depuis la barre des menus et relance-la.")
                }
            }

            if SettingsView.otherManagerRunning {
                Section {
                    Text("Swish est ouverte en même temps que Glisse. Quitte-la pour que les deux apps ne réagissent pas au même geste.")
                }
            }

            Section {
                Text("Place le curseur sur la barre de titre d'une fenêtre, pose deux doigts sur le trackpad et fais-les glisser. Un aperçu montre où la fenêtre va se placer, et elle s'y range quand tu lèves les doigts.")
                    .fixedSize(horizontal: false, vertical: true)
                Group {
                    row("Vers la gauche ou la droite", "Moitié de l'écran")
                    row("Vers le haut", "Tout l'écran")
                    row("En diagonale", "Quart d'écran")
                    row("Vers le bas", "Dans le Dock")
                    row("Deux fois du même côté",
                        repeatBehavior == RepeatBehavior.cycleWidth.rawValue ? "Largeur suivante" : "Écran voisin")
                }
                Group {
                    row("Pincer", "Fermer la fenêtre")
                    row("Écarter deux doigts", "Plein écran")
                    row("Pincer une icône du Dock", dockPinch ? "Quitter l'app" : "Option désactivée")
                    row("Trois doigts, n'importe où", threeFingers ? "Mêmes balayages" : "Option désactivée")
                    row("Tapoter ou cliquer à quatre doigts, n'importe où", pause ? "Pause" : "Option désactivée")
                }
            } header: {
                Text("Mode d'emploi")
            }

            Section {
                Toggle("Balayer à trois doigts n'importe où sur la fenêtre", isOn: $threeFingers)
                    .onChange(of: threeFingers) { on in
                        if on { ThreeFingerSwipes.startListening() }
                        gestureConflict = SystemGestures.threeFingerConflict
                    }
                Text("Le curseur peut être n'importe où sur la fenêtre, pas besoin de viser la barre de titre. Les directions sont les mêmes qu'à deux doigts, sauf le pincement. Si le curseur est sur le bureau, Glisse range la fenêtre active.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if threeFingers && gestureConflict {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("macOS utilise encore trois doigts pour ses propres gestes, et les deux réagiraient en même temps.")
                            .fontWeight(.semibold)
                        Text("Ouvre les réglages du trackpad, onglet Plus de gestes. Règle « Balayer entre les apps en plein écran » et « Mission Control » sur quatre doigts, et vérifie que « Balayer entre les pages » n'utilise pas trois doigts.")
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Si tu utilises le glisser à trois doigts, désactive-le dans Accessibilité, Contrôle du pointeur, Options du trackpad.")
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Button("Ouvrir les réglages du trackpad") {
                            SystemGestures.openTrackpadSettings()
                        }
                    }
                    .font(.footnote)
                }
                if threeFingers && state.trackpads == 0 {
                    Text("Glisse ne trouve aucun trackpad. Si tu viens de brancher un Magic Trackpad, décoche puis recoche cette option.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Trois doigts")
            }

            Section {
                Toggle("Tapoter à quatre doigts n'importe où pour faire une pause", isOn: $pause)
                Toggle("Son pendant la pause", isOn: $pauseSound)
                    .onChange(of: pauseSound) { _ in
                        Pause.shared.applySound()
                    }
                Text("La pause remplit l'écran avec neuf petites tâches d'autrefois et un chat à caresser, sans but, sans fin et sans difficulté, et rouvre sur la dernière scène où tu étais. Rien n'est à viser : clique n'importe où, ou glisse franchement un doigt dans n'importe quel sens. Sur la vitre, l'étang et la fourrure du chat, le doigt posé sur le trackpad touche l'endroit correspondant de l'écran. Dans le papier bulle, appuie sur une bulle jusqu'à ce qu'elle éclate, et clique sur la pompe pour en regonfler quelques-unes. Balaie franchement à deux doigts pour changer de tâche. Pour revenir au travail, tapote de nouveau à quatre doigts ou appuie sur Échap.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Ouvrir la pause") {
                    Pause.shared.open()
                }
            } header: {
                Text("Pause")
            }

            Section {
                Toggle("Balayer à deux doigts sur la barre de titre", isOn: $swipes)
                Toggle("Pincer sur la barre de titre pour fermer ou passer en plein écran", isOn: $pinch)
                Toggle("Pincer une icône du Dock pour quitter l'app", isOn: $dockPinch)
                Toggle("Montrer l'aperçu de la zone pendant le geste", isOn: $preview)
                Toggle("Inverser le sens des balayages", isOn: $invert)
                Picker("Balayer deux fois du même côté", selection: $repeatBehavior) {
                    Text("envoie la fenêtre sur l'écran voisin").tag(RepeatBehavior.neighborDisplay.rawValue)
                    Text("passe de 1/2 à 1/3 puis 2/3 de largeur").tag(RepeatBehavior.cycleWidth.rawValue)
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Hauteur de la zone de titre")
                        Spacer()
                        Text("\(Int(titleBarHeight)) points").foregroundStyle(.secondary)
                    }
                    Slider(value: $titleBarHeight, in: 28...80, step: 2)
                    Text("Un geste qui commence dans cette bande, en haut de la fenêtre, sert à la ranger. Les zones qui défilent, comme une page web ou une liste, restent à l'app.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text("Gestes")
            }

            Section {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Espace entre les fenêtres")
                        Spacer()
                        Text("\(Int(gap)) points").foregroundStyle(.secondary)
                    }
                    Slider(value: $gap, in: 0...24, step: 2)
                }
            } header: {
                Text("Disposition")
            }

            Section {
                Toggle("Raccourcis avec Contrôle et Option", isOn: $shortcuts)
                    .onChange(of: shortcuts) { _ in
                        HotkeyManager.shared.register()
                    }
                if shortcuts {
                    ForEach(Array(HotkeyManager.shortcuts.enumerated()), id: \.offset) { item in
                        let s = item.element
                        let label = HotkeyManager.modifiersLabel + s.keyLabel
                        HStack {
                            Text(label)
                                .font(.system(.body, design: .monospaced))
                                .foregroundStyle(state.unavailableShortcuts.contains(label)
                                                 ? HierarchicalShapeStyle.tertiary
                                                 : HierarchicalShapeStyle.primary)
                            Spacer()
                            Text(s.description).foregroundStyle(.secondary)
                        }
                    }
                    HStack {
                        Text(HotkeyManager.pauseLabel)
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(state.unavailableShortcuts.contains(HotkeyManager.pauseLabel)
                                             ? HierarchicalShapeStyle.tertiary
                                             : HierarchicalShapeStyle.primary)
                        Spacer()
                        Text("Ouvrir ou fermer la pause").foregroundStyle(.secondary)
                    }
                    if !state.unavailableShortcuts.isEmpty {
                        Text("Les raccourcis grisés sont déjà pris par une autre app, Rectangle par exemple, et ne marchent pas ici.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Clavier")
            }

            Section {
                Toggle("Ouvrir Glisse à l'ouverture de session", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { value in
                        setLoginItem(value)
                    }
                if let message = loginMessage {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }
            } header: {
                Text("Démarrage")
            }

            Section {
                Text("Co-créé avec Claude Opus 5.5")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 560, height: 720)
        .onReceive(refresh) { _ in
            let now = SystemGestures.threeFingerConflict
            if now != gestureConflict { gestureConflict = now }
        }
    }

    private func row(_ gesture: String, _ result: String) -> some View {
        HStack {
            Text(gesture)
            Spacer()
            Text(result).foregroundStyle(.secondary)
        }
    }

    private static var otherManagerRunning: Bool {
        NSWorkspace.shared.runningApplications.contains { $0.localizedName == "Swish" }
    }

    private static func loginItemActive() -> Bool {
        let s = SMAppService.mainApp.status
        return s == .enabled || s == .requiresApproval
    }

    private func setLoginItem(_ on: Bool) {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            loginMessage = nil
        } catch {
            loginMessage = "macOS a refusé ce changement. Tu peux ajouter Glisse à la main dans Réglages Système, Général, Ouverture."
        }
        if SMAppService.mainApp.status == .requiresApproval {
            loginMessage = "Valide Glisse dans Réglages Système, Général, Ouverture."
        }
        let active = SettingsView.loginItemActive()
        if active != launchAtLogin {
            launchAtLogin = active
        }
    }
}

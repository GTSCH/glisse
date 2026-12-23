// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Raccourcis clavier globaux (Contrôle + Option + touche), pour la fenêtre active,
// et Contrôle + Option + P pour la pause.

import AppKit
import Carbon

struct Shortcut {
    let keyCode: Int
    let keyLabel: String
    let description: String
    let command: WindowCommand
}

final class HotkeyManager {
    static let shared = HotkeyManager()

    static let modifiersLabel = "⌃⌥"
    static let pauseLabel = "⌃⌥P"
    private static let pauseID: UInt32 = 100

    static let shortcuts: [Shortcut] = [
        Shortcut(keyCode: kVK_LeftArrow, keyLabel: "←", description: "Moitié gauche", command: .snap(.left)),
        Shortcut(keyCode: kVK_RightArrow, keyLabel: "→", description: "Moitié droite", command: .snap(.right)),
        Shortcut(keyCode: kVK_UpArrow, keyLabel: "↑", description: "Moitié haute", command: .snap(.topHalf)),
        Shortcut(keyCode: kVK_DownArrow, keyLabel: "↓", description: "Moitié basse", command: .snap(.bottomHalf)),
        Shortcut(keyCode: kVK_ANSI_U, keyLabel: "U", description: "Quart en haut à gauche", command: .snap(.topLeft)),
        Shortcut(keyCode: kVK_ANSI_I, keyLabel: "I", description: "Quart en haut à droite", command: .snap(.topRight)),
        Shortcut(keyCode: kVK_ANSI_J, keyLabel: "J", description: "Quart en bas à gauche", command: .snap(.bottomLeft)),
        Shortcut(keyCode: kVK_ANSI_K, keyLabel: "K", description: "Quart en bas à droite", command: .snap(.bottomRight)),
        Shortcut(keyCode: kVK_ANSI_D, keyLabel: "D", description: "Premier tiers", command: .snap(.leftThird)),
        Shortcut(keyCode: kVK_ANSI_F, keyLabel: "F", description: "Tiers du milieu", command: .snap(.centerThird)),
        Shortcut(keyCode: kVK_ANSI_G, keyLabel: "G", description: "Dernier tiers", command: .snap(.rightThird)),
        Shortcut(keyCode: kVK_ANSI_E, keyLabel: "E", description: "Deux tiers à gauche", command: .snap(.leftTwoThirds)),
        Shortcut(keyCode: kVK_ANSI_T, keyLabel: "T", description: "Deux tiers à droite", command: .snap(.rightTwoThirds)),
        Shortcut(keyCode: kVK_Return, keyLabel: "↩", description: "Agrandir", command: .snap(.maximize)),
        Shortcut(keyCode: kVK_ANSI_C, keyLabel: "C", description: "Centrer", command: .snap(.center)),
        Shortcut(keyCode: kVK_Delete, keyLabel: "⌫", description: "Taille d'origine", command: .restore),
    ]

    private var refs: [EventHotKeyRef] = []
    private var handlerInstalled = false
    /// Raccourcis qu'une autre app utilise déjà (Rectangle, par exemple).
    private(set) var unavailable: [String] = []

    func register() {
        unregister()
        guard Prefs.shortcutsEnabled else {
            AppState.shared.unavailableShortcuts = []
            return
        }
        installHandler()

        let modifiers = UInt32(controlKey | optionKey)
        var missing: [String] = []
        for (index, s) in HotkeyManager.shortcuts.enumerated() {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: OSType(0x474C_5353), id: UInt32(index + 1)) // « GLSS »
            let status = RegisterEventHotKey(UInt32(s.keyCode), modifiers, id,
                                             GetApplicationEventTarget(), 0, &ref)
            if status == 0, let ref = ref {
                refs.append(ref)
            } else {
                missing.append(HotkeyManager.modifiersLabel + s.keyLabel)
            }
        }
        var pauseRef: EventHotKeyRef?
        let pauseHotKey = EventHotKeyID(signature: OSType(0x474C_5353), id: HotkeyManager.pauseID)
        if RegisterEventHotKey(UInt32(kVK_ANSI_P), modifiers, pauseHotKey,
                               GetApplicationEventTarget(), 0, &pauseRef) == 0, let pauseRef = pauseRef {
            refs.append(pauseRef)
        } else {
            missing.append(HotkeyManager.pauseLabel)
        }
        unavailable = missing
        AppState.shared.unavailableShortcuts = missing
    }

    func unregister() {
        for ref in refs { UnregisterEventHotKey(ref) }
        refs.removeAll()
    }

    fileprivate func fire(id: UInt32) {
        if id == HotkeyManager.pauseID {
            Pause.shared.toggle()
            return
        }
        let index = Int(id) - 1
        guard index >= 0, index < HotkeyManager.shortcuts.count else { return }
        WindowActions.shared.perform(HotkeyManager.shortcuts[index].command)
    }

    private func installHandler() {
        guard !handlerInstalled else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(GetApplicationEventTarget(), glisseHotKeyHandler, 1, &spec, nil, nil)
        handlerInstalled = (status == 0)
    }
}

private func glisseHotKeyHandler(_ next: EventHandlerCallRef?,
                                 _ event: EventRef?,
                                 _ userData: UnsafeMutableRawPointer?) -> OSStatus {
    guard let event = event else { return OSStatus(eventNotHandledErr) }
    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(event,
                                   EventParamName(kEventParamDirectObject),
                                   EventParamType(typeEventHotKeyID),
                                   nil,
                                   MemoryLayout<EventHotKeyID>.size,
                                   nil,
                                   &hotKeyID)
    guard status == 0 else { return status }
    HotkeyManager.shared.fire(id: hotKeyID.id)
    return 0
}

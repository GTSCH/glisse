// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Démarrage, icône dans la barre des menus, autorisation d'accessibilité.

import AppKit
import SwiftUI

final class AppState: ObservableObject {
    static let shared = AppState()
    @Published var trusted: Bool = AXIsProcessTrusted()
    @Published var engineRunning = false
    @Published var unavailableShortcuts: [String] = []
    @Published var trackpads = 0
}

enum Permissions {
    static func prompt() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    static func openAccessibilitySettings() {
        let address = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        if let url = URL(string: address) {
            NSWorkspace.shared.open(url)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private var permissionTimer: Timer?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Prefs.registerDefaults()
        setupStatusItem()
        HotkeyManager.shared.register()
        ThreeFingerSwipes.startListening()

        // Après une mise en veille, les trackpads doivent être rebranchés.
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(didWake),
                                                          name: NSWorkspace.didWakeNotification,
                                                          object: nil)

        if AXIsProcessTrusted() {
            startEngine()
        } else {
            Permissions.prompt()
            startPermissionPolling()
        }

        let firstLaunch = !UserDefaults.standard.bool(forKey: Prefs.Key.launchedBefore)
        if firstLaunch || !AXIsProcessTrusted() {
            UserDefaults.standard.set(true, forKey: Prefs.Key.launchedBefore)
            showSettings()
        }
    }

    /// Double-cliquer sur l'app déjà ouverte affiche les réglages.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    private func startEngine() {
        AppState.shared.trusted = true
        AppState.shared.engineRunning = GestureEngine.shared.start()
    }

    private func startPermissionPolling() {
        permissionTimer?.invalidate()
        permissionTimer = Timer.scheduledTimer(timeInterval: 1.0, target: self,
                                               selector: #selector(checkPermission),
                                               userInfo: nil, repeats: true)
    }

    @objc private func didWake() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            ThreeFingerSwipes.startListening()
        }
    }

    @objc private func checkPermission() {
        guard AXIsProcessTrusted() else { return }
        permissionTimer?.invalidate()
        permissionTimer = nil
        startEngine()
    }

    // MARK: Barre des menus

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            let image = NSImage(systemSymbolName: "rectangle.split.2x1", accessibilityDescription: "Glisse")
            image?.isTemplate = true
            button.image = image
        }
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let trusted = AXIsProcessTrusted()

        let statusTitle: String
        if !trusted {
            statusTitle = "Glisse attend l'autorisation d'accessibilité"
        } else if GestureEngine.shared.isRunning {
            statusTitle = "Glisse est actif"
        } else {
            statusTitle = "Glisse ne reçoit pas les gestes du trackpad"
        }
        let status = NSMenuItem(title: statusTitle, action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)

        if !trusted {
            menu.addItem(makeItem("Autoriser Glisse dans Accessibilité…", #selector(openAccessibility)))
        }
        menu.addItem(.separator())

        let gestures = makeItem("Gestes activés", #selector(toggleGestures))
        gestures.state = (Prefs.swipesEnabled || Prefs.pinchEnabled) ? .on : .off
        menu.addItem(gestures)

        let three = makeItem("Trois doigts n'importe où", #selector(toggleThreeFingers))
        three.state = Prefs.threeFingerEnabled ? .on : .off
        menu.addItem(three)
        menu.addItem(.separator())
        menu.addItem(makeItem("Faire une pause", #selector(openPause)))
        let sound = makeItem("Son de la pause", #selector(togglePauseSound))
        sound.state = Prefs.pauseSound ? .on : .off
        menu.addItem(sound)
        menu.addItem(.separator())
        menu.addItem(makeItem("Réglages et mode d'emploi…", #selector(openSettings), key: ","))
        menu.addItem(.separator())
        menu.addItem(makeItem("Quitter Glisse", #selector(quit), key: "q"))
    }

    private func makeItem(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func toggleGestures() {
        let on = !(Prefs.swipesEnabled || Prefs.pinchEnabled)
        Prefs.swipesEnabled = on
        Prefs.pinchEnabled = on
    }

    @objc private func toggleThreeFingers() {
        Prefs.threeFingerEnabled.toggle()
        if Prefs.threeFingerEnabled {
            ThreeFingerSwipes.startListening()
            if SystemGestures.threeFingerConflict { showSettings() }
        }
    }

    @objc private func openPause() {
        // Laisser le menu se refermer avant d'ouvrir la pause.
        DispatchQueue.main.async { Pause.shared.open() }
    }

    @objc private func togglePauseSound() {
        Prefs.pauseSound.toggle()
        Pause.shared.applySound()
    }

    @objc private func openAccessibility() {
        Permissions.prompt()
        Permissions.openAccessibilitySettings()
    }

    @objc private func openSettings() {
        showSettings()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    // MARK: Fenêtre de réglages

    func showSettings() {
        if settingsWindow == nil {
            let controller = NSHostingController(rootView: SettingsView())
            let window = NSWindow(contentViewController: controller)
            window.title = "Glisse"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}

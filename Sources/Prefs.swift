// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Réglages de l'app, stockés dans UserDefaults.

import Foundation

enum RepeatBehavior: String {
    /// Balayer une seconde fois du même côté envoie la fenêtre sur l'écran voisin.
    case neighborDisplay = "ecran"
    /// Balayer une seconde fois du même côté fait passer la largeur de 1/2 à 1/3 puis 2/3.
    case cycleWidth = "largeur"
}

enum Prefs {
    enum Key {
        static let swipes = "balayages"
        static let pinch = "pincement"
        static let preview = "apercu"
        static let invert = "inverserSens"
        static let titleBarHeight = "hauteurBarreTitre"
        static let gap = "espacement"
        static let repeatBehavior = "balayageRepete"
        static let shortcuts = "raccourcis"
        static let threeFingers = "troisDoigts"
        static let dockPinch = "pincementDock"
        static let launchedBefore = "dejaLance"
    }

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            Key.swipes: true,
            Key.pinch: true,
            Key.preview: true,
            Key.invert: false,
            Key.titleBarHeight: 52.0,
            Key.gap: 0.0,
            Key.repeatBehavior: RepeatBehavior.neighborDisplay.rawValue,
            Key.shortcuts: true,
            Key.threeFingers: false,
            Key.dockPinch: true,
            Key.launchedBefore: false,
        ])
    }

    private static var d: UserDefaults { UserDefaults.standard }

    static var swipesEnabled: Bool {
        get { d.bool(forKey: Key.swipes) }
        set { d.set(newValue, forKey: Key.swipes) }
    }
    static var pinchEnabled: Bool {
        get { d.bool(forKey: Key.pinch) }
        set { d.set(newValue, forKey: Key.pinch) }
    }
    static var previewEnabled: Bool { d.bool(forKey: Key.preview) }
    static var invertDirection: Bool { d.bool(forKey: Key.invert) }
    static var titleBarHeight: CGFloat {
        let v = d.double(forKey: Key.titleBarHeight)
        return CGFloat(min(max(v, 24), 100))
    }
    static var gap: CGFloat {
        let v = d.double(forKey: Key.gap)
        return CGFloat(min(max(v, 0), 40))
    }
    static var repeatBehavior: RepeatBehavior {
        RepeatBehavior(rawValue: d.string(forKey: Key.repeatBehavior) ?? "") ?? .neighborDisplay
    }
    static var shortcutsEnabled: Bool { d.bool(forKey: Key.shortcuts) }
    static var dockPinchEnabled: Bool { d.bool(forKey: Key.dockPinch) }
    static var threeFingerEnabled: Bool {
        get { d.bool(forKey: Key.threeFingers) }
        set { d.set(newValue, forKey: Key.threeFingers) }
    }
}

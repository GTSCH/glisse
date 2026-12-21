// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Ce que fait un geste ou un raccourci : calcul de la cible, aperçu, exécution.

import AppKit

enum WindowCommand: Equatable {
    case snap(Zone)
    /// Geste vers le bas : taille d'origine si Glisse a rangé la fenêtre, sinon Dock.
    case restoreOrMinimize
    /// Raccourci clavier : taille d'origine seulement.
    case restore
    case close
    case toggleFullScreen
}

enum Plan {
    case move(CGRect, zone: Zone?)
    case restoreTo(CGRect)
    case minimize
    case close
    case fullScreen
}

enum OverlayStyle {
    case snap, minimize, close
}

struct Resolution {
    let plan: Plan
    let preview: CGRect
    let style: OverlayStyle
    let label: String?
}

/// Clé de dictionnaire pour une fenêtre (égalité au sens de l'accessibilité).
struct WindowKey: Hashable {
    let element: AXUIElement
    static func == (a: WindowKey, b: WindowKey) -> Bool { CFEqual(a.element, b.element) }
    func hash(into hasher: inout Hasher) { hasher.combine(CFHash(element)) }
}

final class WindowActions {
    static let shared = WindowActions()

    /// Ce que Glisse sait d'une fenêtre qu'il a rangée.
    private struct Snapped {
        var original: CGRect
        var zone: Zone
        var applied: CGRect
    }
    private var snapped: [WindowKey: Snapped] = [:]

    // MARK: Calcul

    func resolve(_ command: WindowCommand, window: AXWindow, frame: CGRect) -> Resolution? {
        let display = Geo.display(for: frame)
        let gap = Prefs.gap

        switch command {
        case .snap(let zone):
            let (targetZone, targetDisplay) = chooseZone(zone, frame: frame, display: display, window: window)
            let rect = Geo.frame(for: targetZone, in: targetDisplay.visible, gap: gap, current: frame)
            return Resolution(plan: .move(rect, zone: targetZone), preview: rect, style: .snap, label: nil)

        case .restoreOrMinimize, .restore:
            if let s = snapped[WindowKey(element: window.element)], Geo.close(frame, s.applied) {
                return Resolution(plan: .restoreTo(s.original), preview: s.original, style: .snap,
                                  label: "Taille d'origine")
            }
            if command == .restore { return nil }
            let v = display.visible
            let w = min(260, v.width / 4)
            let h = w * 0.62
            let rect = CGRect(x: v.midX - w / 2, y: v.maxY - h - 16, width: w, height: h)
            return Resolution(plan: .minimize, preview: rect, style: .minimize, label: "Dans le Dock")

        case .close:
            return Resolution(plan: .close, preview: frame, style: .close, label: "Fermer")

        case .toggleFullScreen:
            return Resolution(plan: .fullScreen, preview: display.frame, style: .snap, label: "Plein écran")
        }
    }

    /// Zone de la fenêtre si elle est déjà rangée sur cet écran.
    private func currentZone(of window: AXWindow, frame: CGRect, display: Display) -> Zone? {
        if let s = snapped[WindowKey(element: window.element)], Geo.close(frame, s.applied, tolerance: 4) {
            return s.zone
        }
        for z in Zone.allCases where z != .center {
            if Geo.close(frame, Geo.frame(for: z, in: display.visible, gap: Prefs.gap, current: frame)) {
                return z
            }
        }
        return nil
    }

    /// Balayer une seconde fois du même côté : écran voisin ou largeur suivante.
    private func chooseZone(_ zone: Zone, frame: CGRect, display: Display, window: AXWindow) -> (Zone, Display) {
        guard zone == .left || zone == .right else { return (zone, display) }
        let current = currentZone(of: window, frame: frame, display: display)
        let toLeft = (zone == .left)

        switch Prefs.repeatBehavior {
        case .neighborDisplay:
            if current == zone, let next = Geo.neighbor(of: display, toLeft: toLeft) {
                return (toLeft ? .right : .left, next)
            }
            return (zone, display)

        case .cycleWidth:
            let cycle: [Zone] = toLeft ? [.left, .leftThird, .leftTwoThirds] : [.right, .rightThird, .rightTwoThirds]
            if let c = current, let i = cycle.firstIndex(of: c) {
                return (cycle[(i + 1) % cycle.count], display)
            }
            return (zone, display)
        }
    }

    // MARK: Exécution

    func execute(_ resolution: Resolution, window: AXWindow) {
        let key = WindowKey(element: window.element)
        switch resolution.plan {
        case .move(let rect, let zone):
            let before = window.frame ?? rect
            var original = before
            if let s = snapped[key], Geo.close(before, s.applied) {
                original = s.original
            }
            window.setFrame(rect)
            window.raise()
            if let zone = zone {
                snapped[key] = Snapped(original: original, zone: zone, applied: window.frame ?? rect)
            }
            trim()

        case .restoreTo(let rect):
            window.setFrame(rect)
            window.raise()
            snapped[key] = nil

        case .minimize:
            window.minimize()

        case .close:
            snapped[key] = nil
            window.close()

        case .fullScreen:
            window.toggleFullScreen()
        }
    }

    /// Pour les raccourcis : agit sur la fenêtre active, sans aperçu.
    func perform(_ command: WindowCommand) {
        guard let window = AXWindow.focused(), window.isStandard, !window.isFullScreen,
              let frame = window.frame,
              let resolution = resolve(command, window: window, frame: frame) else {
            NSSound.beep()
            return
        }
        execute(resolution, window: window)
    }

    /// Évite de garder indéfiniment des fenêtres fermées en mémoire.
    private func trim() {
        if snapped.count > 300 { snapped.removeAll() }
    }
}

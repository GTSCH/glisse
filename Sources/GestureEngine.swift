// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Écoute les défilements à deux doigts et les pincements du trackpad.
// Quand un geste commence sur une barre de titre, Glisse le garde pour lui
// (l'app en dessous ne le reçoit pas), montre l'aperçu, puis range la fenêtre.

import AppKit

enum SwipeDirection {
    case left, right, up, down, upLeft, upRight, downLeft, downRight

    var command: WindowCommand {
        switch self {
        case .left: return .snap(.left)
        case .right: return .snap(.right)
        case .up: return .snap(.maximize)
        case .down: return .minimize
        case .upLeft: return .snap(.topLeft)
        case .upRight: return .snap(.topRight)
        case .downLeft: return .snap(.bottomLeft)
        case .downRight: return .snap(.bottomRight)
        }
    }

    /// dx vers la droite, dy vers le bas, dans le sens où bougent les doigts.
    static func from(dx: CGFloat, dy: CGFloat, threshold: CGFloat) -> SwipeDirection? {
        let distance = (dx * dx + dy * dy).squareRoot()
        guard distance >= threshold else { return nil }
        var angle = atan2(-dy, dx) * 180 / CGFloat.pi
        if angle < 0 { angle += 360 }
        // Secteurs de 50° pour les directions droites, 40° pour les diagonales.
        switch angle {
        case 0..<25: return .right
        case 25..<65: return .upRight
        case 65..<115: return .up
        case 115..<155: return .upLeft
        case 155..<205: return .left
        case 205..<245: return .downLeft
        case 245..<295: return .down
        case 295..<335: return .downRight
        default: return .right
        }
    }
}

final class GestureEngine {
    static let shared = GestureEngine()

    private(set) var isRunning = false
    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    private struct SwipeTrack {
        let window: AXWindow
        let frame: CGRect
        var dx: CGFloat = 0
        var dy: CGFloat = 0
        var direction: SwipeDirection?
        var resolution: Resolution?
    }

    private struct PinchTrack {
        /// Fenêtre visée par un pincement sur sa barre de titre.
        let window: AXWindow?
        let frame: CGRect
        /// App visée par un pincement sur son icône du Dock.
        let dockApp: DockApp?
        var total: CGFloat
        var stage = 0          // -1 fermer ou quitter, 0 rien, 1 plein écran
        var resolution: Resolution?
    }

    private var swipe: SwipeTrack?
    private var pinch: PinchTrack?
    private var swallowMomentum = false

    /// Balayage sur le bureau, suivi sans le garder, pour le code secret.
    private var desktopSwipe: (dx: CGFloat, dy: CGFloat)?
    private var secret: [SwipeDirection] = []
    private var secretTime = Date.distantPast
    private static let konami: [SwipeDirection] = [.up, .up, .down, .down, .left, .right, .left, .right]

    /// Distance de déplacement des doigts avant qu'une direction soit retenue.
    private let swipeThreshold: CGFloat = 40
    private let pinchInThreshold: CGFloat = -0.25
    private let pinchOutThreshold: CGFloat = 0.35

    // Types d'événements « geste » et « pincement » (NSEventTypeGesture, NSEventTypeMagnify).
    private static let gestureType: UInt32 = 29
    private static let magnifyType: UInt32 = 30

    func start() -> Bool {
        if isRunning { return true }
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.25)

        let mask = (CGEventMask(1) << CGEventMask(CGEventType.scrollWheel.rawValue))
            | (CGEventMask(1) << CGEventMask(GestureEngine.gestureType))
            | (CGEventMask(1) << CGEventMask(GestureEngine.magnifyType))

        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap,
                                          place: .headInsertEventTap,
                                          options: .defaultTap,
                                          eventsOfInterest: mask,
                                          callback: glisseEventCallback,
                                          userInfo: Unmanaged.passUnretained(self).toOpaque()) else {
            return false
        }
        self.tap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        isRunning = true
        return true
    }

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap = tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return pass
        }
        // Pendant la pause, les gestes vont tels quels aux scènes.
        if Pause.shared.isOpen { return pass }
        if type == .scrollWheel {
            return handleScroll(event) ? nil : pass
        }
        if type.rawValue == GestureEngine.gestureType || type.rawValue == GestureEngine.magnifyType {
            return handleGesture(event) ? nil : pass
        }
        return pass
    }

    // MARK: Balayages à deux doigts

    /// Renvoie true si l'événement est gardé par Glisse.
    private func handleScroll(_ event: CGEvent) -> Bool {
        guard let ns = NSEvent(cgEvent: event) else { return false }
        let phase = ns.phase
        let momentum = ns.momentumPhase

        // L'inertie qui suit un geste capté est absorbée elle aussi.
        if !momentum.isEmpty {
            if swallowMomentum {
                if momentum.contains(.ended) || momentum.contains(.cancelled) {
                    swallowMomentum = false
                }
                return true
            }
            return false
        }

        if phase.contains(.began) {
            swallowMomentum = false
            if swipe != nil { finishSwipe(apply: false) }
            guard Prefs.swipesEnabled, ns.hasPreciseScrollingDeltas else { return false }
            guard let window = TitleBar.window(at: event.location),
                  let frame = window.frame else {
                if TitleBar.isOverDesktop(event.location) {
                    desktopSwipe = (dx: 0, dy: 0)
                    followDesktop(ns)
                } else {
                    desktopSwipe = nil
                }
                return false
            }
            desktopSwipe = nil
            swipe = SwipeTrack(window: window, frame: frame)
            accumulate(ns)
            return true
        }

        // Sur le bureau, le geste passe tel quel : Glisse le regarde seulement.
        if swipe == nil, desktopSwipe != nil, !phase.isEmpty {
            if phase.contains(.changed) { followDesktop(ns) }
            if phase.contains(.ended) { finishDesktop() }
            if phase.contains(.cancelled) { desktopSwipe = nil }
            return false
        }

        guard swipe != nil, !phase.isEmpty else { return false }

        if phase.contains(.changed) {
            accumulate(ns)
            return true
        }
        if phase.contains(.ended) {
            finishSwipe(apply: true)
            swallowMomentum = true
            return true
        }
        if phase.contains(.cancelled) {
            finishSwipe(apply: false)
            return true
        }
        return true
    }

    /// Les deltas suivent le contenu. Avec le défilement naturel, le contenu suit
    /// les doigts ; sinon il va à l'opposé. On ramène tout au mouvement des doigts.
    private func fingerDelta(_ ns: NSEvent) -> (CGFloat, CGFloat) {
        var fx = ns.scrollingDeltaX
        var fy = ns.scrollingDeltaY
        if !ns.isDirectionInvertedFromDevice {
            fx = -fx
            fy = -fy
        }
        if Prefs.invertDirection {
            fx = -fx
            fy = -fy
        }
        return (fx, fy)
    }

    private func followDesktop(_ ns: NSEvent) {
        guard var d = desktopSwipe else { return }
        let (fx, fy) = fingerDelta(ns)
        d.dx += fx
        d.dy += fy
        desktopSwipe = d
    }

    /// Haut, haut, bas, bas, gauche, droite, gauche, droite : le serpent des fenêtres.
    private func finishDesktop() {
        guard let d = desktopSwipe else { return }
        desktopSwipe = nil
        let now = Date()
        if now.timeIntervalSince(secretTime) > 1.5 { secret.removeAll() }
        secretTime = now
        guard let direction = SwipeDirection.from(dx: d.dx, dy: d.dy, threshold: 60),
              [.up, .down, .left, .right].contains(direction) else {
            secret.removeAll()
            return
        }
        secret.append(direction)
        if secret.count > GestureEngine.konami.count { secret.removeFirst(secret.count - GestureEngine.konami.count) }
        if secret == GestureEngine.konami {
            secret.removeAll()
            DispatchQueue.main.async { Serpent.shared.open() }
        }
    }

    private func accumulate(_ ns: NSEvent) {
        guard var t = swipe else { return }
        let (fx, fy) = fingerDelta(ns)
        t.dx += fx
        t.dy += fy

        let direction = SwipeDirection.from(dx: t.dx, dy: t.dy, threshold: swipeThreshold)
        if direction != t.direction {
            t.direction = direction
            if let d = direction,
               let r = WindowActions.shared.resolve(d.command, window: t.window, frame: t.frame) {
                t.resolution = r
                Overlay.shared.show(r)
            } else {
                t.resolution = nil
                Overlay.shared.hide()
            }
        }
        swipe = t
    }

    private func finishSwipe(apply: Bool) {
        guard let t = swipe else { return }
        swipe = nil
        Overlay.shared.hide()
        guard apply, let r = t.resolution else { return }
        let window = t.window
        DispatchQueue.main.async {
            WindowActions.shared.execute(r, window: window)
        }
    }

    // MARK: Pincements

    private func handleGesture(_ event: CGEvent) -> Bool {
        guard let ns = NSEvent(cgEvent: event), ns.type == .magnify else { return false }
        let phase = ns.phase

        if phase.contains(.began) {
            if pinch != nil { finishPinch(apply: false) }
            let point = CGEvent(source: nil)?.location ?? event.location

            // Sur une icône du Dock : pincer quitte l'app.
            if Prefs.dockPinchEnabled, let dockApp = Dock.app(at: point) {
                pinch = PinchTrack(window: nil, frame: dockApp.iconFrame, dockApp: dockApp,
                                   total: ns.magnification)
                updatePinch()
                return true
            }

            // Sur une barre de titre : pincer ferme la fenêtre, écarter passe en plein écran.
            guard Prefs.pinchEnabled,
                  let window = TitleBar.window(at: point),
                  let frame = window.frame else { return false }
            pinch = PinchTrack(window: window, frame: frame, dockApp: nil, total: ns.magnification)
            updatePinch()
            return true
        }

        guard pinch != nil else { return false }

        if phase.contains(.changed) {
            pinch?.total += ns.magnification
            updatePinch()
            return true
        }
        if phase.contains(.ended) {
            finishPinch(apply: true)
            return true
        }
        if phase.contains(.cancelled) {
            finishPinch(apply: false)
            return true
        }
        return false
    }

    private func updatePinch() {
        guard var p = pinch else { return }
        let stage: Int
        if p.total <= pinchInThreshold {
            stage = -1
        } else if p.total >= pinchOutThreshold {
            stage = 1
        } else {
            stage = 0
        }
        if stage != p.stage {
            p.stage = stage
            var resolution: Resolution? = nil
            if let dock = p.dockApp {
                if stage == -1 {
                    resolution = Resolution(plan: .close, preview: Dock.quitPreview(for: dock),
                                            style: .close, label: "Quitter \(dock.name)")
                }
            } else if let window = p.window {
                var command: WindowCommand? = nil
                if stage == -1 { command = .close }
                if stage == 1 { command = .toggleFullScreen }
                if let c = command {
                    resolution = WindowActions.shared.resolve(c, window: window, frame: p.frame)
                }
            }
            p.resolution = resolution
            if let r = resolution {
                Overlay.shared.show(r)
            } else {
                Overlay.shared.hide()
            }
        }
        pinch = p
    }

    private func finishPinch(apply: Bool) {
        guard let p = pinch else { return }
        pinch = nil
        Overlay.shared.hide()
        guard apply, let r = p.resolution else { return }
        if let dock = p.dockApp {
            let app = dock.app
            DispatchQueue.main.async {
                // Comme Commande-Q : l'app peut encore proposer d'enregistrer.
                app.terminate()
            }
            return
        }
        guard let window = p.window else { return }
        DispatchQueue.main.async {
            WindowActions.shared.execute(r, window: window)
        }
    }
}

/// Fonction C appelée par le système pour chaque événement intercepté.
private func glisseEventCallback(proxy: CGEventTapProxy,
                                 type: CGEventType,
                                 event: CGEvent,
                                 refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    guard let refcon = refcon else { return Unmanaged.passUnretained(event) }
    let engine = Unmanaged<GestureEngine>.fromOpaque(refcon).takeUnretainedValue()
    return engine.handle(type: type, event: event)
}

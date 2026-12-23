// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Balayages à trois doigts n'importe où sur une fenêtre. Les directions sont
// les mêmes qu'à deux doigts sur la barre de titre.

import AppKit

final class ThreeFingerSwipes {
    static let shared = ThreeFingerSwipes()

    // MARK: Suivi des doigts (fil du trackpad, protégé par le verrou)

    private let lock = NSLock()
    private var tracking = false
    private var waitForRelease = false
    private var device: UnsafeMutableRawPointer?
    private var startX: Float = 0
    private var startY: Float = 0
    private var direction: SwipeDirection?

    /// Déplacement nécessaire, en millièmes de la largeur du trackpad (9 %).
    private let threshold: CGFloat = 90
    /// Le trackpad est plus large que haut : on ramène y à la même échelle que x.
    private let heightRatio: Float = 0.65

    // MARK: Fenêtre visée (fil principal)

    private var window: AXWindow?
    private var frame: CGRect = .zero
    private var resolution: Resolution?

    /// Branche les trackpads et met à jour l'état affiché dans les réglages.
    static func startListening() {
        let bridge = MultitouchBridge.shared
        bridge.onFrame = { device, touches in
            Pause.shared.handleTouches(device: device, touches: touches)
            ThreeFingerSwipes.shared.handle(device: device, touches: touches)
        }
        let count = bridge.start()
        AppState.shared.trackpads = count
    }

    fileprivate func handle(device: UnsafeMutableRawPointer?, touches: [TouchPoint]) {
        lock.lock()
        defer { lock.unlock() }

        // Pendant la pause, les doigts servent aux scènes.
        if Pause.shared.isCapturingTouches {
            if tracking {
                tracking = false
                DispatchQueue.main.async { self.finish(apply: false) }
            }
            waitForRelease = true
            return
        }

        let active = touches.filter { $0.isTouching }
        let n = active.count
        if n == 0 { waitForRelease = false }

        if !tracking {
            guard n == 3, !waitForRelease, Prefs.threeFingerEnabled else { return }
            tracking = true
            self.device = device
            direction = nil
            (startX, startY) = centroid(active)
            DispatchQueue.main.async { self.begin() }
            return
        }

        guard device == self.device else { return }

        if n >= 4 {
            // Quatre doigts ou plus : c'est un geste de macOS, on laisse tomber.
            tracking = false
            waitForRelease = true
            DispatchQueue.main.async { self.finish(apply: false) }
            return
        }

        if n == 3 {
            let (x, y) = centroid(active)
            let dx = CGFloat(x - startX) * 1000
            let dy = CGFloat(-(y - startY) * heightRatio) * 1000   // positif vers le bas
            let d = SwipeDirection.from(dx: dx, dy: dy, threshold: threshold)
            if d != direction {
                direction = d
                DispatchQueue.main.async { self.update(d) }
            }
            return
        }

        // Moins de trois doigts : le geste se termine quand les doigts se lèvent.
        tracking = false
        waitForRelease = true
        DispatchQueue.main.async { self.finish(apply: true) }
    }

    private func centroid(_ touches: [TouchPoint]) -> (Float, Float) {
        var x: Float = 0
        var y: Float = 0
        for t in touches {
            x += t.x
            y += t.y
        }
        let c = Float(max(touches.count, 1))
        return (x / c, y / c)
    }

    // MARK: Actions sur la fenêtre (fil principal)

    private func begin() {
        window = nil
        resolution = nil
        guard AXIsProcessTrusted() else { return }
        let point = CGEvent(source: nil)?.location ?? .zero
        let candidate = TitleBar.anyWindow(at: point) ?? AXWindow.focused()
        guard let w = candidate, w.pid != getpid(), w.isStandard, !w.isFullScreen, let f = w.frame else { return }
        window = w
        frame = f
    }

    private func update(_ direction: SwipeDirection?) {
        guard let w = window else { return }
        if let d = direction, let r = WindowActions.shared.resolve(d.command, window: w, frame: frame) {
            resolution = r
            Overlay.shared.show(r)
        } else {
            resolution = nil
            Overlay.shared.hide()
        }
    }

    private func finish(apply: Bool) {
        Overlay.shared.hide()
        if apply, let w = window, let r = resolution {
            WindowActions.shared.execute(r, window: w)
        }
        window = nil
        resolution = nil
    }
}

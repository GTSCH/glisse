// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// La pause. Tapoter à quatre doigts n'importe où ouvre neuf petites tâches
// d'autrefois et un chat à caresser, plein écran, sans but, sans fin et sans
// difficulté : essuyer la vitre (à la première ouverture), nourrir les carpes, éclater le
// papier bulle, ranger la boîte à formes, perforer et classer, poster le courrier,
// faire des photocopies, étendre le linge, caresser le chat, et la route du soir.
// Un balayage franc à deux doigts passe d'une scène à l'autre, et la pause
// rouvre sur la dernière scène vue.
// Le même tapotement, ou Échap, referme la pause.
//
// Les scènes sont dessinées par Ressources/Pause/pause.html, dans une vue web.
// Glisse lui transmet la position de chaque doigt posé sur le trackpad : le
// trackpad devient une surface qui touche l'écran à l'endroit correspondant.

import AppKit
import WebKit

/// Fenêtre plein écran qui peut recevoir le clavier sans activer l'app.
private final class PauseWindow: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// Relais des messages de la page. WKUserContentController garde son
/// destinataire : ce relais évite qu'il garde la pause elle-même.
private final class PauseMessages: NSObject, WKScriptMessageHandler {
    weak var pause: Pause?

    init(_ pause: Pause) {
        self.pause = pause
        super.init()
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        pause?.receive(message.body)
    }
}

final class Pause: NSObject, WKNavigationDelegate {
    static let shared = Pause()

    // MARK: État (fil principal)

    private(set) var isOpen = false
    private var windows: [NSWindow] = []
    private var webView: WKWebView?
    private var shown = false
    private var previousApp: NSRunningApplication?
    private var monitors: [Any] = []
    private var observers: [(NotificationCenter, NSObjectProtocol)] = []
    private var cursorHidden = false

    // Pendant la pause, le vrai curseur reste figé au milieu de l'écran : il ne peut
    // atteindre ni un coin actif, ni les notifications, ni le Dock. Glisse suit ses
    // déplacements et transmet à la page un curseur à elle.
    private var pointer = CGPoint.zero
    private var pointerSize = CGSize.zero
    private var pointerScheduled = false
    private var savedMouse: CGPoint?

    // MARK: Doigts (fil du trackpad, protégé par le verrou)

    private let lock = NSLock()
    private var forwarding = false
    private var pendingFrames: [String] = []
    private var flushScheduled = false
    private var lastFrameEmpty = true
    private var deviceNumbers: [UnsafeMutableRawPointer: Int] = [:]

    // Tapotement à quatre doigts.
    private var tapDevice: UnsafeMutableRawPointer?
    private var tapActive = false
    private var tapStart: TimeInterval = 0
    private var tapMax = 0
    private var tapMoved: Float = 0
    private var tapOrigins: [Int32: (Float, Float)] = [:]

    /// Vrai pendant la pause : les autres gestes de Glisse se mettent en retrait.
    var isCapturingTouches: Bool {
        lock.lock()
        defer { lock.unlock() }
        return forwarding
    }

    // MARK: Trackpad

    /// Appelé à chaque image du trackpad, sur le fil du système.
    func handleTouches(device: UnsafeMutableRawPointer?, touches: [TouchPoint]) {
        let now = ProcessInfo.processInfo.systemUptime
        let active = touches.filter { $0.isTouching }

        lock.lock()
        detectTap(device: device, active: active, now: now)
        if forwarding {
            forward(device: device, active: active, now: now)
        }
        lock.unlock()
    }

    /// Quatre doigts posés puis levés aussitôt, sans bouger : la pause s'ouvre ou se ferme.
    private func detectTap(device: UnsafeMutableRawPointer?, active: [TouchPoint], now: TimeInterval) {
        let n = active.count
        if !tapActive {
            guard n > 0 else { return }
            tapActive = true
            tapDevice = device
            tapStart = now
            tapMax = 0
            tapMoved = 0
            tapOrigins.removeAll()
        }
        guard device == tapDevice else { return }

        tapMax = max(tapMax, n)
        for t in active {
            // Un doigt qui se pose (état 3) donne encore une position imprécise.
            guard t.state == 4 else { continue }
            if let o = tapOrigins[t.id] {
                let dx = t.x - o.0
                let dy = (t.y - o.1) * 0.65
                tapMoved = max(tapMoved, (dx * dx + dy * dy).squareRoot())
            } else {
                tapOrigins[t.id] = (t.x, t.y)
            }
        }

        guard n == 0 else { return }
        tapActive = false
        // Quatre doigts (ou cinq, si le pouce frôle le trackpad), posés moins d'une
        // seconde, qui ne glissent pas : un tapotement ou un clic à quatre doigts.
        let duration = now - tapStart
        let isTap = (tapMax == 4 || tapMax == 5) && duration < 0.9 && tapMoved < 0.07
        if tapMax >= 3 {
            GestureLog.note(fingers: tapMax, duration: duration, moved: tapMoved,
                            result: isTap ? (Prefs.pauseEnabled ? "pause" : "option désactivée") : "rien")
        }
        if isTap && Prefs.pauseEnabled {
            DispatchQueue.main.async { Pause.shared.toggle() }
        }
    }

    /// Ajoute l'image aux doigts à envoyer à la page, par paquets, sur le fil principal.
    private func forward(device: UnsafeMutableRawPointer?, active: [TouchPoint], now: TimeInterval) {
        if active.isEmpty && lastFrameEmpty { return }
        lastFrameEmpty = active.isEmpty

        var number = 0
        if let device = device {
            if let n = deviceNumbers[device] {
                number = n
            } else {
                number = deviceNumbers.count
                deviceNumbers[device] = number
            }
        }
        var frame = "[" + String(format: "%.4f", now) + ",["
        for (k, t) in active.enumerated() {
            if k > 0 { frame += "," }
            let id = number * 1000 + Int(t.id)
            frame += "[\(id)," + String(format: "%.4f,%.4f", t.x, t.y) + "]"
        }
        frame += "]]"
        pendingFrames.append(frame)
        if pendingFrames.count > 60 { pendingFrames.removeFirst(pendingFrames.count - 60) }
        if !flushScheduled {
            flushScheduled = true
            DispatchQueue.main.async { self.flush() }
        }
    }

    private func flush() {
        lock.lock()
        let frames = pendingFrames
        pendingFrames.removeAll()
        flushScheduled = false
        lock.unlock()
        guard shown, let webView = webView, !frames.isEmpty else { return }
        webView.evaluateJavaScript("P.doigts([" + frames.joined(separator: ",") + "])", completionHandler: nil)
    }

    // MARK: Ouvrir et fermer (fil principal)

    func toggle() {
        if isOpen { close() } else { open() }
    }

    func open() {
        guard !isOpen else { return }
        guard let url = Bundle.main.url(forResource: "pause", withExtension: "html", subdirectory: "Pause") else {
            NSSound.beep()
            return
        }
        if !windows.isEmpty { teardown(windows) }

        let screens = NSScreen.screens
        let mouse = NSEvent.mouseLocation
        guard let main = screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main ?? screens.first else {
            return
        }
        isOpen = true
        shown = false
        let front = NSWorkspace.shared.frontmostApplication
        previousApp = (front?.processIdentifier == getpid()) ? nil : front

        var mainWindow: NSWindow?
        for screen in screens {
            let w = PauseWindow(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
            w.setFrame(screen.frame, display: false)
            w.level = .screenSaver
            w.backgroundColor = NSColor(srgbRed: 0.024, green: 0.031, blue: 0.039, alpha: 1)
            w.isOpaque = true
            w.hasShadow = false
            w.hidesOnDeactivate = false
            w.isFloatingPanel = true
            w.isReleasedWhenClosed = false
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            w.alphaValue = 0

            if screen == main {
                let config = WKWebViewConfiguration()
                config.mediaTypesRequiringUserActionForPlayback = []
                let controller = config.userContentController
                controller.add(PauseMessages(self), name: "glisse")
                controller.addUserScript(WKUserScript(source: "window.__glisse = true;",
                                                      injectionTime: .atDocumentStart,
                                                      forMainFrameOnly: true))
                let view = WKWebView(frame: NSRect(origin: .zero, size: screen.frame.size), configuration: config)
                view.autoresizingMask = [.width, .height]
                view.navigationDelegate = self
                w.contentView = view
                webView = view
                mainWindow = w
                view.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
            }
            windows.append(w)
            w.orderFrontRegardless()
        }

        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
        if let w = mainWindow, let view = webView {
            w.acceptsMouseMovedEvents = true
            w.makeKeyAndOrderFront(nil)
            _ = w.makeFirstResponder(view)
        }
        if !cursorHidden {
            NSCursor.hide()
            cursorHidden = true
        }
        // Le curseur, caché, est posé au milieu de l'écran de la pause et n'en bouge
        // plus : la page reçoit ses déplacements (le papier bulle le dessine comme un
        // bout de doigt). À la fermeture, il retrouve sa place.
        let primaryTop = screens.first?.frame.maxY ?? main.frame.maxY
        savedMouse = CGPoint(x: mouse.x, y: primaryTop - mouse.y)
        _ = CGWarpMouseCursorPosition(CGPoint(x: main.frame.midX, y: primaryTop - main.frame.midY))
        _ = CGAssociateMouseAndMouseCursorPosition(0)
        pointer = CGPoint(x: main.frame.width / 2, y: main.frame.height / 2)
        pointerSize = main.frame.size
        installWatchers()

        lock.lock()
        forwarding = true
        pendingFrames.removeAll()
        lastFrameEmpty = true
        lock.unlock()

        // Si la page tarde, la pause s'affiche quand même.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            guard let self = self, self.isOpen, !self.shown else { return }
            self.show()
        }
    }

    func close() {
        guard isOpen else { return }
        isOpen = false

        lock.lock()
        forwarding = false
        pendingFrames.removeAll()
        lock.unlock()

        removeWatchers()
        webView?.evaluateJavaScript("typeof P !== 'undefined' && P.arreter()", completionHandler: nil)
        _ = CGAssociateMouseAndMouseCursorPosition(1)
        if let p = savedMouse {
            _ = CGWarpMouseCursorPosition(p)
            savedMouse = nil
        }
        if cursorHidden {
            NSCursor.unhide()
            cursorHidden = false
        }

        let closing = windows
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.35
            for w in closing { w.animator().alphaValue = 0 }
        }, completionHandler: { [weak self] in
            self?.teardown(closing)
        })

        if let app = previousApp, !app.isTerminated {
            _ = app.activate(options: [])
        }
        previousApp = nil
    }

    private func show() {
        guard isOpen, !shown else { return }
        shown = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.4
            for w in windows { w.animator().alphaValue = 1 }
        }
    }

    private func teardown(_ list: [NSWindow]) {
        for w in list {
            if let view = webView, w.contentView === view {
                view.navigationDelegate = nil
                view.configuration.userContentController.removeScriptMessageHandler(forName: "glisse")
                view.stopLoading()
                webView = nil
                shown = false
            }
            w.orderOut(nil)
            w.contentView = nil
        }
        windows.removeAll { w in list.contains { $0 === w } }
    }

    // MARK: Ce qui referme la pause

    private func installWatchers() {
        removeWatchers()
        // Échap. Le tapotement à quatre doigts referme la pause dans tous les cas.
        if let m = NSEvent.addLocalMonitorForEvents(matching: .keyDown, handler: { [weak self] event in
            if event.keyCode == 53 {
                self?.close()
                return nil
            }
            return event
        }) {
            monitors.append(m)
        }
        // Les déplacements de la souris ou du doigt, curseur figé.
        if let m = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged], handler: { [weak self] event in
            self?.movePointer(event)
            return event
        }) {
            monitors.append(m)
        }
        // Une autre app passe devant (Commande-Tab, par exemple).
        let workspace = NSWorkspace.shared.notificationCenter
        let a = workspace.addObserver(forName: NSWorkspace.didActivateApplicationNotification,
                                      object: nil, queue: .main) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            if let app = app, app.processIdentifier != getpid() {
                self?.previousApp = nil
                self?.close()
            }
        }
        observers.append((workspace, a))
        let b = workspace.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            self?.close()
        }
        observers.append((workspace, b))
        let center = NotificationCenter.default
        let c = center.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                   object: nil, queue: .main) { [weak self] _ in
            self?.close()
        }
        observers.append((center, c))
    }

    /// Avance le curseur de la page d'après le déplacement reçu (en points, y vers le bas).
    private func movePointer(_ event: NSEvent) {
        guard isOpen else { return }
        var dx = Double(event.deltaX)
        var dy = Double(event.deltaY)
        if let cg = event.cgEvent {
            dx = cg.getDoubleValueField(.mouseEventDeltaX)
            dy = cg.getDoubleValueField(.mouseEventDeltaY)
        }
        pointer.x = min(max(pointer.x + CGFloat(dx), 0), pointerSize.width)
        pointer.y = min(max(pointer.y + CGFloat(dy), 0), pointerSize.height)
        guard !pointerScheduled else { return }
        pointerScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.pointerScheduled = false
            guard self.shown, let webView = self.webView else { return }
            let js = String(format: "P.pointeur && P.pointeur(%.1f,%.1f)", Double(self.pointer.x), Double(self.pointer.y))
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func removeWatchers() {
        for m in monitors { NSEvent.removeMonitor(m) }
        monitors.removeAll()
        for (center, o) in observers { center.removeObserver(o) }
        observers.removeAll()
    }

    // MARK: Page

    fileprivate func receive(_ body: Any) {
        guard let message = body as? [String: Any], let kind = message["t"] as? String else { return }
        switch kind {
        case "fermer":
            close()
        case "haptique":
            let k = (message["k"] as? String) ?? ""
            let pattern: NSHapticFeedbackManager.FeedbackPattern
            switch k {
            case "bulle": pattern = .generic
            case "bord": pattern = .alignment
            default: pattern = .levelChange
            }
            NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
        case "son":
            if let on = message["actif"] as? Bool { Prefs.pauseSound = on }
        case "scene":
            if let nom = message["nom"] as? String { Prefs.pauseScene = nom }
        default:
            break
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard webView === self.webView, isOpen else { return }
        let sound = Prefs.pauseSound ? "true" : "false"
        // La pause reprend sur la scène où l'on était ; le nom ne garde que des lettres.
        let scene = String(Prefs.pauseScene.filter { $0.isASCII && $0.isLetter }.prefix(20))
        webView.evaluateJavaScript("P.demarrer({son: \(sound), scene: \"\(scene)\"})", completionHandler: nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in self?.show() }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if webView === self.webView { close() }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if webView === self.webView { close() }
    }

    /// Réglage du son pendant que la pause est ouverte.
    func applySound() {
        guard shown, let webView = webView else { return }
        webView.evaluateJavaScript("P.son(\(Prefs.pauseSound ? "true" : "false"))", completionHandler: nil)
    }
}

/// Journal des gestes à trois doigts ou plus, pour régler la détection du tapotement.
/// Il est écrit dans le dossier du code source (indiqué par l'installeur), dans
/// diagnostic-gestes.log : une ligne par geste, avec le nombre de doigts, la durée
/// et le déplacement. Rien d'autre n'est noté.
enum GestureLog {
    private static let file: URL? = {
        guard let url = Bundle.main.url(forResource: "dossier-source", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let folder = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !folder.isEmpty, FileManager.default.fileExists(atPath: folder) else { return nil }
        return URL(fileURLWithPath: folder).appendingPathComponent("diagnostic-gestes.log")
    }()
    private static let queue = DispatchQueue(label: "ch.tschupp.glisse.diagnostic")
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f
    }()

    static func note(fingers: Int, duration: TimeInterval, moved: Float, result: String) {
        guard let file = file else { return }
        queue.async {
            let line = String(format: "%@  %d doigts  %.2f s  déplacement %.3f  %@\n",
                              formatter.string(from: Date()), fingers, duration, Double(moved), result)
            guard let data = line.data(using: .utf8) else { return }
            let size = (try? FileManager.default.attributesOfItem(atPath: file.path)[.size] as? Int) ?? 0
            if size > 0 && size < 200_000, let handle = try? FileHandle(forWritingTo: file) {
                handle.seekToEndOfFile()
                handle.write(data)
                handle.closeFile()
            } else {
                try? data.write(to: file)
            }
        }
    }
}

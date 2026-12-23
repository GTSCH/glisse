// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Le petit secret de Glisse : le code Konami fait à deux doigts sur le bureau
// (haut, haut, bas, bas, gauche, droite, gauche, droite) ouvre le serpent des fenêtres.
// Le serpent se dirige en glissant à deux doigts ou avec les flèches, et attrape des fenêtres.

import AppKit

final class Serpent: NSObject, NSWindowDelegate {
    static let shared = Serpent()
    private var window: NSWindow?

    func open() {
        if let w = window {
            activate()
            w.makeKeyAndOrderFront(nil)
            return
        }
        let view = SerpentView(frame: NSRect(origin: .zero, size: SerpentView.size))
        let w = NSWindow(contentRect: view.frame, styleMask: [.titled, .closable, .miniaturizable],
                         backing: .buffered, defer: false)
        w.title = "Le serpent des fenêtres"
        w.contentView = view
        w.isReleasedWhenClosed = false
        w.delegate = self
        w.center()
        window = w
        activate()
        w.makeKeyAndOrderFront(nil)
        _ = w.makeFirstResponder(view)
    }

    private func activate() {
        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func windowWillClose(_ notification: Notification) {
        (window?.contentView as? SerpentView)?.stop()
        window = nil
    }
}

final class SerpentView: NSView {
    static let cols = 20
    static let rows = 18
    static let cell: CGFloat = 26
    static let margin: CGFloat = 20
    static let header: CGFloat = 58
    static let footer: CGFloat = 46
    static var size: NSSize {
        NSSize(width: CGFloat(cols) * cell + margin * 2,
               height: header + CGFloat(rows) * cell + footer)
    }

    private struct Cell: Equatable { var x: Int; var y: Int }
    private enum State { case ready, playing, paused, over }

    private var snake: [Cell] = []
    private var direction = Cell(x: 1, y: 0)
    private var nextTurns: [Cell] = []
    private var food = Cell(x: 0, y: 0)
    private var score = 0
    private var state = State.ready
    private var newRecord = false
    private var timer: Timer?
    private var record = UserDefaults.standard.integer(forKey: "recordSerpent")
    private var scrollX: CGFloat = 0
    private var scrollY: CGFloat = 0

    // Couleurs de la charte GT, en thème sombre.
    private let nuit = NSColor(srgbRed: 0x10 / 255, green: 0x13 / 255, blue: 0x15 / 255, alpha: 1)
    private let surface = NSColor(srgbRed: 0x16 / 255, green: 0x1B / 255, blue: 0x1E / 255, alpha: 1)
    private let filet = NSColor(srgbRed: 0x28 / 255, green: 0x30 / 255, blue: 0x35 / 255, alpha: 1)
    private let clair = NSColor(srgbRed: 0xE6 / 255, green: 0xEA / 255, blue: 0xE8 / 255, alpha: 1)
    private let gris = NSColor(srgbRed: 0x9B / 255, green: 0xA6 / 255, blue: 0xAB / 255, alpha: 1)
    private let sarcelle = NSColor(srgbRed: 0x67 / 255, green: 0xB9 / 255, blue: 0xC2 / 255, alpha: 1)
    private let rouille = NSColor(srgbRed: 0xEE / 255, green: 0x84 / 255, blue: 0x67 / 255, alpha: 1)
    private let ocre = NSColor(srgbRed: 0xE0 / 255, green: 0xB0 / 255, blue: 0x4A / 255, alpha: 1)
    private let vert = NSColor(srgbRed: 0x8B / 255, green: 0xC7 / 255, blue: 0x9A / 255, alpha: 1)

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        reset()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        reset()
    }

    // MARK: Partie

    private func reset() {
        let cx = SerpentView.cols / 2, cy = SerpentView.rows / 2
        snake = [Cell(x: cx, y: cy), Cell(x: cx - 1, y: cy), Cell(x: cx - 2, y: cy)]
        direction = Cell(x: 1, y: 0)
        nextTurns = []
        score = 0
        newRecord = false
        placeFood()
        needsDisplay = true
    }

    private func placeFood() {
        var free: [Cell] = []
        for x in 0..<SerpentView.cols {
            for y in 0..<SerpentView.rows {
                let c = Cell(x: x, y: y)
                if !snake.contains(c) { free.append(c) }
            }
        }
        food = free.randomElement() ?? Cell(x: 0, y: 0)
    }

    private func start() {
        reset()
        state = .playing
        schedule()
    }

    private func schedule() {
        timer?.invalidate()
        let interval = max(0.065, 0.16 - Double(score) * 0.004)
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.step()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func turn(_ d: Cell) {
        guard state == .playing else { return }
        let last = nextTurns.last ?? direction
        if d == last { return }
        if d.x == -last.x && d.y == -last.y { return }
        if nextTurns.count < 2 { nextTurns.append(d) }
    }

    private func step() {
        if !nextTurns.isEmpty { direction = nextTurns.removeFirst() }
        let head = snake[0]
        let next = Cell(x: head.x + direction.x, y: head.y + direction.y)
        let grows = next == food
        let body = grows ? snake : Array(snake.dropLast())
        if next.x < 0 || next.y < 0 || next.x >= SerpentView.cols || next.y >= SerpentView.rows
            || body.contains(next) {
            gameOver()
            return
        }
        snake = [next] + body
        if grows {
            score += 1
            if snake.count == SerpentView.cols * SerpentView.rows {
                gameOver()
                return
            }
            placeFood()
            schedule()
        }
        needsDisplay = true
    }

    private func gameOver() {
        stop()
        state = .over
        if score > record {
            record = score
            newRecord = true
            UserDefaults.standard.set(record, forKey: "recordSerpent")
        }
        needsDisplay = true
    }

    private func togglePause() {
        switch state {
        case .ready, .over:
            start()
        case .playing:
            state = .paused
            stop()
        case .paused:
            state = .playing
            schedule()
        }
        needsDisplay = true
    }

    // MARK: Commandes

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123: turn(Cell(x: -1, y: 0))
        case 124: turn(Cell(x: 1, y: 0))
        case 125: turn(Cell(x: 0, y: 1))
        case 126: turn(Cell(x: 0, y: -1))
        case 49: togglePause()
        case 36, 76: if state == .ready || state == .over { start() }
        case 53: window?.performClose(nil)
        default: super.keyDown(with: event)
        }
    }

    override func mouseDown(with event: NSEvent) {
        _ = window?.makeFirstResponder(self)
        if state == .ready || state == .over { start() }
    }

    /// Un balayage à deux doigts tourne le serpent. Un long balayage peut tourner plusieurs fois.
    override func scrollWheel(with event: NSEvent) {
        guard event.hasPreciseScrollingDeltas, event.momentumPhase.isEmpty else { return }
        if event.phase.contains(.began) {
            scrollX = 0
            scrollY = 0
        }
        // Même convention que les gestes de Glisse : le sens où bougent les doigts.
        var fx = event.scrollingDeltaX
        var fy = event.scrollingDeltaY
        if !event.isDirectionInvertedFromDevice {
            fx = -fx
            fy = -fy
        }
        if Prefs.invertDirection {
            fx = -fx
            fy = -fy
        }
        scrollX += fx
        scrollY += fy
        let seuil: CGFloat = 22
        guard abs(scrollX) > seuil || abs(scrollY) > seuil else { return }
        if state == .ready { start() }
        if abs(scrollX) > abs(scrollY) {
            turn(Cell(x: scrollX > 0 ? 1 : -1, y: 0))
        } else {
            turn(Cell(x: 0, y: scrollY > 0 ? 1 : -1))
        }
        scrollX = 0
        scrollY = 0
    }

    // MARK: Dessin

    private var board: NSRect {
        NSRect(x: SerpentView.margin, y: SerpentView.header,
               width: CGFloat(SerpentView.cols) * SerpentView.cell,
               height: CGFloat(SerpentView.rows) * SerpentView.cell)
    }

    private func rect(_ c: Cell) -> NSRect {
        NSRect(x: board.minX + CGFloat(c.x) * SerpentView.cell,
               y: board.minY + CGFloat(c.y) * SerpentView.cell,
               width: SerpentView.cell, height: SerpentView.cell)
    }

    private func text(_ s: String, size: CGFloat, weight: NSFont.Weight = .regular,
                      color: NSColor) -> NSAttributedString {
        NSAttributedString(string: s, attributes: [
            .font: NSFont.systemFont(ofSize: size, weight: weight),
            .foregroundColor: color,
        ])
    }

    override func draw(_ dirtyRect: NSRect) {
        nuit.setFill()
        bounds.fill()

        // En-tête : titre et score.
        text("Le serpent des fenêtres", size: 17, weight: .semibold, color: clair)
            .draw(at: NSPoint(x: SerpentView.margin, y: 18))
        let scoreText = text("Score \(score)    Record \(record)", size: 14, color: gris)
        scoreText.draw(at: NSPoint(x: bounds.width - SerpentView.margin - scoreText.size().width, y: 21))

        // Plateau.
        surface.setFill()
        NSBezierPath(roundedRect: board, xRadius: 8, yRadius: 8).fill()
        filet.setFill()
        for x in 1..<SerpentView.cols {
            for y in 1..<SerpentView.rows {
                let p = NSPoint(x: board.minX + CGFloat(x) * SerpentView.cell,
                                y: board.minY + CGFloat(y) * SerpentView.cell)
                NSBezierPath(ovalIn: NSRect(x: p.x - 1, y: p.y - 1, width: 2, height: 2)).fill()
            }
        }

        drawFood()
        drawSnake()

        // Pied : comment jouer.
        text("Dirigez avec les flèches ou en glissant à deux doigts. Espace met en pause, Échap ferme le jeu.",
             size: 12, color: gris)
            .draw(at: NSPoint(x: SerpentView.margin, y: board.maxY + 16))

        switch state {
        case .ready:
            message(["Attrapez les fenêtres sans toucher les bords ni votre queue.",
                     "Glissez à deux doigts ou appuyez sur Espace pour commencer."])
        case .paused:
            message(["Le jeu est en pause.", "Appuyez sur Espace pour reprendre."])
        case .over:
            let rangees = score <= 1 ? "\(score) fenêtre rangée" : "\(score) fenêtres rangées"
            var lines = ["Partie terminée avec \(rangees)."]
            if newRecord { lines.append("C’est votre nouveau record.") }
            lines.append("Appuyez sur Entrée ou cliquez pour rejouer.")
            message(lines)
        case .playing:
            break
        }
    }

    /// La nourriture est une petite fenêtre, avec ses trois pastilles.
    private func drawFood() {
        let r = rect(food).insetBy(dx: 3, dy: 4)
        clair.setFill()
        NSBezierPath(roundedRect: r, xRadius: 3, yRadius: 3).fill()
        sarcelle.withAlphaComponent(0.35).setFill()
        NSBezierPath(rect: NSRect(x: r.minX, y: r.minY + 5, width: r.width, height: 1)).fill()
        for (i, color) in [rouille, ocre, vert].enumerated() {
            color.setFill()
            NSBezierPath(ovalIn: NSRect(x: r.minX + 3 + CGFloat(i) * 4.5, y: r.minY + 1.5, width: 3, height: 3)).fill()
        }
    }

    private func drawSnake() {
        for (i, c) in snake.enumerated().reversed() {
            let r = rect(c).insetBy(dx: 2, dy: 2)
            (i == 0 ? clair : sarcelle.withAlphaComponent(max(0.45, 1 - CGFloat(i) * 0.02))).setFill()
            NSBezierPath(roundedRect: r, xRadius: 6, yRadius: 6).fill()
        }
        // Les yeux regardent dans le sens de la marche.
        guard let head = snake.first else { return }
        let r = rect(head)
        let cx = r.midX + CGFloat(direction.x) * 4
        let cy = r.midY + CGFloat(direction.y) * 4
        let ex = CGFloat(direction.y) * 4, ey = CGFloat(direction.x) * 4
        nuit.setFill()
        NSBezierPath(ovalIn: NSRect(x: cx + ex - 2, y: cy + ey - 2, width: 4, height: 4)).fill()
        NSBezierPath(ovalIn: NSRect(x: cx - ex - 2, y: cy - ey - 2, width: 4, height: 4)).fill()
    }

    private func message(_ lines: [String]) {
        var texts: [NSAttributedString] = []
        for (i, s) in lines.enumerated() {
            texts.append(text(s, size: i == 0 ? 15 : 13, weight: i == 0 ? .semibold : .regular,
                              color: i == 0 ? clair : gris))
        }
        let width = (texts.map { $0.size().width }.max() ?? 0) + 40
        let height = texts.reduce(CGFloat(24)) { $0 + $1.size().height + 6 }
        let box = NSRect(x: board.midX - width / 2, y: board.midY - height / 2, width: width, height: height)
        nuit.withAlphaComponent(0.92).setFill()
        NSBezierPath(roundedRect: box, xRadius: 10, yRadius: 10).fill()
        var y = box.minY + 12
        for t in texts {
            t.draw(at: NSPoint(x: box.midX - t.size().width / 2, y: y))
            y += t.size().height + 6
        }
    }
}

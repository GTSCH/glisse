// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Aperçu translucide de la zone visée, affiché pendant le geste.

import AppKit
import QuartzCore

final class Overlay {
    static let shared = Overlay()

    private let panel: NSPanel
    private let box = NSView()
    private let pill = NSView()
    private let label = NSTextField(labelWithString: "")
    private var lastRect: CGRect?
    private var generation = 0

    private init() {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
                        styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]

        box.wantsLayer = true
        box.layer?.cornerRadius = 14
        box.layer?.borderWidth = 3
        panel.contentView = box

        pill.wantsLayer = true
        pill.layer?.cornerRadius = 10
        pill.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.6).cgColor
        pill.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(pill)

        label.font = NSFont.systemFont(ofSize: 22, weight: .semibold)
        label.textColor = .white
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        pill.addSubview(label)

        NSLayoutConstraint.activate([
            pill.centerXAnchor.constraint(equalTo: box.centerXAnchor),
            pill.centerYAnchor.constraint(equalTo: box.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: pill.leadingAnchor, constant: 18),
            label.trailingAnchor.constraint(equalTo: pill.trailingAnchor, constant: -18),
            label.topAnchor.constraint(equalTo: pill.topAnchor, constant: 10),
            label.bottomAnchor.constraint(equalTo: pill.bottomAnchor, constant: -10),
        ])
    }

    /// Affiche l'aperçu. Le rectangle suit les coordonnées de l'accessibilité.
    func show(_ resolution: Resolution) {
        guard Prefs.previewEnabled else { return }
        let rect = resolution.preview
        if let last = lastRect, last == rect, panel.isVisible { return }
        lastRect = rect
        generation += 1

        let color: NSColor
        switch resolution.style {
        case .snap: color = .controlAccentColor
        case .minimize: color = .systemGray
        case .close: color = .systemRed
        }
        box.layer?.backgroundColor = color.withAlphaComponent(0.22).cgColor
        box.layer?.borderColor = color.withAlphaComponent(0.85).cgColor

        if let text = resolution.label {
            label.stringValue = text
            pill.isHidden = false
        } else {
            pill.isHidden = true
        }

        let frame = Geo.flip(rect).insetBy(dx: 2, dy: 2)
        if panel.isVisible && panel.alphaValue > 0.5 {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.12
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                self.panel.animator().setFrame(frame, display: true)
            }
        } else {
            panel.setFrame(frame, display: true)
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.1
                self.panel.animator().alphaValue = 1
            }
        }
    }

    func hide() {
        guard panel.isVisible else { return }
        lastRect = nil
        generation += 1
        let current = generation
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.12
            self.panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            guard let self = self, self.generation == current else { return }
            self.panel.orderOut(nil)
        })
    }
}

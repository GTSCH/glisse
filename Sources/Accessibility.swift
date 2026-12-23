// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Accès aux fenêtres des autres apps par l'API d'accessibilité de macOS.

import AppKit
import ApplicationServices

// MARK: - Lecture et écriture d'attributs

func axValue(_ el: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    let err = AXUIElementCopyAttributeValue(el, name as CFString, &value)
    return err == .success ? value : nil
}

func axElement(_ el: AXUIElement, _ name: String) -> AXUIElement? {
    guard let v = axValue(el, name), CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
    return (v as! AXUIElement)
}

func axString(_ el: AXUIElement, _ name: String) -> String? {
    axValue(el, name) as? String
}

func axBool(_ el: AXUIElement, _ name: String) -> Bool? {
    guard let v = axValue(el, name) else { return nil }
    if CFGetTypeID(v) == CFBooleanGetTypeID() {
        return CFBooleanGetValue((v as! CFBoolean))
    }
    return (v as? NSNumber)?.boolValue
}

@discardableResult
func axSet(_ el: AXUIElement, _ name: String, _ value: CFTypeRef) -> Bool {
    AXUIElementSetAttributeValue(el, name as CFString, value) == .success
}

// MARK: - Fenêtre

final class AXWindow {
    let element: AXUIElement
    let pid: pid_t

    init(element: AXUIElement, pid: pid_t) {
        self.element = element
        self.pid = pid
    }

    var position: CGPoint? {
        guard let v = axValue(element, kAXPositionAttribute), CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
        var p = CGPoint.zero
        guard AXValueGetValue(v as! AXValue, .cgPoint, &p) else { return nil }
        return p
    }

    var size: CGSize? {
        guard let v = axValue(element, kAXSizeAttribute), CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
        var s = CGSize.zero
        guard AXValueGetValue(v as! AXValue, .cgSize, &s) else { return nil }
        return s
    }

    var frame: CGRect? {
        guard let p = position, let s = size else { return nil }
        return CGRect(origin: p, size: s)
    }

    var role: String? { axString(element, kAXRoleAttribute) }
    var subrole: String? { axString(element, kAXSubroleAttribute) }
    var isStandard: Bool {
        role == (kAXWindowRole as String) && subrole == (kAXStandardWindowSubrole as String)
    }
    var isFullScreen: Bool { axBool(element, "AXFullScreen") ?? false }
    var isMinimized: Bool { axBool(element, kAXMinimizedAttribute) ?? false }

    private func setPosition(_ p: CGPoint) {
        var point = p
        if let v = AXValueCreate(.cgPoint, &point) { axSet(element, kAXPositionAttribute, v) }
    }

    private func setSize(_ s: CGSize) {
        var size = s
        if let v = AXValueCreate(.cgSize, &size) { axSet(element, kAXSizeAttribute, v) }
    }

    /// Place la fenêtre. Certaines apps animent les changements de taille quand
    /// « AXEnhancedUserInterface » est actif : on le coupe le temps du déplacement.
    func setFrame(_ target: CGRect) {
        let app = AXUIElementCreateApplication(pid)
        let enhanced = axBool(app, "AXEnhancedUserInterface") ?? false
        if enhanced { axSet(app, "AXEnhancedUserInterface", kCFBooleanFalse) }

        // Taille, position puis taille : passe aussi quand la fenêtre change d'écran.
        setSize(target.size)
        setPosition(target.origin)
        setSize(target.size)
        if let f = frame, abs(f.minX - target.minX) > 1 || abs(f.minY - target.minY) > 1 {
            setPosition(target.origin)
        }

        if enhanced { axSet(app, "AXEnhancedUserInterface", kCFBooleanTrue) }
    }

    func raise() {
        AXUIElementPerformAction(element, kAXRaiseAction as CFString)
        NSRunningApplication(processIdentifier: pid)?.activate(options: [])
    }

    func minimize() {
        axSet(element, kAXMinimizedAttribute, kCFBooleanTrue)
    }

    func close() {
        if let button = axElement(element, kAXCloseButtonAttribute) {
            AXUIElementPerformAction(button, kAXPressAction as CFString)
        }
    }

    func toggleFullScreen() {
        let ok: Bool
        if isFullScreen {
            ok = axSet(element, "AXFullScreen", kCFBooleanFalse)
        } else {
            ok = axSet(element, "AXFullScreen", kCFBooleanTrue)
        }
        if !ok {
            if let button = axElement(element, "AXFullScreenButton") {
                AXUIElementPerformAction(button, kAXPressAction as CFString)
            }
        }
    }

    // MARK: Recherche

    /// Fenêtre active de l'app au premier plan (pour les raccourcis clavier).
    static func focused() -> AXWindow? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let pid = app.processIdentifier
        let appEl = AXUIElementCreateApplication(pid)
        guard let w = axElement(appEl, kAXFocusedWindowAttribute) else { return nil }
        return AXWindow(element: w, pid: pid)
    }

    /// Fenêtre d'une app dont le cadre correspond à celui donné par le serveur de fenêtres.
    static func matching(pid: pid_t, bounds: CGRect) -> AXWindow? {
        let appEl = AXUIElementCreateApplication(pid)
        guard let list = axValue(appEl, kAXWindowsAttribute) as? [AXUIElement] else { return nil }
        for el in list {
            let w = AXWindow(element: el, pid: pid)
            if let f = w.frame, Geo.close(f, bounds, tolerance: 4) {
                return w
            }
        }
        return nil
    }

    /// Fenêtre qui contient l'élément d'interface situé sous un point.
    static func atPoint(_ p: CGPoint) -> AXWindow? {
        let sys = AXUIElementCreateSystemWide()
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(sys, Float(p.x), Float(p.y), &hit) == .success,
              let el = hit else { return nil }
        var pid: pid_t = 0
        AXUIElementGetPid(el, &pid)
        if axString(el, kAXRoleAttribute) == (kAXWindowRole as String) {
            return AXWindow(element: el, pid: pid)
        }
        if let w = axElement(el, kAXWindowAttribute) {
            return AXWindow(element: w, pid: pid)
        }
        return nil
    }
}

// MARK: - Barre de titre sous le curseur

enum TitleBar {
    /// Rôles d'éléments qui défilent ou qu'on édite : un geste qui commence dessus
    /// reste à l'app, même près du haut de la fenêtre.
    private static let contentRoles: Set<String> = [
        "AXScrollArea", "AXWebArea", "AXTextArea", "AXTextField", "AXTable",
        "AXOutline", "AXList", "AXBrowser", "AXComboBox", "AXScrollBar",
        "AXSlider", "AXLayoutArea", "AXGrid", "AXCollection",
    ]

    /// Hauteur d'une barre de titre classique : dans cette bande, pas de doute.
    private static let classicHeight: CGFloat = 30

    /// Fenêtre ordinaire la plus haute sous le point, d'après le serveur de fenêtres :
    /// numéro du processus et cadre.
    static func topWindow(at p: CGPoint) -> (pid: pid_t, bounds: CGRect)? {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let info = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else { return nil }
        let myPid = getpid()

        for w in info {
            // Seulement les fenêtres ordinaires (couche 0), de haut en bas.
            guard let layer = (w[kCGWindowLayer as String] as? NSNumber)?.intValue, layer == 0 else { continue }
            guard let pid = (w[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value else { continue }
            if let alpha = (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue, alpha < 0.05 { continue }
            guard let dict = w[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: dict as CFDictionary) else { continue }
            // Une fenêtre de Glisse sous le point (réglages, jeu) : on ne touche pas à ce qui est dessous.
            if bounds.contains(p) { return pid == myPid ? nil : (pid, bounds) }
        }
        return nil
    }

    /// Vrai quand aucune fenêtre ordinaire n'est sous le point : le bureau, le Dock ou la barre des menus.
    static func isOverDesktop(_ p: CGPoint) -> Bool {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let info = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else { return false }
        for w in info {
            guard let layer = (w[kCGWindowLayer as String] as? NSNumber)?.intValue, layer == 0 else { continue }
            if let alpha = (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue, alpha < 0.05 { continue }
            guard let dict = w[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: dict as CFDictionary) else { continue }
            if bounds.contains(p) { return false }
        }
        return true
    }

    /// Renvoie la fenêtre dont la barre de titre (ou la barre d'outils) est sous le point.
    static func window(at p: CGPoint) -> AXWindow? {
        let maxHeight = Prefs.titleBarHeight
        guard let top = topWindow(at: p) else { return nil }

        // Première fenêtre sous le curseur : on décide ici, sans regarder plus bas.
        let dy = p.y - top.bounds.minY
        guard dy >= 0, dy <= maxHeight else { return nil }

        guard let win = AXWindow.matching(pid: top.pid, bounds: top.bounds) ?? AXWindow.atPoint(p) else { return nil }
        guard win.isStandard, !win.isFullScreen else { return nil }

        if dy > classicHeight && !pointIsInTitleArea(p) { return nil }
        return win
    }

    /// Fenêtre sous le point, où que soit le curseur dans la fenêtre (gestes à trois doigts).
    static func anyWindow(at p: CGPoint) -> AXWindow? {
        guard let top = topWindow(at: p),
              let win = AXWindow.matching(pid: top.pid, bounds: top.bounds) ?? AXWindow.atPoint(p) else { return nil }
        guard win.isStandard, !win.isFullScreen else { return nil }
        return win
    }

    /// Sous la bande classique, on vérifie que le point est dans une barre d'outils
    /// ou une zone vide de la fenêtre, et pas dans un contenu qui défile.
    private static func pointIsInTitleArea(_ p: CGPoint) -> Bool {
        let sys = AXUIElementCreateSystemWide()
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(sys, Float(p.x), Float(p.y), &hit) == .success,
              var el = hit else { return false }
        for _ in 0..<20 {
            let role = axString(el, kAXRoleAttribute) ?? ""
            if role == "AXToolbar" || role == (kAXWindowRole as String) { return true }
            if role == "AXApplication" { return false }
            if contentRoles.contains(role) { return false }
            guard let parent = axElement(el, kAXParentAttribute) else { return false }
            el = parent
        }
        return false
    }
}

// MARK: - Icônes du Dock

struct DockApp {
    let app: NSRunningApplication
    let name: String
    /// Cadre de l'icône, en coordonnées de l'accessibilité.
    let iconFrame: CGRect
}

enum Dock {
    /// App ouverte dont l'icône du Dock est sous le point.
    static func app(at p: CGPoint) -> DockApp? {
        let sys = AXUIElementCreateSystemWide()
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(sys, Float(p.x), Float(p.y), &hit) == .success,
              var el = hit else { return nil }

        var pid: pid_t = 0
        AXUIElementGetPid(el, &pid)
        guard NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == "com.apple.dock" else { return nil }

        // Le point peut tomber sur un sous-élément : on remonte jusqu'à l'icône.
        for _ in 0..<4 {
            if axString(el, kAXRoleAttribute) == "AXDockItem" { break }
            guard let parent = axElement(el, kAXParentAttribute) else { return nil }
            el = parent
        }
        guard axString(el, kAXRoleAttribute) == "AXDockItem",
              axString(el, kAXSubroleAttribute) == "AXApplicationDockItem",
              axBool(el, "AXIsApplicationRunning") == true else { return nil }

        let title = axString(el, kAXTitleAttribute) ?? ""
        var match: NSRunningApplication? = nil
        if let url = axValue(el, kAXURLAttribute) as? URL {
            let path = url.resolvingSymlinksInPath().path
            match = NSWorkspace.shared.runningApplications.first {
                $0.bundleURL?.resolvingSymlinksInPath().path == path
            }
        }
        if match == nil, !title.isEmpty {
            match = NSWorkspace.shared.runningApplications.first { $0.localizedName == title }
        }
        // Le Finder ne se quitte pas, et Glisse ne se quitte pas elle-même par ce geste.
        guard let app = match,
              app.bundleIdentifier != "com.apple.finder",
              app.processIdentifier != getpid() else { return nil }

        let icon = AXWindow(element: el, pid: pid).frame ?? CGRect(x: p.x - 30, y: p.y - 30, width: 60, height: 60)
        return DockApp(app: app, name: app.localizedName ?? title, iconFrame: icon)
    }

    /// Emplacement de l'aperçu « Quitter … », à côté de l'icône, du côté de l'écran.
    static func quitPreview(for dock: DockApp) -> CGRect {
        let icon = dock.iconFrame
        let screen = Geo.display(for: icon).frame
        let w = max(220, CGFloat(dock.name.count + 8) * 13 + 40)
        let h: CGFloat = 64
        let toBottom = screen.maxY - icon.maxY
        let toLeft = icon.minX - screen.minX
        let toRight = screen.maxX - icon.maxX

        var r: CGRect
        if toBottom <= toLeft && toBottom <= toRight {
            r = CGRect(x: icon.midX - w / 2, y: icon.minY - h - 12, width: w, height: h)
        } else if toLeft < toRight {
            r = CGRect(x: icon.maxX + 12, y: icon.midY - h / 2, width: w, height: h)
        } else {
            r = CGRect(x: icon.minX - w - 12, y: icon.midY - h / 2, width: w, height: h)
        }
        r.origin.x = min(max(r.minX, screen.minX + 8), screen.maxX - w - 8)
        r.origin.y = min(max(r.minY, screen.minY + 8), screen.maxY - h - 8)
        return r.integral
    }
}

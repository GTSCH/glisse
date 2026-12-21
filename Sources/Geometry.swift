// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Écrans et zones de rangement. Toutes les coordonnées de ce fichier suivent la
// convention de l'accessibilité : origine en haut à gauche de l'écran principal,
// y vers le bas. NSScreen utilise l'origine en bas à gauche, d'où la fonction flip.

import AppKit

enum Zone: String, CaseIterable {
    case left, right, topHalf, bottomHalf
    case topLeft, topRight, bottomLeft, bottomRight
    case leftThird, centerThird, rightThird
    case leftTwoThirds, rightTwoThirds
    case maximize, center
}

struct Display {
    let screen: NSScreen
    /// Cadre complet de l'écran.
    var frame: CGRect { Geo.flip(screen.frame) }
    /// Cadre utile, sans la barre des menus ni le Dock.
    var visible: CGRect { Geo.flip(screen.visibleFrame) }

    func isSame(as other: Display) -> Bool { screen == other.screen }
}

enum Geo {
    /// Hauteur de référence : l'écran principal porte la barre des menus et l'origine (0, 0).
    static var primaryMaxY: CGFloat {
        NSScreen.screens.first?.frame.maxY ?? 0
    }

    /// Passe d'un repère à l'autre (l'opération est sa propre inverse).
    static func flip(_ r: CGRect) -> CGRect {
        CGRect(x: r.minX, y: primaryMaxY - r.maxY, width: r.width, height: r.height)
    }

    static var displays: [Display] {
        NSScreen.screens.map { Display(screen: $0) }
    }

    /// Écran qui contient la plus grande part de la fenêtre.
    static func display(for rect: CGRect) -> Display {
        let all = displays
        var best: Display? = nil
        var bestArea: CGFloat = 0
        for d in all {
            let i = rect.intersection(d.frame)
            if i.isNull { continue }
            let area = i.width * i.height
            if area > bestArea {
                bestArea = area
                best = d
            }
        }
        if let best = best { return best }
        let center = CGPoint(x: rect.midX, y: rect.midY)
        if let d = all.first(where: { $0.frame.contains(center) }) { return d }
        return all.first ?? Display(screen: NSScreen.main!)
    }

    /// Écran voisin à gauche ou à droite, le plus proche.
    static func neighbor(of current: Display, toLeft: Bool) -> Display? {
        let c = current.frame
        let candidates = displays.filter { d in
            if d.isSame(as: current) { return false }
            return toLeft ? d.frame.midX < c.midX : d.frame.midX > c.midX
        }
        return candidates.min(by: { a, b in
            let da = abs(a.frame.midX - c.midX) + abs(a.frame.midY - c.midY) * 0.5
            let db = abs(b.frame.midX - c.midX) + abs(b.frame.midY - c.midY) * 0.5
            return da < db
        })
    }

    /// Cadre cible d'une zone dans le cadre utile d'un écran.
    static func frame(for zone: Zone, in v: CGRect, gap g: CGFloat, current: CGRect) -> CGRect {
        let halfW = (v.width - 3 * g) / 2
        let halfH = (v.height - 3 * g) / 2
        let thirdW = (v.width - 4 * g) / 3
        let fullH = v.height - 2 * g
        let left = v.minX + g
        let top = v.minY + g

        let r: CGRect
        switch zone {
        case .left:
            r = CGRect(x: left, y: top, width: halfW, height: fullH)
        case .right:
            r = CGRect(x: left + halfW + g, y: top, width: halfW, height: fullH)
        case .topHalf:
            r = CGRect(x: left, y: top, width: v.width - 2 * g, height: halfH)
        case .bottomHalf:
            r = CGRect(x: left, y: top + halfH + g, width: v.width - 2 * g, height: halfH)
        case .topLeft:
            r = CGRect(x: left, y: top, width: halfW, height: halfH)
        case .topRight:
            r = CGRect(x: left + halfW + g, y: top, width: halfW, height: halfH)
        case .bottomLeft:
            r = CGRect(x: left, y: top + halfH + g, width: halfW, height: halfH)
        case .bottomRight:
            r = CGRect(x: left + halfW + g, y: top + halfH + g, width: halfW, height: halfH)
        case .leftThird:
            r = CGRect(x: left, y: top, width: thirdW, height: fullH)
        case .centerThird:
            r = CGRect(x: left + thirdW + g, y: top, width: thirdW, height: fullH)
        case .rightThird:
            r = CGRect(x: left + 2 * (thirdW + g), y: top, width: thirdW, height: fullH)
        case .leftTwoThirds:
            r = CGRect(x: left, y: top, width: 2 * thirdW + g, height: fullH)
        case .rightTwoThirds:
            r = CGRect(x: left + thirdW + g, y: top, width: 2 * thirdW + g, height: fullH)
        case .maximize:
            r = CGRect(x: left, y: top, width: v.width - 2 * g, height: fullH)
        case .center:
            let w = min(current.width, v.width - 2 * g)
            let h = min(current.height, v.height - 2 * g)
            r = CGRect(x: v.midX - w / 2, y: v.midY - h / 2, width: w, height: h)
        }
        return r.integral
    }

    /// Deux cadres sont considérés identiques à quelques points près.
    static func close(_ a: CGRect, _ b: CGRect, tolerance: CGFloat = 12) -> Bool {
        abs(a.minX - b.minX) <= tolerance && abs(a.minY - b.minY) <= tolerance
            && abs(a.width - b.width) <= tolerance && abs(a.height - b.height) <= tolerance
    }
}

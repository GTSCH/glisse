// Glisse : ranger les fenêtres du Mac avec des gestes sur la barre de titre.
// Co-créé avec Claude Opus 5.5
//
// Lecture brute des doigts posés sur le trackpad, par la bibliothèque privée
// MultitouchSupport de macOS (celle qu'utilisent BetterTouchTool ou MiddleClick).
// macOS ne transmet pas les balayages à trois doigts aux apps : il faut lire
// directement les points de contact. Cette lecture n'empêche pas macOS de réagir
// de son côté, d'où les conseils de réglage dans SystemGestures.

import Foundation
import AppKit

struct TouchPoint {
    /// Numéro du doigt, stable tant qu'il reste posé.
    let id: Int32
    /// Position de 0 à 1, origine en bas à gauche du trackpad.
    let x: Float
    let y: Float
    /// 3 = doigt qui se pose, 4 = doigt posé ; les autres valeurs décrivent un doigt
    /// qui s'approche ou s'en va.
    let state: Int32

    var isTouching: Bool { state == 3 || state == 4 }
}

private typealias MTContactCallback = @convention(c) (
    UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32
) -> Int32
private typealias MTDeviceCreateListFn = @convention(c) () -> UnsafeMutableRawPointer?
private typealias MTCallbackRegistrationFn = @convention(c) (UnsafeMutableRawPointer?, MTContactCallback?) -> Void
private typealias MTDeviceStartFn = @convention(c) (UnsafeMutableRawPointer?, Int32) -> Int32
private typealias MTDeviceStopFn = @convention(c) (UnsafeMutableRawPointer?) -> Void

final class MultitouchBridge {
    static let shared = MultitouchBridge()

    /// Appelé à chaque image du trackpad, sur un fil d'exécution du système.
    var onFrame: ((UnsafeMutableRawPointer?, [TouchPoint]) -> Void)?

    private(set) var deviceCount = 0
    private var deviceList: CFArray?
    private var devices: [UnsafeMutableRawPointer] = []

    private var createList: MTDeviceCreateListFn?
    private var register: MTCallbackRegistrationFn?
    private var unregister: MTCallbackRegistrationFn?
    private var startDevice: MTDeviceStartFn?
    private var stopDevice: MTDeviceStopFn?

    private static let path = "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"

    private func load() -> Bool {
        if createList != nil { return true }
        guard let lib = dlopen(MultitouchBridge.path, RTLD_NOW),
              let c = dlsym(lib, "MTDeviceCreateList"),
              let r = dlsym(lib, "MTRegisterContactFrameCallback"),
              let s = dlsym(lib, "MTDeviceStart") else { return false }
        createList = unsafeBitCast(c, to: MTDeviceCreateListFn.self)
        register = unsafeBitCast(r, to: MTCallbackRegistrationFn.self)
        startDevice = unsafeBitCast(s, to: MTDeviceStartFn.self)
        if let u = dlsym(lib, "MTUnregisterContactFrameCallback") {
            unregister = unsafeBitCast(u, to: MTCallbackRegistrationFn.self)
        }
        if let st = dlsym(lib, "MTDeviceStop") {
            stopDevice = unsafeBitCast(st, to: MTDeviceStopFn.self)
        }
        return true
    }

    /// Branche tous les trackpads présents. Renvoie leur nombre.
    @discardableResult
    func start() -> Int {
        stop()
        guard load(), let createList = createList, let register = register,
              let startDevice = startDevice, let raw = createList() else { return 0 }
        let list = Unmanaged<CFArray>.fromOpaque(raw).takeUnretainedValue()
        deviceList = list
        for i in 0..<CFArrayGetCount(list) {
            guard let value = CFArrayGetValueAtIndex(list, i) else { continue }
            let device = UnsafeMutableRawPointer(mutating: value)
            register(device, glisseTouchCallback)
            _ = startDevice(device, 0)
            devices.append(device)
        }
        deviceCount = devices.count
        return deviceCount
    }

    func stop() {
        for device in devices {
            unregister?(device, glisseTouchCallback)
            stopDevice?(device)
        }
        devices.removeAll()
        deviceList = nil
        deviceCount = 0
    }
}

/// Fonction C appelée par MultitouchSupport. Chaque contact occupe 96 octets :
/// le numéro du doigt est à l'octet 16, l'état à l'octet 20, la position
/// normalisée aux octets 32 (x) et 36 (y).
private func glisseTouchCallback(_ device: UnsafeMutableRawPointer?,
                                 _ data: UnsafeMutableRawPointer?,
                                 _ count: Int32,
                                 _ timestamp: Double,
                                 _ frame: Int32) -> Int32 {
    let n = Int(max(0, min(count, 20)))
    var touches: [TouchPoint] = []
    touches.reserveCapacity(n)
    if let data = data {
        for i in 0..<n {
            let base = data + i * 96
            touches.append(TouchPoint(id: base.load(fromByteOffset: 16, as: Int32.self),
                                      x: base.load(fromByteOffset: 32, as: Float.self),
                                      y: base.load(fromByteOffset: 36, as: Float.self),
                                      state: base.load(fromByteOffset: 20, as: Int32.self)))
        }
    }
    MultitouchBridge.shared.onFrame?(device, touches)
    return 0
}

// MARK: - Gestes de macOS qui utilisent aussi trois doigts

enum SystemGestures {
    private static let builtIn = "com.apple.AppleMultitouchTrackpad"
    private static let external = "com.apple.driver.AppleBluetoothMultitouch.trackpad"

    private static func number(_ key: String, _ domain: String) -> Int? {
        guard let v = CFPreferencesCopyAppValue(key as CFString, domain as CFString) else { return nil }
        return (v as? NSNumber)?.intValue
    }

    private static func conflict(in domain: String, assumeDefaults: Bool) -> Bool {
        CFPreferencesAppSynchronize(domain as CFString)
        let horizontal = number("TrackpadThreeFingerHorizSwipeGesture", domain)
        let vertical = number("TrackpadThreeFingerVertSwipeGesture", domain)
        let drag = number("TrackpadThreeFingerDrag", domain)
        if !assumeDefaults && horizontal == nil && vertical == nil && drag == nil { return false }
        // Sans valeur enregistrée, macOS utilise trois doigts pour ces deux gestes.
        return (horizontal ?? 2) != 0 || (vertical ?? 2) != 0 || (drag ?? 0) != 0
    }

    /// Vrai si macOS réagit encore lui aussi à un balayage à trois doigts.
    static var threeFingerConflict: Bool {
        conflict(in: builtIn, assumeDefaults: true) || conflict(in: external, assumeDefaults: false)
    }

    static func openTrackpadSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Trackpad-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }
}

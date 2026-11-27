import CoreGraphics
import Foundation

// The rules behind the overlay, kept free of AppKit so `swift test` can check them:
// which window is the target, which displays show a full-screen Space, whether an
// overlay ended up above the target, and what to do about it. main.swift feeds them
// the window list and acts on the answers. build.sh compiles this file into the app
// together with main.swift; Package.swift builds it as a library for the tests.

/// One entry of CGWindowListCopyWindowInfo, with only the fields Kandela reads.
/// A field missing from the entry (or of an unexpected type) is nil.
struct WindowInfo: Equatable {
    var number: CGWindowID?
    var pid: pid_t?
    var layer: Int?
    var alpha: Double?
    var bounds: CGRect?
    var ownerName: String?

    init(number: CGWindowID? = nil, pid: pid_t? = nil, layer: Int? = nil,
         alpha: Double? = nil, bounds: CGRect? = nil, ownerName: String? = nil) {
        self.number = number
        self.pid = pid
        self.layer = layer
        self.alpha = alpha
        self.bounds = bounds
        self.ownerName = ownerName
    }

    init(_ info: [String: Any]) {
        number = (info[kCGWindowNumber as String] as? NSNumber)?.uint32Value
        pid = (info[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value
        layer = (info[kCGWindowLayer as String] as? NSNumber)?.intValue
        alpha = (info[kCGWindowAlpha as String] as? NSNumber)?.doubleValue
        if let b = info[kCGWindowBounds as String] as? [String: Any] {
            bounds = CGRect(dictionaryRepresentation: b as CFDictionary)
        }
        ownerName = info[kCGWindowOwnerName as String] as? String
    }
}

/// A display frame in AppKit coordinates (origin at the bottom left of the main display)
/// converted to CG coordinates (origin at its top left), the ones the window list uses.
func cgRect(ofScreenFrame frame: CGRect, mainHeight: CGFloat) -> CGRect {
    CGRect(x: frame.minX, y: mainHeight - frame.maxY, width: frame.width, height: frame.height)
}

/// Frames of Finder's desktop windows (one per display on a regular Space).
func desktopRects(in list: [WindowInfo], desktopLevel: Int) -> [CGRect] {
    list.compactMap { $0.layer == desktopLevel && $0.ownerName == "Finder" ? $0.bounds : nil }
}

/// Indexes of the displays showing a full-screen Space: those whose center no desktop
/// window covers. Until a desktop window has been seen (`sawDesktop`), none.
func coveredDisplays(_ displays: [CGRect], desktops: [CGRect], sawDesktop: Bool) -> Set<Int> {
    guard sawDesktop else { return [] }
    var covered: Set<Int> = []
    for (i, d) in displays.enumerated()
    where !desktops.contains(where: { $0.contains(CGPoint(x: d.midX, y: d.midY)) }) {
        covered.insert(i)
    }
    return covered
}

/// The window the overlays go right below, or 0 when there is none (e.g. the desktop).
/// `list` is ordered front to back. Without `appMode` it is the frontmost regular window
/// of the focused app; with it, that app's rearmost one, so all of them stay lit.
func targetWindow(in list: [WindowInfo], myPID: pid_t, frontPID: pid_t?, appMode: Bool) -> CGWindowID {
    var target: CGWindowID = 0
    for info in list {
        guard info.layer == 0,
              let pid = info.pid,
              pid != myPID,
              let num = info.number
        else { continue }
        if let alpha = info.alpha, alpha == 0 { continue }          // invisible windows
        if let rect = info.bounds, rect.width < 50 || rect.height < 50 { continue } // tiny helper windows
        if let frontPID, pid != frontPID { continue }               // only the focused app's windows
        target = num
        if !appMode { break }
    }
    return target
}

/// Whether any of `overlays` comes before `target` in `list`, which is ordered front to back.
func overlayIsAbove(_ target: CGWindowID, overlays: Set<CGWindowID>, in list: [WindowInfo]) -> Bool {
    for info in list {
        guard let num = info.number else { continue }
        if num == target { return false }
        if overlays.contains(num) { return true }
    }
    return false
}

/// What to do after `ticks` consecutive checks with an overlay above an unchanged target.
enum MisplacedRecovery: Equatable {
    case reorder   // order the overlays again (also when nothing is wrong)
    case rebuild   // the window may have gone bad: replace it
    case hide      // even a new one fails: no dimming beats a dark screen
}

func misplacedRecovery(afterTicks ticks: Int) -> MisplacedRecovery {
    ticks == 2 ? .rebuild : ticks > 2 ? .hide : .reorder
}

/// The intensities offered in the menu, in percent.
let intensityPercents = [20, 35, 50, 65, 80]

/// The stored intensity (0...1) as the menu percentage it matches.
func intensityPercent(_ intensity: Double) -> Int { Int((intensity * 100).rounded()) }

/// The stored intensity for a menu percentage.
func intensityValue(percent pct: Int) -> Double { Double(pct) / 100.0 }

/// The values to copy from the old km-dimmer domain: each of `keys` the old domain has
/// and the current one does not (`isSet`).
func preferencesToMigrate(from old: [String: Any], keys: [String],
                          isSet: (String) -> Bool) -> [String: Any] {
    var values: [String: Any] = [:]
    for key in keys where !isSet(key) {
        if let value = old[key] { values[key] = value }
    }
    return values
}

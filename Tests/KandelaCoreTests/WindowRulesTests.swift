import CoreGraphics
import Foundation
import Testing
@testable import KandelaCore

private let me: pid_t = 100
private let front: pid_t = 200
private let other: pid_t = 300

/// A regular, visible, normal-sized window.
private func win(_ number: CGWindowID, pid: pid_t, layer: Int = 0, alpha: Double? = 1,
                 size: CGSize = CGSize(width: 800, height: 600)) -> WindowInfo {
    WindowInfo(number: number, pid: pid, layer: layer, alpha: alpha,
               bounds: CGRect(origin: .zero, size: size), ownerName: "App")
}

@Suite struct WindowInfoParsing {
    @Test func readsTheFieldsOfAWindowListEntry() {
        let entry: [String: Any] = [
            kCGWindowNumber as String: NSNumber(value: 42),
            kCGWindowOwnerPID as String: NSNumber(value: 7),
            kCGWindowLayer as String: NSNumber(value: 0),
            kCGWindowAlpha as String: NSNumber(value: 0.5),
            kCGWindowBounds as String: CGRect(x: 1, y: 2, width: 3, height: 4).dictionaryRepresentation as NSDictionary,
            kCGWindowOwnerName as String: "Finder",
        ]
        #expect(WindowInfo(entry) == WindowInfo(number: 42, pid: 7, layer: 0, alpha: 0.5,
                                                bounds: CGRect(x: 1, y: 2, width: 3, height: 4),
                                                ownerName: "Finder"))
    }

    @Test func missingOrMistypedFieldsAreNil() {
        let entry: [String: Any] = [kCGWindowNumber as String: "42", kCGWindowLayer as String: NSNumber(value: 3)]
        #expect(WindowInfo(entry) == WindowInfo(layer: 3))
    }
}

@Suite struct Displays {
    @Test func screenFrameFlipsToTopLeftOrigin() {
        // A 1000-pt-tall display placed above a 900-pt-tall main display.
        let frame = CGRect(x: 0, y: 900, width: 1600, height: 1000)
        #expect(cgRect(ofScreenFrame: frame, mainHeight: 900) == CGRect(x: 0, y: -1000, width: 1600, height: 1000))
        // The main display itself stays at the origin.
        #expect(cgRect(ofScreenFrame: CGRect(x: 0, y: 0, width: 1440, height: 900), mainHeight: 900)
                == CGRect(x: 0, y: 0, width: 1440, height: 900))
    }

    @Test func desktopsAreFinderWindowsAtTheDesktopLevel() {
        let rect = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let list = [
            WindowInfo(number: 1, layer: -2147483603, bounds: rect, ownerName: "Finder"),
            WindowInfo(number: 2, layer: 0, bounds: rect, ownerName: "Finder"),               // a Finder window
            WindowInfo(number: 3, layer: -2147483603, bounds: rect, ownerName: "Wallpaper"),
            WindowInfo(number: 4, layer: -2147483603, ownerName: "Finder"),                   // no bounds
        ]
        #expect(desktopRects(in: list, desktopLevel: -2147483603) == [rect])
    }

    @Test func aDisplayWithoutADesktopIsFullScreen() {
        let left = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let right = CGRect(x: 1440, y: 0, width: 1920, height: 1080)
        #expect(coveredDisplays([left, right], desktops: [left], sawDesktop: true) == [1])
        #expect(coveredDisplays([left, right], desktops: [left, right], sawDesktop: true) == [])
        #expect(coveredDisplays([left, right], desktops: [], sawDesktop: true) == [0, 1])
    }

    @Test func nothingIsFullScreenUntilADesktopWasSeen() {
        let left = CGRect(x: 0, y: 0, width: 1440, height: 900)
        #expect(coveredDisplays([left], desktops: [], sawDesktop: false) == [])
    }
}

@Suite struct Target {
    @Test func frontmostWindowOfTheFocusedApp() {
        let list = [win(1, pid: other), win(2, pid: front), win(3, pid: front)]
        #expect(targetWindow(in: list, myPID: me, frontPID: front, appMode: false) == 2)
    }

    @Test func appModeTakesTheAppsRearmostWindow() {
        let list = [win(2, pid: front), win(1, pid: other), win(3, pid: front), win(4, pid: other)]
        #expect(targetWindow(in: list, myPID: me, frontPID: front, appMode: true) == 3)
    }

    @Test func skipsKandelaItselfOtherLayersInvisibleAndTinyWindows() {
        let list = [
            win(1, pid: me),                                         // the overlay
            win(2, pid: front, layer: 25),                           // menu bar level
            win(3, pid: front, alpha: 0),                            // invisible
            win(4, pid: front, size: CGSize(width: 49, height: 600)),
            win(5, pid: front, size: CGSize(width: 600, height: 49)),
            win(6, pid: front, size: CGSize(width: 50, height: 50)), // just big enough
        ]
        #expect(targetWindow(in: list, myPID: me, frontPID: front, appMode: false) == 6)
    }

    @Test func windowsWithoutAlphaOrBoundsStillCount() {
        let list = [WindowInfo(number: 9, pid: front, layer: 0)]
        #expect(targetWindow(in: list, myPID: me, frontPID: front, appMode: false) == 9)
    }

    @Test func noFrontmostAppTakesAnyApp() {
        let list = [win(1, pid: other), win(2, pid: front)]
        #expect(targetWindow(in: list, myPID: me, frontPID: nil, appMode: false) == 1)
    }

    @Test func noWindowOfTheFocusedAppMeansNoTarget() {
        let list = [win(1, pid: other), win(2, pid: me)]
        #expect(targetWindow(in: list, myPID: me, frontPID: front, appMode: false) == 0)
        #expect(targetWindow(in: [], myPID: me, frontPID: front, appMode: true) == 0)
    }
}

@Suite struct Misplaced {
    @Test func overlayBeforeTheTargetIsAbove() {
        let list = [win(10, pid: me), win(5, pid: front)]
        #expect(overlayIsAbove(5, overlays: [10, 11], in: list))
    }

    @Test func overlayAfterTheTargetIsNot() {
        let list = [win(5, pid: front), win(10, pid: me)]
        #expect(!overlayIsAbove(5, overlays: [10], in: list))
        #expect(!overlayIsAbove(5, overlays: [10], in: []))
    }

    @Test func recoveryLadder() {
        #expect(misplacedRecovery(afterTicks: 0) == .reorder)
        #expect(misplacedRecovery(afterTicks: 1) == .reorder)
        #expect(misplacedRecovery(afterTicks: 2) == .rebuild)
        #expect(misplacedRecovery(afterTicks: 3) == .hide)
        #expect(misplacedRecovery(afterTicks: 50) == .hide)
    }
}

@Suite struct Intensity {
    @Test func menuPercentagesRoundTrip() {
        #expect(intensityPercents == [20, 35, 50, 65, 80])
        for pct in intensityPercents {
            #expect(intensityPercent(intensityValue(percent: pct)) == pct)
        }
    }

    @Test func defaultIntensityChecksThirtyFive() {
        #expect(intensityPercent(0.35) == 35)
        #expect(intensityValue(percent: 35) == 0.35)
    }

    @Test func roundsToTheNearestPercent() {
        #expect(intensityPercent(0.349) == 35)
        #expect(intensityPercent(0.344) == 34)
        #expect(intensityPercent(0.806) == 81)
    }
}

@Suite struct Migration {
    @Test func copiesOnlyKeysTheOldDomainHasAndTheNewOneLacks() {
        let old: [String: Any] = ["enabled": false, "intensity": 0.65, "unrelated": 1]
        let values = preferencesToMigrate(from: old, keys: ["enabled", "intensity", "appMode"],
                                          isSet: { $0 == "intensity" })
        #expect(Set(values.keys) == ["enabled"])
        #expect(values["enabled"] as? Bool == false)
    }

    @Test func emptyOldDomainCopiesNothing() {
        #expect(preferencesToMigrate(from: [:], keys: ["enabled"], isSet: { _ in false }).isEmpty)
    }
}

import Cocoa
import CoreGraphics
import ApplicationServices

private let nxSysDefinedEventType: UInt64 = 14

private let eventTapCallback: CGEventTapCallBack = { _, type, event, refcon in
    guard let refcon = refcon else {
        return Unmanaged.passUnretained(event)
    }

    let blocker = Unmanaged<InputBlocker>.fromOpaque(refcon).takeUnretainedValue()

    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if blocker.isLocked, let tap = blocker.eventTap {
            CGEvent.tapEnable(tap: tap, enable: true)
        }
        return Unmanaged.passUnretained(event)
    }

    guard blocker.isLocked else {
        return Unmanaged.passUnretained(event)
    }

    if type == .keyDown {
        blocker.onKeyBlocked?()
    } else if type.rawValue == UInt32(nxSysDefinedEventType),
              let nsEvent = NSEvent(cgEvent: event),
              nsEvent.subtype.rawValue == 8 {
        let keyState = (nsEvent.data1 & 0xFF00) >> 8
        if keyState == 0x0A {
            blocker.onKeyBlocked?()
        }
    }

    return nil
}

enum LockFailure {
    case accessibilityNotGranted
    case tapCreationFailed
    case runLoopSourceFailed
}

final class InputBlocker {
    fileprivate var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private(set) var isLocked = false

    var isAccessibilityTrusted: Bool {
        return AXIsProcessTrusted()
    }

    var onKeyBlocked: (() -> Void)?

    func lock() -> LockFailure? {
        guard !isLocked else { return nil }

        let options = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary

        guard AXIsProcessTrustedWithOptions(options) else {
            return .accessibilityNotGranted
        }

        let eventMask: CGEventMask =
            (CGEventMask(1) << CGEventType.keyDown.rawValue) |
            (CGEventMask(1) << CGEventType.keyUp.rawValue) |
            (CGEventMask(1) << CGEventType.flagsChanged.rawValue) |
            (CGEventMask(1) << nxSysDefinedEventType)

        let refcon = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: eventTapCallback,
            userInfo: refcon
        ) else {
            return .tapCreationFailed
        }

        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else {
            CFMachPortInvalidate(tap)
            return .runLoopSourceFailed
        }

        eventTap = tap
        runLoopSource = source
        isLocked = true

        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return nil
    }

    func unlock() {
        isLocked = false

        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
            eventTap = nil
        }

        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
            runLoopSource = nil
        }
    }
}

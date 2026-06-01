import ApplicationServices
import Foundation

enum EventTapDecision {
    case pass
    case suppress
}

enum EventTapError: LocalizedError {
    case cannotCreateTap

    var errorDescription: String? {
        switch self {
        case .cannotCreateTap:
            return "macOS refused to create the event tap. Grant Accessibility and Input Monitoring permissions."
        }
    }
}

final class EventTapService {
    typealias Handler = (CGEventType, CGEvent) -> EventTapDecision

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var handler: Handler?

    var isRunning: Bool {
        eventTap != nil
    }

    func start(handler: @escaping Handler) throws {
        stop()

        self.handler = handler

        let eventMask =
            (CGEventMask(1) << CGEventType.otherMouseDown.rawValue)
            | (CGEventMask(1) << CGEventType.keyDown.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: sharkKeysEventTapCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            self.handler = nil
            throw EventTapError.cannotCreateTap
        }

        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else {
            CFMachPortInvalidate(tap)
            self.handler = nil
            throw EventTapError.cannotCreateTap
        }

        eventTap = tap
        runLoopSource = source

        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func stop() {
        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
            CFMachPortInvalidate(eventTap)
        }

        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }

        eventTap = nil
        runLoopSource = nil
        handler = nil
    }

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let eventTap {
                CGEvent.tapEnable(tap: eventTap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        switch handler?(type, event) ?? .pass {
        case .pass:
            return Unmanaged.passUnretained(event)
        case .suppress:
            return nil
        }
    }
}

private func sharkKeysEventTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    refcon: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let refcon else {
        return Unmanaged.passUnretained(event)
    }

    let service = Unmanaged<EventTapService>.fromOpaque(refcon).takeUnretainedValue()
    return service.handle(type: type, event: event)
}

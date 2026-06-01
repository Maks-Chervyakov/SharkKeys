import Foundation
import IOKit.hid
import SideButtonMapperCore

struct HIDDeviceStatus: Equatable {
    var isConnected: Bool
    var matchingDeviceCount: Int
    var productName: String?
    var vendorID: Int?
    var productID: Int?

    static let disconnected = HIDDeviceStatus(
        isConnected: false,
        matchingDeviceCount: 0,
        productName: nil,
        vendorID: nil,
        productID: nil
    )
}

struct HIDInputSample {
    var usagePage: Int
    var usage: Int
    var integerValue: Int
    var timestamp: Date
    var deviceVendorID: Int?
    var deviceProductID: Int?
    var deviceProductName: String?
    var deviceIsBuiltIn: Bool?

    var likelyCapturedEvent: CapturedInputEvent {
        if usagePage == 0x09 {
            return CapturedInputEvent(
                source: .mouseButton,
                buttonNumber: max(0, usage - 1),
                usagePage: usagePage,
                usage: usage,
                deviceVendorID: deviceVendorID,
                deviceProductID: deviceProductID,
                deviceProductName: deviceProductName,
                deviceIsBuiltIn: deviceIsBuiltIn
            )
        }

        return CapturedInputEvent(
            source: .hidElement,
            usagePage: usagePage,
            usage: usage,
            deviceVendorID: deviceVendorID,
            deviceProductID: deviceProductID,
            deviceProductName: deviceProductName,
            deviceIsBuiltIn: deviceIsBuiltIn
        )
    }

    var hidElementCapturedEvent: CapturedInputEvent {
        CapturedInputEvent(
            source: .hidElement,
            usagePage: usagePage,
            usage: usage,
            deviceVendorID: deviceVendorID,
            deviceProductID: deviceProductID,
            deviceProductName: deviceProductName,
            deviceIsBuiltIn: deviceIsBuiltIn
        )
    }
}

final class HIDDeviceMonitor {
    var onStatusChange: ((HIDDeviceStatus) -> Void)?
    var onInput: ((HIDInputSample) -> Void)?

    private var manager: IOHIDManager?
    private var matcher: DeviceMatcher
    private var connectedDevices: [String: HIDDeviceStatus] = [:]

    init(matcher: DeviceMatcher) {
        self.matcher = matcher
    }

    func updateMatcher(_ matcher: DeviceMatcher) {
        self.matcher = matcher
        if manager != nil {
            stop()
            start()
        }
    }

    func start() {
        guard manager == nil else {
            return
        }

        let createdManager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        manager = createdManager
        connectedDevices.removeAll()

        let matching: [[String: Any]] = [
            deviceMatching(usagePage: 0x01, usage: 0x02),
            deviceMatching(usagePage: 0x01, usage: 0x06),
            deviceMatching(usagePage: 0x0C, usage: 0x01)
        ]

        IOHIDManagerSetDeviceMatchingMultiple(createdManager, matching as CFArray)
        IOHIDManagerRegisterDeviceMatchingCallback(createdManager, hidDeviceMatchingCallback, Unmanaged.passUnretained(self).toOpaque())
        IOHIDManagerRegisterDeviceRemovalCallback(createdManager, hidDeviceRemovalCallback, Unmanaged.passUnretained(self).toOpaque())
        IOHIDManagerRegisterInputValueCallback(createdManager, hidInputValueCallback, Unmanaged.passUnretained(self).toOpaque())
        IOHIDManagerScheduleWithRunLoop(createdManager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)

        let result = IOHIDManagerOpen(createdManager, IOOptionBits(kIOHIDOptionsTypeNone))
        if result != kIOReturnSuccess {
            AppLog.hid.error("IOHIDManagerOpen failed: \(result)")
            stop()
            return
        }

        publishExistingDevices(from: createdManager)
    }

    func stop() {
        guard let manager else {
            return
        }

        IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        self.manager = nil
        connectedDevices.removeAll()
        onStatusChange?(.disconnected)
    }

    fileprivate func handleDeviceMatched(_ device: IOHIDDevice) {
        guard let status = status(for: device) else {
            return
        }
        connectedDevices[registryID(for: device)] = status
        publishStatus()
    }

    fileprivate func handleDeviceRemoved(_ device: IOHIDDevice) {
        connectedDevices.removeValue(forKey: registryID(for: device))
        publishStatus()
    }

    fileprivate func handleInputValue(_ value: IOHIDValue) {
        let element = IOHIDValueGetElement(value)
        let usagePage = Int(IOHIDElementGetUsagePage(element))
        let usage = Int(IOHIDElementGetUsage(element))
        let integerValue = IOHIDValueGetIntegerValue(value)

        guard integerValue != 0 else {
            return
        }

        guard usagePage == 0x09 || usagePage == 0x07 || usagePage == 0x0C else {
            return
        }

        if usagePage == 0x09 && usage < 4 {
            return
        }

        let device = IOHIDElementGetDevice(element)
        let builtIn = boolProperty(device, kIOHIDBuiltInKey)
        guard matcher.matches(
            vendorID: intProperty(device, kIOHIDVendorIDKey),
            productID: intProperty(device, kIOHIDProductIDKey),
            productName: stringProperty(device, kIOHIDProductKey),
            isBuiltIn: builtIn
        ) else {
            return
        }

        let sample = HIDInputSample(
            usagePage: usagePage,
            usage: usage,
            integerValue: integerValue,
            timestamp: Date(),
            deviceVendorID: intProperty(device, kIOHIDVendorIDKey),
            deviceProductID: intProperty(device, kIOHIDProductIDKey),
            deviceProductName: stringProperty(device, kIOHIDProductKey),
            deviceIsBuiltIn: builtIn
        )

        onInput?(sample)
    }

    private func publishExistingDevices(from manager: IOHIDManager) {
        guard let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice> else {
            publishStatus()
            return
        }

        for device in devices {
            guard let status = status(for: device) else {
                continue
            }
            connectedDevices[registryID(for: device)] = status
        }

        publishStatus()
    }

    private func publishStatus() {
        let connected = !connectedDevices.isEmpty
        let first = connectedDevices.values.first
        onStatusChange?(
            HIDDeviceStatus(
                isConnected: connected,
                matchingDeviceCount: connectedDevices.count,
                productName: first?.productName,
                vendorID: first?.vendorID,
                productID: first?.productID
            )
        )
    }

    private func status(for device: IOHIDDevice) -> HIDDeviceStatus? {
        let builtIn = boolProperty(device, kIOHIDBuiltInKey)
        guard matcher.matches(
            vendorID: intProperty(device, kIOHIDVendorIDKey),
            productID: intProperty(device, kIOHIDProductIDKey),
            productName: stringProperty(device, kIOHIDProductKey),
            isBuiltIn: builtIn
        ) else {
            return nil
        }

        let usagePage = intProperty(device, kIOHIDPrimaryUsagePageKey)
            ?? intProperty(device, kIOHIDDeviceUsagePageKey)
        let usage = intProperty(device, kIOHIDPrimaryUsageKey)
            ?? intProperty(device, kIOHIDDeviceUsageKey)

        guard usagePage == 0x01, usage == 0x02 else {
            return nil
        }

        return HIDDeviceStatus(
            isConnected: true,
            matchingDeviceCount: 1,
            productName: stringProperty(device, kIOHIDProductKey),
            vendorID: intProperty(device, kIOHIDVendorIDKey),
            productID: intProperty(device, kIOHIDProductIDKey)
        )
    }

    private func registryID(for device: IOHIDDevice) -> String {
        return String(describing: Unmanaged.passUnretained(device).toOpaque())
    }

    private func deviceMatching(usagePage: Int, usage: Int) -> [String: Any] {
        [
            kIOHIDDeviceUsagePageKey as String: usagePage,
            kIOHIDDeviceUsageKey as String: usage
        ]
    }

    private func intProperty(_ device: IOHIDDevice, _ key: String) -> Int? {
        guard let value = IOHIDDeviceGetProperty(device, key as CFString) else {
            return nil
        }

        if let number = value as? NSNumber {
            return number.intValue
        }

        return nil
    }

    private func stringProperty(_ device: IOHIDDevice, _ key: String) -> String? {
        IOHIDDeviceGetProperty(device, key as CFString) as? String
    }

    private func boolProperty(_ device: IOHIDDevice, _ key: String) -> Bool? {
        guard let value = IOHIDDeviceGetProperty(device, key as CFString) else {
            return nil
        }

        if let number = value as? NSNumber {
            return number.boolValue
        }

        return value as? Bool
    }
}

private func hidDeviceMatchingCallback(
    context: UnsafeMutableRawPointer?,
    result: IOReturn,
    sender: UnsafeMutableRawPointer?,
    device: IOHIDDevice?
) {
    guard let context, let device else {
        return
    }

    let monitor = Unmanaged<HIDDeviceMonitor>.fromOpaque(context).takeUnretainedValue()
    monitor.handleDeviceMatched(device)
}

private func hidDeviceRemovalCallback(
    context: UnsafeMutableRawPointer?,
    result: IOReturn,
    sender: UnsafeMutableRawPointer?,
    device: IOHIDDevice?
) {
    guard let context, let device else {
        return
    }

    let monitor = Unmanaged<HIDDeviceMonitor>.fromOpaque(context).takeUnretainedValue()
    monitor.handleDeviceRemoved(device)
}

private func hidInputValueCallback(
    context: UnsafeMutableRawPointer?,
    result: IOReturn,
    sender: UnsafeMutableRawPointer?,
    value: IOHIDValue?
) {
    guard let context, let value else {
        return
    }

    let monitor = Unmanaged<HIDDeviceMonitor>.fromOpaque(context).takeUnretainedValue()
    monitor.handleInputValue(value)
}

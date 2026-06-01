import Foundation

public struct DeviceMatcher: Codable, Equatable, Hashable, Sendable {
    public var vendorID: Int?
    public var productID: Int?
    public var productName: String?
    public var requiresExternalDevice: Bool

    private enum CodingKeys: String, CodingKey {
        case vendorID
        case productID
        case productName
        case requiresExternalDevice
    }

    public init(
        vendorID: Int? = nil,
        productID: Int? = nil,
        productName: String? = nil,
        requiresExternalDevice: Bool = true
    ) {
        self.vendorID = vendorID
        self.productID = productID
        self.productName = productName
        self.requiresExternalDevice = requiresExternalDevice
    }

    public static let legacyWirelessReceiver = DeviceMatcher(
        vendorID: 0x1d57,
        productID: 0xfa60,
        productName: "2.4G Wireless Device"
    )

    public static let externalHIDDevice = DeviceMatcher()

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        vendorID = try container.decodeIfPresent(Int.self, forKey: .vendorID)
        productID = try container.decodeIfPresent(Int.self, forKey: .productID)
        productName = try container.decodeIfPresent(String.self, forKey: .productName)
        requiresExternalDevice = try container.decodeIfPresent(Bool.self, forKey: .requiresExternalDevice) ?? true
    }

    public func matches(
        vendorID: Int?,
        productID: Int?,
        productName: String?,
        isBuiltIn: Bool? = nil
    ) -> Bool {
        if requiresExternalDevice, isBuiltIn == true {
            return false
        }

        if let expectedVendorID = self.vendorID, vendorID != expectedVendorID {
            return false
        }

        if let expectedProductID = self.productID, productID != expectedProductID {
            return false
        }

        guard let expectedName = self.productName, let actualName = productName else {
            return true
        }

        return actualName.localizedCaseInsensitiveContains(expectedName)
            || expectedName.localizedCaseInsensitiveContains(actualName)
    }

    public var displayName: String {
        if let productName, let vendorID, let productID {
            return "\(productName) (\(Self.hex(vendorID)):\(Self.hex(productID)))"
        }

        if let vendorID, let productID {
            return "\(Self.hex(vendorID)):\(Self.hex(productID))"
        }

        return requiresExternalDevice ? "Any external device" : "Any device"
    }

    private static func hex(_ value: Int) -> String {
        "0x" + String(value, radix: 16, uppercase: false)
    }
}

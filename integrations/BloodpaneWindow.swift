import AppKit

open class BloodpaneWindow: NSWindow {
    private static let opacity = NSAccessibility.Attribute(rawValue: "AXBloodpaneOpacity")

    open override func accessibilityAttributeNames() -> [NSAccessibility.Attribute] {
        super.accessibilityAttributeNames() + [Self.opacity]
    }

    open override func accessibilityIsAttributeSettable(_ attribute: NSAccessibility.Attribute) -> Bool {
        attribute == Self.opacity || super.accessibilityIsAttributeSettable(attribute)
    }

    open override func accessibilityAttributeValue(_ attribute: NSAccessibility.Attribute) -> Any? {
        if attribute == Self.opacity { return NSNumber(value: Double(alphaValue)) }
        return super.accessibilityAttributeValue(attribute)
    }

    open override func accessibilitySetValue(_ value: Any?, forAttribute attribute: NSAccessibility.Attribute) {
        if attribute == Self.opacity {
            guard let number = value as? NSNumber, (0...1).contains(number.doubleValue) else { return }
            alphaValue = CGFloat(number.doubleValue)
            return
        }
        super.accessibilitySetValue(value, forAttribute: attribute)
    }
}

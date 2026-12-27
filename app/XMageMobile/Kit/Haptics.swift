import UIKit

@MainActor
enum Haptics {
    static var isOff: Bool { UserDefaults.standard.bool(forKey: "muteHaptics") }

    static func tick() { if !isOff { selection.selectionChanged() } }
    static func light() { if !isOff { lightImpact.impactOccurred() } }
    static func thump(_ strength: CGFloat = 1) { if !isOff { heavyImpact.impactOccurred(intensity: strength) } }
    static func rigid(_ strength: CGFloat = 1) { if !isOff { rigidImpact.impactOccurred(intensity: strength) } }
    static func success() { if !isOff { notice.notificationOccurred(.success) } }
    static func warning() { if !isOff { notice.notificationOccurred(.warning) } }

    private static let selection = UISelectionFeedbackGenerator()
    private static let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private static let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private static let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private static let notice = UINotificationFeedbackGenerator()
}

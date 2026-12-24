import UIKit

@MainActor
enum Haptics {
    static func tick() { selection.selectionChanged() }
    static func light() { lightImpact.impactOccurred() }
    static func thump(_ strength: CGFloat = 1) { heavyImpact.impactOccurred(intensity: strength) }
    static func rigid(_ strength: CGFloat = 1) { rigidImpact.impactOccurred(intensity: strength) }
    static func success() { notice.notificationOccurred(.success) }
    static func warning() { notice.notificationOccurred(.warning) }

    private static let selection = UISelectionFeedbackGenerator()
    private static let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private static let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private static let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private static let notice = UINotificationFeedbackGenerator()
}

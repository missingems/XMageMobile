import SwiftUI

@Observable
final class PortalDrag {
    var held: PortalTarget?
    var point = CGPoint.zero
    var arrowFrom: CGPoint?
    var arrowValid = false
}

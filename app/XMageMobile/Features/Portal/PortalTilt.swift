import SwiftUI

nonisolated struct PortalTilt: Equatable, Sendable {
    let m11, m21, m31, m22, m32, m23, m33: CGFloat

    var plane: ProjectionTransform {
        var transform = ProjectionTransform()
        transform.m11 = m11
        transform.m21 = m21
        transform.m31 = m31
        transform.m22 = m22
        transform.m32 = m32
        transform.m23 = m23
        transform.m33 = m33
        return transform
    }

    var layer: CATransform3D {
        var transform = CATransform3DIdentity
        transform.m11 = m11
        transform.m21 = m21
        transform.m41 = m31
        transform.m22 = m22
        transform.m42 = m32
        transform.m24 = m23
        transform.m44 = m33
        return transform
    }
}

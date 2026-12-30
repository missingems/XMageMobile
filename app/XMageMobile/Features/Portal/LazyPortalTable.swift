import Foundation

final class LazyPortalTable {
    lazy var model = PortalModel()
    lazy var touch = PortalTouch(model: model)
}

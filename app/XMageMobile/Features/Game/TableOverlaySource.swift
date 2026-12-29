import Foundation

protocol TableOverlaySource: AnyObject, Observable {
    var inspected: Card? { get set }
    var zone: ZoneRequest? { get set }
    var turnCall: TurnCall? { get }
    var floaters: [Floater] { get }
}

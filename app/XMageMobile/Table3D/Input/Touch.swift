import CoreGraphics

struct Touch {
    let start: CGPoint
    var target: TouchTarget
    var moved = false
    var held = false
    var pickedUp = false
    var arrowing = false
    var wasRaised = false
}

import Foundation

struct PortalLayoutInput {
    var state: GameState
    var prompt: Prompt?
    var mode: Prompt.Mode?
    var frame: PortalFrame
    var saved: [String: PortalSlot] = [:]
    var moving: (id: String, slot: PortalSlot)?
    var preview: PortalSlot?
    var clocks: [String: GameClock] = [:]
    var startingLife = 20
}

import Foundation

@Observable
final class GameChrome {
    var showsLog = false
    var showsChat = false
    var confirmsConcede = false
    var confirmsLeave = false
    var peek: RevealedGroup?
    var talk: ChatMessage?

    func reveal(_ group: RevealedGroup, in source: some TableOverlaySource) {
        peek = nil
        source.zone = ZoneRequest(title: group.heading, cards: group.cards)
    }
}

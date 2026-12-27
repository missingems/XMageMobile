import Observation
import SwiftUI

@Observable
final class ShellRouter {
    private(set) var screen: ShellScreen = .home
    private(set) var history: [ShellScreen] = []
    var modal: ShellModal?
    var isChatOpen = false

    func go(_ next: ShellScreen) {
        guard next != screen else { return }
        SoundBox.shared.play(.cardPlace)
        history.append(screen)
        withAnimation(.spring(duration: 0.42, bounce: 0.18)) { screen = next }
    }

    func back() {
        SoundBox.shared.play(.cardDraw)
        withAnimation(.spring(duration: 0.38, bounce: 0.1)) { screen = history.popLast() ?? .home }
    }

    func home() {
        history = []
        withAnimation(.spring(duration: 0.38, bounce: 0.1)) { screen = .home }
    }

    func show(_ next: ShellModal) {
        modal = next
    }

    func dismiss() {
        withAnimation(.easeOut(duration: 0.18)) { modal = nil }
    }

    func openChat(_ open: Bool) {
        SoundBox.shared.play(open ? .panelOpen : .panelClose)
        withAnimation(.spring(duration: 0.38, bounce: 0.15)) { isChatOpen = open }
    }
}

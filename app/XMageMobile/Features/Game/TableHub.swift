import SwiftUI

struct TableHub: View {
    let state: GameState
    let size: CGSize
    let wing: CGFloat
    let unit: CGFloat
    let onPick: (Player) -> Void

    private var seats: [(player: Player, position: HubPosition)] {
        let ordered = TableLayout.order(state.players)
        return Array(zip(ordered, HubPosition.positions(ordered.count)))
    }

    private var step: GameStep? {
        state.step.flatMap(GameStep.init(rawValue:))?.stripStep
    }

    var body: some View {
        HStack(spacing: 0) {
            seat(.left).frame(width: wing)
            VStack(spacing: 0) {
                seat(.top).frame(height: size.height * 0.34)
                middle.frame(maxHeight: .infinity)
                seat(.bottom).frame(height: size.height * 0.34)
            }
            seat(.right).frame(width: wing)
        }
        .frame(width: size.width, height: size.height)
        .background { HUDPlate(fill: Theme.ink.opacity(0.94), radius: 18 * unit) }
    }

    private var middle: some View {
        VStack(spacing: 0) {
            Text(step?.title ?? "Getting ready")
                .font(.display(13 * unit))
                .foregroundStyle(state.isMyTurn ? Theme.accent : Theme.rose)
            Text("Turn \(state.turn)")
                .font(.body(9.5 * unit))
                .foregroundStyle(Theme.paper.opacity(0.7))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func seat(_ position: HubPosition) -> some View {
        if let player = seats.first(where: { $0.position == position })?.player {
            HubSeat(player: player, state: state, isWing: position == .left || position == .right, unit: unit) { onPick(player) }
        } else {
            Color.clear
        }
    }
}

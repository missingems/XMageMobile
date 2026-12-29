import SwiftUI

struct GameOverlays<Source: TableOverlaySource>: View {
    let source: Source
    let chrome: GameChrome
    let height: CGFloat
    let unit: CGFloat
    let leading: CGFloat
    let trailing: CGFloat
    let top: CGFloat
    let ribbon: CGPoint
    let hasHub: Bool

    @Environment(GameStore.self) private var store

    var body: some View {
        ZStack {
            ForEach(source.floaters) { floater in
                FloaterLabel(floater: floater, unit: unit)
            }
            if let call = source.turnCall, call.mine || !hasHub {
                TurnRibbon(call: call, unit: unit)
                    .id(call.id)
                    .position(ribbon)
                    .allowsHitTesting(false)
                    .transition(.scale(scale: 0.7).combined(with: .opacity))
            }
            if let peek = chrome.peek, source.inspected == nil, source.zone == nil {
                RevealPeek(group: peek, unit: unit) { chrome.reveal(peek, in: source) }
                    .fixedSize()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.leading, leading)
                    .padding(.top, top)
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }
            if let card = source.inspected {
                Theme.ink.opacity(0.35)
                    .contentShape(.rect)
                    .onTapGesture { source.inspected = nil }
                    .accessibilityLabel("Close card")
                    .accessibilityAddTraits(.isButton)
                InspectCard(card: card, height: height, actionTitle: actionTitle(card)) {
                    source.inspected = nil
                    source.zone = nil
                    store.activate(card)
                }
                .padding(.trailing, trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
            if let zone = source.zone, source.inspected == nil {
                Theme.ink.opacity(0.45)
                    .contentShape(.rect)
                    .onTapGesture { source.zone = nil }
                    .accessibilityHidden(true)
                ZoneBrowser(request: zone, height: height,
                            canAct: { $0.isActionable && store.prompt != nil },
                            onPick: { card in
                                source.zone = nil
                                store.activate(card)
                            },
                            onInspect: { source.inspected = $0 },
                            onClose: { source.zone = nil })
            }
            if chrome.showsChat {
                ChatDrawer(channel: .game) { chrome.showsChat = false }
                    .transition(.move(edge: .trailing))
            }
            if case let .result(result) = store.matchSheet {
                let onRematch = store.canRematch ? { store.rematch() } : nil
                if store.game?.players.count == 2 {
                    PortalResult(result: result, onRematch: onRematch, onLeave: store.leaveGame)
                } else {
                    GameOverView(result: result, onRematch: onRematch, onLeave: store.leaveGame)
                }
            }
        }
        .animation(.snappy(duration: 0.25), value: source.inspected?.id)
        .animation(.snappy(duration: 0.25), value: source.zone?.id)
        .animation(.snappy(duration: 0.25), value: chrome.peek?.signature)
        .animation(.snappy(duration: 0.25), value: source.turnCall)
        .animation(.snappy(duration: 0.25), value: chrome.showsChat)
    }

    private func actionTitle(_ card: Card) -> String? {
        guard card.isActionable, store.prompt != nil else { return nil }
        return card.choosable ? "Choose" : "Play"
    }
}

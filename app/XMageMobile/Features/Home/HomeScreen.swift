import SwiftUI

struct HomeScreen: View {
    @Environment(GameStore.self) private var store
    @Environment(ShellRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("deck") private var deck = PlayerProfile.defaultDeck
    @AppStorage("username") private var username = PlayerProfile.defaultName
    @AppStorage("portrait") private var portrait = -1
    @State private var motion = TiltMotion()

    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            let scale = max(0.9, min(1.3, min(proxy.size.width / 660, height / 440)))
            let tilt = reduceMotion ? .zero : CGSize(width: motion.y, height: motion.x)
            ZStack {
                RoomBackdrop(showsTable: true, drift: tilt)
                VStack(spacing: 0) {
                    header(scale)
                    Spacer(minLength: 4)
                    HStack(alignment: .center, spacing: 22 * scale) {
                        TiltingDeckBox(id: deck, width: 128 * scale, tilt: tilt) {
                            router.go(.decks(.mine))
                        }
                        .frame(maxWidth: .infinity)
                        choices(scale)
                            .frame(width: min(proxy.size.width * 0.56, 370 * scale))
                    }
                    Spacer(minLength: 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        }
        .onAppear { if !reduceMotion { motion.start() } }
        .onDisappear { motion.stop() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, !reduceMotion { motion.start() } else { motion.stop() }
        }
    }

    private func header(_ scale: CGFloat) -> some View {
        ZStack(alignment: .top) {
            SignBoard(size: 38 * scale)
                .offset(y: -8)
            HStack(alignment: .top) {
                HStack(alignment: .top, spacing: 8) {
                    Button {
                        router.go(.settings(.player))
                    } label: {
                        Medallion(emblem: Emblem.chosen(portrait, for: username), diameter: 52)
                    }
                    .buttonStyle(.press)
                    .accessibilityLabel("\(username), player settings")
                    VStack(alignment: .leading, spacing: -3) {
                        Text(username)
                            .font(.display(16))
                            .foregroundStyle(Theme.parchment)
                            .shadow(color: .black, radius: 0, y: 1.5)
                            .lineLimit(1)
                            .frame(maxWidth: 140, alignment: .leading)
                        StatusCharm()
                    }
                }
                Spacer(minLength: 0)
                HStack(spacing: 12) {
                    ChatButton()
                    Button {
                        router.go(.settings(.player))
                    } label: {
                        Image(systemName: "gearshape.fill")
                    }
                    .buttonStyle(.round(46))
                    .accessibilityLabel("Settings")
                }
            }
        }
    }

    private func choices(_ scale: CGFloat) -> some View {
        VStack(spacing: 14 * scale) {
            ChoicePlaque(title: "Play a Friend / Online", subtitle: onlineSubtitle, symbol: "person.2.fill",
                         role: .primary, height: 86 * scale) {
                router.go(.online)
            }
            ChoicePlaque(title: "Play the Computer", subtitle: "Practice against one to three rivals",
                         symbol: "gearshape.2.fill", role: .secondary, height: 80 * scale) {
                router.go(.computer)
            }
            ChoicePlaque(title: "Decks", subtitle: "Browse, import and pick your colours",
                         symbol: "rectangle.stack.fill", role: .danger, height: 80 * scale) {
                router.go(.decks(nil))
            }
        }
    }

    private var onlineSubtitle: String {
        guard store.phase == .lobby, store.hasLoadedTables else { return "Sit down with other players" }
        let open = store.tables.filter { $0.freeSeats > 0 }.count
        return open == 0 ? "Host a table of your own" : "\(open) open \(open == 1 ? "table" : "tables")"
    }
}
